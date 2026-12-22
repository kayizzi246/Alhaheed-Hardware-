'use client';

import { onChanged } from '@/lib/alerts';
import { useCallback, useEffect, useState } from 'react';
import { api } from '@/lib/api';
import { money, list } from '@/lib/format';
import { Alert, Button, Card, CardHead, CardTitle, Field, Input, Modal } from '@/components/ui';
import { MoneyField } from '@/components/Fields';

/**
 * Discount asked: a customer placed an order in the app and asked for
 * money off. Only the manager answers. Give (the amount can be changed)
 * or Refuse; the customer gets a notification and an SMS either way.
 */
export function DiscountsCard() {
  const [rows, setRows] = useState([]);
  const [open, setOpen] = useState(null); // { d, yes }
  const [amount, setAmount] = useState('');
  const [note, setNote] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [done, setDone] = useState('');

  const load = useCallback(async () => {
    try { setRows(list((await api('/api/manager/discounts')).discounts)); } catch { setRows([]); }
  }, []);
  useEffect(() => { load(); return onChanged(load); }, [load]);

  function start(d, yes) {
    setOpen({ d, yes });
    setAmount(String(d.asked));
    setNote('');
    setError('');
  }

  async function go() {
    const { d, yes } = open;
    setBusy(true);
    setError('');
    try {
      await api(`/api/manager/discounts/${d.id}/${yes ? 'approve' : 'reject'}`, {
        method: 'POST',
        body: yes ? { amount: Number(amount), note: note.trim() } : { note: note.trim() },
      });
      setDone(yes ? `${d.customer}: ${money(Number(amount))} off ${d.orderNo}. They were told.` : `${d.customer}: discount refused. They were told.`);
      setOpen(null);
      load();
    } catch (e) { setError(e.message); }
    setBusy(false);
  }

  if (!rows.length && !done) return null;
  const v = Number(amount) || 0;
  return (
    <Card className="mb-3">
      <CardHead><CardTitle>Discount asked{rows.length ? ` · ${rows.length}` : ''}</CardTitle></CardHead>
      {done && <Alert kind="ok" onDone={() => setDone('')}>{done}</Alert>}
      <ul className="divide-y divide-line">
        {rows.map((d) => (
          <li key={d.id} className="flex flex-wrap items-center gap-3 px-3 py-2.5">
            <div className="min-w-0 flex-1">
              <p className="truncate text-[13px] font-semibold text-ink">{d.customer} <span className="font-normal text-ink-muted">· {d.orderNo} · {d.phone}</span></p>
              {d.item && <p className="text-[12.5px] font-bold text-warn">Discount on: {d.item}</p>}
              <p className="truncate text-[12.5px] text-ink-2">
                {d.items.map((it) => `${it.qty} × ${it.name}`).join(', ')}
                {d.note && <span className="text-ink-muted"> · “{d.note}”</span>}
              </p>
            </div>
            <div className="text-right">
              <p className="text-[12px] text-ink-muted">{money(d.total)}</p>
              <b className="text-[13.5px] tabular-nums text-warn">−{money(d.asked)}</b>
            </div>
            <div className="flex gap-1.5">
              <Button size="sm" variant="outline" onClick={() => start(d, false)}>Refuse</Button>
              <Button size="sm" variant="good" onClick={() => start(d, true)}>Give discount</Button>
            </div>
          </li>
        ))}
      </ul>
      {open && (
        <Modal
          title={open.yes ? 'Give a discount' : 'Refuse the discount'}
          onClose={() => setOpen(null)}
          footer={<>
            <Button variant="outline" onClick={() => setOpen(null)}>Back</Button>
            <Button variant={open.yes ? 'good' : 'danger'} disabled={busy || (open.yes && !(v > 0 && v < open.d.total))} onClick={go}>
              {busy ? 'Saving…' : open.yes ? `Give ${money(v)} off` : 'Refuse'}
            </Button>
          </>}
        >
          <div className="space-y-3">
            <Alert>{error}</Alert>
            <p className="text-[13px] text-ink-2">{open.d.customer} · {open.d.orderNo} · {money(open.d.total)}. They asked for {money(open.d.asked)} off{open.d.item ? ` on ${open.d.item}` : ''}.</p>
            {/* The whole order, so the manager sees what they bought. */}
            <div className="overflow-hidden rounded-sm border border-line">
              <div className="bg-surface-2 px-3 py-2 text-[12.5px] font-bold uppercase tracking-[.07em] text-ink-muted">The order</div>
              <ul className="max-h-[260px] divide-y divide-line overflow-y-auto">
                {open.d.items.map((it, n) => {
                  const on = open.d.itemId ? Number(it.productId) === Number(open.d.itemId) : open.d.item && open.d.item === it.name;
                  return (
                    <li key={n} className={`flex items-center gap-3 px-3 py-2 text-[13px] ${on ? 'bg-warn-bg' : ''}`}>
                      <span className="min-w-0 flex-1">
                        <b className="block truncate font-semibold text-ink">{it.name}</b>
                        <span className="tnum text-[12.5px] text-ink-muted">
                          {Number(it.qty)} {it.unit || ''}{it.price ? ` × ${money(it.price)}` : ''}
                        </span>
                        {on && <span className="ml-2 text-[12.5px] font-bold text-warn">Discount asked: −{money(open.d.asked)}</span>}
                      </span>
                      <b className="tnum shrink-0 font-semibold text-ink">{money(it.total)}</b>
                    </li>
                  );
                })}
              </ul>
              <div className="flex items-center justify-between border-t border-line bg-surface-2 px-3 py-2">
                <span className="text-[13px] font-bold text-ink">Total</span>
                <b className="tnum text-[14.5px] text-ink">{money(open.d.total)}</b>
              </div>
            </div>
            {open.yes && !['pending_payment', 'rejected'].includes(open.d.orderStatus) && (
              <p className="rounded-sm bg-info-bg px-3 py-2 text-[12.5px] font-semibold text-info">This order is already paid. The discount comes off their credit.</p>
            )}
            {open.yes && (
              <Field label="Amount off" hint={v > 0 && v < open.d.total ? `They will pay ${money(open.d.total - v)}.` : `Must be less than ${money(open.d.total)}.`}>
                <MoneyField value={amount} onChange={setAmount} strong />
              </Field>
            )}
            <Field label="Message to the customer (if you want)"><Input value={note} onChange={(e) => setNote(e.target.value)} /></Field>
          </div>
        </Modal>
      )}
    </Card>
  );
}
