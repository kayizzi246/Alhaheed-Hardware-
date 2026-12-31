'use client';

import { onChanged } from '@/lib/alerts';
import { useCallback, useEffect, useState } from 'react';
import { useParams } from 'next/navigation';
import Link from 'next/link';
import DocButtons from '@/components/DocButtons';
import ReleasePhoto from '@/components/ReleasePhoto';
import { api, peek } from '@/lib/api';
import { orderedBy } from '@/components/People';
import { money, dateTime, statusLabel, methodLabel, list } from '@/lib/format';
import { ordered } from '@/components/OrderLine';
import EcnFix from '@/components/EcnFix';
import {
  Alert, Button, Card, CardHead, CardTitle, Field, Input, Loading, Modal, StatusChip,
} from '@/components/ui';

/** One order in full: the items, the receipt, and who touched it. */
export default function ManagerOrderDetail() {
  const { id } = useParams();
  const [order, setOrder] = useState(() => peek(`/api/orders/${id}`)?.order ?? null);
  const [cancelling, setCancelling] = useState(false);
  const [reason, setReason] = useState('');
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');
  const [giving, setGiving] = useState(false);
  const [off, setOff] = useState('');
  const [offNote, setOffNote] = useState('');
  const [offBusy, setOffBusy] = useState(false);

  const load = useCallback(async () => {
    try {
      setOrder((await api(`/api/orders/${id}`)).order);
      setError('');
    } catch (e) {
      setError(e.message);
    }
  }, [id]);

  useEffect(() => { load(); return onChanged(load); }, [load]);

  async function cancel() {
    try {
      await api(`/api/orders/${id}/cancel`, { method: 'POST', body: { reason } });
      setCancelling(false);
      setNotice('Order cancelled. The customer sees it in the app.');
      load();
    } catch (e) {
      setError(e.message);
      setCancelling(false);
    }
  }

  if (error && !order) return <Alert>{error}</Alert>;
  if (!order) return <Loading>Loading the order…</Loading>;

  const canCancel = !['released', 'cancelled', 'refunded'].includes(order.status);
  // The manager gives a discount on any order from today.
  const today = new Date().toLocaleDateString('en-CA');
  const canDiscount = String(order.created_at || '').slice(0, 10) === today
    && order.discount?.status !== 'approved'
    && !['cancelled', 'refunded'].includes(order.status);

  async function giveDiscount() {
    setOffBusy(true);
    try {
      const r = await api(`/api/manager/orders/${id}/discount`, { method: 'POST', body: { amount: Number(off), note: offNote.trim() } });
      setGiving(false);
      setOff('');
      setOffNote('');
      setNotice(r.offLoan ? `${money(r.given)} off. It is taken off the customer's loan.` : `${money(r.given)} off. The order is now ${money(r.order.total)}.`);
      load();
    } catch (e) {
      setError(e.message);
    } finally {
      setOffBusy(false);
    }
  }

  const items = list(order.items);
  const releases = list(order.releases).filter((r) => r.what || r.comment || r.hasPhoto);
  const p = order.payment;
  const customer = order.company_name || order.ordered_by_name;
  const short = Number(order.not_given_total) > 0;

  return (
    <div className="mx-auto max-w-[860px] space-y-3">
      <Alert>{error}</Alert>
      <Alert kind="ok" onDone={() => setNotice('')}>{notice}</Alert>

      {/* 1 — who, when, how much */}
      <Card className="p-4 sm:p-5">
        <div className="flex flex-wrap items-start justify-between gap-4">
          <div className="min-w-0">
            <div className="flex flex-wrap items-center gap-2">
              <h1 className="tnum text-[18px] leading-tight text-ink">{order.order_no}</h1>
              <StatusChip status={order.status}>{statusLabel(order.status)}</StatusChip>
            </div>
            <p className="mt-2 text-[14px] font-semibold text-ink">{customer}</p>
            {orderedBy(order) && (
              <p className="text-[13px] font-semibold text-brand-dark">Ordered by {order.placed_by.name}</p>
            )}
            {order.company_name && order.ordered_by_name && !orderedBy(order) && (
              <p className="text-[13px] text-ink-muted">Ordered by {order.ordered_by_name}</p>
            )}
            {order.ordered_by_phone && (
              <a href={`tel:${order.ordered_by_phone}`} className="tnum text-[13px] text-brand">{order.ordered_by_phone}</a>
            )}
            <p className="tnum mt-1 text-[13px] text-ink-muted">
              {dateTime(order.created_at)} · {order.fulfilment === 'delivery' ? 'Delivery' : 'Pick-up'}
            </p>
          </div>
          <div className="sm:text-right">
            <p className="text-[13px] text-ink-muted">To pay</p>
            <p className="tnum font-display text-[24px] font-extrabold leading-none text-ink">{money(order.total)}</p>
          </div>
        </div>

        {(order.notes || order.delivery_address || order.collector || order.theirRef) && (
          <div className="mt-3 space-y-1 rounded-xl bg-surface-2 px-3 py-2 text-[13px] text-ink-2">
            {order.notes && <p>{order.notes}</p>}
            {order.delivery_address && <p>Deliver to: {order.delivery_address}</p>}
            {order.collector && <p>Delivery man: {order.collector.name} · {order.collector.phone} · {order.collector.vehicle} {order.collector.plate}</p>}
            {order.theirRef && <p>Customer’s no.: {order.theirRef}</p>}
          </div>
        )}
        {order.cancel_reason && <p className="mt-3 rounded-xl bg-bad-bg px-3 py-2 text-[13px] font-semibold text-bad">Cancelled: {order.cancel_reason}</p>}
        {order.short_reason && <p className="mt-3 rounded-xl bg-warn-bg px-3 py-2 text-[13px] font-semibold text-warn">Store gave less: {order.short_reason}</p>}
        {order.moneyBack > 0 && <p className="mt-3 rounded-xl bg-bad-bg px-3 py-2 text-[13px] font-semibold text-bad">Give back {money(order.moneyBack)}</p>}

        <div className="mt-4 flex flex-wrap gap-2 print:hidden">
          <Button asChild variant="ghost" size="sm"><Link href="/manager/orders">← Back</Link></Button>
          {canDiscount && <Button variant="good" size="sm" onClick={() => setGiving(true)}>Discount</Button>}
          {canCancel && <Button variant="danger" size="sm" onClick={() => setCancelling(true)}>Cancel order</Button>}
          <Button size="sm" variant="outline" onClick={() => window.print()}>Print</Button>
        </div>
      </Card>

      {/* 2 — what they took */}
      <Card>
        <CardHead><CardTitle>Items ({items.length})</CardTitle></CardHead>
        <ul>
          {items.map((i) => (
            <li key={i.id} className="flex items-center gap-3 border-b border-line px-4 py-3 last:border-0">
              <div className="min-w-0 flex-1">
                <p className="truncate text-[13px] font-medium text-ink">{i.product_name}</p>
                <p className="tnum text-[13px] text-ink-muted">
                  {Number(ordered(i))} {i.unit} × {money(i.unit_price)}
                  {Number(i.qty_not_given) > 0 && <b className="ml-2 text-warn">Not given {Number(i.qty_not_given)}</b>}
                </p>
              </div>
              <p className="tnum text-[13px] font-semibold text-ink">{money(i.line_total)}</p>
            </li>
          ))}
        </ul>
        <div className="space-y-1 border-t border-line bg-surface-2 px-4 py-3">
          {short && (
            <>
              <Sum k="Ordered">{money(order.ordered_total)}</Sum>
              <Sum k="Not given" tone="text-warn">− {money(order.not_given_total)}</Sum>
            </>
          )}
          <Sum k="Total" big>{money(order.total)}</Sum>
        </div>
      </Card>

      {/* 3 — money and store, one line each */}
      <div className="grid gap-3 sm:grid-cols-2">
        <Card className="p-4">
          <p className="text-[13px] text-ink-muted">Money</p>
          {p ? (
            <>
              <p className="tnum mt-1 text-[14px] font-bold text-ink">Paid {money(p.amount_paid)}</p>
              <p className="tnum text-[13px] text-ink-2">
                {methodLabel(p.method)} · {p.receipt_no}{p.cashier_name ? ` · ${p.cashier_name}` : ''}
              </p>
              {p.transaction_ref && <p className="tnum text-[13px] text-ink-muted">SMS code {p.transaction_ref}</p>}
              <EcnFix order={order} onDone={load} />
              <p className="mt-1 text-[13px]">
                {p.verified === 1 && <span className="font-semibold text-ok">✓ Checked by {p.verifier_name}</span>}
                {p.verified === 0 && <span className="text-ink-muted">Not checked yet</span>}
                {p.verified === -1 && <span className="font-semibold text-bad">Sent back{p.verify_remarks ? `: ${p.verify_remarks}` : ''}</span>}
              </p>
            </>
          ) : (
            <p className="mt-1 text-[14px] font-bold text-warn">Not paid yet</p>
          )}
        </Card>
        <Card className="p-4">
          <p className="text-[13px] text-ink-muted">Store</p>
          {!order.store_received && !releases.length && <p className="mt-1 text-[14px] font-bold text-ink-muted">Not given out yet</p>}
          {order.store_received && (
            <p className="mt-1 text-[13px] text-ink-2">Received by <b className="text-ink">{order.store_received.by}</b> · {dateTime(order.store_received.at)}</p>
          )}
          {releases.map((r, n) => (
            <div key={n} className="mt-2 space-y-1">
              {r.what && <p className="text-[14px] font-bold text-ink">Given: {r.what}</p>}
              <p className="text-[13px] text-ink-muted">{r.by} · {dateTime(r.at)}</p>
              {r.comment && <p className="rounded-lg bg-warn-bg px-3 py-1.5 text-[13px] font-semibold text-warn">“{r.comment}”</p>}
              {r.hasPhoto && <ReleasePhoto orderId={order.id} n={list(order.releases).indexOf(r)} />}
            </div>
          ))}
        </Card>
      </div>

      {/* 4 — papers */}
      <Card className="p-4 print:hidden">
        <p className="mb-2 text-[13px] text-ink-muted">Papers (PDF)</p>
        <DocButtons orderId={order.id} />
      </Card>

      {/* 5 — history, closed */}
      <details className="group rounded-2xl border border-line bg-surface">
        <summary className="flex cursor-pointer list-none items-center justify-between px-4 py-3 text-[13px] font-semibold text-ink">
          What happened ({list(order.events).length})
          <span className="text-ink-muted transition-transform group-open:rotate-180">▾</span>
        </summary>
        <ul className="border-t border-line">
          {list(order.events).map((e) => (
            <li key={e.id} className="flex flex-wrap gap-x-2 border-b border-line px-4 py-2.5 text-[13px] last:border-0">
              <span className="tnum text-ink-muted">{dateTime(e.created_at)}</span>
              <b className="capitalize text-ink">{String(e.action).replace(/_/g, ' ')}</b>
              {e.handler_name && <span className="text-ink-2">· {e.handler_name}</span>}
              {e.notes && <span className="text-ink-muted">· {e.notes}</span>}
            </li>
          ))}
        </ul>
      </details>

      {giving && (
        <Modal
          title={`Discount on ${order.order_no}`}
          description={`Order total ${money(order.total)}. Today only.`}
          onClose={() => setGiving(false)}
          footer={<>
            <Button variant="outline" onClick={() => setGiving(false)}>Cancel</Button>
            <Button disabled={offBusy || !(Number(off) > 0) || Number(off) >= Number(order.total)} onClick={giveDiscount}>
              {offBusy ? 'Saving…' : `Give ${money(Number(off) || 0)} off`}
            </Button>
          </>}
        >
          <div className="space-y-3">
            <Field label="How much off? (UGX)">
              <Input inputMode="numeric" value={off} onChange={(e) => setOff(e.target.value.replace(/[^0-9]/g, ''))} placeholder="50000" autoFocus />
            </Field>
            <Field label="Note for the customer (if any)">
              <Input value={offNote} onChange={(e) => setOffNote(e.target.value)} placeholder="Thank you for buying with us" />
            </Field>
            <p className="text-[13px] text-ink-muted">
              {order.status === 'pending_payment'
                ? 'Not paid yet: the order total comes down.'
                : 'Already paid: it comes off their credit.'}
            </p>
          </div>
        </Modal>
      )}

      {cancelling && (
        <Modal
          title={`Cancel ${order.order_no}?`}
          description="The customer sees it. If they paid, Accounts gives the money back."
          onClose={() => setCancelling(false)}
          footer={
            <>
              <Button variant="outline" onClick={() => setCancelling(false)}>Keep it</Button>
              <Button variant="danger" onClick={cancel}>Cancel order</Button>
            </>
          }
        >
          <Field label="Why">
            <Input
              value={reason}
              onChange={(e) => setReason(e.target.value)}
              placeholder="Out of stock, customer changed their mind…"
              autoFocus
            />
          </Field>
        </Modal>
      )}
    </div>
  );
}

const Sum = ({ k, children, tone = 'text-ink', big }) => (
  <div className="flex items-center justify-between">
    <span className={`text-[13px] ${big ? 'font-bold text-ink' : 'text-ink-2'}`}>{k}</span>
    <span className={`tnum ${big ? 'font-display text-[14px] font-extrabold' : 'text-[13px] font-semibold'} ${tone}`}>{children}</span>
  </div>
);
