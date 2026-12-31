'use client';

import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { PosShelf, PosTicket } from '@/components/Pos';
import { CreditAccount } from '@/components/Credit';
import { api, getUser, peek } from '@/lib/api';
import { money, list, dateTime, statusLabel } from '@/lib/format';
import { cn } from '@/lib/cn';
import { DataTable } from '@/components/DataTable';
import {
  Alert, Button, Card, Checkbox, Chip, Empty, Field, Input, Loading, Modal, PageHead,
  Segmented, Stat, Stats, StatusChip, Table, TableWrap, Td, Textarea, Th, Tr, LoadFailed } from '@/components/ui';
import { Icon } from '@/components/icons';
import People, { EditCustomer, orderedBy } from '@/components/People';
import ReceivePayment from '@/components/ReceivePayment';
import DateInput from '@/components/DateInput';
import SaleBlocked from '@/components/SaleBlocked';

const ACCOUNT_LABEL = (c) => {
  if (c.accountType === 'company_owner') return 'Company owner';
  if (c.accountType === 'company_staff') {
    return `Company staff${c.staffRole ? ` · ${c.staffRole}` : ''}`;
  }
  return 'Individual';
};

const HOW = [
  { value: 'pickup', label: 'They take it now' },
  { value: 'delivery', label: 'We deliver' },
];

/**
 * Who buys here, and how much of it.
 *
 * The cashier and the manager see the same list. Adding somebody who
 * has walked in works like the till: their name and number, then what
 * they are buying, then the money. Tapping a customer shows everything
 * they have ever bought, and starts a new sale for them.
 */
