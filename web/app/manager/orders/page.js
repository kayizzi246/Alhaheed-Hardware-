'use client';

import { Suspense, useCallback, useEffect, useState } from 'react';
import Link from 'next/link';
import { useSearchParams } from 'next/navigation';
import { api, peek } from '@/lib/api';
import { money, dateTime, statusLabel, methodLabel, list } from '@/lib/format';
import { ordered } from '@/components/OrderLine';
import {
  Alert, Button, Card, Empty, Input, Loading, Modal, PageHead, Select,
  StatusChip, Table, TableWrap, Td, Th, Tr, LoadFailed } from '@/components/ui';
import { confirmAction } from '@/components/Confirm';
import { DataTable } from '@/components/DataTable';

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
  const [openId, setOpenId] = useState(null);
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
      setOpenId(null);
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

  return (
    <>
      <PageHead title="All orders" sub={orders ? `${orders.length} shown` : null}>
        <Select value={status} onChange={(e) => setStatus(e.target.value)} className="w-[170px]">
          {STATUSES.map(([v, l]) => <option key={v} value={v}>{l}</option>)}
        </Select>
        <Input
          type="search"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          placeholder="Order no, customer or company"
          className="w-[260px]"
        />
      </PageHead>

      <Alert>{error}</Alert>
      {note && <Alert kind="ok" onDone={() => setNote("")}>{note}</Alert>}

      {picked.length > 0 && (
        <div className="mb-3 flex flex-wrap items-center gap-3 rounded-xl border border-line bg-surface px-4 py-2.5">
          <span className="text-[13.5px] font-semibold text-ink">{picked.length} chosen</span>
          <Button variant="outline" size="sm" onClick={() => setPicked([])}>Clear</Button>
          <Button variant="danger" size="sm" className="ml-auto" onClick={() => removeOrders(picked)}>
            Delete {picked.length === 1 ? 'order' : `${picked.length} orders`}
          </Button>
        </div>
      )}

      <Card>
        {!orders ? (
          error ? <LoadFailed onRetry={load}>{error}</LoadFailed> : <Loading>Loading orders…</Loading>
        ) : orders.length === 0 ? (
          <Empty title="No orders match">
            Try a different status, or clear the search box.
          </Empty>
        ) : (
          <>
          {/* On a phone: one tap-able row per order, everything that
              matters in view, no sideways scrolling to find "Open". */}
          <ul className="divide-y divide-line md:hidden">
            <li className="flex items-center gap-3 bg-surface-2 px-4 py-2 text-[12.5px] font-semibold text-ink-2">
              <input type="checkbox" className="size-5 cursor-pointer accent-[rgb(var(--brand))]" checked={allPicked} onChange={pickAll} aria-label="Choose all" />
              Choose all
            </li>
            {orders.map((o) => (
              <li key={o.id} className="flex items-start">
                <span className="pl-4 pt-3.5">
                  <input type="checkbox" className="size-5 cursor-pointer accent-[rgb(var(--brand))]" checked={picked.includes(o.id)} onChange={() => toggle(o.id)} aria-label={`Choose ${o.order_no}`} />
                </span>
                <button
                  type="button"
                  onClick={() => setOpenId(o.id)}
                  className="block min-w-0 flex-1 px-3 py-3 pr-4 text-left active:bg-surface-2"
                >
                  <span className="flex items-baseline justify-between gap-3">
                    <span className="tnum text-[13.5px] font-bold text-ink">{o.order_no}</span>
                    <span className="tnum text-[13.5px] font-bold text-ink">{money(o.total)}</span>
                  </span>
                  <span className="mt-1 flex items-center justify-between gap-3">
                    <span className="min-w-0 truncate text-[13px] text-ink-2">{o.company_name || o.ordered_by_name}</span>
                    <StatusChip status={o.status}>{statusLabel(o.status)}</StatusChip>
                  </span>
                  <span className="tnum mt-1 block text-[12.5px] text-ink-muted">
                    {o.item_count} {o.item_count === 1 ? 'item' : 'items'} · {dateTime(o.created_at)}
                  </span>
                </button>
              </li>
            ))}
          </ul>
          {/* On a computer: tap a heading to sort; 25 a page. */}
          <DataTable
            className="hidden md:block"
            data={orders}
            onRow={(o) => setOpenId(o.id)}
            columns={[
              {
                id: "pick",
                header: <input type="checkbox" className="size-4 cursor-pointer accent-[rgb(var(--brand))]" checked={allPicked} onChange={pickAll} aria-label="Choose all" />,
                headClassName: "w-10",
                cell: (o) => (
                  <span onClick={(e) => e.stopPropagation()}>
                    <input type="checkbox" className="size-4 cursor-pointer accent-[rgb(var(--brand))]" checked={picked.includes(o.id)} onChange={() => toggle(o.id)} aria-label={`Choose ${o.order_no}`} />
                  </span>
                ),
              },
              { id: "no", header: "Order", sort: (o) => o.id, className: "tnum font-bold text-ink", cell: (o) => o.order_no },
              { id: "who", header: "Customer", sort: (o) => (o.company_name || o.ordered_by_name || "").toLowerCase(), className: "font-medium text-ink", cell: (o) => o.company_name || o.ordered_by_name },
              { id: "status", header: "Status", sort: (o) => statusLabel(o.status), cell: (o) => <StatusChip status={o.status}>{statusLabel(o.status)}</StatusChip> },
              { id: "items", header: "Items", num: true, sort: (o) => Number(o.item_count) || 0, cell: (o) => o.item_count },
              { id: "total", header: "Total", num: true, sort: (o) => Number(o.total) || 0, className: "font-semibold text-ink", cell: (o) => money(o.total) },
              { id: "placed", header: "Placed", sort: (o) => o.created_at || "", className: "tnum whitespace-nowrap text-ink-muted", cell: (o) => dateTime(o.created_at) },
              {
                id: "open", header: "", className: "text-right",
                cell: (o) => (
                  <Button variant="outline" size="sm" onClick={(e) => { e.stopPropagation(); setOpenId(o.id); }}>Open</Button>
                ),
              },
            ]}
          />
          </>
        )}
      </Card>

      {openId && (
        <OrderDialog id={openId} onClose={() => setOpenId(null)} onChanged={load} onDelete={() => removeOrders([openId])} />
      )}
    </>
  );
}

