'use client';

import { useState } from 'react';
import { api } from '@/lib/api';
import { Alert, Button, Input } from '@/components/ui';

/**
 * The order's invoice number from Venus, and a way to correct it when it was typed
 * wrong. No money or goods change; History keeps the old number.
 */
export default function EcnFix({ order, onDone }) {
  const [open, setOpen] = useState(false);
  const [value, setValue] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const old = order.ecn || '';
  const ok = value.trim().length >= 3 && value.trim() !== old;

  // Not approved yet: the number is typed when it is approved.
  if (!order.payment || ['pending_payment', 'rejected'].includes(order.status)) return null;

  async function save(e) {
    e.preventDefault();
    setBusy(true);
    setError('');
    try {
      await api(`/api/cashier/orders/${order.id}/ecn`, { method: 'POST', body: { ecn: value.trim() } });
      setOpen(false);
      onDone?.();
    } catch (err) {
      setError(/no route/i.test(err.message) ? 'Upload the new plugin first.' : err.message);
    } finally {
      setBusy(false);
    }
  }

  if (!open) {
    return (
      <span className="tnum inline-flex items-center gap-2 text-[13px] text-ink-muted">
        Invoice {old || 'none'}
        <button type="button" className="font-semibold text-brand hover:underline print:hidden" onClick={() => { setValue(old); setError(''); setOpen(true); }}>
          Correct
        </button>
      </span>
    );
  }
  return (
    <form onSubmit={save} className="w-full space-y-2 print:hidden">
      <Alert>{error}</Alert>
      <div className="flex flex-wrap items-center gap-2">
        <Input value={value} onChange={(e) => setValue(e.target.value)} placeholder="Right invoice number" aria-label="Right invoice number" className="tnum w-52" autoFocus />
        <Button type="submit" size="sm" disabled={!ok || busy}>{busy ? 'Saving…' : 'Save'}</Button>
        <Button type="button" size="sm" variant="outline" onClick={() => setOpen(false)} disabled={busy}>Back</Button>
      </div>
    </form>
  );
}
