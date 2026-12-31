'use client';

import { Suspense, useCallback, useEffect, useState } from 'react';
import { useSearchParams } from 'next/navigation';
import { api, peek } from '@/lib/api';
import { orderedBy } from '@/components/People';
import { money, time, statusLabel, list } from '@/lib/format';
import { openOrder } from '@/components/OrderModal';
import {
  Alert, Button, Card, Empty, Input, Loading, Modal, PageHead, Segmented,
  StatusChip, LoadFailed } from '@/components/ui';
import { confirmAction } from '@/components/Confirm';

const STATUSES = [
  ['all', 'All'],
  ['pending_payment', 'At Accounts'],
  ['paid', 'At Accounts'],
  ['payment_verified', 'At Store'],
  ['released', 'Completed'],
  ['cancelled', 'Cancelled'],
  ['rejected', 'Rejected'],
];

/**
 * Every order in the shop, filterable, with a way into each one.
 *
 * The Suspense wrapper is not decoration. `useSearchParams` has to sit
 * behind one, or Next renders the page once with no search params at
 * all on its way to the browser — and a link carrying `?status=paid`
 * lands on a screen that throws before it has drawn anything.
 */
export default function ManagerOrdersPage() {
  return (
    <Suspense fallback={<Loading>Loading orders…</Loading>}>
      <ManagerOrders />
    </Suspense>
  );
}

