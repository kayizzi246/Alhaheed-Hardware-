'use client';

import { Suspense, useCallback, useEffect, useState } from 'react';
import { useSearchParams } from 'next/navigation';
import { api, peek } from '@/lib/api';
import { money, time, statusLabel, list } from '@/lib/format';
import { openOrder } from '@/components/OrderModal';
import {
  Alert, Button, Card, Empty, Input, Loading, PageHead, Segmented,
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
  const allPicked = !!orders?.length && orders.every((o) => picked.includes(o.id));
  const pickAll = () => setPicked(allPicked ? [] : list(orders).map((o) => o.id));

  async function removeOrders(ids) {
    const chosen = list(orders).filter((o) => ids.includes(o.id));
    const one = ids.length === 1;
    const paid = chosen.some((o) => !['pending_payment', 'cancelled', 'rejected'].includes(o.status));
    const ok = await confirmAction({
      title: one ? `Delete order ${chosen[0]?.order_no || ''}?` : `Delete ${ids.length} orders?`,
      body: 'It goes from everywhere. You cannot get it back.',
      points: [
        'Goods taken from stock go back to stock.',
        ...(paid ? ['Orders with money on them (paid or on a loan) are kept, so the books stay right.'] : []),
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
      setError(/no route/i.test(e.message) ? 'Deleting orders needs the new update. Upload the zip to the website first.' : e.message);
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

  const TABS = [
    { value: 'all', label: 'All' },
    { value: 'pending_payment', label: 'At Accounts' },
    { value: 'payment_verified', label: 'At Store' },
    { value: 'released', label: 'Completed' },
    { value: 'cancelled', label: 'Cancelled' },
  ];

  return (
    <>
      <PageHead title="Orders" sub={orders ? `${orders.length} shown` : null} />

      <div className="mb-3 space-y-2">
        <div className="-mx-1 overflow-x-auto px-1 pb-1 [&_button]:whitespace-nowrap">
          <Segmented label="Show" value={status} onChange={setStatus} options={TABS} />
        </div>
        <Input
          type="search"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder="Order number or customer"
          className="w-full sm:w-[300px]"
        />
      </div>

      <Alert>{error}</Alert>
      {note && <Alert kind="ok" onDone={() => setNote('')}>{note}</Alert>}

      {picked.length > 0 && (
        <div className="mb-3 flex flex-wrap items-center gap-3 rounded-xl border border-line bg-surface px-4 py-2.5">
          <span className="text-[13px] font-semibold text-ink">{picked.length} chosen</span>
          <Button variant="outline" size="sm" onClick={() => setPicked([])}>Clear</Button>
          <Button variant="danger" size="sm" className="ml-auto" onClick={() => removeOrders(picked)}>
            Delete {picked.length === 1 ? 'order' : `${picked.length} orders`}
          </Button>
        </div>
      )}

      {!orders ? (
        <Card>{error ? <LoadFailed onRetry={load}>{error}</LoadFailed> : <Loading>Loading orders…</Loading>}</Card>
      ) : orders.length === 0 ? (
        <Card><Empty title="No orders here">Try another tab, or clear the search box.</Empty></Card>
      ) : (
        <>
          <label className="mb-2 flex w-fit cursor-pointer items-center gap-2 px-1 text-[12.5px] text-ink-muted">
            <input type="checkbox" className="size-4 cursor-pointer accent-[rgb(var(--brand))]" checked={allPicked} onChange={pickAll} />
            Choose all
          </label>
          {byDay(orders).map(([label, rows]) => (
            <section key={label} className="mb-4">
              <div className="mb-1.5 flex items-baseline justify-between px-1">
                <h2 className="text-[14.5px] text-ink">{label}</h2>
                <span className="tnum text-[12.5px] text-ink-muted">{rows.length} · {money(rows.reduce((n, o) => n + (Number(o.total) || 0), 0))}</span>
              </div>
              <Card>
                <ul className="divide-y divide-line">
                  {rows.map((o) => (
                    <li key={o.id} className="flex items-center">
                      <span className="pl-4">
                        <input type="checkbox" className="size-4 cursor-pointer accent-[rgb(var(--brand))]" checked={picked.includes(o.id)} onChange={() => toggle(o.id)} aria-label={`Choose ${o.order_no}`} />
                      </span>
                      <button
                        type="button"
                        onClick={() => openOrder(o.id)}
                        className="flex min-w-0 flex-1 items-center gap-3 px-3 py-3 text-left transition-colors hover:bg-surface-2"
                      >
                        <span className="min-w-0 flex-1">
                          <b className="block truncate text-[14.5px] text-ink">{o.company_name || o.ordered_by_name || 'Walk-in customer'}</b>
                          <span className="tnum block truncate text-[12.5px] text-ink-muted">
                            {o.order_no} · {o.item_count} {Number(o.item_count) === 1 ? 'item' : 'items'} · {time(o.created_at)}
                          </span>
                        </span>
                        <span className="flex shrink-0 flex-col items-end gap-1">
                          <b className="tnum text-[14.5px] text-ink">{money(o.total)}</b>
                          <StatusChip status={o.status}>{statusLabel(o.status)}</StatusChip>
                        </span>
                      </button>
                    </li>
                  ))}
                </ul>
              </Card>
            </section>
          ))}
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
