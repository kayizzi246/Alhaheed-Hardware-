'use client';

import { Suspense, useCallback, useEffect, useRef, useState } from 'react';
import Link from 'next/link';
import { useRouter, useSearchParams } from 'next/navigation';
import { api, getUser, peek } from '@/lib/api';
import ReceivePayment from '@/components/ReceivePayment';
import { openOrder } from '@/components/OrderModal';
import { StockInChecks } from '@/components/StockIn';
import { usePoll } from '@/lib/live';
import { money, time, methodLabel, statusLabel, list } from '@/lib/format';
import { orderedBy } from '@/components/People';
import { cn } from '@/lib/cn';
import { NewAlerts } from '@/components/NewAlerts';
import {
  Alert, Button, Card, Empty, Fresh, Input, Loading, PageHead, Segmented, StatusChip, LoadFailed } from '@/components/ui';

/**
 * The cashier's desk.
 *
 * One job: take the money for the order in front of you and hand over a
 * receipt. Everything else on the screen answers "what is in my till
 * today?" at the end of the shift.
 *
 * Orders arrive from the customer's phone, so the queue re-checks
 * itself rather than waiting to be reloaded.
 */
/** useSearchParams needs a Suspense boundary for the static build. */
export default function CashierPage() {
  return (
    <Suspense fallback={<Loading>Loading…</Loading>}>
      <CashierQueue />
    </Suspense>
  );
}

