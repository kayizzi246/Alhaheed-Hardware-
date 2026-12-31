'use client';

import { useEffect, useState } from 'react';
import { api, upload, getUser } from '@/lib/api';
import { orderedBy } from '@/components/People';
import { readPaymentText, normaliseRef } from '@/lib/txref';
import { readImageText, shrinkImage } from '@/lib/ocr';
import { money } from '@/lib/format';
import { cn } from '@/lib/cn';
import { Alert, Button, Field, Input, Modal, Segmented } from '@/components/ui';
import { MoneyField } from '@/components/Fields';
import { GapSum, LineSum } from '@/components/OrderLine';

/**
 * Taking the money for one order.
 *
 * Its own file because two screens open it: the payment queue, for
 * orders placed on the app, and the counter sale, for somebody standing
 * at the till. The same form both ways, so a counter sale gets the same
 * duplicate-reference check, screenshot reading and receipt.
 */
const METHODS = [
  { value: 'cash', label: 'Cash' },
  { value: 'mobile_money', label: 'Mobile Money' },
  { value: 'bank', label: 'Bank' },
  { value: 'card', label: 'Card' },
];

/**
 * Accounts gives less of an item (0 takes it off), or more when the customer
 * wants more, before taking the money. Never more than the shop has. The
 * customer gets an SMS with the new price.
 */
const Sign = ({ minus }) => (
  <svg viewBox="0 0 20 20" className="size-4" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" aria-hidden="true"><path d={minus ? 'M4.5 10h11' : 'M10 4.5v11M4.5 10h11'} /></svg>
);

function ChangeQuantity({ order, items, onClose, onChanged }) {
  const was = Object.fromEntries(items.map((i) => [i.id, Number(i.quantity)]));
  // As high as the free stock goes. A shop not updated yet does not say
  // how many are free: there only a half goes up, to the next whole one.
  const cap = Object.fromEntries(items.map((i) => [i.id, Math.max(was[i.id], i.stock_free != null ? Number(i.stock_free) : Math.ceil(was[i.id]))]));
  const step = (i) => (was[i.id] % 1 ? 0.5 : 1);
  const move = (i, by) => setNow({ ...now, [i.id]: Math.min(cap[i.id], Math.max(0, Number(now[i.id] || 0) + by)) });
  const tooMany = (i) => Number(now[i.id]) > cap[i.id] + 0.001;
  const [now, setNow] = useState(was);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const changed = items.filter((i) => now[i.id] !== '' && Math.abs(Number(now[i.id]) - was[i.id]) > 0.001);
  const ok = changed.length > 0 && items.some((i) => Number(now[i.id]) > 0)
    && items.every((i) => Number(now[i.id]) >= 0 && !tooMany(i));

  async function save() {
    setBusy(true);
    setError('');
    try {
      const r = await api(`/api/cashier/orders/${order.id}/quantities`, {
        method: 'POST',
        body: { lines: changed.map((i) => ({ id: i.id, quantity: Number(now[i.id]) })) },
      });
      onChanged(r.order);
    } catch (e) {
      setError(e.message);
      setBusy(false);
    }
  }

  return (
    <Modal
      title="Change quantity"
      onClose={onClose}
      footer={<><Button variant="outline" onClick={onClose}>Back</Button><Button variant="good" disabled={!ok || busy} onClick={save}>{busy ? 'Saving…' : 'Save'}</Button></>}
    >
      <div className="space-y-3">
        <Alert>{error}</Alert>
        <p className="text-[13px] text-ink-2">Give more or less. 0 takes the item off. The customer gets an SMS with the new price.</p>
        <ul className="divide-y divide-line rounded-sm border border-line">
          {items.map((i) => (
            <li key={i.id} className="flex items-center gap-1.5 px-3 py-2.5 sm:gap-3">
              <span className="min-w-0 flex-1">
                <b className="block text-[13px] leading-snug [overflow-wrap:anywhere] font-semibold text-ink">{i.product_name}</b>
                <span className={cn('block text-[13px]', tooMany(i) ? 'font-semibold text-bad' : 'text-ink-muted')}>
                  {tooMany(i) ? `Only ${cap[i.id]} in stock` : `Ordered ${was[i.id]}${i.stock_free != null ? ` · ${i.stock_free} in stock` : ''}`}
                </span>
                {now[i.id] !== '' && Number(now[i.id]) <= 0 && was[i.id] > 0 && (
                  <span className="mt-0.5 inline-block rounded-full bg-bad-bg px-2 py-0.5 text-[12px] font-semibold text-bad">Cancelled</span>
                )}
              </span>
              <Button size="sm" variant="outline" className="size-10 shrink-0 px-0" disabled={Number(now[i.id]) <= 0} onClick={() => move(i, -step(i))} aria-label={`Less ${i.product_name}`}><Sign minus /></Button>
              <Input
                type="number"
                inputMode="decimal"
                min={0}
                max={cap[i.id]}
                step="0.5"
                value={now[i.id]}
                onChange={(e) => setNow({ ...now, [i.id]: e.target.value })}
                className="ah-plain-number w-14 shrink-0 px-1 sm:w-20 text-center font-semibold tnum"
                aria-label={`New quantity for ${i.product_name}`}
              />
              <Button size="sm" variant="outline" className="size-10 shrink-0 px-0" disabled={Number(now[i.id]) >= cap[i.id]} onClick={() => move(i, step(i))} aria-label={`More ${i.product_name}`}><Sign /></Button>
            </li>
          ))}
        </ul>
      </div>
    </Modal>
  );
}

