'use client';

import { useCallback, useEffect, useMemo, useState } from 'react';
import { api, peek } from '@/lib/api';
import { money, list, dateTime } from '@/lib/format';
import { cn } from '@/lib/cn';
import { Alert, Button, Card, CardHead, CardTitle, Chip, Field, Input, Loading, LoadFailed, Modal, PageHead } from '@/components/ui';
import { MoneyField } from '@/components/Fields';
import { InvoiceFix, ItemWords } from '@/components/StockIn';

/**
 * Stock: one job. The manager lists what came in and who supplied it,
 * the store counts it, Accounts types the EFRIS number and the Venus
 * invoice, and then the stock goes up.
 */
const qty = (n) => {
  const v = Number(n || 0);
  return Number.isInteger(v) ? v.toLocaleString('en-US') : String(Math.round(v * 100) / 100);
};
const day = dateTime;
const TONE = { store: 'pending', accounts: 'info', done: 'good', cancelled: 'grey' };

export default function StockPage() {
  const [data, setData] = useState(() => peek('/api/manager/stock-in'));
  const [error, setError] = useState('');
  const [adding, setAdding] = useState(false);
  const [done, setDone] = useState('');
  const [view, setView] = useState(null);

  const load = useCallback(async () => {
    try { setData(await api('/api/manager/stock-in')); setError(''); } catch (e) { setError(e.message); }
  }, []);
  useEffect(() => { load(); }, [load]);

  const lists = list(data?.lists);
  const open = lists.filter((l) => l.status === 'store' || l.status === 'accounts');

  return (
    <>
      <PageHead title="Add stock" sub="Store counts it, Accounts approves." />
      {done && <div className="mb-3"><Alert kind="ok" onDone={() => setDone('')}>{done}</Alert></div>}

      <Card className="mb-4">
        <div className="flex flex-col items-center justify-center gap-3 px-6 py-14 text-center">
          <p className="text-[14px] text-ink-2">New goods came in?</p>
          <Button className="h-14 px-10 text-[14px]" onClick={() => setAdding(true)}>+ Add stock</Button>
          {open.length > 0 && <p className="text-[13px] text-ink-muted">{open.length} waiting for the store or Accounts</p>}
        </div>
      </Card>

      {!data ? (
        <Card>{error ? <LoadFailed onRetry={load}>{error}</LoadFailed> : <Loading>Loading…</Loading>}</Card>
      ) : lists.length > 0 && (
        <Card>
          <CardHead><CardTitle>Stock lists</CardTitle></CardHead>
          <ul className="divide-y divide-line">
            {lists.map((l) => (
              <li key={l.id}>
                <button type="button" onClick={() => setView(l)} className="flex w-full items-center gap-3 px-4 py-3 text-left hover:bg-surface-2">
                  <span className="min-w-0 flex-1">
                    <b className="block text-[13px] text-ink">{l.number} · {l.count} {l.count === 1 ? 'item' : 'items'}</b>
                    <span className="text-[13px] text-ink-muted">
                      {day(l.createdAt)}{l.invoice ? ` · Invoice ${l.invoice}` : ''}{l.efris ? ` · EFRIS ${l.efris}` : ''}
                      {l.items.some((i) => i.less > 0) ? ' · Some came less' : ''}
                    </span>
                  </span>
                  <b className="tnum text-[13px] text-ink">{money(l.total)}</b>
                  <Chip tone={TONE[l.status]}>{l.statusLabel}</Chip>
                </button>
              </li>
            ))}
          </ul>
        </Card>
      )}

      {adding && (
        <AddStock
          onClose={() => setAdding(false)}
          onSent={(l) => { setAdding(false); setDone(`${l.number} sent to the store. They count it, then Accounts approves it.`); load(); }}
        />
      )}
      {view && <ViewList l={view} onClose={() => setView(null)} onChanged={(m) => { setView(null); setDone(m); load(); }} />}
    </>
  );
}

