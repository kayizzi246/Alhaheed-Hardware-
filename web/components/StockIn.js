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

/**
 * Accounts: stock the store has counted. Approve only with the invoice
 * number from Venus; then the stock goes up by itself.
 */
/**
 * The invoice on stock already approved, and a way to correct it when it
 * was typed wrong. Only the number changes; History keeps the old one.
 */
export function InvoiceFix({ l, onDone }) {
  const [open, setOpen] = useState(false);
  const [value, setValue] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  if (l.status !== 'done') return null;

  async function save(e) {
    e.preventDefault();
    setBusy(true);
    setError('');
    try {
      await api(`/api/accounts/stock-in/${l.id}/invoice`, { method: 'POST', body: { invoice: value.trim() } });
      setOpen(false);
      onDone?.(`${l.number}: invoice corrected.`);
    } catch (err) {
      setError(/no route/i.test(err.message) ? 'Upload the new plugin first.' : err.message);
    }
    setBusy(false);
  }

  if (!open) {
    return (
      <span className="tnum inline-flex items-center gap-2 text-[13px] text-ink-muted">
        Invoice {l.invoice || 'none'}
        <button type="button" className="font-semibold text-brand hover:underline" onClick={() => { setValue(l.invoice || ''); setError(''); setOpen(true); }}>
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
        <Button type="submit" size="sm" disabled={busy || value.trim().length < 2 || value.trim() === l.invoice}>{busy ? 'Saving…' : 'Save'}</Button>
        <Button type="button" size="sm" variant="outline" onClick={() => setOpen(false)} disabled={busy}>Back</Button>
      </div>
    </form>
  );
}

export function StockInChecks({ onDone }) {
  const [rows, setRows] = useState([]);
  const [past, setPast] = useState([]);
  const [showPast, setShowPast] = useState(false);
  const [open, setOpen] = useState(null);
  const [invoice, setInvoice] = useState('');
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
      await api(`/api/accounts/stock-in/${open.id}/approve`, { method: 'POST', body: { invoice: invoice.trim() } });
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
    <Card className="mb-3 border-brand/40">
      <CardHead><CardTitle>Approve stock · {rows.length}</CardTitle></CardHead>
      <ul className="divide-y divide-line">
        {rows.map((l) => (
          <li key={l.id} className="flex flex-wrap items-center gap-3 px-3 py-2.5">
            <div className="min-w-0 flex-1">
              <p className="text-[13px] font-semibold text-ink">{l.number} · {l.count} {l.count === 1 ? 'item' : 'items'}</p>
              <p className="text-[12.5px] text-ink-muted">
                Counted by {l.storeBy}{l.items.some((i) => i.less > 0) ? ' · Some came less' : ' · All came'}
              </p>
            </div>
            <b className="tnum text-[13.5px] text-ink">{money(l.total)}</b>
            <Button size="sm" onClick={() => { setOpen(l); setInvoice(''); setError(''); }}>Open</Button>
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
            <Button disabled={busy || invoice.trim().length < 2} onClick={approve}>{busy ? 'Approving…' : 'Approve'}</Button>
          </>}
        >
          <div className="space-y-3">
            <Alert>{error}</Alert>
            <div className="overflow-hidden rounded-sm border border-line">
              <ul className="max-h-[45vh] divide-y divide-line overflow-y-auto">
                {open.items.map((i) => (
                  <li key={i.productId} className={cn('flex items-center gap-3 px-3 py-2.5 text-[13px]', i.less > 0 && 'bg-warn-bg')}>
                    <span className="min-w-0 flex-1">
                      <b className="block truncate text-ink">{i.name}</b>
                      <span className="tnum text-[12.5px] text-ink-muted">
                        Sent {qty(i.qty)} · Got {qty(i.received)} {i.unit} × {money(i.cost)} · Sell {money(i.price)}
                      </span>
                      {i.note && <span className="block text-[12.5px] font-bold text-warn">{i.note}</span>}
                    </span>
                    <b className="tnum text-ink">{money(i.total)}</b>
                  </li>
                ))}
              </ul>
              <div className="flex items-center justify-between border-t border-line bg-surface-2 px-3 py-2.5">
                <span className="font-bold text-ink">Total</span>
                <b className="tnum text-[15px] text-ink">{money(open.total)}</b>
              </div>
            </div>
            {open.storeNote && <p className="text-[12.5px] text-ink-2">Store note: {open.storeNote}</p>}
            <Field label="Invoice number from Venus" hint="You cannot approve without it.">
              <Input autoFocus value={invoice} onChange={(e) => setInvoice(e.target.value.toUpperCase())} placeholder="Invoice number" />
            </Field>
          </div>
        </Modal>
      )}
    </Card>
    {fix}
    </>
  );
}
