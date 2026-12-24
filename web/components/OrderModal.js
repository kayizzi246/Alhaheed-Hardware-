'use client';

import { useEffect, useState } from 'react';
import Link from 'next/link';
import { api, getUser } from '@/lib/api';
import { money, dateTime, statusLabel, methodLabel, list } from '@/lib/format';
import { ordered } from '@/components/OrderLine';
import { Alert, Button, Loading, Modal, StatusChip } from '@/components/ui';

const q = (n) => (Math.round(Number(n || 0) * 100) / 100).toString();
const n = (v) => Number(v || 0);

/**
 * One order in a pop-up: what was ordered, what was given, what was not,
 * the money, and every line it put on the customer's statement. At the
 * bottom a check: the money must add up to what the order costs.
 */
export default function OrderModal({ id, onClose }) {
  const [o, setO] = useState(null);
  const [lines, setLines] = useState(null);
  const [error, setError] = useState('');
  const manager = getUser()?.role === 'manager';

  useEffect(() => {
    let live = true;
    (async () => {
      try {
        const order = (await api(`/api/orders/${id}`)).order;
        if (!live) return;
        setO(order);
        if (order.customer_id) {
          try {
            const c = await api(`/api/credit/${order.customer_id}`);
            if (live) setLines(list(c.statement).filter((l) => l.orderNo === order.order_no)
              // Oldest first; on one day the goods come before what came off them.
              .sort((x, y) => String(x.date).localeCompare(String(y.date)) || (x.kind === 'sale' ? -1 : y.kind === 'sale' ? 1 : x.id - y.id)));
          } catch {
            if (live) setLines([]);
          }
        } else setLines([]);
      } catch (e) {
        if (live) setError(e.message);
      }
    })();
    return () => { live = false; };
  }, [id]);

  return (
    <Modal
      wide
      title={o ? `Order ${o.order_no}` : 'Order'}
      description={o ? [o.company_name || o.ordered_by_name, o.ordered_by_phone, dateTime(o.created_at)].filter(Boolean).join(' · ') : ''}
      onClose={onClose}
      footer={<>
        {manager && <Button asChild variant="outline"><Link href={`/manager/orders/${id}`}>Full page</Link></Button>}
        <Button onClick={onClose}>Close</Button>
      </>}
    >
      <Alert>{error}</Alert>
      {!o && !error && <Loading>Loading the order…</Loading>}
      {o && <Body o={o} lines={lines} />}
    </Modal>
  );
}