/** Left: find the item. Right: the list so far. */
function AddStock({ onClose, onSent }) {
  const [products, setProducts] = useState(null);
  const [q, setQ] = useState('');
  const [lines, setLines] = useState([]);
  const [pick, setPick] = useState(null);
  const [note, setNote] = useState('');
  const [bulkQty, setBulkQty] = useState('');
  const [bulkSup, setBulkSup] = useState('');
  const [suppliers, setSuppliers] = useState([]);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');

  useEffect(() => {
    api('/api/manager/stock-in/products').then((r) => setProducts(list(r.products))).catch((e) => setError(e.message));
    // Names to choose from. Without them the name is simply typed.
    api('/api/suppliers').then((r) => setSuppliers(list(r.suppliers).filter((s) => s.active).map((s) => s.name))).catch(() => {});
  }, []);

  // The last supplier typed: goods mostly come from one at a time.
  const lastSup = [...lines].reverse().find((l) => l.supplier)?.supplier || '';

  const found = useMemo(() => {
    const all = products || [];
    const t = q.trim().toLowerCase();
    const hit = t ? all.filter((p) => `${p.name} ${p.code} ${p.category}`.toLowerCase().includes(t)) : all;
    return hit.slice(0, 80);
  }, [products, q]);

  const total = lines.reduce((n, l) => n + l.qty * l.cost, 0);

  function put(line) {
    setLines((ls) => {
      const i = ls.findIndex((l) => l.productId === line.productId);
      if (i < 0) return [...ls, line];
      const copy = [...ls];
      copy[i] = line;
      return copy;
    });
    setPick(null);
  }

  // Put every product on the list at once, at zero, with its buying and
  // selling price from the catalogue — the manager then just types how
  // many of each came in. Items left at zero are not sent.
  function addAll() {
    setLines((ls) => (products || []).map((p) => ls.find((l) => l.productId === p.id)
      || { productId: p.id, name: p.name, unit: p.unit, qty: 0, cost: Number(p.cost) || 0, price: Number(p.price) || 0, supplier: p.supplier || '', remark: '' }));
  }

  function setQtyFor(id, v) {
    const nq = Math.max(0, Math.round((Number(v) || 0) * 100) / 100);
    setLines((ls) => ls.map((l) => (l.productId === id ? { ...l, qty: nq } : l)));
  }

  // Put the same quantity on every item on the list, in one go.
  function setAllQty(v) {
    const nq = Math.max(0, Math.round((Number(v) || 0) * 100) / 100);
    setLines((ls) => ls.map((l) => ({ ...l, qty: nq })));
  }

  // One supplier for every item on the list.
  function setAllSup(v) {
    setLines((ls) => ls.map((l) => ({ ...l, supplier: v.trim() })));
  }

  const ready = lines.filter((l) => l.qty > 0);

  async function send() {
    const bad = ready.find((l) => !(l.cost > 0) || !(l.price > 0));
    if (bad) { setError(`Type the buying and selling price for ${bad.name}.`); return; }
    setBusy(true);
    setError('');
    try {
      const r = await api('/api/manager/stock-in', {
        method: 'POST',
        body: { items: ready.map((l) => ({ productId: l.productId, qty: l.qty, cost: l.cost, price: l.price, supplier: l.supplier || '', remark: l.remark || '' })), note: note.trim() },
      });
      onSent(r.list);
    } catch (e) { setError(e.message); setBusy(false); }
  }

  return (
    <Modal
      wide="pos"
      title="Add stock"
      description="Find each item and add it. Then send the list to the store."
      onClose={onClose}
      footer={<>
        <Button variant="outline" onClick={onClose}>Close</Button>
        <Button disabled={busy || !ready.length} onClick={send}>
          {busy ? 'Sending…' : `Send to the store (${ready.length})`}
        </Button>
      </>}
    >
      <Alert>{error}</Alert>
      <div className="grid gap-4 md:grid-cols-[1fr_380px]">
        {/* Left: the items */}
        <div className="min-w-0">
          <Input autoFocus value={q} onChange={(e) => setQ(e.target.value)} placeholder="Search item name or code" />
          <div className="mt-2 flex items-center gap-3">
            <Button size="sm" variant="outline" disabled={!products || !products.length} onClick={addAll}>
              Add all{products ? ` (${products.length})` : ''}
            </Button>
            {lines.length > 0 && (
              <button type="button" className="text-[13px] font-semibold text-ink-muted hover:text-bad" onClick={() => setLines([])}>Clear the list</button>
            )}
          </div>
          <div className="mt-2 max-h-[58vh] overflow-y-auto rounded-sm border border-line">
            {!products ? (
              <p className="px-3 py-4 text-[13px] text-ink-muted">Loading items…</p>
            ) : !found.length ? (
              <p className="px-3 py-4 text-[13px] text-ink-muted">No item found.</p>
            ) : (
              <ul className="divide-y divide-line">
                {found.map((p) => {
                  const inList = lines.some((l) => l.productId === p.id);
                  return (
                    <li key={p.id} className="flex items-center gap-3 px-3 py-2.5">
                      <span className="min-w-0 flex-1">
                        <b className="block truncate text-[13px] text-ink">{p.name}</b>
                        <span className="text-[12px] text-ink-muted">{[p.code, p.category].filter(Boolean).join(' · ')} · Have {qty(p.have)} {p.unit}</span>
                      </span>
                      <Button size="sm" variant={inList ? 'outline' : 'primary'} onClick={() => setPick(p)}>
                        {inList ? 'Change' : 'Add'}
                      </Button>
                    </li>
                  );
                })}
              </ul>
            )}
          </div>
        </div>

        {/* Right: the summary */}
        <div className="flex min-w-0 flex-col rounded-sm border border-line bg-surface-2">
          <div className="border-b border-line px-3 py-2.5">
            <p className="text-[13px] font-bold tracking-[.01em] text-ink-muted">
              Summary · {lines.length} {lines.length === 1 ? 'item' : 'items'}
            </p>
            {lines.length > 0 && (
              <div className="mt-2 flex items-center gap-2">
                <span className="text-[13px] text-ink-2">Set every item to</span>
                <Input type="number" inputMode="decimal" min={0} step="0.5" value={bulkQty} placeholder="0" aria-label="Quantity for every item" onChange={(e) => setBulkQty(e.target.value)} className="h-9 w-20 text-right tnum" />
                <Button size="sm" variant="outline" disabled={bulkQty === ''} onClick={() => setAllQty(bulkQty)}>Apply to all</Button>
              </div>
            )}
            {lines.length > 0 && (
              <div className="mt-2 flex items-center gap-2">
                <Input value={bulkSup} maxLength={120} list="ah-suppliers" placeholder="Supplier for every item" aria-label="Supplier for every item" onChange={(e) => setBulkSup(e.target.value)} className="h-9 min-w-0 flex-1" />
                <Button size="sm" variant="outline" disabled={!bulkSup.trim()} onClick={() => setAllSup(bulkSup)}>Apply to all</Button>
              </div>
            )}
            <datalist id="ah-suppliers">{suppliers.map((s) => <option key={s} value={s} />)}</datalist>
          </div>
          {!lines.length ? (
            <p className="px-3 py-8 text-center text-[13px] text-ink-muted">Nothing yet. Tap Add on an item.</p>
          ) : (
            <ul className="max-h-[46vh] divide-y divide-line overflow-y-auto">
              {lines.map((l) => (
                <li key={l.productId} className="px-3 py-2.5">
                  <div className="flex items-start gap-2">
                    <b className="min-w-0 flex-1 text-[13px] text-ink">{l.name}</b>
                    <button type="button" className="text-[13px] font-semibold text-bad" onClick={() => setLines((ls) => ls.filter((x) => x.productId !== l.productId))}>Remove</button>
                  </div>
                  <div className="mt-1 flex items-center gap-2">
                    <Input type="number" inputMode="decimal" min={0} step="0.5" value={l.qty || ''} placeholder="0" aria-label={`How many ${l.name} came in`} onChange={(e) => setQtyFor(l.productId, e.target.value)} className="h-9 w-20 text-right tnum" />
                    <span className="text-[13px] text-ink-muted">{l.unit}</span>
                    <button type="button" className="ml-auto text-right text-[12px] font-semibold text-brand-dark hover:underline" onClick={() => setPick(products?.find((p) => p.id === l.productId) || { id: l.productId, name: l.name, unit: l.unit, cost: l.cost, price: l.price, supplier: l.supplier, have: 0 })}>
                      Buy {money(l.cost)} · Sell {money(l.price)}
                    </button>
                  </div>
                  {(l.supplier || l.remark) && <span className="mt-1 block text-[12px] text-ink-muted">{[l.supplier, l.remark].filter(Boolean).join(' · ')}</span>}
                  {l.qty > 0 && (!(l.cost > 0) || !(l.price > 0)) && <span className="mt-1 block text-[12px] font-bold text-bad">Tap the price to set buy &amp; sell</span>}
                  {l.cost > 0 && l.price > 0 && l.price < l.cost && <span className="mt-1 block text-[12px] font-bold text-bad">Sells below cost</span>}
                  {l.qty > 0 && <div className="mt-1 text-right"><b className="tnum text-[13px] text-ink">{money(l.qty * l.cost)}</b></div>}
                </li>
              ))}
            </ul>
          )}
          <div className="mt-auto space-y-2 border-t border-line px-3 py-3">
            <Input value={note} onChange={(e) => setNote(e.target.value)} placeholder="Note to the store (if you want)" />
            <div className="flex items-center justify-between">
              <span className="text-[13px] font-bold text-ink">Total cost</span>
              <b className="tnum text-[14px] text-ink">{money(total)}</b>
            </div>
          </div>
        </div>
      </div>

      {pick && <AddOne p={pick} lastSup={lastSup} line={lines.find((l) => l.productId === pick.id)} onClose={() => setPick(null)} onAdd={put} />}
    </Modal>
  );
}