export default function ReceivePayment({ order, onClose, onDone, onCancelled, initialMethod }) {
  const [changing, setChanging] = useState(false);
  // Cancelling the order. Allowed here only because nothing is paid yet:
  // the server refuses a paid order unless the manager does it.
  const [stop, setStop] = useState(false);
  const [why, setWhy] = useState('');
  const [stopping, setStopping] = useState(false);
  async function cancelOrder() {
    setStopping(true);
    setError('');
    try {
      await api(`/api/orders/${order.id}/cancel`, { method: 'POST', body: { reason: why.trim() || 'Cancelled at Accounts.' } });
      (onCancelled || onClose)(order.order_no);
    } catch (e) {
      setError(e.message);
      setStopping(false);
    }
  }
  // A till key pressed (Cash, Mobile Money, Card, On credit) opens it ready.
  const [method, setMethod] = useState(initialMethod && initialMethod !== 'credit' ? initialMethod : 'cash');
  // The customer's credit account, if they have one: then "On credit"
  // is a way to pay, within the limit.
  const [credit, setCredit] = useState(null);
  const [override, setOverride] = useState('');
  // The invoice number from Venus. Without it, no approval.
  const [ecn, setEcn] = useState('');
  const ecnOk = ecn.trim().length >= 3;
  const isManager = getUser()?.role === 'manager';
  const [first, setFirst] = useState({ amount: '', method: 'cash', ref: '', busy: false, done: '' });
  const loadCredit = () => {
    if (!order.customer_id) return Promise.resolve();
    return api(`/api/credit/${order.customer_id}`)
      .then((r) => {
        const a = r.account;
        if (a && a.status !== 'none') {
          setCredit(a);
          if (order.wants_credit || initialMethod === 'credit') setMethod('credit');
        }
      })
      .catch(() => {});
  };
  useEffect(() => { loadCredit(); }, [order.customer_id, order.wants_credit]); // eslint-disable-line react-hooks/exhaustive-deps

  // What they bought, so Accounts sees the goods before taking the money.
  const [full, setFull] = useState(null);
  // Not loaded: say so. An empty list would look like an empty order.
  const [itemsError, setItemsError] = useState('');
  const loadItems = () => {
    setItemsError('');
    return api(`/api/orders/${order.id}`).then((r) => setFull(r.order)).catch((e) => setItemsError(e.message));
  };
  useEffect(() => { loadItems(); }, [order.id]); // eslint-disable-line react-hooks/exhaustive-deps
  const items = full?.items || [];
  // The total as the shop has it now: it drops when Accounts gives less.
  const total = full?.total != null ? Number(full.total) : Number(order.total);
  // Money off: the discount the manager gave, or whatever the items and
  // delivery come to above the total, so the sum always adds up.
  const itemsSum = items.reduce((n, i) => n + Number(i.line_total || 0), 0) + Number(full?.delivery_fee || 0);
  const off = Number(full?.discount?.given || 0) || Math.max(0, itemsSum - Number(total || 0));
  // What they must pay off first for this to fit: what is late, and
  // enough to bring the total under the limit.
  const payFirst = credit && credit.status === 'active'
    ? Math.max(0, credit.overdue, credit.owed + total - credit.limit)
    : 0;
  async function takeFirst() {
    setFirst((x) => ({ ...x, busy: true }));
    setError('');
    try {
      const r = await api(`/api/credit/${order.customer_id}/payment`, {
        method: 'POST',
        body: { amount: Number(first.amount), method: first.method, ref: first.ref },
      });
      setFirst({ amount: '', method: 'cash', ref: '', busy: false, done: `Received ${money(Number(first.amount))}, receipt ${r.receiptNo}.` });
      await loadCredit();
    } catch (e) {
      setError(e.message);
      setFirst((x) => ({ ...x, busy: false }));
    }
  }
  const onCredit = method === 'credit';
  // Part paid now on a loan sale: only the rest goes on the loan.
  const [part] = useState({ amount: '', method: 'cash', ref: '' });
  const partNow = Math.min(total, Number(part.amount || 0));
  const onLoan = total - partNow;
  const partOk = !partNow || part.method === 'cash' || part.ref.trim().length >= 3;
  const after = credit ? credit.owed + onLoan : 0;
  // The same rules the server applies, said before Confirm is pressed.
  const blocked = !credit ? null
    : credit.status === 'hold' ? 'Loans are stopped for this customer.'
    : credit.status === 'closed' ? 'This loan is closed.'
    : credit.overdue > 0 ? `${money(credit.overdue)} is late. It was due within ${credit.termsDays} days. Pay that first.`
    : after > credit.limit ? `Then the loan would be ${money(after)}. The loan limit is ${money(credit.limit)}. Only ${money(Math.max(0, credit.limit - credit.owed))} is left.`
    : null;
  // Late or over the limit, from the app or at the counter: finished
  // here, without the owner, unless the owner already refused it.
  // Stopped or closed credit cannot be used.
  const free = credit?.status === 'active' && order.credit_approval?.status !== 'rejected';
  const askOwner = !isManager && !free && !!blocked && credit?.status === 'active';
  const waiting = !free && order.credit_approval?.status === 'pending';
  const [amount, setAmount] = useState(String(order.total));
  useEffect(() => { setAmount(String(total)); }, [total]);
  const [ref, setRef] = useState('');
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);

  // The screenshot, and what was read off it.
  const [proof, setProof] = useState(null);       // File, already shrunk
  const [preview, setPreview] = useState('');     // object URL for the thumbnail
  const [reading, setReading] = useState(null);   // null | { stage, progress }
  const [found, setFound] = useState(null);       // { ref, how, amount, network } | { failed: true }
  const [refFrom, setRefFrom] = useState('typed'); // 'typed' | 'picture' | 'pasted'
  const [dupe, setDupe] = useState(null);         // { orderNo, receiptNo } when already used
  const [big, setBig] = useState(false);          // the picture shown full width

  const paid = Number(amount || 0);
  const change = paid - total;
  const needsRef = method !== 'cash' && method !== 'credit';

  // The thumbnail's URL is let go of when the picture changes or the
  // box closes, or every attached picture stays in memory for the day.
  useEffect(() => () => { if (preview) URL.revokeObjectURL(preview); }, [preview]);

  // Ask the server whether this reference has already paid for
  // something, while the cashier can still do something about it.
  useEffect(() => {
    const value = normaliseRef(ref);
    if (!needsRef || value.length < 6) { setDupe(null); return undefined; }
    let live = true;
    const t = setTimeout(() => {
      api(`/api/cashier/check-ref?ref=${encodeURIComponent(value)}&order=${order.id}`)
        .then((r) => { if (live) setDupe(r.used ? r : null); })
        .catch(() => { /* the server checks again on Confirm */ });
    }, 350);
    return () => { live = false; clearTimeout(t); };
  }, [ref, needsRef, order.id]);

  async function attach(file) {
    if (!file) return;
    setError('');
    setFound(null);
    try {
      const small = await shrinkImage(file);
      setProof(small);
      setPreview(URL.createObjectURL(small));

      setReading({ stage: 'preparing', progress: 0 });
      const text = await readImageText(small, (stage, progress) => setReading({ stage, progress }));
      const result = readPaymentText(text);
      setFound(result.ref || result.amount ? result : { failed: true });
      // Opened so the ID can be checked against it without hunting.
      setBig(true);

      // Only fill the box if the cashier has not typed something
      // already — what a person typed outranks what a machine read.
      if (result.ref && (!ref || refFrom !== 'typed')) {
        setRef(result.ref);
        setRefFrom('picture');
      }
    } catch (e) {
      // Reading failed (offline, odd picture). The picture is still
      // attached as the record; the cashier types the ID.
      setFound({ failed: true });
    } finally {
      setReading(null);
    }
  }

  function removeProof() {
    setProof(null);
    setPreview('');
    setFound(null);
    if (refFrom === 'picture') { setRef(''); setRefFrom('typed'); }
  }

  // Pasting the whole SMS into the box works too: the ID is taken out
  // of it rather than the paragraph landing in the field.
  function onPaste(e) {
    const text = e.clipboardData.getData('text');
    if (text.length < 30) return;
    const result = readPaymentText(text);
    if (result.ref) {
      e.preventDefault();
      setRef(result.ref);
      setRefFrom('pasted');
      setFound(result);
    }
  }

  async function submit(e) {
    e.preventDefault();
    setError('');
    setBusy(true);
    try {
      if (onCredit) {
        const res = await api(`/api/cashier/orders/${order.id}/payment`, {
          method: 'POST',
          body: {
            method: 'credit',
            creditOverride: blocked ? override.trim() : '',
            paidNow: partNow,
            paidMethod: part.method,
            paidRef: part.ref.trim(),
            ecn: ecn.trim(),
          },
        });
        if (res.order?.credit_approval?.status === 'pending') {
          onDone('', { waiting: true });
          return;
        }
        const no = res.order?.payment?.receipt_no || '';
        onDone(partNow
          ? `${no}. Total ${money(total)}, paid now ${money(partNow)}${res.order?.paid_now_receipt ? ` (receipt ${res.order.paid_now_receipt})` : ''}, ${money(onLoan)} on the loan`
          : no);
        return;
      }
      const fields = {
        method,
        amountPaid: String(Math.trunc(paid)),
        transactionRef: needsRef ? normaliseRef(ref) : '',
        ecn: ecn.trim(),
      };

      let res;
      if (needsRef && proof) {
        const form = new FormData();
        Object.entries(fields).forEach(([k, v]) => form.append(k, v));
        form.append('proof', proof, proof.name || 'proof.jpg');
        res = await upload(`/api/cashier/orders/${order.id}/payment`, form);
      } else {
        res = await api(`/api/cashier/orders/${order.id}/payment`, {
          method: 'POST',
          body: { ...fields, amountPaid: Math.trunc(paid), transactionRef: fields.transactionRef || null },
        });
      }

      // The server answers with the order; the receipt is on its
      // payment. This used to read res.receipt, which does not exist,
      // so a payment that had gone through showed the cashier an error.
      onDone(res.order?.payment?.receipt_no || res.order?.receipt_no || '');
    } catch (err) {
      setError(err.message);
      setBusy(false);
    }
  }

  const amountMismatch =
    found && !found.failed && found.amount && needsRef && found.amount !== Math.trunc(paid);

  return (
    <Modal
      wide
      title={`Order ${order.order_no}`}
      description={`${order.company_name || order.ordered_by_name}${orderedBy(order) ? ` · ordered by ${orderedBy(order)}` : ''} · ${order.item_count} ${
        order.item_count === 1 ? 'item' : 'items'
      }`}
      onClose={onClose}
      footer={
        <>
          {stop ? (
            <>
              <Button type="button" variant="outline" onClick={() => setStop(false)} disabled={stopping}>No, keep it</Button>
              <Button type="button" variant="danger" onClick={cancelOrder} disabled={stopping}>
                {stopping ? 'Cancelling…' : 'Yes, cancel the order'}
              </Button>
            </>
          ) : (<>
          <Button type="button" variant="danger" className="mr-auto" onClick={() => setStop(true)} disabled={busy}>Cancel order</Button>
          <Button type="button" variant="outline" onClick={onClose}>Close</Button>
          <Button
            type="submit"
            form="pay"
            disabled={!ecnOk || (onCredit
              ? busy || !partOk || waiting || (blocked && !free && !askOwner && !(isManager && override.trim().length >= 5))
              : busy || reading !== null || paid < total || (needsRef && paid > total) || (needsRef && (!normaliseRef(ref) || dupe)))}
          >
            {busy ? 'Recording…' : onCredit ? (isManager ? (partNow ? `Take ${money(partNow)}, ${money(onLoan)} on credit` : 'Approve') : askOwner ? 'Ask the owner' : 'Approve') : 'OK, send to the store'}
          </Button>
          </>)}
        </>
      }
    >
      <form id="pay" onSubmit={submit} className="space-y-4">
        <Alert>{error}</Alert>

        {stop && (
          <div className="space-y-2 rounded-lg border border-bad/30 bg-bad-bg p-3">
            <p className="text-[13px] font-bold text-bad">Cancel order {order.order_no}?</p>
            <p className="text-[13px] text-ink-2">The customer gets a message that it is cancelled. Nothing was paid.</p>
            <Input value={why} onChange={(e) => setWhy(e.target.value)} placeholder="Why? The customer reads this. (Can be empty)" autoFocus />
          </div>
        )}

        {/* What they bought, then what they pay. */}
        <div className="overflow-hidden rounded-sm border border-line">
          <div className="flex items-center justify-between gap-2 bg-surface-2 px-4 py-2 text-[13px] font-bold tracking-[.01em] text-ink-muted">
            What they bought
            {items.length > 0 && (
              <Button
                type="button"
                size="sm"
                variant={/^Not enough/.test(error) ? 'primary' : 'outline'}
                onClick={() => setChanging(true)}
                className="tracking-normal"
              >
                {/^Not enough/.test(error) ? 'Not enough stock. Change quantity' : 'Change quantity'}
              </Button>
            )}
          </div>
          {!full && itemsError ? (
            <p className="flex items-center gap-3 px-4 py-3 text-[13px] text-bad">
              <span className="flex-1">The items did not load. {itemsError}</span>
              <Button type="button" size="sm" variant="outline" onClick={loadItems}>Try again</Button>
            </p>
          ) : !full ? (
            <p className="px-4 py-3 text-[13px] text-ink-muted">Loading…</p>
          ) : (
            <ul className="divide-y divide-line">
              {items.map((i) => {
                const d = full?.discount;
                const on = d && d.status !== 'rejected' && (d.itemId ? Number(i.product_id) === Number(d.itemId) : d.item && d.item === i.product_name);
                return (
                <li key={i.id} className={`flex items-center gap-3 px-4 py-2.5 text-[13px] ${on ? 'bg-warn-bg' : ''}`}>
                  <span className="min-w-0 flex-1">
                    <b className="block truncate font-semibold text-ink">{i.product_name}</b>
                    <LineSum i={i} />
                    {on && (
                      <span className="mt-1 inline-block rounded-sm bg-white px-2 py-0.5 text-[13px] font-bold text-warn">
                        {d.status === 'approved' ? `Discount given: −${money(d.given)}` : `Discount asked: −${money(d.asked)}`}
                      </span>
                    )}
                  </span>
                  <b className="tnum shrink-0 font-semibold text-ink">{money(i.line_total)}</b>
                </li>
                );
              })}
              {full?.discount && full.discount.status === 'pending' && !full.discount.item && (
                <li className="flex items-center bg-warn-bg px-4 py-2.5 text-[13px]">
                  <span className="flex-1 font-bold text-warn">Discount asked on the whole order</span>
                  <b className="tnum font-semibold text-warn">−{money(full.discount.asked)}</b>
                </li>
              )}
              {off > 0 && (
                <li className="flex items-center px-4 py-2.5 text-[13px]">
                  <span className="flex-1 text-ok">Discount</span>
                  <b className="tnum font-semibold text-ok">-{money(off)}</b>
                </li>
              )}
              {Number(full.delivery_fee) > 0 && (
                <li className="flex items-center px-4 py-2.5 text-[13px]">
                  <span className="flex-1 text-ink-muted">Delivery</span>
                  <b className="tnum font-semibold text-ink">{money(full.delivery_fee)}</b>
                </li>
              )}
            </ul>
          )}
          {/* Less than was ordered: ordered − not given = to pay. */}
          {full && <div className="border-t border-line px-4 py-2.5"><GapSum order={full} /></div>}
          <div className="flex items-center justify-between border-t border-line bg-surface-2 px-4 py-3">
            <span className="text-[13px] font-bold text-ink">Total to pay</span>
            <strong className="tnum font-display text-[16px] font-extrabold leading-none text-ink">
              {money(total)}
            </strong>
          </div>
        </div>

        <Field label="How did they pay?">
          <Segmented
            label="Payment method"
            value={method}
            onChange={setMethod}
            options={credit ? [...METHODS, { value: 'credit', label: 'On credit' }] : METHODS}
          />
        </Field>

        {order.wants_credit && !credit && (
          <Alert kind="warn">No credit for this customer. Take the money.</Alert>
        )}

        {onCredit && waiting && (
          <Alert kind="warn">Waiting for the owner. Take cash, or wait.</Alert>
        )}
        {onCredit && order.credit_approval?.status === 'rejected' && (
          <Alert>The owner refused this loan{order.credit_approval.note ? `: “${order.credit_approval.note}”` : '.'} Take the money another way.</Alert>
        )}
        {onCredit && credit && (first.done || blocked) && (
          <div className="space-y-3">
            {first.done && <p className="rounded-lg bg-ok-bg px-3 py-2 text-[13px] font-semibold text-ok">{first.done}</p>}
            {blocked && payFirst > 0 && (
              <div className="space-y-2 rounded-lg border border-warn/30 bg-warn-bg/60 p-3">
                <p className="text-[13px] font-bold text-ink">{free ? `You can take ${money(payFirst)} from them first` : `Take ${money(payFirst)} from them first`}</p>
                {!free && <p className="text-[13px] text-ink-2">That clears what is late. Then put it on credit.</p>}
                <div className="flex flex-wrap items-end gap-2">
                  <Input className="w-[140px]" inputMode="numeric" value={first.amount} placeholder={String(payFirst)} onChange={(e) => setFirst((x) => ({ ...x, amount: e.target.value.replace(/\D/g, '') }))} />
                  <Segmented label="Paid by" value={first.method} onChange={(v) => setFirst((x) => ({ ...x, method: v }))} options={[{ value: 'cash', label: 'Cash' }, { value: 'mobile_money', label: 'MoMo' }, { value: 'bank', label: 'Bank' }]} />
                  {first.method !== 'cash' && <Input className="w-[150px]" value={first.ref} placeholder={first.method === 'bank' ? 'Slip number' : 'Code in the SMS'} onChange={(e) => setFirst((x) => ({ ...x, ref: e.target.value }))} />}
                  <Button type="button" size="sm" disabled={first.busy || !(Number(first.amount) > 0) || (first.method !== 'cash' && first.ref.trim().length < 3)} onClick={takeFirst}>
                    {first.busy ? 'Saving…' : 'Receive'}
                  </Button>
                  <button type="button" className="text-[13px] font-semibold text-brand hover:underline" onClick={() => setFirst((x) => ({ ...x, amount: String(payFirst) }))}>Fill {money(payFirst)}</button>
                </div>
              </div>
            )}
            {blocked && (
              <div className="space-y-2">
                <p className="rounded-lg bg-bad-bg px-3 py-2 text-[13px] font-semibold text-bad">
                  {!free ? blocked : credit.overdue > 0 ? `${money(credit.overdue)} is late. You can still approve it.` : `Above limit by ${money(after - credit.limit)}. You can still approve it.`}
                </p>
                {free ? null : isManager ? (
                  <Field label="Allow it anyway? Say why" hint="Written in History with your name.">
                    <Input value={override} onChange={(e) => setOverride(e.target.value)} placeholder="Ben pays on Friday, agreed by phone" />
                  </Field>
                ) : (
                  <p className="text-[13px] text-ink-muted">
                    {askOwner ? 'Type the invoice number and press Ask the owner. The order stays in your list until they answer.' : 'Take the money another way, or call the manager.'}
                  </p>
                )}
              </div>
            )}
          </div>
        )}

        {!onCredit && (<>

        <Field
          label="Amount received"
          hint={change > 0 ? `Change to give: ${money(change)}` : null}
        >
          <MoneyField
            value={amount}
            onChange={setAmount}
            onFocus={(e) => e.target.select()}
            autoFocus
            required
            strong
            invalid={Number(amount) > 0 && Number(amount) < total}
          />
        </Field>

        {needsRef && (
          <>
            <Field
              label="Proof of payment"
              hint={proof ? null : 'A screenshot or photo of the SMS. The code is read from it for you.'}
            >
              {!proof ? (
                <label
                  className={cn(
                    'flex cursor-pointer items-center justify-center gap-2 rounded-sm border border-dashed border-line-firm',
                    'bg-surface px-4 py-4 text-[13px] font-semibold text-brand transition-colors duration-150',
                    'hover:border-fill hover:bg-brand-soft active:scale-[0.99]'
                  )}
                >
                  <input
                    type="file"
                    accept="image/*"
                    className="sr-only"
                    onChange={(e) => { attach(e.target.files?.[0]); e.target.value = ''; }}
                  />
                  Attach the screenshot
                </label>
              ) : (
                <div className="flex items-center gap-3 rounded-sm border border-line bg-surface p-2.5">
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <button type="button" onClick={() => setBig((b) => !b)} title={big ? 'Hide the picture' : 'Show the picture'} className="shrink-0">
                    <img src={preview} alt="Payment screenshot" className="h-16 w-12 rounded-[3px] border border-line object-cover object-center" />
                  </button>
                  <div className="min-w-0 flex-1 text-[13px]">
                    {reading ? (
                      <>
                        <span className="block font-medium text-ink">
                          {reading.stage === 'preparing' ? 'Getting the reader ready…' : 'Reading the code…'}
                        </span>
                        <span className="mt-1.5 block h-1 overflow-hidden rounded-full bg-surface-sunk">
                          <span
                            className="block h-full rounded-full bg-fill transition-[width] duration-200 ease-out"
                            style={{ width: `${Math.round((reading.progress || 0) * 100)}%` }}
                          />
                        </span>
                      </>
                    ) : found?.failed || (found && !found.ref) ? (
                      <span className="block text-ink-muted">
                        No code found. Type it below.
                      </span>
                    ) : found?.ref ? (
                      <span className="block text-ink-muted">
                        Read <strong className="tnum text-ink">{found.ref}</strong>
                        {found.network ? ` · ${found.network}` : ''}. Check it matches the picture.
                      </span>
                    ) : (
                      <span className="block text-ink-muted">Attached.</span>
                    )}
                  </div>
                  <div className="flex shrink-0 flex-col items-end gap-1">
                    <Button type="button" variant="ghost" size="sm" onClick={() => setBig((b) => !b)} disabled={!!reading}>
                      {big ? 'Hide picture' : 'Show picture'}
                    </Button>
                    <Button type="button" variant="ghost" size="sm" onClick={removeProof} disabled={!!reading}>
                      Remove
                    </Button>
                  </div>
                </div>
              )}
            </Field>

            {/* Big enough to check the ID against, character by
                character, right above the box it was copied into. A
                thumbnail with "check it matches" under it is an
                instruction nobody can follow. */}
            {proof && big && (
              <div className="max-h-[320px] overflow-auto rounded-sm border border-line bg-surface-sunk">
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img src={preview} alt="Payment screenshot, full width" className="block w-full" />
              </div>
            )}

            <Field
              label={method === 'mobile_money' ? 'Code in the SMS' : 'Slip number'}
              hint={
                refFrom === 'picture' ? 'Filled in from the picture. Correct it if it is wrong.'
                  : refFrom === 'pasted' ? 'Taken from the message you pasted.'
                    : method === 'mobile_money' ? 'From the MTN or Airtel SMS. You can paste the whole SMS here.'
                      : method === 'bank' ? 'The number on the bank slip.' : 'The number on the card slip.'
              }
              error={dupe ? `Already used. It paid for order ${dupe.orderNo} (receipt ${dupe.receiptNo}).` : null}
            >
              <Input
                value={ref}
                onChange={(e) => { setRef(e.target.value); setRefFrom('typed'); }}
                onPaste={onPaste}
                placeholder={method === 'mobile_money' ? '12345678901 or MP261123.1401.A77821' : '432118765123'}
                autoCapitalize="characters"
                autoComplete="off"
                spellCheck={false}
                required
                className="tnum tracking-wide"
              />
            </Field>

            {amountMismatch && (
              <p className="rounded-sm border border-warn/30 bg-warn-bg px-3 py-2 text-[13px] text-warn">
                The message says <strong className="tnum">{money(found.amount)}</strong>, but{' '}
                <strong className="tnum">{money(Math.trunc(paid))}</strong> is entered as received.
                Check before confirming.
              </p>
            )}
          </>
        )}
        </>)}
        <Field label="Invoice number" hint={ecnOk ? 'It is saved with this order.' : 'Needed. You cannot finish the order without it.'}>
          <Input
            value={ecn}
            onChange={(e) => setEcn(e.target.value.toUpperCase())}
            placeholder="Type the invoice number"
            autoComplete="off"
            className={cn('h-12 text-[14px] font-bold tracking-wide', !ecnOk && 'border-warn')}
          />
        </Field>
      </form>
      {changing && (
        <ChangeQuantity
          order={order}
          items={items}
          onClose={() => setChanging(false)}
          onChanged={(o) => {
            setFull(o);
            setChanging(false);
            setError('');
          }}
        />
      )}
    </Modal>
  );
}
