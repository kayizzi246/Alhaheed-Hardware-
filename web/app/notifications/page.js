'use client';

import { useCallback, useState } from 'react';
import { api, getUser, peek } from '@/lib/api';
import { confirmAction } from '@/components/Confirm';
import { StoreAlerts } from '@/components/StoreAlerts';
import { AlertRow } from '@/components/AlertCard';
import { groupByDay } from '@/components/Shell';
import { usePoll } from '@/lib/live';
import { list } from '@/lib/format';
import { ALERTS, kindOf } from '@/lib/alerts';
import { cn } from '@/lib/cn';
import {
  Alert, Button, Card, Empty, Fresh, Input, Loading, PageHead, LoadFailed } from '@/components/ui';

const KINDS = [
  ['all', 'All'],
  ['todo', 'To do'],
  ['orders', 'Orders'],
  ['money', 'Money'],
  ['returns', 'Returns'],
  ['store', 'Store'],
  ['other', 'Other'],
];
const fits = (n, kind) => kind === 'all' || (kind === 'todo' ? !!n.todo : kindOf(n.action) === kind);

/** Every word on an alert, for the search box. */
const words = (n) => [
  n.title, n.body, n.order_no, n.number, n.customer, n.phone, n.reason, n.note, n.by, n.state, n.amount,
  ...list(n.items).map((i) => i.name),
].filter(Boolean).join(' ').toLowerCase();

/**
 * The whole alert history: the last 100, by day, with filters and a
 * search. "When did that order go out?" is answered here.
 */
export default function NotificationsPage() {
  const [data, setData] = useState(() => peek(ALERTS));
  const [error, setError] = useState('');
  const [picked, setPicked] = useState(() => new Set());
  const [busy, setBusy] = useState(false);
  const [kind, setKind] = useState('all');
  const [q, setQ] = useState('');

  // Deleting clears this person's list only; the Audit Trail keeps it all.
  async function remove(body, ask) {
    if (ask && !(await confirmAction(ask))) return;
    setBusy(true);
    try {
      await api('/api/notifications/delete', { method: 'POST', body });
      setPicked(new Set());
      await load();
    } catch (e) {
      setError(e.message);
    }
    setBusy(false);
  }

  const load = useCallback(async () => {
    try {
      setData(await api(ALERTS));
      setError('');
    } catch (e) {
      // On failure, keep what was on screen; the error says it is stale.
      setError(e.message);
    }
  }, []);

  const { at, failing } = usePoll(load, 15000);

  async function markAllRead() {
    try {
      await api('/api/notifications/read-all', { method: 'POST' });
      load();
    } catch (e) {
      setError(e.message);
    }
  }

  if (!data) return error ? <LoadFailed onRetry={load}>{error}</LoadFailed> : <Loading>Loading alerts…</Loading>;

  const role = getUser()?.role;
  const all = list(data.notifications);
  const find = q.trim().toLowerCase();
  const rows = all.filter((n) => fits(n, kind) && (!find || words(n).includes(find)));
  const unread = all.filter((n) => !n.read).length;
  // Only what is on screen can be deleted together.
  const chosen = rows.filter((n) => picked.has(n.id)).map((n) => n.id);

  return (
    <>
      <PageHead title="Alerts" sub="Everything that happened, newest first.">
        <Fresh at={at} failing={failing} />
        {unread > 0 && (
          <Button variant="outline" size="sm" onClick={markAllRead}>Mark all read</Button>
        )}
        {all.length > 0 && (
          <Button variant="outline" size="sm" className="text-bad" disabled={busy} onClick={() => remove({ all: true }, { title: 'Delete every alert?', body: 'Your alert list will be empty.', points: ['This only clears your list.', 'The Audit Trail still keeps every record.'], confirm: 'Delete all', cancel: 'Keep them' })}>
            Delete all
          </Button>
        )}
      </PageHead>

      <Alert>{error}</Alert>
      <StoreAlerts />

      <div className="mb-4 flex flex-wrap items-center gap-3">
        <Input value={q} onChange={(e) => setQ(e.target.value)} placeholder="Order, name, phone or goods" aria-label="Search alerts" className="w-full sm:w-[300px]" />
        <div className="flex flex-wrap gap-1.5" role="group" aria-label="Show">
          {KINDS.map(([key, word]) => {
            const count = all.filter((n) => fits(n, key)).length;
            if (!count && key !== 'all' && key !== kind) return null;
            const on = key === kind;
            return (
              <button
                key={key}
                type="button"
                aria-pressed={on}
                onClick={() => setKind(key)}
                className={cn(
                  'rounded-full border px-3.5 py-2 text-[12.5px] font-semibold transition-[transform,background-color] duration-150 ease-out active:scale-[.97]',
                  on ? 'border-ink bg-ink text-surface' : key === 'todo' ? 'border-transparent bg-warn-bg text-warn' : 'border-line bg-surface text-ink-2 hover:border-line-firm'
                )}
              >
                {word} <span className="tnum opacity-70">{count}</span>
              </button>
            );
          })}
        </div>
      </div>

      {rows.length > 0 && (
        <div className="mb-3 flex min-h-9 flex-wrap items-center justify-between gap-3 px-1">
          <label className="flex cursor-pointer items-center gap-2.5 text-[12.5px] text-ink-2">
            <input
              type="checkbox"
              className="size-4 cursor-pointer accent-[rgb(var(--brand))]"
              checked={chosen.length === rows.length}
              onChange={(e) => setPicked(e.target.checked ? new Set(rows.map((n) => n.id)) : new Set())}
            />
            {chosen.length ? `${chosen.length} chosen` : 'Choose all'}
          </label>
          {chosen.length > 0
            ? <Button size="sm" variant="danger" disabled={busy} onClick={() => remove({ ids: chosen })}>Delete {chosen.length}</Button>
            : <span className="text-[12.5px] text-ink-muted">{unread > 0 ? `${unread} new` : 'You have seen them all'}</span>}
        </div>
      )}

      {rows.length === 0 ? (
        <Card><Empty title={all.length ? 'Nothing found' : 'Nothing yet'}>{all.length ? 'Try another word, or press All.' : 'New orders and payments show here.'}</Empty></Card>
      ) : groupByDay(rows).map(([day, items]) => (
        <section key={day} className="mb-6">
          <h2 className="mb-2 px-1 font-display text-[15px] text-ink">{day}</h2>
          <Card>
            <ul className="divide-y divide-line">
              {items.map((n) => (
                <li key={n.id} className={cn('px-5 py-4', !n.read && 'shadow-[inset_4px_0_0_rgb(var(--brand))]', picked.has(n.id) && 'bg-brand-soft')}>
                  <AlertRow n={n} role={role} busy={busy} onRemove={() => remove({ ids: [n.id] })}>
                    <input
                      type="checkbox"
                      aria-label={`Choose ${n.title}`}
                      className="mt-3.5 size-4 shrink-0 cursor-pointer accent-[rgb(var(--brand))]"
                      checked={picked.has(n.id)}
                      onChange={(e) => setPicked((p) => { const x = new Set(p); if (e.target.checked) x.add(n.id); else x.delete(n.id); return x; })}
                    />
                  </AlertRow>
                </li>
              ))}
            </ul>
          </Card>
        </section>
      ))}
      <p className="text-[12.5px] text-ink-muted">Deleting an alert only takes it off your list. History keeps everything.</p>
    </>
  );
}