export default function Customers({ canAdd = false, from = '/api/customers', canDelete = false }) {
  const [customers, setCustomers] = useState(() => {
    const r = peek(from);
    return r ? list(r.customers) : null;
  });
  const [q, setQ] = useState('');
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');
  const [adding, setAdding] = useState(false);  // false | { phone?, customer? }
  const [viewing, setViewing] = useState(null); // a customer row
  const [viewAt, setViewAt] = useState('summary'); // where their window opens: summary | sales | edit
  const manager = getUser()?.role === 'manager';
  const show = (c, at = 'summary') => { setViewAt(at); setViewing(c); };
  const [paying, setPaying] = useState(null);   // { order, customer }
  const [fresh, setFresh] = useState(null);
  const [picked, setPicked] = useState(() => new Set());
  const [deleting, setDeleting] = useState(false);
  const [where, setWhere] = useState('all');    // all | shop | app
  const [walkIns, setWalkIns] = useState(() => peek(from)?.walkIns || null);
  const [nameless, setNameless] = useState(false);

  const load = useCallback(async () => {
    try {
      const qs = q.trim() ? `?q=${encodeURIComponent(q.trim())}` : '';
      const r = await api(`${from}${qs}`);
      setCustomers(list(r.customers));
      setWalkIns(r.walkIns || null);
      setError('');
    } catch (e) {
      // On failure, keep what was on screen; the error says it is stale.
      setError(e.message);
    }
  }, [q, from]);

  useEffect(() => {
    const t = setTimeout(load, 250);
    return () => clearTimeout(t);
  }, [load]);

  // Not named `list` — that is the imported helper, and shadowing it
  // here makes every call to it in this file throw.
  const all = customers || [];
  const inShop = (c) => (c.shopOrders || 0) > 0 || c.source === 'counter';
  const onApp = (c) => (c.orderCount || 0) > (c.shopOrders || 0) || ((c.orderCount || 0) === 0 && c.source !== 'counter');
  const rows = where === 'shop' ? all.filter(inShop) : where === 'app' ? all.filter(onApp) : all;
  const shopBuyers = all.filter(inShop).length;
  const shopSpent = all.reduce((s, c) => s + (c.shopSpent || 0), 0) + (walkIns?.spent || 0);
  const spent = all.reduce((s, c) => s + (c.totalSpent || 0), 0) + (walkIns?.spent || 0);

  // A number typed into the search that matches nobody is very likely
  // the person standing at the counter. Offer to add them with it.
  const typedPhone = /\d{6,}/.test(q.replace(/\D/g, '')) ? q.trim() : '';

  function afterSale(customer, text) {
    setQ('');
    setFresh(customer.id);
    setNotice(text);
    load();
  }

  return (
    <>
      <PageHead title="Customers">
        <Input
          type="search"
          value={q}
          onChange={(e) => setQ(e.target.value)}
          placeholder="Name, phone or email"
          className="w-full sm:w-[260px]"
        />
        {canAdd && <Button onClick={() => setAdding({})}>Add customer</Button>}
      </PageHead>

      <Alert>{error}</Alert>
      <Alert kind="ok" onDone={() => setNotice('')}>{notice}</Alert>

      <Stats>
        <Stat label="Customers" value={all.length} icon={Icon.people()} />
        <Stat label="Buy in the shop" value={shopBuyers} icon={Icon.user()} tone="neutral" />
        <Stat label="Spent in the shop" value={money(shopSpent)} icon={Icon.cash()} tone="ok" />
        <Stat label="Spent with the shop" value={money(spent)} tone="ok" icon={Icon.cash()} />
      </Stats>

      <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
        <Segmented
          label="Where they buy"
          value={where}
          onChange={setWhere}
          options={[
            { value: 'all', label: 'Everyone' },
            { value: 'shop', label: 'Buy in the shop' },
            { value: 'app', label: 'Buy on the app' },
          ]}
        />
        {walkIns && walkIns.sales > 0 && where !== 'app' && (
          <button
            type="button"
            onClick={() => setNameless(true)}
            className="inline-flex items-center gap-2 rounded-sm border border-line bg-surface px-3 py-2 text-left text-[13px] text-ink hover:bg-surface-2"
          >
            <span className="font-semibold">Walk-ins who gave no name</span>
            <span className="tnum text-ink-muted">{walkIns.sales} {walkIns.sales === 1 ? 'sale' : 'sales'} · {money(walkIns.spent)}</span>
            <span aria-hidden="true" className="text-ink-muted">›</span>
          </button>
        )}
      </div>

      <Card>
        {!customers ? (
          error ? <LoadFailed onRetry={load}>{error}</LoadFailed> : <Loading>Loading…</Loading>
        ) : rows.length === 0 ? (
          <Empty
            title={q ? 'Nobody matches' : where === 'shop' ? 'Nobody has bought in the shop yet' : where === 'app' ? 'Nobody has bought on the app yet' : 'No customers yet'}
            action={
              canAdd ? (
                <Button onClick={() => setAdding(typedPhone ? { phone: typedPhone } : {})}>
                  {typedPhone ? `Add a customer with ${typedPhone}` : 'Add customer'}
                </Button>
              ) : null
            }
          >
            {q ? 'Try a different name or number.' : 'Customers show here when they order.'}
          </Empty>
        ) : (
          <TableWrap>
            {canDelete && picked.size > 0 && (
              <div className="flex flex-wrap items-center gap-3 border-b border-line bg-surface-2 px-4 py-2.5 text-[13px] sm:px-4">
                <span className="font-semibold text-ink">{picked.size} selected</span>
                <Button size="sm" variant="danger" onClick={() => setDeleting(true)}>Delete {picked.size}</Button>
                <button type="button" onClick={() => setPicked(new Set())} className="font-semibold text-ink-muted hover:text-ink">Clear</button>
              </div>
            )}
            {/* Tap a heading to sort; 25 a page. A new customer stays on top. */}
            <DataTable
              data={rows.slice().sort((a, b) => (fresh === b.id) - (fresh === a.id) || (b.totalSpent || 0) - (a.totalSpent || 0))}
              onRow={(c) => show(c)}
              rowClassName={(c) => cn(fresh === c.id && 'bg-brand-soft/60', picked.has(c.id) && 'bg-brand-soft/40')}
              columns={[
                ...(canDelete ? [{
                  id: 'pick',
                  headClassName: 'w-10',
                  header: (
                    <input
                      type="checkbox"
                      aria-label="Select every customer shown"
                      className="size-4 cursor-pointer accent-[rgb(var(--brand))]"
                      checked={rows.length > 0 && rows.every((c) => picked.has(c.id))}
                      onChange={(e) => setPicked(e.target.checked ? new Set(rows.map((c) => c.id)) : new Set())}
                    />
                  ),
                  cell: (c) => (
                    <span onClick={(e) => e.stopPropagation()}>
                      <input
                        type="checkbox"
                        aria-label={`Select ${c.fullName}`}
                        className="size-4 cursor-pointer accent-[rgb(var(--brand))]"
                        checked={picked.has(c.id)}
                        onChange={(e) => setPicked((p) => { const n = new Set(p); if (e.target.checked) n.add(c.id); else n.delete(c.id); return n; })}
                      />
                    </span>
                  ),
                }] : []),
                {
                  id: 'name', header: 'Name', sort: (c) => (c.fullName || '').toLowerCase(),
                  cell: (c) => (
                    <>
                      <button
                        type="button"
                        onClick={(e) => { e.stopPropagation(); show(c); }}
                        className="text-left font-semibold text-ink hover:text-brand hover:underline"
                      >
                        {c.fullName}
                      </button>
                      {c.companyName && <span className="block text-[13px] text-ink-muted">{c.companyName}</span>}
                    </>
                  ),
                },
                { id: 'phone', header: 'Phone', className: 'tnum whitespace-nowrap', cell: (c) => (
                  <>
                    {c.phone || ''}
                    {list(c.people).length > 0 && <span className="block text-[13px] text-ink-muted">+ {list(c.people).length} can order</span>}
                  </>
                ) },
                {
                  id: 'buys', header: 'Buys', className: 'text-ink-muted',
                  cell: (c) => (
                    <>
                      <span className="flex flex-wrap gap-1">
                        {inShop(c) && <Chip tone="info">In the shop</Chip>}
                        {(c.orderCount || 0) > (c.shopOrders || 0) && <Chip tone="grey">On the app</Chip>}
                      </span>
                      <span className="mt-0.5 block text-[13px]">
                        {ACCOUNT_LABEL(c)}
                        {c.source === 'counter' && c.addedBy ? ` · added by ${c.addedBy}` : ''}
                      </span>
                    </>
                  ),
                },
                { id: 'orders', header: 'Orders', num: true, sort: (c) => c.orderCount || 0, cell: (c) => c.orderCount },
                {
                  id: 'shop', header: 'In the shop', num: true, className: 'whitespace-nowrap', sort: (c) => c.shopSpent || 0,
                  cell: (c) => (c.shopSpent ? money(c.shopSpent) : <span className="text-ink-muted">none</span>),
                },
                { id: 'spent', header: 'Total spent', num: true, className: 'whitespace-nowrap font-semibold text-ink', sort: (c) => c.totalSpent || 0, cell: (c) => money(c.totalSpent || 0) },
                {
                  id: 'last', header: 'Last bought', className: 'tnum whitespace-nowrap text-ink-muted', sort: (c) => c.lastBought || undefined,
                  cell: (c) => (c.lastBought ? dateTime(c.lastBought) : 'not yet'),
                },
                {
                  id: 'status', header: 'Status', sort: (c) => c.status,
                  cell: (c) => <Chip tone={c.status === 'active' ? 'good' : 'grey'}>{c.status === 'active' ? 'Active' : 'Stopped'}</Chip>,
                },
                {
                  id: 'do', header: <span className="sr-only">Buttons</span>,
                  // Pinned to the right, so the buttons show however wide the table is.
                  headClassName: 'sticky right-0 z-[1]', className: 'sticky right-0 z-[1] w-px whitespace-nowrap border-l border-line bg-surface',
                  cell: (c) => (
                    <span className="flex flex-col gap-1.5" onClick={(e) => e.stopPropagation()}>
                      {manager && <Button size="sm" variant="outline" aria-label={`Edit ${c.fullName}`} onClick={() => show(c, 'edit')}>Edit</Button>}
                      <Button size="sm" variant="outline" aria-label={`Orders of ${c.fullName}`} onClick={() => show(c, 'sales')}>Open orders</Button>
                    </span>
                  ),
                },
              ]}
            />
          </TableWrap>
        )}
      </Card>

      {adding && (
        <CounterSale
          start={adding}
          onClose={() => setAdding(false)}
          onAdded={(c, smsSent, existed) => {
            setAdding(false);
            afterSale(
              c,
              existed
                ? `${c.fullName} is already a customer. They are shown below.`
                : `${c.fullName} added.${smsSent === true ? ' They have been texted a welcome.' : smsSent === false ? ' The welcome text did not send.' : ''}`
            );
          }}
          onSold={(order, c) => {
            setAdding(false);
            setPaying({ order, customer: c });
          }}
        />
      )}

      {nameless && <NamelessSales onClose={() => setNameless(false)} />}

      {deleting && (
        <DeleteCustomers
          people={all.filter((c) => picked.has(c.id))}
          onClose={() => setDeleting(false)}
          onDone={(msg) => { setDeleting(false); setPicked(new Set()); setNotice(msg); load(); }}
        />
      )}

      {viewing && (
        <CustomerHistory
          customer={viewing}
          openAt={viewAt}
          canSell={canAdd}
          onChanged={load}
          onClose={() => setViewing(null)}
          onSell={(c) => { setViewing(null); setAdding({ customer: c }); }}
        />
      )}

      {paying && (
        <ReceivePayment
          order={paying.order}
          onClose={() => {
            // Closed without paying: the sale is kept and waits in the
            // payment queue, never silently thrown away.
            afterSale(paying.customer, `Sale ${paying.order.order_no} for ${paying.customer.fullName} is saved. It is waiting in the order queue.`);
            setPaying(null);
          }}
          onDone={(receiptNo, more) => {
            afterSale(paying.customer, more?.waiting
              ? `${paying.order.order_no} is waiting for the owner. It stays in Orders until they answer.`
              : `${paying.customer.fullName} paid. Receipt ${receiptNo} is issued for ${paying.order.order_no}.`);
            setPaying(null);
          }}
        />
      )}
    </>
  );
}

