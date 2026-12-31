'use client';

import { useCallback, useEffect, useState } from 'react';
import { api } from '@/lib/api';
import { money, list } from '@/lib/format';
import { cn } from '@/lib/cn';
import { Alert, Button, Card, CardHead, CardTitle, Field, Input, Modal } from '@/components/ui';

const qty = (n) => {
  const v = Number(n || 0);
  return Number.isInteger(v) ? v.toLocaleString('en-US') : String(Math.round(v * 100) / 100);
};

/** What is known about one item: who supplied it, and the remarks. */
export function ItemWords({ i }) {
  return (
    <>
      {i.supplier && <span className="block text-[13px] text-ink-2">Supplier: {i.supplier}</span>}
      {i.remark && <span className="block text-[13px] text-ink-2">Remarks: {i.remark}</span>}
      {i.note && <span className="block text-[13px] font-bold text-warn">Store: {i.note}</span>}
    </>
  );
}

/** Ready words for the remarks: one tap, no typing. */
export function QuickWords({ words, value, onPick }) {
  return (
    <div className="mt-2 flex flex-wrap gap-2">
      {words.map((w) => (
        <button key={w} type="button" aria-pressed={value === w} onClick={() => onPick(w)}
          className={cn('h-9 rounded-lg border px-3 text-[13px] font-semibold', value === w ? 'border-fill bg-fill text-on-fill' : 'border-line-firm bg-surface text-ink hover:bg-surface-2')}>
          {w}
        </button>
      ))}
    </div>
  );
}

/**
 * The invoice and the EFRIS number on stock already approved, and a way to correct it when it
 * was typed wrong. Only the number changes; History keeps the old one.
 */
export function InvoiceFix({ l, onDone }) {
  const [open, setOpen] = useState(false);
  const [value, setValue] = useState('');
  const [efris, setEfris] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  if (l.status !== 'done') return null;

  async function save(e) {
    e.preventDefault();
    setBusy(true);
    setError('');
    try {
      await api(`/api/accounts/stock-in/${l.id}/invoice`, { method: 'POST', body: { invoice: value.trim(), ...(efris.trim() !== (l.efris || '') ? { efris: efris.trim() } : {}) } });
      setOpen(false);
      onDone?.(`${l.number}: number corrected.`);
    } catch (err) {
      setError(/no route/i.test(err.message) ? 'Upload the new plugin first.' : err.message);
    }
    setBusy(false);
  }

  if (!open) {
    return (
      <span className="tnum inline-flex items-center gap-2 text-[13px] text-ink-muted">
        Invoice {l.invoice || 'none'} · EFRIS {l.efris || 'none'}
        <button type="button" className="font-semibold text-brand hover:underline" onClick={() => { setValue(l.invoice || ''); setEfris(l.efris || ''); setError(''); setOpen(true); }}>
          Correct
        </button>
      </span>
    );
  }
  return (
    <form onSubmit={save} className="w-full space-y-2">
      <Alert>{error}</Alert>
      <div className="flex flex-wrap items-center gap-2">
        <Input value={value} onChange={(e) => setValue(e.target.value.toUpperCase())} placeholder="Right invoice from Venus" aria-label="Right invoice from Venus" className="tnum w-52" autoFocus />
        <Input value={efris} onChange={(e) => setEfris(e.target.value.toUpperCase())} placeholder="Right EFRIS number" aria-label="Right EFRIS number" className="tnum w-52" />
        <Button type="submit" size="sm" disabled={busy || value.trim().length < 2 || (value.trim() === l.invoice && efris.trim() === (l.efris || ''))}>{busy ? 'Saving…' : 'Save'}</Button>
        <Button type="button" size="sm" variant="outline" onClick={() => setOpen(false)} disabled={busy}>Back</Button>
      </div>
    </form>
  );
}

/**
 * Accounts: stock the store has counted. Approve only with the EFRIS
 * number, the invoice number from Venus and remarks; then the stock goes
 * up by itself.
 */
