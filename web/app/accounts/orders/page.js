'use client';

import { Suspense, useCallback, useEffect, useRef, useState } from 'react';
import Link from 'next/link';
import { useRouter, useSearchParams } from 'next/navigation';
import { api, getUser, peek } from '@/lib/api';
import ReceivePayment from '@/components/ReceivePayment';
import { openOrder } from '@/components/OrderModal';
import { StockInChecks } from '@/components/StockIn';
import { usePoll } from '@/lib/live';
import { money, time, methodLabel, list } from '@/lib/format';
import { cn } from '@/lib/cn';
import { NewAlerts } from '@/components/NewAlerts';
import {
  Alert, Button, Card, Empty, Fresh, Loading, PageHead, LoadFailed } from '@/components/ui';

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
    <Suspense fallback={<Loading>Loading the order queue…</Loading>}>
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
  if (!data) return error ? <LoadFailed onRetry={load}>{error}</LoadFailed> : <Loading>Loading the order queue…</Loading>;

  const user = getUser();
  const s = data.summary || {};
  const orders = list(data.orders);
  const flag = (o) => (
    o.credit_approval?.status === 'pending' ? ['info', 'Waiting for the owner']
      : o.credit_approval?.status === 'rejected' ? ['bad', 'Credit refused']
        : o.discount?.status === 'pending' ? ['warn', 'Discount asked']
          : o.discount?.status === 'approved' ? ['ok', `${money(o.discount.given)} off`]
            : o.wants_credit ? ['warn', o.credit_pay_first > 0 ? `Credit · pay ${money(o.credit_pay_first)} first` : 'Wants credit']
              : null
  );
  const tone = { info: 'bg-info-bg text-info', bad: 'bg-bad-bg text-bad', warn: 'bg-warn-bg text-warn', ok: 'bg-ok-bg text-ok' };

  return (
    <>
      <PageHead title="Orders" sub={user?.fullName ?? ''}>
        <Fresh at={at} failing={failing} />
        {/* Somebody at the counter rather than on the app. */}
        <Button asChild><Link href="/accounts/sale">New sale</Link></Button>
      </PageHead>

      {/* New orders and store problems, as they come. */}
      <NewAlerts folded skip={['loan_payment_told']} />
      <Alert>{error}</Alert>
      <Alert kind="ok" onDone={() => setNotice('')}>{notice}</Alert>
      <StockInChecks onDone={setNotice} />

      {/* One small card: who is waiting, and today's money. */}
      <Card className="mb-3 p-4">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div>
            <p className="text-[12.5px] text-ink-muted">Waiting to pay</p>
            <p className={cn('tnum font-display text-[26px] font-extrabold leading-none', orders.length ? 'text-warn' : 'text-ok')}>
              {orders.length}
            </p>
          </div>
          <div className="tnum flex flex-wrap gap-x-5 gap-y-1 text-[13px] text-ink-2">
            <span>Cash today <b className="text-ink">{money(s.cash_today)}</b></span>
            <span>Mobile Money <b className="text-ink">{money(s.momo_today)}</b></span>
            <Link href="/accounts/receipts" className="hover:underline">Receipts <b className="text-ink">{s.paid_today ?? 0}</b></Link>
          </div>
        </div>
      </Card>

      <Card className="mb-4">
        {orders.length === 0 ? (
          <Empty title="Nobody is waiting">New orders come here by themselves.</Empty>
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
                      <b className="block truncate text-[14.5px] text-ink">{o.company_name || o.ordered_by_name || 'Walk-in customer'}</b>
                      <span className="tnum block truncate text-[12.5px] text-ink-muted">
                        {o.order_no} · {o.item_count} {Number(o.item_count) === 1 ? 'item' : 'items'} · {time(o.created_at)}
                        {o.fulfilment === 'delivery' && ' · delivery'}
                      </span>
                      {f && <span className={cn('mt-1 inline-block rounded-full px-2 py-0.5 text-[11.5px] font-semibold', tone[f[0]])}>{f[1]}</span>}
                    </span>
                    <b className="tnum shrink-0 text-[14.5px] text-ink">{money(o.total)}</b>
                    <span className="ah-run shrink-0 rounded-xl px-3 py-2 text-[12.5px] font-semibold text-[#102108] max-sm:hidden">Take money</span>
                  </button>
                </li>
              );
            })}
          </ul>
        )}
      </Card>

      {recent.length > 0 && (
        <section>
          <div className="mb-1.5 flex items-baseline justify-between px-1">
            <h2 className="text-[14.5px] text-ink">Receipts today</h2>
            <Link href="/accounts/receipts" className="text-[12.5px] font-semibold text-brand hover:underline">All receipts</Link>
          </div>
          <Card>
            <ul className="divide-y divide-line">
              {recent.slice(0, 5).map((r) => (
                <li key={r.id}>
                  <button
                    type="button"
                    onClick={() => r.order_id && openOrder(r.order_id)}
                    className="flex w-full items-center gap-3 px-4 py-2.5 text-left transition-colors hover:bg-surface-2"
                  >
                    <span className="min-w-0 flex-1">
                      <b className="block truncate text-[13.5px] text-ink">{r.customer_name || r.company_name || 'Walk-in customer'}</b>
                      <span className="tnum block truncate text-[12.5px] text-ink-muted">{r.receipt_no} · {methodLabel(r.method)} · {r.order_no}</span>
                    </span>
                    <b className="tnum shrink-0 text-[13.5px] text-ink">{money(r.amount_paid)}</b>
                  </button>
                </li>
              ))}
            </ul>
          </Card>
        </section>
      )}

      {paying && (
        <ReceivePayment
          order={paying}
          onClose={() => setPaying(null)}
          onDone={(receiptNo) => {
            setPaying(null);
            setNotice(`Payment saved. Receipt ${receiptNo}. The order went to the store.`);
            load();
          }}
          onCancelled={(orderNo) => {
            setPaying(null);
            setNotice(`Order ${orderNo} is cancelled.`);
            load();
          }}
        />
      )}
    </>
  );
}