function CashierQueue() {
  const [data, setData] = useState(() => peek('/api/cashier/queue'));
  const [recent, setRecent] = useState(() => list(peek('/api/cashier/receipts')?.receipts).slice(0, 8));
  const [paying, setPaying] = useState(null);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');
  // 'waiting' = the pay queue (the day's work); 'all' = every order.
  const [view, setView] = useState('waiting');
  const [all, setAll] = useState(() => { const r = peek('/api/orders?limit=100'); return r ? list(r.orders) : null; });
  const [search, setSearch] = useState('');
  // True once the queue has come from the server on this visit (not the
  // copy kept from the last one).
  const [fresh, setFresh] = useState(false);

  const load = useCallback(async () => {
    try {
      const [queue, receipts] = await Promise.all([
        api('/api/cashier/queue'),
        api('/api/cashier/receipts'),
      ]);
      setData(queue);
      setFresh(true);
      setRecent(list(receipts.receipts).slice(0, 8));
      setError('');
    } catch (e) {
      // On failure, keep what was on screen; the error says it is stale.
      setError(e.message);
    }
  }, []);

  const { at, failing } = usePoll(load, 10000);

  // The whole order register, for the "All orders" view. Loaded when
  // that view is open, and as the search box is typed in.
  const loadAll = useCallback(async () => {
    try {
      const qs = new URLSearchParams({ limit: '100' });
      if (search.trim()) qs.set('search', search.trim());
      const r = await api(`/api/orders?${qs}`);
      setAll(list(r?.orders));
      setError('');
    } catch (e) {
      setError(e.message);
    }
  }, [search]);

  useEffect(() => {
    if (view !== 'all') return undefined;
    const t = setTimeout(loadAll, 250);
    return () => clearTimeout(t);
  }, [view, loadAll]);

  // Opened from an alert: /accounts/orders?order=123. Waiting for money: the
  // usual Open order screen. Anything else: a short look at the order.
  const router = useRouter();
  const want = useSearchParams().get('order');
  const done = useRef(null);
  useEffect(() => {
    if (!want || !data || !fresh || done.current === want) return;
    done.current = want;
    router.replace('/accounts/orders');
    const inQueue = list(data.orders).find((o) => String(o.id) === String(want));
    if (inQueue) { setPaying(inQueue); return; }
    openOrder(want);
  }, [want, data, fresh, router]);

  // Never "queue is clear" because the queue could not be fetched.
  if (!data) return error ? <LoadFailed onRetry={load}>{error}</LoadFailed> : <Loading>Loading…</Loading>;

  const user = getUser();
  const s = data.summary || {};
  const orders = list(data.orders);
  const flag = (o) => (
    o.credit_approval?.status === 'pending' ? ['info', 'Waiting for the owner']
      : o.credit_approval?.status === 'rejected' ? ['bad', 'Credit refused']
        : o.discount?.status === 'pending' ? ['warn', 'Discount asked']
          : o.discount?.status === 'approved' ? ['ok', `${money(o.discount.given)} off`]
            : o.wants_credit ? ['warn', o.credit_pay_first > 0 ? `Credit · ${money(o.credit_pay_first)} late` : o.credit_over > 0 ? `Credit · ${money(o.credit_over)} over limit` : 'Wants credit']
              : null
  );
  const tone = { info: 'bg-info-bg text-info', bad: 'bg-bad-bg text-bad', warn: 'bg-warn-bg text-warn', ok: 'bg-ok-bg text-ok' };

  return (
    <>
      <PageHead title="Orders" sub={user?.fullName ?? ''}>
        {/* Somebody at the counter rather than on the app. */}
        <Button asChild><Link href="/accounts/sale">New sale</Link></Button>
      </PageHead>

      {/* New orders and store problems, as they come. */}
      <NewAlerts folded skip={['loan_payment_told']} />
      <Alert>{error}</Alert>
      <Alert kind="ok" onDone={() => setNotice('')}>{notice}</Alert>
      <StockInChecks onDone={setNotice} />

      <div className="mb-3 -mx-1 overflow-x-auto px-1 pb-1 [&_button]:whitespace-nowrap">
        <Segmented
          label="Show"
          value={view}
          onChange={setView}
          options={[
            { value: 'waiting', label: `Pending orders${orders.length ? ` (${orders.length})` : ''}` },
            { value: 'all', label: 'All orders' },
          ]}
        />
      </div>

      {view === 'waiting' ? (
        <>
          {/* One small card: who is waiting, and today's money. */}
          <Card className="mb-4 p-4">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div>
                <p className="text-[13px] text-ink-muted">Pending orders</p>
                <p className={cn('tnum font-display text-[24px] font-black leading-none', orders.length ? 'text-warn' : 'text-ok')}>
                  {orders.length}
                </p>
              </div>
              <div className="tnum flex flex-wrap gap-x-5 gap-y-1 text-[13px] font-semibold text-ink-2">
                <span>Cash today <b className="text-ink">{money(s.cash_today)}</b></span>
                <span>Mobile Money <b className="text-ink">{money(s.momo_today)}</b></span>
                <Link href="/accounts/receipts" className="hover:underline">Receipts <b className="text-ink">{s.paid_today ?? 0}</b></Link>
              </div>
            </div>
          </Card>

          <Card className="mb-4">
            {orders.length === 0 ? (
              <Empty title="Nobody is waiting">New orders arrive here.</Empty>
            ) : (
              <ul className="divide-y divide-line">
                {orders.map((o) => {
                  const f = flag(o);
                  return (
                    <li key={o.id}>
                      <button
                        type="button"
                        onClick={() => setPaying(o)}
                        className="flex w-full items-center gap-3 px-4 py-3 text-left transition-colors hover:bg-surface-2"
                      >
                        <span className="min-w-0 flex-1">
                          <b className="block truncate text-[14px] text-ink">{o.company_name || o.ordered_by_name || 'Walk-in customer'}</b>
                          {orderedBy(o) && <span className="block truncate text-[13px] font-semibold text-brand-dark">Ordered by {orderedBy(o)}</span>}
                          <span className="tnum block truncate text-[13px] text-ink-muted">
                            {o.order_no} · {o.item_count} {Number(o.item_count) === 1 ? 'item' : 'items'} · {time(o.created_at)}
                            {o.fulfilment === 'delivery' && ' · delivery'}
                          </span>
                          {f && <span className={cn('mt-1 inline-block rounded-full px-2 py-0.5 text-[12px] font-semibold', tone[f[0]])}>{f[1]}</span>}
                        </span>
                        <b className="tnum shrink-0 text-[14px] font-black text-ink">{money(o.total)}</b>
                        <span className="ah-run shrink-0 rounded-xl px-4 py-2.5 text-[13px] font-bold text-on-fill max-sm:hidden">Show Order</span>
                      </button>
                    </li>
                  );
                })}
              </ul>
            )}
          </Card>
        </>
      ) : (
        <>
          <Input
            type="search"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            placeholder="Customer or order number"
            className="mb-3 w-full sm:w-[320px]"
          />
          {!all ? (
            <Card><Loading>Loading orders…</Loading></Card>
          ) : all.length === 0 ? (
            <Card><Empty title="No orders here">Try another word.</Empty></Card>
          ) : (
            <Card className="mb-4">
              <ul className="divide-y divide-line">
                {all.map((o) => {
                  const waiting = o.status === 'pending_payment';
                  return (
                    <li key={o.id}>
                      <button
                        type="button"
                        onClick={() => (waiting ? setPaying(o) : openOrder(o.id))}
                        className="flex w-full items-center gap-3 px-4 py-3 text-left transition-colors hover:bg-surface-2"
                      >
                        <span className="min-w-0 flex-1">
                          <b className="block truncate text-[14px] text-ink">{o.company_name || o.ordered_by_name || 'Walk-in customer'}</b>
                          {orderedBy(o) && <span className="block truncate text-[13px] font-semibold text-brand-dark">Ordered by {orderedBy(o)}</span>}
                          <span className="tnum block truncate text-[13px] text-ink-muted">
                            {o.order_no} · {o.item_count} {Number(o.item_count) === 1 ? 'item' : 'items'} · {time(o.created_at)}
                          </span>
                        </span>
                        <span className="flex shrink-0 flex-col items-end gap-1">
                          <b className="tnum text-[14px] font-black text-ink">{money(o.total)}</b>
                          <StatusChip status={o.status}>{statusLabel(o.status)}</StatusChip>
                        </span>
                      </button>
                    </li>
                  );
                })}
              </ul>
            </Card>
          )}
        </>
      )}

      {paying && (
        <ReceivePayment
          order={paying}
          onClose={() => setPaying(null)}
          onDone={(receiptNo, more) => {
            setNotice(more?.waiting
              ? `${paying.order_no} is waiting for the owner. It stays in the list until they answer.`
              : `Order received. Receipt ${receiptNo}. The order went to the store.`);
            setPaying(null);
            load();
            if (view === 'all') loadAll();
          }}
          onCancelled={(orderNo) => {
            setPaying(null);
            setNotice(`Order ${orderNo} is cancelled.`);
            load();
            if (view === 'all') loadAll();
          }}
        />
      )}
    </>
  );
}