function Body({ o, lines }) {
  const items = list(o.items);
  const cancelled = ['cancelled', 'refunded'].includes(o.status);
  const notPaid = ['pending_payment', 'rejected'].includes(o.status);

  // The order: ordered − not given − discount = to pay.
  const orderedTotal = o.ordered_total != null ? n(o.ordered_total) : n(o.total) + n(o.not_given_total);
  const notGiven = n(o.not_given_total);
  const other = orderedTotal - notGiven - n(o.total);

  // The money: on credit, every line it put on the statement; paid in
  // money, the payment less what went back.
  const credit = o.on_credit || list(lines).some((l) => l.kind === 'sale');
  const L = list(lines);
  const sum = (f, key) => L.filter(f).reduce((s, l) => s + n(l[key]), 0);
  const sold = sum((l) => l.kind === 'sale', 'debit');
  const offNotGiven = sum((l) => l.kind === 'not_given' || (l.kind === 'reversal' && /^not given/i.test(l.note || '')), 'credit');
  const offCancel = sum((l) => l.kind === 'cancelled' || (l.kind === 'reversal' && !/^not given/i.test(l.note || '')), 'credit');
  const offDiscount = sum((l) => l.kind === 'discount', 'credit');
  const offReturn = sum((l) => l.kind === 'return', 'credit');
  const paidOnCredit = sum((l) => l.kind === 'payment', 'credit');
  const leftOnCredit = sum(() => true, 'debit') - sum(() => true, 'credit');

  const pay = o.payment;
  const back = n(o.moneyBack);
  const cashIn = pay && pay.method !== 'credit' && (pay.verified !== -1 || back > 0) ? n(pay.amount_paid) : 0;

  // What the books say the order came to; it must be what the order says.
  const should = cancelled ? 0 : n(o.total);
  const books = credit ? sold - offNotGiven - offCancel : cashIn - back;
  const checked = !notPaid && lines !== null;
  const gap = books - should;

  return (
    <div className="space-y-4 text-[13.5px]">
      <div className="flex flex-wrap items-center gap-2">
        <StatusChip status={o.status}>{statusLabel(o.status)}</StatusChip>
        <span className="text-ink-muted">{o.fulfilment === 'delivery' ? 'We deliver' : 'Customer collects'}</span>
        {o.ecn && <span className="tnum text-ink-muted">· ECN {o.ecn}</span>}
      </div>

      {/* Every item: ordered, given, not given. */}
      <div className="overflow-x-auto rounded-[12px] border border-line">
        <table className="w-full text-[13px]">
          <thead className="bg-surface-2 text-left text-[12px] text-ink-muted">
            <tr>
              <th className="px-3 py-2 font-semibold">Item</th>
              <th className="px-3 py-2 text-right font-semibold">Ordered</th>
              <th className="px-3 py-2 text-right font-semibold">Given</th>
              <th className="px-3 py-2 text-right font-semibold">Not given</th>
              <th className="px-3 py-2 text-right font-semibold">Price</th>
              <th className="px-3 py-2 text-right font-semibold">To pay</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-line">
            {items.map((i) => {
              const gapQ = n(i.qty_not_given);
              return (
                <tr key={i.id}>
                  <td className="px-3 py-2 font-medium text-ink [overflow-wrap:anywhere]">{i.product_name}</td>
                  <td className="tnum whitespace-nowrap px-3 py-2 text-right">{q(ordered(i))} {i.unit}</td>
                  <td className="tnum px-3 py-2 text-right">{q(i.qty_released)}</td>
                  <td className={`tnum px-3 py-2 text-right font-bold ${gapQ > 0 ? 'text-bad' : 'text-ink-faint'}`}>
                    {q(gapQ)}
                    {gapQ > 0 && <span className="block text-[12px] font-semibold">− {money(n(i.ordered_total) - n(i.line_total))}</span>}
                  </td>
                  <td className="tnum whitespace-nowrap px-3 py-2 text-right">{money(i.unit_price)}</td>
                  <td className="tnum whitespace-nowrap px-3 py-2 text-right font-semibold text-ink">{money(i.line_total)}</td>
                </tr>
              );
            })}
          </tbody>
        </table>
      </div>

      <div className="grid gap-4 md:grid-cols-2">
        {/* What the order costs. */}
        <Box title="The order">
          <Line k="Ordered" v={money(orderedTotal)} />
          {n(o.delivery_fee) > 0 && <Line k="of it, delivery" v={money(o.delivery_fee)} soft />}
          {notGiven > 0 && <Line k="Not given" v={`− ${money(notGiven)}`} bad />}
          {other > 0 && <Line k="Discount" v={`− ${money(other)}`} />}
          {other < 0 && <Line k="Other" v={`+ ${money(-other)}`} />}
          <Line k={cancelled ? 'Cancelled: to pay' : 'To pay'} v={money(should)} strong />
        </Box>

        {/* Where the money is. */}
        <Box title={credit ? 'On the customer’s statement' : 'Money'}>
          {notPaid && <p className="text-ink-muted">Not paid yet.</p>}
          {!notPaid && credit && lines === null && <p className="text-ink-muted">Loading the statement…</p>}
          {!notPaid && credit && lines !== null && (
            <>
              <Line k="Goods on credit" v={money(sold)} />
              {offNotGiven > 0 && <Line k="Not given (credit note)" v={`− ${money(offNotGiven)}`} bad />}
              {offCancel > 0 && <Line k="Cancelled (credit note)" v={`− ${money(offCancel)}`} bad />}
              {offDiscount > 0 && <Line k="Discount (credit note)" v={`− ${money(offDiscount)}`} />}
              {offReturn > 0 && <Line k="Goods returned" v={`− ${money(offReturn)}`} />}
              {paidOnCredit > 0 && <Line k="Paid for this order" v={`− ${money(paidOnCredit)}`} ok />}
              <Line k="Left on credit for this order" v={money(Math.max(0, leftOnCredit))} strong />
              {leftOnCredit < 0 && <Line k="Paid ahead" v={money(-leftOnCredit)} ok />}
            </>
          )}
          {!notPaid && !credit && (
            <>
              <Line k={`Paid${pay?.method ? ` · ${methodLabel(pay.method)}` : ''}`} v={money(cashIn)} ok />
              {pay?.receipt_no && <Line k="Receipt" v={pay.receipt_no} soft />}
              {back > 0 && <Line k="Given back to customer" v={`− ${money(back)}`} bad />}
              <Line k="Kept by the shop" v={money(cashIn - back)} strong />
            </>
          )}
        </Box>
      </div>

      {/* The check: the books against the order. */}
      {checked && (
        gap === 0 ? (
          <p className="rounded-[10px] bg-ok-bg px-3 py-2 font-semibold text-ok">✓ It adds up. The books match the order: {money(should)}.</p>
        ) : (
          <p className="rounded-[10px] bg-bad-bg px-3 py-2 font-semibold text-bad">
            Does not add up: the books say {money(books)}, the order says {money(should)}. Difference {money(Math.abs(gap))}. Tell the manager.
          </p>
        )
      )}

      {/* Every line on the statement for this order. */}
      {L.length > 0 && (
        <Box title="Statement lines for this order">
          <div className="overflow-x-auto">
            <table className="w-full text-[12.5px]">
              <thead className="text-left text-[12px] text-ink-muted">
                <tr>
                  <th className="py-1.5 pr-3 font-semibold">Date</th>
                  <th className="py-1.5 pr-3 font-semibold">What</th>
                  <th className="py-1.5 pr-3 text-right font-semibold">Debit</th>
                  <th className="py-1.5 text-right font-semibold">Credit</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-line">
                {L.map((l) => (
                  <tr key={l.id}>
                    <td className="tnum whitespace-nowrap py-1.5 pr-3 text-ink-muted">{l.date}</td>
                    <td className="py-1.5 pr-3 text-ink [overflow-wrap:anywhere]">
                      <b className="font-semibold">{l.what}</b> {l.ref && <span className="tnum text-ink-muted">· {l.ref}</span>}
                      {l.note && <span className="block text-[12px] text-ink-muted">{l.note}</span>}
                      {list(l.details).map((d, k) => (
                        <span key={k} className="block text-[12px] text-ink-muted">{d}</span>
                      ))}
                    </td>
                    <td className="tnum whitespace-nowrap py-1.5 pr-3 text-right">{n(l.debit) ? money(l.debit) : ''}</td>
                    <td className="tnum whitespace-nowrap py-1.5 text-right text-ok">{n(l.credit) ? money(l.credit) : ''}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </Box>
      )}

      {/* The store: what went out, and why not all. */}
      {(o.short_reason || list(o.releases).some((r) => r.what) || o.store_received) && (
        <Box title="Store">
          {o.store_received && <p className="text-ink-2">Seen by <b className="text-ink">{o.store_received.by}</b> · {dateTime(o.store_received.at)}</p>}
          {list(o.releases).filter((r) => r.what).map((r, k) => (
            <p key={k} className="text-ink-2">Given: <b className="text-ink">{r.what}</b> · {r.by} · {dateTime(r.at)}{r.comment ? ` · “${r.comment}”` : ''}</p>
          ))}
          {o.short_reason && <p className="font-semibold text-bad">Not given because: {o.short_reason}</p>}
        </Box>
      )}

      {list(o.events).length > 0 && (
        <Box title="What happened">
          <ul className="space-y-1">
            {list(o.events).map((e) => (
              <li key={e.id} className="text-[12.5px] text-ink-2">
                <span className="tnum text-ink-muted">{dateTime(e.created_at)}</span> · <b className="font-semibold capitalize text-ink">{String(e.action).replace(/_/g, ' ')}</b>
                {e.handler_name ? ` · ${e.handler_name}` : ''}{e.notes ? ` · ${e.notes}` : ''}
              </li>
            ))}
          </ul>
        </Box>
      )}
    </div>
  );
}

const Box = ({ title, children }) => (
  <section className="rounded-[12px] border border-line p-3.5">
    <h3 className="mb-2 text-[12px] font-bold tracking-[.06em] text-ink-muted">{title}</h3>
    <div className="space-y-1.5">{children}</div>
  </section>
);

const Line = ({ k, v, strong, bad, ok, soft }) => (
  <p className={`flex justify-between gap-3 ${strong ? 'border-t border-line pt-1.5' : ''}`}>
    <span className={soft ? 'text-ink-muted' : strong ? 'font-bold text-ink' : 'text-ink-2'}>{k}</span>
    <b className={`tnum whitespace-nowrap ${bad ? 'text-bad' : ok ? 'text-ok' : soft ? 'font-medium text-ink-muted' : 'text-ink'}`}>{v}</b>
  </p>
);

/** Opens the order pop-up from anywhere on the page. */
export function openOrder(id) {
  if (id) window.dispatchEvent(new CustomEvent('ah:open-order', { detail: Number(id) }));
}

/** Sits once in the frame and shows the pop-up when asked. */
export function OrderModalHost() {
  const [id, setId] = useState(0);
  useEffect(() => {
    const on = (e) => setId(e.detail || 0);
    window.addEventListener('ah:open-order', on);
    return () => window.removeEventListener('ah:open-order', on);
  }, []);
  return id ? <OrderModal key={id} id={id} onClose={() => setId(0)} /> : null;
}