/** One item: how many came in, the two prices, the supplier, remarks. */
function AddOne({ p, line, lastSup, onClose, onAdd }) {
  const [n, setN] = useState(line ? String(line.qty) : '');
  const [cost, setCost] = useState(String(line?.cost || p.cost || ''));
  const [price, setPrice] = useState(String(line?.price || p.price || ''));
  const [supplier, setSupplier] = useState(line ? line.supplier || '' : lastSup || p.supplier || '');
  const [remark, setRemark] = useState(line?.remark || '');
  const q = Number(n || 0);
  const c = Number(cost || 0);
  const s = Number(price || 0);
  const ok = q > 0 && c > 0 && s > 0;
  return (
    <Modal
      title={p.name}
      description={[p.code, p.category].filter(Boolean).join(' · ')}
      onClose={onClose}
      footer={<>
        <Button variant="outline" onClick={onClose}>Back</Button>
        <Button disabled={!ok} onClick={() => onAdd({ productId: p.id, name: p.name, unit: p.unit, qty: q, cost: c, price: s, supplier: supplier.trim(), remark: remark.trim() })}>
          {line ? 'Save' : 'Add to list'}
        </Button>
      </>}
    >
      <div className="space-y-3">
        <div className="flex items-center justify-between rounded-sm bg-surface-2 px-3 py-2.5">
          <span className="text-[13px] text-ink-2">Available stock</span>
          <b className="tnum text-[14px] text-ink">{qty(p.have)} {p.unit}</b>
        </div>
        <Field label={`Stock in (${p.unit})`} hint={q > 0 ? `After: ${qty(Number(p.have) + q)} ${p.unit}` : 'How many came in'}>
          <Input autoFocus inputMode="decimal" value={n} onChange={(e) => setN(e.target.value.replace(/[^\d.]/g, ''))} placeholder="0" />
        </Field>
        <Field label="Buying price (each)"><MoneyField value={cost} onChange={setCost} strong /></Field>
        <Field label="Selling price (each)" hint={s > 0 && c > 0 && s < c ? 'This sells below the buying price.' : undefined}>
          <MoneyField value={price} onChange={setPrice} strong invalid={s > 0 && c > 0 && s < c} />
        </Field>
        <Field label="Supplier name">
          <Input value={supplier} maxLength={120} list="ah-suppliers" onChange={(e) => setSupplier(e.target.value)} placeholder="Who sold it to you?" />
        </Field>
        <Field label="Remarks">
          <Input value={remark} maxLength={200} onChange={(e) => setRemark(e.target.value)} placeholder="If you want" />
        </Field>
      </div>
    </Modal>
  );
}