/**
 * Somebody at the counter, and what they are buying.
 *
 * Works like the till. For a new customer: name and number first, then
 * tap the items they are taking, then the money. Leave the basket empty
 * to only put them on the list. Opened for a customer already on the
 * list, it is just the basket.
 *
 * The number is the customer, so a number already on the list brings
 * that customer up instead of making a second one, and the sale goes
 * to them.
 */
function CounterSale({ start, onClose, onAdded, onSold }) {
  const known = start.customer || null;
  const [form, setForm] = useState({
    fullName: '',
    phone: start.phone || '',
    email: '',
    address: '',
    notes: '',
    welcome: true,
  });
  const [products, setProducts] = useState(() => {
    const r = peek('/api/products');
    return r ? list(r.products) : null;
  });
  const [loadError, setLoadError] = useState('');
  const [q, setQ] = useState('');
  const [basket, setBasket] = useState([]); // [{ product, qty }]
  const [how, setHow] = useState('pickup');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [existing, setExisting] = useState(null);
  const [more, setMore] = useState(false);
  const [blocked, setBlocked] = useState(null);
  // Once the customer is saved, a retry sells to them rather than adding them twice.
  const made = useRef(null);
  const search = useRef(null);
  const set = (k) => (e) => setForm((f) => ({ ...f, [k]: e.target.value }));

  useEffect(() => {
    api('/api/products')
      .then((r) => { setProducts(list(r.products)); setLoadError(''); })
      .catch((e) => setLoadError(e.message));
  }, []);

  useEffect(() => { if (known) search.current?.focus(); }, [known]);

  const shown = useMemo(() => {
    const all = (products || []).filter((p) => p.status !== 'retired');
    const words = q.trim().toLowerCase().split(/\s+/).filter(Boolean);
    const hits = words.length
      ? all.filter((p) => words.every((w) => `${p.name} ${p.code} ${p.category_name || ''}`.toLowerCase().includes(w)))
      : all;
    return hits.slice(0, 40);
  }, [products, q]);

  const total = basket.reduce((s, l) => s + l.qty * Number(l.product.price || 0), 0);
  const count = basket.reduce((s, l) => s + l.qty, 0);
  const line = (id) => basket.find((l) => l.product.id === id);

  function add(p) {
    setError('');
    setBasket((b) => {
      const l = b.find((x) => x.product.id === p.id);
      if (!l) return [...b, { product: p, qty: 1 }];
      if (l.qty >= Number(p.stock_available)) return b;
      return b.map((x) => (x.product.id === p.id ? { ...x, qty: x.qty + 1 } : x));
    });
  }

  function setQty(id, value) {
    setBasket((b) =>
      b
        .map((l) => {
          if (l.product.id !== id) return l;
          const n = Math.max(0, Math.min(Number(l.product.stock_available) || 0, Math.round((Number(value) || 0) * 100) / 100));
          return { ...l, qty: n };
        })
        .filter((l) => l.qty > 0)
    );
  }

  const detailsOk = known || (form.fullName.trim().length >= 2 && form.phone.replace(/\D/g, '').length >= 9);
  const addressOk = how !== 'delivery' || (known ? true : form.address.trim().length > 0);
  const ready = !busy && detailsOk && addressOk && (known ? basket.length > 0 : true);

  // The basket becomes an ordinary counter sale for this customer.
  async function sell(customer, override) {
    const r = await api('/api/cashier/orders', {
      method: 'POST',
      body: {
        ...(override ? { override } : {}),
        customerId: customer.id,
        items: basket.map((l) => ({ productId: l.product.id, quantity: l.qty })),
        fulfilment: how,
        address: how === 'delivery' ? (form.address.trim() || customer.address || '') : '',
      },
    });
    onSold(r.order, customer);
  }

  async function save(e) {
    e?.preventDefault();
    if (!ready) return;
    setBusy(true);
    setError('');
    setBlocked(null);
    setExisting(null);
    try {
      if (made.current) {
        if (basket.length) await sell(made.current);
        return;
      }
      if (known) {
        await sell(known);
        return;
      }
      // Raw, because a 409 here carries the customer who already has
      // the number — the plain helper would keep only the message.
      const res = await api('/api/customers', { method: 'POST', body: form, raw: true });
      const data = await res.json().catch(() => ({}));
      if (res.ok) {
        made.current = data.customer;
        if (basket.length) await sell(data.customer);
        else onAdded(data.customer, data.smsSent, false);
        return;
      }
      if (data.data && data.data.customer) setExisting(data.data.customer);
      setError(data.error || data.message || `Could not add them (${res.status})`);
    } catch (err) {
      if (err.code === 'ah_sale_blocked') setBlocked(err);
      else setError(err.message);
    }
    setBusy(false);
  }

  async function overrideSale(reason) {
    const who = known || made.current || existing;
    if (!who) return;
    setBusy(true);
    setError('');
    try {
      await sell(who, reason);
    } catch (err) {
      if (err.code === 'ah_sale_blocked') setBlocked(err);
      else setError(err.message);
      setBusy(false);
    }
  }

  async function useExisting() {
    if (!basket.length) { onAdded(existing, null, true); return; }
    setBusy(true);
    setError('');
    try {
      await sell(existing);
    } catch (err) {
      if (err.code === 'ah_sale_blocked') setBlocked(err);
      else setError(err.message);
      setBusy(false);
    }
  }

  const label = busy
    ? 'Saving…'
    : basket.length
      ? `${known ? 'Take payment' : 'Add and take payment'} · ${money(total)}`
      : known ? 'Add items to sell' : 'Add customer';

  return (
    <Modal
      wide="pos"
      title={known ? `New sale for ${known.fullName}` : 'Add a customer'}
      description={
        known
          ? 'Tap items, then take the money.'
          : 'Name and phone. Add items, or leave empty.'
      }
      onClose={onClose}
      footer={
        <>
          <Button type="button" variant="outline" onClick={onClose}>Cancel</Button>
          <Button type="submit" form="counter-sale" disabled={!ready}>{label}</Button>
        </>
      }
    >
      <form id="counter-sale" onSubmit={save} className="space-y-4">
        <Alert>{error}</Alert>
        {blocked && <SaleBlocked error={blocked} busy={busy} onOverride={overrideSale} onCancel={() => setBlocked(null)} />}
        {existing && (
          <div className="-mt-2 flex flex-wrap items-center justify-between gap-3 rounded-sm border border-line bg-surface-2 px-3 py-2.5 text-[13px]">
            <span>
              <strong className="text-ink">{existing.fullName}</strong>
              <span className="tnum text-ink-muted"> · {existing.phone}</span>
            </span>
            <Button type="button" size="sm" disabled={busy} onClick={useExisting}>
              {basket.length ? `Sell to ${existing.fullName.split(' ')[0]}` : 'Use this customer'}
            </Button>
          </div>
        )}

        {known ? (
          <p className="flex flex-wrap items-center gap-x-2 rounded-sm border border-line bg-surface-2 px-3 py-2.5 text-[13px]">
            <strong className="text-ink">{known.fullName}</strong>
            {known.phone && <span className="tnum text-ink-muted">{known.phone}</span>}
          </p>
        ) : (
          <section className="space-y-4">
            <h3 className="text-[14px] font-bold tracking-[.01em] text-ink-muted">The customer</h3>
            <div className="grid gap-3 sm:grid-cols-2">
              <Field label="Name">
                <Input value={form.fullName} onChange={set('fullName')} placeholder="Ssebunya Moses" autoFocus={!start.phone} />
              </Field>
              <Field label="Phone" hint="How they are found next time.">
                <Input
                  value={form.phone}
                  onChange={set('phone')}
                  placeholder="0772 123 456"
                  inputMode="tel"
                  className="tnum"
                  autoFocus={!!start.phone}
                />
              </Field>
              {(more || how === 'delivery') && (
                <Field label={how === 'delivery' ? 'Deliver to' : 'Where they are (optional)'} hint={how === 'delivery' ? null : 'For deliveries.'}>
                  <Input value={form.address} onChange={set('address')} placeholder="Kireka, near the market" />
                </Field>
              )}
              {more && (
                <Field label="Email (optional)">
                  <Input type="email" value={form.email} onChange={set('email')} />
                </Field>
              )}
            </div>
            {more ? (
              <Field label="Notes (optional)" hint="Anything worth knowing next time they come in.">
                <Textarea rows={2} value={form.notes} onChange={set('notes')} placeholder="Builds rentals, buys cement every month" />
              </Field>
            ) : (
              <button type="button" onClick={() => setMore(true)} className="block text-[13px] font-semibold text-brand hover:underline">
                Add where they are, email or notes
              </button>
            )}
            <Checkbox
              checked={form.welcome}
              onChange={(e) => setForm((f) => ({ ...f, welcome: e.target.checked }))}
              label="Text them a welcome. It tells them they can order on the app with this number"
            />
          </section>
        )}

        <section className="space-y-3">
          <div className="flex flex-wrap items-baseline justify-between gap-2">
            <h3 className="text-[14px] font-bold tracking-[.01em] text-ink-muted">What they are buying</h3>
            <span className="tnum text-[13px] text-ink-muted">{count} {count === 1 ? 'item' : 'items'}</span>
          </div>

          <div className="grid h-[460px] grid-cols-[minmax(0,1fr)] gap-3 md:grid-cols-[minmax(0,1fr)_340px]">
            <PosShelf
              products={products}
              basket={basket}
              onAdd={add}
              searchRef={search}
              loading={!products && !loadError}
              error={!products ? loadError : ''}
              dense
            />
            <PosTicket
              basket={basket}
              onQty={setQty}
              title={known ? `Sale · ${known.fullName}` : 'Sale'}
              sub={known ? known.phone : form.fullName.trim() ? `New customer · ${form.fullName.trim()}` : 'Name and number above'}
            />
          </div>
          {basket.length > 0 && (
            <Segmented label="How they get it" value={how} onChange={setHow} options={HOW} />
          )}
        </section>
      </form>
    </Modal>
  );
}