function ManagerOrders() {
  const params = useSearchParams();
  const [status, setStatus] = useState(() => {
    const asked = params?.get('status');
    // Only a filter this screen actually has. A link with a status
    // nobody recognises shows everything rather than nothing.
    return STATUSES.some(([v]) => v === asked) ? asked : 'all';
  });
  const [search, setSearch] = useState('');
  const [orders, setOrders] = useState(() => {
    const r = peek(`/api/orders?limit=100${status !== 'all' ? `&status=${status}` : ''}`);
    return r ? list(r.orders) : null;
  });
  const [error, setError] = useState('');
  const [picked, setPicked] = useState([]);
  const [note, setNote] = useState('');

  const toggle = (id) => setPicked((p) => (p.includes(id) ? p.filter((x) => x !== id) : [...p, id]));

  async function removeOrders(ids) {
    const chosen = list(orders).filter((o) => ids.includes(o.id));
    const one = ids.length === 1;
    const paid = chosen.some((o) => !['pending_payment', 'cancelled', 'rejected'].includes(o.status));
    const ok = await confirmAction({
      title: one ? `Delete order ${chosen[0]?.order_no || ''}?` : `Delete ${ids.length} orders?`,
      body: 'This cannot be undone.',
      points: [
        'Goods taken from stock go back to stock.',
        ...(paid ? ['Orders with money on them are kept.'] : []),
        'History keeps one line: who deleted it.',
      ],
      confirm: one ? 'Delete order' : `Delete ${ids.length}`,
    });
    if (!ok) return;
    try {
      const r = await api('/api/manager/orders/delete', { method: 'POST', body: { ids } });
      setPicked((p) => p.filter((x) => !ids.includes(x)));
      setNote((r.deleted === 1 ? 'Order deleted.' : `${r.deleted} orders deleted.`) + (r.kept ? ` ${r.why}.` : ''));
      setError('');
      load();
    } catch (e) {
      setError(/no route/i.test(e.message) ? 'Upload the new plugin first.' : e.message);
    }
  }

  const load = useCallback(async () => {
    try {
      const qs = new URLSearchParams({ limit: '100' });
      if (status !== 'all') qs.set('status', status);
      if (search.trim()) qs.set('search', search.trim());
      const r = await api(`/api/orders?${qs}`);
      // Always an array. A server that answers with something else —
      // an older plugin, a login page where JSON was expected — must
      // leave this screen saying "no orders", not throwing on .map and
      // taking the whole panel down with it.
      setOrders(list(r?.orders));
      setError('');
    } catch (e) {
      // On failure, keep what was on screen; the error says it is stale.
      setError(e.message);
    }
  }, [status, search]);

  // Typing filters as you go, but not on every keystroke — the server
  // does not need to hear about every letter of "cement".
  useEffect(() => {
    const t = setTimeout(load, 250);
    return () => clearTimeout(t);
  }, [load]);

  const [who, setWho] = useState(null); // customer key
  const TABS = [
    { value: 'all', label: 'All' },
    { value: 'pending_payment', label: 'At Accounts' },
    { value: 'payment_verified', label: 'At Store' },
    { value: 'released', label: 'Completed' },
    { value: 'cancelled', label: 'Cancelled' },
  ];

  return (
    <>
      <PageHead title="Orders" sub={orders ? `${byCustomer(orders).length} customers · ${orders.length} orders` : null} />

      <div className="mb-3 space-y-2">
        <div className="-mx-1 overflow-x-auto px-1 pb-1 [&_button]:whitespace-nowrap">
          <Segmented label="Show" value={status} onChange={setStatus} options={TABS} />
        </div>
        <Input
          type="search"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder="Customer or order number"
          className="w-full sm:w-[300px]"
        />
      </div>

      <Alert>{error}</Alert>
      {note && <Alert kind="ok" onDone={() => setNote('')}>{note}</Alert>}


      {!orders ? (
        <Card>{error ? <LoadFailed onRetry={load}>{error}</LoadFailed> : <Loading>Loading orders…</Loading>}</Card>
      ) : orders.length === 0 ? (
        <Card><Empty title="No orders here">Try another tab.</Empty></Card>
      ) : (
        <>
          {/* One line per customer. Tap: their orders. */}
          <Card>
            <ul className="divide-y divide-line">
              {byCustomer(orders).map((c) => {
                // A true summary of the customer's orders, not just "paid".
                const live = c.rows.filter((o) => o.status !== 'cancelled' && o.status !== 'rejected');
                const notPaid = c.rows.filter((o) => o.status === 'pending_payment' || o.status === 'paid').length;
                const atStore = c.rows.filter((o) => o.status === 'payment_verified').length;
                const givenOut = c.rows.filter((o) => o.status === 'released').length;
                const badge = notPaid > 0
                  ? { text: `${notPaid} not paid`, cls: 'bg-warn-bg text-warn' }
                  : atStore > 0
                    ? { text: `${atStore} to give out`, cls: 'bg-warn-bg text-warn' }
                    : live.length > 0 && givenOut === live.length
                      ? { text: 'All given out', cls: 'bg-ok-bg text-ok' }
                      : { text: 'All cancelled', cls: 'bg-bad-bg text-bad' };
                return (
                  <li key={c.key}>
                    <button
                      type="button"
                      onClick={() => setWho(c.key)}
                      className="flex w-full items-center gap-3 px-4 py-3 text-left transition-colors hover:bg-surface-2"
                    >
                      <span className="grid size-9 shrink-0 place-items-center rounded-full bg-brand-soft text-[13px] font-bold text-ink">
                        {initials(c.name)}
                      </span>
                      <span className="min-w-0 flex-1">
                        <b className="block truncate text-[14px] text-ink">{c.name}</b>
                        <span className="tnum block truncate text-[13px] text-ink-muted">
                          {c.rows.length} {c.rows.length === 1 ? 'order' : 'orders'} · last {shortDay(c.rows[0].created_at)}
                        </span>
                      </span>
                      <span className="flex shrink-0 flex-col items-end gap-1">
                        <b className="tnum text-[14px] text-ink">{money(c.rows.reduce((n, o) => n + (Number(o.total) || 0), 0))}</b>
                        <span className={`rounded-full px-2 py-0.5 text-[12px] font-semibold ${badge.cls}`}>{badge.text}</span>
                      </span>
                      <span className="ah-run ml-1 hidden shrink-0 rounded-xl px-4 py-2.5 text-[13px] font-bold text-on-fill sm:inline-flex">Open</span>
                    </button>
                  </li>
                );
              })}
            </ul>
          </Card>

          {who && (() => {
            const c = byCustomer(orders).find((x) => x.key === who);
            if (!c) return null;
            const ids = c.rows.map((o) => o.id);
            const chosen = picked.filter((id) => ids.includes(id));
            return (
              <Modal
                wide
                title={c.name}
                description={`${c.rows.length} ${c.rows.length === 1 ? 'order' : 'orders'} · ${money(c.rows.reduce((n, o) => n + (Number(o.total) || 0), 0))}`}
                onClose={() => setWho(null)}
                footer={<>
                  {chosen.length > 0 && (
                    <Button variant="danger" className="mr-auto" onClick={() => removeOrders(chosen)}>
                      Delete {chosen.length}
                    </Button>
                  )}
                  <Button variant="outline" onClick={() => setWho(null)}>Close</Button>
                </>}
              >
                {byDay(c.rows).map(([label, rows]) => (
                  <section key={label} className="mb-3">
                    <h3 className="mb-1 px-1 text-[13px] text-ink">{label}</h3>
                    <ul className="divide-y divide-line rounded-xl border border-line">
                      {rows.map((o) => (
                        <li key={o.id} className="flex items-center">
                          <span className="pl-3">
                            <input type="checkbox" className="size-4 cursor-pointer accent-[rgb(var(--brand))]" checked={picked.includes(o.id)} onChange={() => toggle(o.id)} aria-label={`Choose ${o.order_no}`} />
                          </span>
                          <button
                            type="button"
                            onClick={() => openOrder(o.id)}
                            className="flex min-w-0 flex-1 items-center gap-3 px-3 py-2.5 text-left transition-colors hover:bg-surface-2"
                          >
                            <span className="min-w-0 flex-1">
                              <b className="tnum block text-[13px] text-ink">{o.order_no}</b>
                              <span className="tnum block text-[13px] text-ink-muted">
                                {o.item_count} {Number(o.item_count) === 1 ? 'item' : 'items'} · {time(o.created_at)}
                                {orderedBy(o) && <span className="block font-semibold text-brand-dark">Ordered by {orderedBy(o)}</span>}
                              </span>
                            </span>
                            <span className="flex shrink-0 flex-col items-end gap-1">
                              <b className="tnum text-[13px] text-ink">{money(o.total)}</b>
                              <StatusChip status={o.status}>{statusLabel(o.status)}</StatusChip>
                            </span>
                          </button>
                        </li>
                      ))}
                    </ul>
                  </section>
                ))}
              </Modal>
            );
          })()}
        </>
      )}
    </>
  );
}

