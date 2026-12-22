'use client';

import { useEffect, useRef, useState } from 'react';
import { api } from '@/lib/api';
import { list } from '@/lib/format';
import { cn } from '@/lib/cn';

/** What to send the shop for a phone typed with a 0 or +256 in front. */
const searchWord = (q) => {
  const t = q.trim();
  const digits = t.replace(/\D/g, '');
  if (digits.length >= 4 && digits.length === t.replace(/[\s+()-]/g, '').length) {
    return digits.replace(/^256/, '').replace(/^0/, '');
  }
  return t;
};

/**
 * Who the sale is for. Type a name or a phone and pick from the list, or
 * add a new customer. Nobody picked: a walk-in sale.
 *
 * value: null (walk-in) | { id, fullName, phone } | { isNew: true, name, phone }
 */
export function CustomerPick({ value, onChange }) {
  const [q, setQ] = useState('');
  const [open, setOpen] = useState(false);
  const [rows, setRows] = useState([]);
  const [busy, setBusy] = useState(false);
  const [at, setAt] = useState(0);
  const box = useRef(null);

  // The list, as they type. Empty: the customers who bought last.
  useEffect(() => {
    if (!open) return undefined;
    let live = true;
    setBusy(true);
    const t = setTimeout(() => {
      api(`/api/customers?q=${encodeURIComponent(searchWord(q))}`)
        .then((r) => {
          if (!live) return;
          const all = list(r.customers).filter((c) => c.role === 'customer' || !c.role);
          if (!q.trim()) all.sort((a, b) => String(b.lastBought || '').localeCompare(String(a.lastBought || '')));
          setRows(all.slice(0, 8));
          setAt(0);
        })
        .catch(() => live && setRows([]))
        .finally(() => live && setBusy(false));
    }, 200);
    return () => { live = false; clearTimeout(t); };
  }, [q, open]);

  // A tap outside closes the list.
  useEffect(() => {
    if (!open) return undefined;
    const shut = (e) => { if (!box.current?.contains(e.target)) setOpen(false); };
    document.addEventListener('pointerdown', shut);
    return () => document.removeEventListener('pointerdown', shut);
  }, [open]);

  function pick(c) {
    onChange({ id: c.id, fullName: c.fullName, phone: c.phone, orderCount: c.orderCount });
    setQ('');
    setOpen(false);
  }

  function startNew() {
    const digits = /\d{6,}/.test(q.replace(/\D/g, ''));
    onChange({ isNew: true, name: digits ? '' : q.trim(), phone: digits ? q.trim() : '' });
    setQ('');
    setOpen(false);
  }

  const options = rows.length + 1; // the customers, then "New customer"
  function keys(e) {
    if (e.key === 'ArrowDown') { e.preventDefault(); setOpen(true); setAt((i) => (i + 1) % options); }
    else if (e.key === 'ArrowUp') { e.preventDefault(); setAt((i) => (i - 1 + options) % options); }
    else if (e.key === 'Enter' && open) { e.preventDefault(); if (at < rows.length) pick(rows[at]); else startNew(); }
    else if (e.key === 'Escape') setOpen(false);
  }

  // Picked: their name, with a way to change it.
  if (value && !value.isNew) {
    return (
      <div className="flex min-w-0 flex-1 items-center gap-2 rounded-md bg-ok-bg px-2.5 py-1.5 text-[12.5px] text-ok">
        <svg viewBox="0 0 16 16" aria-hidden="true" className="size-3.5 shrink-0"><path d="M3.5 8.5l3 3 6-7" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" /></svg>
        <span className="min-w-0 flex-1 truncate"><b>{value.fullName}</b> <span className="tnum text-ok/80">· {value.phone}</span></span>
        <button type="button" onClick={() => onChange(null)} className="shrink-0 rounded px-1.5 font-semibold text-ink-2 hover:bg-surface hover:text-ink">Change</button>
      </div>
    );
  }

  // A new customer: name and phone.
  if (value?.isNew) {
    return (
      <div className="min-w-0 flex-1 space-y-1.5 rounded-md border border-warn/40 bg-surface p-2">
        <div className="flex items-center justify-between">
          <b className="text-[12.5px] text-warn">New customer</b>
          <button type="button" onClick={() => onChange(null)} className="rounded px-1.5 text-[12.5px] font-semibold text-ink-2 hover:bg-surface-2">Cancel</button>
        </div>
        <input value={value.name} onChange={(e) => onChange({ ...value, name: e.target.value })} placeholder="Their name" autoFocus={!value.name} className="h-9 w-full rounded-md border border-line bg-surface px-2.5 text-[12.5px] outline-none focus:border-brand" />
        <input value={value.phone} onChange={(e) => onChange({ ...value, phone: e.target.value })} placeholder="Their phone: 07…" inputMode="tel" autoFocus={!!value.name} className="tnum h-9 w-full rounded-md border border-line bg-surface px-2.5 text-[12.5px] outline-none focus:border-brand" />
      </div>
    );
  }

  return (
    <div ref={box} className="relative min-w-0 flex-1">
      <input
        value={q}
        onChange={(e) => { setQ(e.target.value); setOpen(true); }}
        onFocus={() => setOpen(true)}
        onKeyDown={keys}
        placeholder="Customer: name or phone (or walk-in)"
        role="combobox"
        aria-expanded={open}
        aria-controls="ah-customer-list"
        className="h-9 w-full rounded-md border border-line bg-surface px-2.5 text-[12.5px] outline-none focus:border-brand"
      />
      {open && (
        <ul id="ah-customer-list" role="listbox" className="absolute left-0 right-0 top-[calc(100%+4px)] z-30 max-h-[300px] overflow-y-auto rounded-md border border-line bg-surface py-1 shadow-lg">
          {busy && !rows.length && <li className="px-3 py-2 text-[12.5px] text-ink-muted">Looking…</li>}
          {!busy && !rows.length && q.trim() && <li className="px-3 py-2 text-[12.5px] text-ink-muted">No customer found.</li>}
          {rows.map((c, i) => (
            <li key={c.id} role="option" aria-selected={i === at}>
              <button
                type="button"
                onMouseEnter={() => setAt(i)}
                onClick={() => pick(c)}
                className={cn('flex w-full items-center gap-2 px-3 py-2 text-left text-[12.5px]', i === at ? 'bg-brand-soft' : 'hover:bg-surface-2')}
              >
                <span className="min-w-0 flex-1 truncate font-semibold text-ink">{c.fullName}</span>
                <span className="tnum shrink-0 text-[12px] text-ink-muted">{c.phone}</span>
              </button>
            </li>
          ))}
          <li role="option" aria-selected={at === rows.length}>
            <button
              type="button"
              onMouseEnter={() => setAt(rows.length)}
              onClick={startNew}
              className={cn('flex w-full items-center gap-2 border-t border-line px-3 py-2 text-left text-[12.5px] font-semibold text-brand-dark', at === rows.length ? 'bg-brand-soft' : 'hover:bg-surface-2')}
            >
              + New customer{q.trim() ? `: ${q.trim()}` : ''}
            </button>
          </li>
        </ul>
      )}
    </div>
  );
}