/**
 * Everything one customer has bought: each sale with its items, what
 * they buy most, and anything still not paid for.
 */
function CustomerHistory({ customer, openAt = 'summary', canSell, onClose, onSell, onChanged }) {
  const [data, setData] = useState(null);
  const [error, setError] = useState('');

  const load = useCallback(() => {
    setError('');
    api(`/api/customers/${customer.id}`)
      .then(setData)
      .catch((e) => setError(e.message));
  }, [customer.id]);

  useEffect(load, [load]);

  const [edited, setEdited] = useState(null);
  const [editing, setEditing] = useState(openAt === 'edit');
  const [saves, setSaves] = useState(0);
  const [saved, setSaved] = useState('');
  const c = { ...(data ? data.customer : customer), ...(edited || {}) };
  const orders = data ? list(data.orders) : [];
  // Their credit, if any: what they owe, and a way to open it.
  const [credit, setCredit] = useState(null);
  const [showCredit, setShowCredit] = useState(false);
  const loadCredit = useCallback(() => {
    api(`/api/credit/${customer.id}`).then((r) => setCredit(r.account)).catch(() => setCredit(null));
  }, [customer.id]);
  useEffect(loadCredit, [loadCredit]);
  const [tab, setTab] = useState(openAt === 'sales' ? 'sales' : 'summary');
  const [pwOpen, setPwOpen] = useState(false);
  const manager = getUser()?.role === 'manager';

  return (
    <Modal
      wide
      title={c.fullName}
      description={[c.phone, ACCOUNT_LABEL(c), c.source === 'counter' ? 'Walk-in' : null].filter(Boolean).join(' · ')}
      onClose={onClose}
      footer={
        <>
          <Button type="button" variant="outline" onClick={onClose}>Close</Button>
          {manager && !editing && <Button type="button" variant="outline" onClick={() => { setSaved(''); setEditing(true); }}>Edit</Button>}
          {manager && <Button type="button" variant="outline" onClick={() => setPwOpen(true)}>New password</Button>}
          {canSell && !editing && <Button type="button" onClick={() => onSell(c)}>New sale for them</Button>}
        </>
      }
    >
      {!data ? (
        error ? <LoadFailed onRetry={load}>{error}</LoadFailed> : <Loading>Loading…</Loading>
      ) : editing ? (
        <div className="space-y-5">
          {saved && <Alert kind="ok" onDone={() => setSaved('')}>{saved}</Alert>}
          {c.status === 'suspended' && <Alert>This customer is stopped. They cannot sign in.</Alert>}
          <section>
            <h3 className="mb-2 text-[14px] font-bold text-ink">Name and phone</h3>
            <EditCustomer
              key={saves}
              customer={c}
              onCancel={() => (openAt === 'edit' ? onClose() : setEditing(false))}
              onSaved={(n, said) => { setEdited(n); setSaves((v) => v + 1); setSaved(said); onChanged?.(); }}
            />
          </section>
          <section>
            <h3 className="mb-2 text-[14px] font-bold text-ink">Account</h3>
            <div className="grid grid-cols-2 gap-2 sm:grid-cols-4">
              <Figure label="Orders" value={orders.length} />
              <Figure label="Paid for" value={money(data.spent)} />
              <Figure label="Orders not paid" value={money(data.unpaid)} warn={data.unpaid > 0} />
              <Figure label="Credit to pay" value={credit && credit.status !== 'none' ? money(credit.owed) : 'No credit'} warn={credit?.owed > 0} />
            </div>
          </section>
          <section>
            <h3 className="mb-2 text-[14px] font-bold text-ink">Who can order for them</h3>
            <People customerId={customer.id} canChange={manager} onChanged={onChanged} />
          </section>
        </div>
      ) : (
        <div className="space-y-4">
          {saved && <Alert kind="ok" onDone={() => setSaved('')}>{saved}</Alert>}
          {c.status === 'suspended' && <Alert>This customer is stopped. They cannot sign in.</Alert>}
          <Segmented
            label="Show"
            value={tab}
            onChange={setTab}
            options={[
              { value: 'summary', label: 'Summary' },
              { value: 'people', label: 'People' },
              { value: 'statement', label: 'Statement' },
              { value: 'sales', label: `Orders (${orders.length})` },
            ]}
          />
          {tab === 'people' && <People customerId={customer.id} canChange={manager} />}
          {tab === 'statement' && <CustomerStatement customerId={customer.id} />}
          {tab === 'summary' && (c.address || c.notes) && (
            <div className="space-y-1 rounded-sm border border-line bg-surface-2 px-3 py-2.5 text-[13px]">
              {c.address && <p><span className="text-ink-muted">Lives at </span><span className="text-ink">{c.address}</span></p>}
              {c.notes && <p className="text-ink">{c.notes}</p>}
            </div>
          )}

          {tab === 'summary' && credit && credit.status !== 'none' && (
            <button
              type="button"
              onClick={() => setShowCredit(true)}
              className="flex w-full items-center justify-between gap-3 rounded-xl border border-line bg-surface-2 px-4 py-3 text-left hover:border-fill"
            >
              <span>
                <span className="block text-[13px] font-bold tracking-wide text-ink-muted">Loan</span>
                <span className="tnum text-[13px] font-bold text-ink">Not paid: {money(credit.owed)}</span>
                <span className="tnum ml-2 text-[13px] text-ink-muted">of {money(credit.limit)} · pay within {credit.termsDays} days</span>
                {credit.overdue > 0 && <span className="ml-2 text-[13px] font-semibold text-bad">{money(credit.overdue)} late</span>}
              </span>
              <span className="text-[13px] font-semibold text-brand-dark">Open →</span>
            </button>
          )}

          {tab === 'summary' && <div className="grid grid-cols-3 gap-2">
            <Figure label="Paid for" value={money(data.spent)} />
            <Figure label="Orders not paid" value={money(data.unpaid)} warn={data.unpaid > 0} />
            <Figure label="Orders" value={orders.length} />
          </div>}

          {tab === 'summary' && list(data.topItems).length > 0 && (
            <section>
              <h3 className="mb-2 text-[14px] font-bold tracking-[.01em] text-ink-muted">What they buy most</h3>
              <ul className="flex flex-wrap gap-2">
                {data.topItems.map((t) => (
                  <li key={t.name} className="rounded-full border border-line px-3 py-1 text-[13px] text-ink">
                    {t.name} <span className="tnum text-ink-muted">· {t.quantity} {t.unit}</span>
                  </li>
                ))}
              </ul>
            </section>
          )}

          {tab === 'sales' && <section>
            <h3 className="mb-2 text-[14px] font-bold tracking-[.01em] text-ink-muted">All orders</h3>
            {orders.length === 0 ? (
              <p className="rounded-sm border border-dashed border-line px-4 py-8 text-center text-[13px] text-ink-muted">
                Nothing bought yet.{canSell ? ' Use New sale for them to ring up what they are taking.' : ''}
              </p>
            ) : (
              <SaleList orders={orders} />
            )}
          </section>}
        </div>
      )}
      {showCredit && <CreditAccount customerId={customer.id} onClose={() => setShowCredit(false)} onChanged={loadCredit} />}
      {pwOpen && <CustomerPassword customer={c} onClose={() => setPwOpen(false)} />}
    </Modal>
  );
}