const local = (d) => d.toLocaleDateString('en-CA');
function dayName(stamp) {
  const day = String(stamp || '').slice(0, 10);
  const d = new Date();
  if (day === local(d)) return 'Today';
  d.setDate(d.getDate() - 1);
  if (day === local(d)) return 'Yesterday';
  return new Date(`${day}T12:00:00`).toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' });
}
function byDay(rows) {
  const out = [];
  for (const o of rows) {
    const label = dayName(o.created_at);
    const last = out[out.length - 1];
    if (last && last[0] === label) last[1].push(o);
    else out.push([label, [o]]);
  }
  return out;
}

/** One group per customer, newest order first. */
function byCustomer(rows) {
  const m = new Map();
  for (const o of rows) {
    const name = o.company_name || o.ordered_by_name || 'Walk-in customer';
    const key = o.customer_id ? `c${o.customer_id}` : `n${name}`;
    if (!m.has(key)) m.set(key, { key, name, rows: [] });
    m.get(key).rows.push(o);
  }
  return [...m.values()];
}
function initials(name) {
  return String(name).trim().split(/\s+/).slice(0, 2).map((w) => w[0] || '').join('').toUpperCase() || '?';
}
function shortDay(stamp) {
  const label = dayName(stamp);
  if (label === 'Today' || label === 'Yesterday') return `${label.toLowerCase()} ${time(stamp)}`;
  return new Date(`${String(stamp).slice(0, 10)}T12:00:00`).toLocaleDateString('en-GB', { day: 'numeric', month: 'short' });
}