/** One list: what was sent, what the store counted, the invoice. */
function ViewList({ l, onClose, onChanged }) {
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [sure, setSure] = useState(false);
  async function cancel() {
    setBusy(true);
    try {
      await api(`/api/manager/stock-in/${l.id}/cancel`, { method: 'POST', body: {} });
      onChanged(`${l.number} cancelled.`);
    } catch (e) { setError(e.message); setBusy(false); }
  }
  const canCancel = l.status === 'store' || l.status === 'accounts';
  return (
    <Modal
      wide
      title={`${l.number} · ${l.statusLabel}`}
      description={`By ${l.by} · ${day(l.createdAt)}`}
      onClose={onClose}
      footer={<>
        {canCancel && (sure
          ? <Button variant="danger" className="mr-auto" disabled={busy} onClick={cancel}>{busy ? 'Cancelling…' : 'Yes, cancel it'}</Button>
          : <Button variant="danger" className="mr-auto" onClick={() => setSure(true)}>Cancel list</Button>)}
        <Button variant="outline" onClick={onClose}>Close</Button>
      </>}
    >
      <Alert>{error}</Alert>
      <div className="overflow-hidden rounded-sm border border-line">
        <ul className="divide-y divide-line">
          {l.items.map((i) => (
            <li key={i.productId} className={cn('flex items-center gap-3 px-3 py-2.5 text-[13px]', i.less > 0 && 'bg-warn-bg')}>
              <span className="min-w-0 flex-1">
                <b className="block truncate text-ink">{i.name}</b>
                <span data-no-caps className="block text-[13px] tabular-nums text-ink-muted">
                  Sent {qty(i.qty)} {i.unit}{i.received != null ? ` · Store got ${qty(i.received)}` : ''} · Buy {money(i.cost)} · Sell {money(i.price)}
                </span>
                <ItemWords i={i} />
              </span>
              <b className="tnum text-ink">{money(i.total)}</b>
            </li>
          ))}
        </ul>
        <div className="flex items-center justify-between border-t border-line bg-surface-2 px-3 py-2.5">
          <span className="font-bold text-ink">Total cost</span>
          <b className="tnum text-[14px] text-ink">{money(l.total)}</b>
        </div>
      </div>
      <div className="mt-3 space-y-1 text-[13px] text-ink-2">
        {l.note && <p>Note: {l.note}</p>}
        <p>Store: {l.storeBy ? `${l.storeBy} · ${day(l.storeAt)}${l.storeNote ? ` · ${l.storeNote}` : ''}` : 'not counted yet'}</p>
        <p>Accounts: {l.accountsBy ? `${l.accountsBy} · ${day(l.accountsAt)}${l.accountsNote ? ` · ${l.accountsNote}` : ''}` : 'not approved yet'}</p>
        <InvoiceFix l={l} onDone={onChanged} />
      </div>
    </Modal>
  );
}