/**
 * The customer's statement for the days chosen: what they owed before
 * (brought forward), every line, and what is owed at the end. The PDF
 * is the same one the customer gets in the app.
 */
function CustomerStatement({ customerId }) {
  const today = new Date().toLocaleDateString('en-CA');
  const [from, setFrom] = useState(`${today.slice(0, 8)}01`);
  const [to, setTo] = useState(today);
  const [lines, setLines] = useState(null);
  const [error, setError] = useState('');
  const [busy, setBusy] = useState('');

  useEffect(() => {
    api(`/api/credit/${customerId}`)
      // The shop sends newest first: turn it round, oldest first, keeping
      // the order of lines on the same day.
      .then((r) => setLines(list(r.statement).map((l, i) => [l, i]).sort((x, y) => String(x[0].date).slice(0, 10).localeCompare(String(y[0].date).slice(0, 10)) || y[1] - x[1]).map((x) => x[0])))
      .catch((e) => { setLines([]); setError(e.message); });
  }, [customerId]);

  const a = from <= to ? from : to;
  const b = from <= to ? to : from;
  const day = (l) => String(l.date || '').slice(0, 10);
  const before = list(lines).filter((l) => day(l) < a);
  const shown = list(lines).filter((l) => day(l) >= a && day(l) <= b);
  const bf = before.length ? Number(before[before.length - 1].balance) || 0 : 0;
  const end = shown.length ? Number(shown[shown.length - 1].balance) || 0 : bf;
  const took = shown.reduce((n, l) => n + (Number(l.debit) || 0), 0);
  const paid = shown.reduce((n, l) => n + (Number(l.credit) || 0), 0);

  async function pdf(download) {
    setBusy(download ? 'dl' : 'open');
    setError('');
    try {
      const r = await api(`/api/docs/link?type=statement&id=${customerId}&from=${a}&to=${b}`);
      window.open(download ? `${r.url}&download=1` : r.url, '_blank', 'noopener');
    } catch (e) { setError(e.message); }
    setBusy('');
  }

  return (
    <div className="space-y-3">
      <div className="flex flex-wrap items-end gap-2">
        <Field label="From"><DateInput value={from} max={today} onChange={(e) => setFrom(e.target.value)} className="w-full sm:w-[210px]" /></Field>
        <Field label="To"><DateInput value={to} max={today} onChange={(e) => setTo(e.target.value)} className="w-full sm:w-[210px]" /></Field>
        <div className="flex gap-2 sm:ml-auto">
          <Button variant="outline" disabled={!!busy} onClick={() => pdf(false)}>{busy === 'open' ? 'Opening…' : 'Open / print'}</Button>
          <Button disabled={!!busy} onClick={() => pdf(true)}>{busy === 'dl' ? 'Getting it…' : 'Download PDF'}</Button>
        </div>
      </div>
      <Alert>{error}</Alert>
      {lines === null ? (
        <Loading>Loading the statement…</Loading>
      ) : (
        <>
          <div className="grid grid-cols-2 gap-2 sm:grid-cols-4">
            <Figure label="Before (B/F)" value={money(bf)} />
            <Figure label="Took" value={money(took)} />
            <Figure label="Paid / taken off" value={money(paid)} />
            <Figure label="Owes at the end" value={money(end)} warn={end > 0} />
          </div>
          <div className="overflow-x-auto rounded-xl border border-line">
            <table className="w-full min-w-[560px] text-[13px]">
              <thead className="bg-surface-2 text-left text-[12px] text-ink-muted">
                <tr>
                  <th className="px-3 py-2 font-semibold">Date</th>
                  <th className="px-3 py-2 font-semibold">What</th>
                  <th className="px-3 py-2 text-right font-semibold">Took</th>
                  <th className="px-3 py-2 text-right font-semibold">Paid</th>
                  <th className="px-3 py-2 text-right font-semibold">Owes</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-line">
                <tr className="bg-surface-2/50">
                  <td className="tnum px-3 py-2 text-ink-muted">{a}</td>
                  <td className="px-3 py-2 font-semibold text-ink">Brought forward (B/F)</td>
                  <td /><td />
                  <td className="tnum px-3 py-2 text-right font-semibold text-ink">{money(bf)}</td>
                </tr>
                {shown.map((l, i) => (
                  <tr key={i}>
                    <td className="tnum whitespace-nowrap px-3 py-2 text-ink-muted">{day(l)}</td>
                    <td className="px-3 py-2">
                      <b className="font-semibold text-ink">{l.what}</b>
                      {(l.orderNo || l.ref) && <span className="tnum text-ink-muted"> · {l.orderNo || l.ref}</span>}
                      {l.orderedBy && <span className="block text-[12px] font-semibold text-brand-dark">Ordered by {l.orderedBy}</span>}
                      {l.note && <span className="block text-[12px] text-ink-muted">{l.note}</span>}
                    </td>
                    <td className="tnum whitespace-nowrap px-3 py-2 text-right text-ink">{Number(l.debit) ? money(l.debit) : ''}</td>
                    <td className="tnum whitespace-nowrap px-3 py-2 text-right text-ok">{Number(l.credit) ? money(l.credit) : ''}</td>
                    <td className="tnum whitespace-nowrap px-3 py-2 text-right font-semibold text-ink">{money(l.balance)}</td>
                  </tr>
                ))}
                {!shown.length && (
                  <tr><td colSpan={5} className="px-3 py-6 text-center text-ink-muted">Nothing on these days.</td></tr>
                )}
              </tbody>
            </table>
          </div>
        </>
      )}
    </div>
  );
}