export function StockInChecks({ onDone }) {
  const [rows, setRows] = useState([]);
  const [past, setPast] = useState([]);
  const [showPast, setShowPast] = useState(false);
  const [open, setOpen] = useState(null);
  const [invoice, setInvoice] = useState('');
  const [efris, setEfris] = useState('');
  const [remarks, setRemarks] = useState('');
  const ready = invoice.trim().length >= 2 && efris.trim().length >= 3 && remarks.trim().length >= 2;
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');

  const load = useCallback(async () => {
    try {
      const r = await api('/api/accounts/stock-in');
      setRows(list(r.lists));
      setPast(list(r.done));
    } catch { setRows([]); }
  }, []);
  useEffect(() => {
    load();
    const t = setInterval(load, 20000);
    return () => clearInterval(t);
  }, [load]);

  async function approve() {
    setBusy(true);
    setError('');
    try {
      await api(`/api/accounts/stock-in/${open.id}/approve`, { method: 'POST', body: { invoice: invoice.trim(), efris: efris.trim(), note: remarks.trim() } });
      onDone?.(`${open.number} approved. The stock is updated.`);
      setOpen(null);
      load();
    } catch (e) { setError(e.message); }
    setBusy(false);
  }

  const fix = past.length > 0 && (
    <div className="mb-3 text-right">
      <button type="button" className="text-[13px] font-semibold text-brand hover:underline" onClick={() => setShowPast(true)}>
        Correct a stock invoice
      </button>
      {showPast && (
        <Modal
          wide
          title="Stock invoices"
          description="Typed wrong? Put the right number. The stock does not change."
          onClose={() => setShowPast(false)}
          footer={<Button variant="outline" onClick={() => setShowPast(false)}>Close</Button>}
        >
          <ul className="max-h-[55vh] divide-y divide-line overflow-y-auto text-left">
            {past.map((l) => (
              <li key={l.id} className="space-y-1 px-1 py-2.5">
                <p className="text-[13px] font-semibold text-ink">{l.number} · {l.count} {l.count === 1 ? 'item' : 'items'} · {money(l.total)}</p>
                <InvoiceFix l={l} onDone={load} />
              </li>
            ))}
          </ul>
        </Modal>
      )}
    </div>
  );
  if (!rows.length) return fix || null;
  return (
    <>
    <Card className="mb-4 border-fill/40">
      <CardHead><CardTitle>Approve stock · {rows.length}</CardTitle></CardHead>
      <ul className="divide-y divide-line">
        {rows.map((l) => (
          <li key={l.id} className="flex flex-wrap items-center gap-3 px-3 py-2.5">
            <div className="min-w-0 flex-1">
              <p className="text-[13px] font-semibold text-ink">{l.number} · {l.count} {l.count === 1 ? 'item' : 'items'}</p>
              <p className="text-[13px] text-ink-muted">
                Counted by {l.storeBy}{l.items.some((i) => i.less > 0) ? ' · Some came less' : ' · All came'}
              </p>
            </div>
            <b className="tnum text-[13px] text-ink">{money(l.total)}</b>
            <Button size="sm" onClick={() => { setOpen(l); setInvoice(''); setEfris(''); setRemarks(''); setError(''); }}>Open</Button>
          </li>
        ))}
      </ul>
      {open && (
        <Modal
          wide
          title={`Approve stock ${open.number}`}
          description={`From ${open.by} · counted by ${open.storeBy}`}
          onClose={() => setOpen(null)}
          footer={<>
            <Button variant="outline" onClick={() => setOpen(null)}>Back</Button>
            <Button disabled={busy || !ready} onClick={approve}>{busy ? 'Approving…' : 'Approve'}</Button>
          </>}
        >
          <div className="space-y-3">
            <Alert>{error}</Alert>
            <div className="overflow-hidden rounded-sm border border-line">
              <ul className="max-h-[34vh] divide-y divide-line overflow-y-auto">
                {open.items.map((i) => (
                  <li key={i.productId} className={cn('flex items-center gap-3 px-3 py-2.5 text-[13px]', i.less > 0 && 'bg-warn-bg')}>
                    <span className="min-w-0 flex-1">
                      <b className="block truncate text-ink">{i.name}</b>
                      <span data-no-caps className="block text-[13px] tabular-nums text-ink-muted">
                        Sent {qty(i.qty)} · Got {qty(i.received)} {i.unit} <span className="whitespace-nowrap">× {money(i.cost)}</span> · <span className="whitespace-nowrap">Sell {money(i.price)}</span>
                      </span>
                      <ItemWords i={i} />
                    </span>
                    <b className="tnum shrink-0 text-ink">{money(i.total)}</b>
                  </li>
                ))}
              </ul>
              <div className="flex items-center justify-between border-t border-line bg-surface-2 px-3 py-2.5">
                <span className="font-bold text-ink">Total</span>
                <b className="tnum text-[14px] text-ink">{money(open.total)}</b>
              </div>
            </div>
            {open.note && <p className="text-[13px] text-ink-2">Manager note: {open.note}</p>}
            {open.storeNote && <p className="text-[13px] text-ink-2">Store note: {open.storeNote}</p>}
            <div className="grid gap-3 sm:grid-cols-2">
              <Field label="EFRIS number">
                <Input autoFocus value={efris} maxLength={64} onChange={(e) => setEfris(e.target.value.toUpperCase())} placeholder="EFRIS number" />
              </Field>
              <Field label="Invoice number from Venus">
                <Input value={invoice} maxLength={64} onChange={(e) => setInvoice(e.target.value.toUpperCase())} placeholder="Invoice number" />
              </Field>
            </div>
            <Field label="Remarks">
              <Input value={remarks} maxLength={500} onChange={(e) => setRemarks(e.target.value)} placeholder="Example: All good" />
              <QuickWords words={['All good', 'Less', 'Damaged']} value={remarks} onPick={setRemarks} />
            </Field>
            {!ready && <p className="text-[13px] text-ink-muted">Fill all three to approve.</p>}
          </div>
        </Modal>
      )}
    </Card>
    {fix}
    </>
  );
}
