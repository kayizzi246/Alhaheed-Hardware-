'use client';

import { Suspense, useCallback, useEffect, useRef, useState } from 'react';
import Link from 'next/link';
import { useRouter, useSearchParams } from 'next/navigation';
import { api, getUser, peek } from '@/lib/api';
import ReceivePayment from '@/components/ReceivePayment';
import { GapSum, LineSum } from '@/components/OrderLine';
import { StockInChecks } from '@/components/StockIn';
import { usePoll } from '@/lib/live';
import { money, shortMoney, time, methodLabel, list } from '@/lib/format';
import { cn } from '@/lib/cn';
import { Icon } from '@/components/icons';
import { NewAlerts } from '@/components/NewAlerts';
import {
  Alert, Button, Card, CardBody, CardHead, CardTitle, Chip, Empty, Field, Fresh,
  Input, Loading, Modal, PageHead, Segmented, Stat, Stats, StatusChip, LoadFailed } from '@/components/ui';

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
  const [looking, setLooking] = useState(null);
  const done = useRef(null);
  useEffect(() => {
    if (!want || !data || !fresh || done.current === want) return;
    done.current = want;
    router.replace('/accounts/orders');
    const inQueue = list(data.orders).find((o) => String(o.id) === String(want));
    if (inQueue) { setPaying(inQueue); return; }
    api(`/api/orders/${want}`)
      .then((r) => setLooking(r.order))
      .catch((e) => setError(e.message));
  }, [want, data, fresh, router]);

  // Never "queue is clear" because the queue could not be fetched.
  if (!data) return error ? <LoadFailed onRetry={load}>{error}</LoadFailed> : <Loading>Loading the order queue…</Loading>;

  const user = getUser();
  const s = data.summary || {};
  const orders = list(data.orders);

  return (
    <>
      <PageHead
        title="Order queue"
        sub={`${user?.fullName ?? ''} · ${new Date().toLocaleDateString('en-GB', {
          weekday: 'long', day: 'numeric', month: 'long',
        })}`}
      >
        <Fresh at={at} failing={failing} />
        {/* Somebody at the counter rather than on the app. */}
        <Button asChild><Link href="/accounts/sale">New sale</Link></Button>
      </PageHead>

      {/* New orders and store problems, as they come. "Customer says
          they paid" is not here: the bell has it, and the list below. */}
      <NewAlerts skip={['loan_payment_told']} />
      <Alert>{error}</Alert>
      <Alert kind="ok" onDone={() => setNotice('')}>{notice}</Alert>
      {/* Money customers say they sent for a loan (PD-…) is checked on the
          Loans page, not here: this page is for orders. */}
      <StockInChecks onDone={setNotice} />

      <Stats>
        {/* Blue when somebody is waiting to pay — the one thing on this
            screen that needs the cashier now. */}
        <Stat
          label="Orders waiting"
          value={s.waiting ?? 0}
          lead={orders.length > 0}
          note={orders.length ? 'oldest first' : 'queue is clear'}
          icon={Icon.clock()}
          tone={orders.length ? 'warn' : 'ok'}
        />
        <Stat label="Paid today" value={s.paid_today ?? 0} note="receipts issued" icon={Icon.receipt()} href="/accounts/receipts" />
        <Stat label="Cash received" value={shortMoney(s.cash_today)} note={money(s.cash_today)} icon={Icon.cash()} tone="ok" href="/accounts/cash-book" />
        <Stat label="Mobile Money received" value={shortMoney(s.momo_today)} note={money(s.momo_today)} icon={Icon.phone()} href="/accounts/receipts" />
      </Stats>

      <Card className="mb-4">
        <CardHead>
          <CardTitle>Orders waiting</CardTitle>
          <span className="text-[12.5px] text-ink-muted">
            {orders.length === 0 ? 'nothing waiting' : `${orders.length} in the queue`}
          </span>
        </CardHead>

        {orders.length === 0 ? (
          <Empty title="Nothing waiting">
            Every order has been paid for. New ones arrive here on their own.
          </Empty>
        ) : (
          <ul className="divide-y divide-line">
            {orders.map((o) => (
              <li key={o.id} className="flex flex-wrap items-center gap-x-4 gap-y-3 px-4 py-4 sm:px-4">
                {/* Wide enough before it wraps that the customer's name is
                    never squeezed down to one letter on a phone. */}
                <div className="min-w-[13rem] flex-1">
                  <div className="flex flex-wrap items-center gap-2">
                    {/* The order number is read across a desk, so it is
                        the biggest thing in the row after the amount. */}
                    <span className="tnum font-display text-[14px] font-bold text-ink">{o.order_no}</span>
                    {o.credit_approval?.status === 'pending' && <span className="ml-2 rounded-full bg-info-bg px-2 py-0.5 text-[11.5px] font-bold text-info">Waiting for the owner</span>}
                    {o.credit_approval?.status === 'rejected' && <span className="ml-2 rounded-full bg-bad-bg px-2 py-0.5 text-[11.5px] font-bold text-bad" title={o.credit_approval.note || ''}>Loan refused</span>}
                    {o.discount?.status === 'pending' && <span className="ml-2 rounded-full bg-warn-bg px-2 py-0.5 text-[11.5px] font-bold text-warn" title="The order goes on. If the manager says yes, it comes off.">Discount asked{o.discount.item ? ` · ${o.discount.item}` : ''}</span>}
                    {o.discount?.status === 'approved' && <span className="ml-2 rounded-full bg-ok-bg px-2 py-0.5 text-[11.5px] font-bold text-ok">{money(o.discount.given)} off</span>}
                    {o.wants_credit && !o.credit_approval && <span className="ml-2 rounded-full bg-warn-bg px-2 py-0.5 text-[11.5px] font-bold text-warn">{o.credit_pay_first > 0 ? `Loan · pay ${money(o.credit_pay_first)} first` : 'Wants a loan'}</span>}
                    <StatusChip status={o.status}>Not paid</StatusChip>
                  </div>
                  <p className="mt-0.5 truncate text-[13.5px] font-medium text-ink-2">
                    {o.company_name || o.ordered_by_name}
                    {o.company_name && (
                      <em className="not-italic text-ink-muted"> · ordered by {o.ordered_by_name}</em>
                    )}
                  </p>
                  <p className="mt-0.5 text-[12.5px] text-ink-muted">
                    {o.item_count} {o.item_count === 1 ? 'item' : 'items'} · {time(o.created_at)}
                    {o.fulfilment === 'delivery' && ' · delivery'}
                  </p>
                </div>

                <div className="flex w-full shrink-0 items-center justify-between gap-3 sm:w-auto sm:justify-end">
                  <span className="tnum font-display text-[14px] font-bold text-ink">{money(o.total)}</span>
                  <Button onClick={() => setPaying(o)}>Open order</Button>
                </div>
              </li>
            ))}
          </ul>
        )}
      </Card>

      <Card>
        <CardHead>
          <CardTitle>Receipts issued today</CardTitle>
          <Button asChild variant="ghost" size="sm"><Link href="/accounts/receipts">All receipts</Link></Button>
        </CardHead>

        {recent.length === 0 ? (
          <Empty title="No receipts yet">The first payment you take today will show here.</Empty>
        ) : (
          <ul className="divide-y divide-line">
            {recent.map((r) => (
              <li key={r.id} className="flex flex-wrap items-center gap-x-3 gap-y-1.5 px-4 sm:px-4 py-3 text-[13px]">
                <span className="tnum font-bold text-ink">{r.order_no}</span>
                <span className="min-w-0 flex-1 truncate text-ink-muted">
                  {r.receipt_no} · {methodLabel(r.method)}
                </span>
                <span className="tnum font-semibold text-ink">{money(r.amount_paid)}</span>
                {r.verified === 1 ? (
                  <Chip tone="good">Checked</Chip>
                ) : r.verified === -1 ? (
                  <Chip tone="bad">Sent back</Chip>
                ) : (
                  <Chip tone="info">Not checked yet</Chip>
                )}
              </li>
            ))}
          </ul>
        )}
      </Card>

      {looking && (
        <Modal
          title={`Order ${looking.order_no}`}
          description={looking.status_label}
          onClose={() => setLooking(null)}
          footer={<Button variant="ghost" onClick={() => setLooking(null)}>Close</Button>}
        >
          <div className="space-y-3 text-[14px]">
            <p className="text-ink-muted">
              {looking.ordered_by_name || 'Customer'}{looking.ordered_by_phone ? ` · ${looking.ordered_by_phone}` : ''}
              {looking.theirRef ? ` · Their no. ${looking.theirRef}` : ''}
            </p>
            <ul className="divide-y divide-line rounded-lg border border-line">
              {list(looking.items).map((i) => (
                <li key={i.id} className="flex items-center justify-between gap-3 px-3 py-2">
                  <span className="min-w-0">
                    <span className="block truncate">{i.product_name}</span>
                    <LineSum i={i} />
                  </span>
                  <span className="tnum shrink-0 font-semibold">{money(i.line_total)}</span>
                </li>
              ))}
            </ul>
            <GapSum order={looking} />
            <p className="flex justify-between font-bold"><span>{Number(looking.not_given_total) > 0 ? 'To pay' : 'Total'}</span><span className="tnum">{money(looking.total)}</span></p>
            {looking.cancel_reason && <p><b>Why cancelled:</b> {looking.cancel_reason}</p>}
            {looking.short_reason && <p><b>Store gave less because:</b> {looking.short_reason}</p>}
            {looking.moneyBack > 0 && <Alert kind="bad">The store did not have it all. Give back {money(looking.moneyBack)}.</Alert>}
          </div>
        </Modal>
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