/**
 * The manager sets a new password for a customer who forgot theirs.
 * They sign in to the app with their phone and this password.
 */
function CustomerPassword({ customer, onClose }) {
  const [pw, setPw] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [done, setDone] = useState(null);
  const make = () => setPw(`Shop${Math.floor(1000 + Math.random() * 9000)}`);
  const ok = pw.length >= 8 && /[A-Za-z]/.test(pw) && /\d/.test(pw);

  async function save() {
    setBusy(true);
    setError('');
    try {
      const r = await api(`/api/manager/customers/${customer.id}/password`, { method: 'POST', body: { password: pw } });
      setDone(r.signInWith || customer.phone || '');
    } catch (e) {
      setError(/no route/i.test(e.message) ? 'Upload the new plugin zip first.' : e.message);
    }
    setBusy(false);
  }

  return (
    <Modal
      title={`New password · ${customer.fullName}`}
      onClose={onClose}
      footer={done !== null
        ? <Button onClick={onClose}>Done</Button>
        : <>
          <Button variant="outline" onClick={onClose}>Cancel</Button>
          <Button disabled={!ok || busy} onClick={save}>{busy ? 'Saving…' : 'Save password'}</Button>
        </>}
    >
      {done !== null ? (
        <div className="space-y-2 text-[13px]">
          <p className="font-semibold text-ok">✓ The new password is set.</p>
          <p className="text-ink-2">Tell the customer. In the app they sign in with:</p>
          <div className="rounded-xl bg-surface-2 px-3 py-2">
            <p className="tnum text-ink">Phone: <b>{done}</b></p>
            <p className="tnum text-ink">Password: <b>{pw}</b></p>
          </div>
          <p className="text-[13px] text-ink-muted">They are signed out on every phone until they use it.</p>
        </div>
      ) : (
        <div className="space-y-3">
          <Alert>{error}</Alert>
          <Field label="New password" hint="8 or more, with a letter and a number.">
            <div className="flex gap-2">
              <Input value={pw} onChange={(e) => setPw(e.target.value.trim())} placeholder="Shop2026" autoFocus className="tnum" />
              <Button type="button" variant="outline" onClick={make}>Make one</Button>
            </div>
          </Field>
        </div>
      )}
    </Modal>
  );
}

