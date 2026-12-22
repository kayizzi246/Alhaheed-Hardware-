'use client';

import { useCallback, useState } from 'react';
import Link from 'next/link';
import { ChevronRight } from 'lucide-react';
import { api, getUser } from '@/lib/api';
import { usePoll } from '@/lib/live';
import { list } from '@/lib/format';
import { ALERTS, SHOW, byOrder, changed } from '@/lib/alerts';
import { AlertRow } from '@/components/AlertCard';
import { Alert, Button } from '@/components/ui';

const MOST = 5;

/**
 * New alerts, on top of the first page (manager and Accounts). They
 * come in by themselves. Alerts about one order are one card, and what
 * still needs this person comes first. "Seen" clears the box.
 */
export function NewAlerts({ skip = [], folded = false }) {
  // Folded: one short line until Show is pressed, so the page under it
  // stays in view.
  const [open, setOpen] = useState(!folded);
  const hide = skip.join(',');
  const [rows, setRows] = useState([]);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const role = getUser()?.role;

  const load = useCallback(async () => {
    const r = await api(ALERTS);
    setRows(list(r.notifications).filter((x) => !Number(x.read) && !Number(x.mine) && SHOW.includes(x.action)
      // The manager has these in red, above (StoreAlerts).
      && !(getUser()?.role === 'manager' && x.action.startsWith('store_'))
      // A page can leave some kinds out (the Orders page: payments).
      && !hide.split(',').includes(x.action)));
  }, [hide]);
  usePoll(load, 20000);

  async function send(path, body, gone) {
    setBusy(true);
    setError('');
    try {
      await api(path, { method: 'POST', body });
      setRows((r) => r.filter((x) => !gone(x)));
      changed(); // the bell too
    } catch (e) { setError(e.message); }
    setBusy(false);
  }

  // Seen clears only the alerts in this box, not the ones this page leaves out.
  async function seen() {
    const ids = rows.map((x) => x.id);
    setBusy(true);
    setError('');
    try {
      try {
        await api('/api/notifications/read', { method: 'POST', body: { ids } });
      } catch (e) {
        // The shop has the old plugin: clear them all, as before.
        if (!/no route|not found|404/i.test(e.message)) throw e;
        await api('/api/notifications/read-all', { method: 'POST' });
      }
      setRows([]);
      changed(); // the bell too
    } catch (e) { setError(e.message); }
    setBusy(false);
  }

  if (!rows.length) return null;
  const cards = byOrder(rows);
  const todo = cards.filter((c) => c.n.todo).length;
  return (
    <section aria-label="New alerts" className={`ah-glow overflow-hidden rounded-[12px] animate-rise-in ${folded ? 'mb-3' : 'mb-6'}`}>
      <div className={`flex flex-wrap items-center justify-between gap-3 px-5 ${open ? 'border-b border-line py-3.5' : 'py-2.5'}`}>
        <h2 className="flex items-center gap-2.5 font-display text-[17px] font-bold tracking-[-0.02em] text-ink">
          <span className="ah-run rounded-[6px] px-2.5 py-1 font-sans text-[12.5px] font-bold uppercase tracking-[.03em]">New</span>
          {cards.length} {cards.length === 1 ? 'alert' : 'alerts'}
          {todo > 0 && <span className="rounded-full bg-warn-bg px-2.5 py-1 font-sans text-[12px] font-semibold tracking-normal text-warn">{todo} to do</span>}
        </h2>
        <div className="flex items-center gap-2">
          {folded && <Button size="sm" onClick={() => setOpen((x) => !x)}>{open ? 'Hide' : 'Show'}</Button>}
          <Button size="sm" variant="outline" onClick={seen} disabled={busy}>Seen</Button>
          <Link href="/notifications" className="hidden items-center gap-1 text-[12.5px] font-semibold text-ink hover:text-brand sm:inline-flex">
            All alerts <ChevronRight className="size-4" />
          </Link>
        </div>
      </div>
      <Alert>{error}</Alert>
      {open && <>
      <ul className="divide-y divide-line">
        {cards.slice(0, MOST).map(({ n, earlier }, i) => {
          const ids = [n.id, ...earlier.map((e) => e.id)];
          return (
            <li key={n.id} className="animate-rise-in px-5 py-4" style={{ animationDelay: `${i * 40}ms` }}>
              <AlertRow n={n} role={role} earlier={earlier} busy={busy} onRemove={() => send('/api/notifications/delete', { ids }, (x) => ids.includes(x.id))} />
            </li>
          );
        })}
      </ul>
      {cards.length > MOST && (
        <Link href="/notifications" className="block border-t border-line px-5 py-3 text-center text-[12.5px] font-semibold text-brand hover:bg-surface-2">
          Show {cards.length - MOST} more
        </Link>
      )}
      </>}
    </section>
  );
}