/**
 * One order, over the list rather than instead of it.
 *
 * The detail used to be its own page, which meant going back to find
 * where you were in a list of a hundred — losing the scroll position,
 * the filter and the search each time. A manager checking three orders
 * in a row was navigating six times.
 *
 * The page still exists and still works: a link to an order from the
 * alerts panel or the audit trail has to land somewhere.
 */
function OrderDialog({ id, onClose, onChanged, onDelete }) {
  const [order, setOrder] = useState(null);
  const [error, setError] = useState('');

  useEffect(() => {
    let alive = true;
    api(`/api/orders/${id}`)
      .then((r) => { if (alive) setOrder(r.order); })
      .catch((e) => { if (alive) setError(e.message); });
    return () => { alive = false; };
  }, [id]);

  const items = list(order?.items);

  return (
    <Modal
      title={order ? `Order ${order.order_no}` : 'Order'}
      description={order ? `${order.company_name || order.ordered_by_name} · ${dateTime(order.created_at)}` : null}
      onClose={onClose}
      footer={
        <>
          {order && onDelete && (
            <Button variant="danger" className="mr-auto" onClick={onDelete}>Delete</Button>
          )}
          <Button variant="outline" onClick={onClose}>Close</Button>
          {order && (
            <Button asChild>
              <Link href={`/manager/orders/${order.id}`}>Open the full record</Link>
            </Button>
          )}
        </>
      }
    >
      {error && <Alert>{error}</Alert>}
      {!order && !error && <Loading>Fetching the order…</Loading>}

      {order && (
        <div className="space-y-4">
          <div className="flex flex-wrap items-center gap-3">
            <StatusChip status={order.status}>{statusLabel(order.status)}</StatusChip>
            <span className="text-[12.5px] text-ink-muted">
              {order.fulfilment === 'delivery' ? 'For delivery' : 'For collection'}
              {order.ordered_by_phone ? ` · ${order.ordered_by_phone}` : ''}
            </span>
            <span className="tnum ml-auto font-display text-[17px] font-extrabold text-ink">
              {money(order.total)}
            </span>
          </div>

          {items.length > 0 && (
            <TableWrap className="rounded-sm border border-line">
              <Table className="text-[12.5px]">
                <thead>
                  <tr><Th>Item</Th><Th num>Qty</Th><Th num>Total</Th></tr>
                </thead>
                <tbody>
                  {items.map((i) => (
                    <Tr key={i.id}>
                      <Td>
                        <span className="text-ink">{i.product_name}</span>
                        {i.code && <span className="tnum ml-2 text-ink-muted">{i.code}</span>}
                      </Td>
                      <Td num>
                        {Number(ordered(i))} {i.unit}
                        {Number(i.qty_not_given) > 0 && <span className="block text-[12px] font-semibold text-warn">Not given {Number(i.qty_not_given)}</span>}
                      </Td>
                      <Td num className="font-semibold text-ink">{money(i.line_total)}</Td>
                    </Tr>
                  ))}
                </tbody>
              </Table>
            </TableWrap>
          )}

          {order.delivery_address && (
            <p className="rounded-sm border border-line bg-surface-2 px-3.5 py-2.5 text-[12.5px]">
              <span className="font-semibold text-ink">Deliver to:</span>{' '}
              <span className="text-ink-2">{order.delivery_address}</span>
            </p>
          )}

          {order.collector && (
            <p className="rounded-lg border border-info/25 bg-info-bg px-3.5 py-2.5 text-[13px]">
              <span className="font-semibold text-ink">Their delivery man:</span>{' '}
              <span className="text-ink-2">
                {order.collector.name} · {order.collector.phone} · {order.collector.vehicle} <b className="text-ink">{order.collector.plate}</b>
              </span>
            </p>
          )}

          {order.payment && (
            <p className="text-[12.5px] text-ink-muted">
              <span className="font-semibold text-ink">{order.payment.receipt_no}</span>
              {' · '}{methodLabel(order.payment.method)}
              {' · '}taken by {order.payment.cashier_name}
              {order.payment.verified === 1 && <span className="text-ok"> · checked</span>}
              {order.payment.verified === -1 && <span className="text-bad"> · sent back</span>}
            </p>
          )}
        </div>
      )}
    </Modal>
  );
}