/** Each sale with its items, newest first. */
function SaleList({ orders }) {
  const [open, setOpen] = useState(null);
  return (
              <ul className="divide-y divide-line rounded-sm border border-line">
                {orders.map((o) => {
                  const shut = open !== o.id && list(o.items).length > 3;
                  return (
                    <li key={o.id} className="px-3 py-3">
                      <div className="flex flex-wrap items-center gap-x-3 gap-y-1">
                        <span className="tnum text-[13px] font-bold text-ink">{o.order_no}</span>
                        <StatusChip status={o.status}>{statusLabel(o.status)}</StatusChip>
                        <span className="text-[13px] text-ink-muted">
                          {dateTime(o.created_at)} · {o.source === 'counter' ? 'At the counter' : 'On the app'}{orderedBy(o) ? ` · ordered by ${orderedBy(o)}` : ''}
                        </span>
                        <span className="tnum ml-auto text-[13px] font-bold text-ink">{money(o.total)}</span>
                      </div>
                      <ul className="mt-1.5 space-y-0.5">
                        {(shut ? list(o.items).slice(0, 3) : list(o.items)).map((it) => (
                          <li key={it.id} className="flex gap-2 text-[13px]">
                            <span className="tnum w-14 shrink-0 text-ink-muted">{it.quantity} {it.unit}</span>
                            <span className="min-w-0 flex-1 truncate text-ink">{it.product_name}</span>
                            <span className="tnum shrink-0 text-ink-muted">{money(it.line_total)}</span>
                          </li>
                        ))}
                      </ul>
                      {shut && (
                        <button type="button" onClick={() => setOpen(o.id)} className="mt-1 text-[13px] font-semibold text-brand hover:underline">
                          {list(o.items).length - 3} more
                        </button>
                      )}
                    </li>
                  );
                })}
              </ul>
  );
}

