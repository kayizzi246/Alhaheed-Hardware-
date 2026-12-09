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
export function StockInChecks({ onDone }) {
  const [rows, setRows] = useState([]);
  const [open, setOpen] = useState(null);
  const [invoice, setInvoice] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');

  const load = useCallback(async () => {
    try { setRows(list((await api('/api/accounts/stock-in')).lists)); } catch { setRows([]); }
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

  if (!rows.length) return null;
  return (
    <Card className="mb-3 border-brand/40">
      <CardHead><CardTitle>Approve stock · {rows.length}</CardTitle></CardHead>
      <ul className="divide-y divide-line">
        {rows.map((l) => (
          <li key={l.id} className="flex flex-wrap items-center gap-3 px-3 py-2.5">
            <div className="min-w-0 flex-1">
              <p className="text-[13.5px] font-semibold text-ink">{l.number} · {l.count} {l.count === 1 ? 'item' : 'items'}</p>
              <p className="text-[12.5px] text-ink-muted">
                Counted by {l.storeBy}{l.items.some((i) => i.less > 0) ? ' · Some came less' : ' · All came'}
              </p>
            </div>
            <b className="tnum text-[14px] text-ink">{money(l.total)}</b>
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
                  <li key={i.productId} className={cn('flex items-center gap-3 px-3 py-2.5 text-[13.5px]', i.less > 0 && 'bg-warn-bg')}>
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
                <b className="tnum text-[16px] text-ink">{money(open.total)}</b>
              </div>
            </div>
            {open.storeNote && <p className="text-[13px] text-ink-2">Store note: {open.storeNote}</p>}
            <Field label="Invoice number from Venus" hint="You cannot approve without it.">
              <Input autoFocus value={invoice} onChange={(e) => setInvoice(e.target.value.toUpperCase())} placeholder="Invoice number" />
            </Field>
          </div>
        </Modal>
      )}
    </Card>
  );
}