function Figure({ label, value, warn }) {
  return (
    <div className="min-w-0 rounded-sm border border-line px-3 py-2.5">
      <p className="truncate text-[13px] font-semibold text-ink-muted">{label}</p>
      <p className={cn('tnum truncate text-[13px] font-extrabold', warn ? 'text-warn' : 'text-ink')}>{value}</p>
    </div>
  );
}

/**
 * Counter sales to people who would rather not give a name: what was
 * bought, when, and for how much.
 */
function NamelessSales({ onClose }) {
  const [orders, setOrders] = useState(null);
  const [error, setError] = useState('');

  const load = useCallback(() => {
    setError('');
    api('/api/customers/walk-ins')
      .then((r) => setOrders(list(r.orders)))
      .catch((e) => setError(e.message));
  }, []);
  useEffect(load, [load]);

  const paid = (orders || []).filter((o) => !['pending_payment', 'cancelled', 'rejected', 'refunded'].includes(o.status));

  return (
    <Modal
      wide
      title="Walk-ins who gave no name"
      description="Sold at the counter without a name or number."
      onClose={onClose}
      footer={<Button type="button" variant="outline" onClick={onClose}>Close</Button>}
    >
      {!orders ? (
        error ? <LoadFailed onRetry={load}>{error}</LoadFailed> : <Loading>Loading the sales…</Loading>
      ) : orders.length === 0 ? (
        <p className="py-8 text-center text-[13px] text-ink-muted">No sales without a name yet.</p>
      ) : (
        <div className="space-y-4">
          <div className="grid grid-cols-2 gap-2">
            <Figure label="Sales" value={orders.length} />
            <Figure label="Paid for" value={money(paid.reduce((s, o) => s + Number(o.total || 0), 0))} />
          </div>
          <SaleList orders={orders} />
        </div>
      )}
    </Modal>
  );
}

/**
 * Take customers off the list. What they bought stays in the books
 * under their name, so no sale disappears.
 */
function DeleteCustomers({ people, onClose, onDone }) {
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [kept, setKept] = useState(null);

  async function go() {
    setBusy(true);
    setError('');
    try {
      const r = await api('/api/customers/delete', { method: 'POST', body: { ids: people.map((p) => p.id) } });
      if (list(r.kept).length) {
        setKept({ deleted: r.deleted, kept: r.kept });
        setBusy(false);
        return;
      }
      onDone(`${r.deleted} ${r.deleted === 1 ? 'customer' : 'customers'} deleted. Their past sales stay in the books.`);
    } catch (e) {
      setError(e.message);
      setBusy(false);
    }
  }

  if (kept) {
    return (
      <Modal title={`${kept.deleted} deleted`} onClose={() => onDone(`${kept.deleted} deleted, ${kept.kept.length} kept.`)}
        footer={<Button onClick={() => onDone(`${kept.deleted} deleted, ${kept.kept.length} kept.`)}>OK</Button>}>
        <p className="mb-3 text-[13px] text-ink">These were kept:</p>
        <ul className="space-y-2 text-[13px]">
          {kept.kept.map((k) => <li key={k.id}><b className="text-ink">{k.name}</b><span className="block text-ink-muted">{k.why}</span></li>)}
        </ul>
      </Modal>
    );
  }

  const one = people.length === 1;
  return (
    <Modal
      title={one ? `Delete ${people[0].fullName}?` : `Delete ${people.length} customers?`}
      onClose={onClose}
      footer={<><Button variant="outline" onClick={onClose}>Keep them</Button><Button variant="danger" disabled={busy} onClick={go}>{busy ? 'Deleting…' : one ? 'Delete' : `Delete ${people.length}`}</Button></>}
    >
      <div className="space-y-3 text-[13px] leading-relaxed text-ink">
        <Alert>{error}</Alert>
        {!one && (
          <ul className="max-h-[180px] overflow-y-auto rounded-sm border border-line px-3 py-2 text-[13px]">
            {people.map((p) => <li key={p.id}>{p.fullName} <span className="tnum text-ink-muted">{p.phone}</span></li>)}
          </ul>
        )}
        <p>They come off the list and cannot sign in.</p>
        <p className="text-ink-muted">Past sales stay. Open orders stay until done.</p>
      </div>
    </Modal>
  );
}
