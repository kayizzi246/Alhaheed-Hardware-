'use client';

import { useEffect, useRef, useState } from 'react';
import Link from 'next/link';
import { api, peek } from '@/lib/api';
import { money, list } from '@/lib/format';
import { cn } from '@/lib/cn';
import { Button, Card } from '@/components/ui';
import ReceivePayment from '@/components/ReceivePayment';
import { CustomerPick } from '@/components/CustomerPick';
import SaleBlocked from '@/components/SaleBlocked';
import { PosShelf, PosTicket } from '@/components/Pos';

/**
 * A sale at the counter, on the till.
 *
 * For somebody standing in front of the cashier: no app, no account
 * needed. Ring up the items, say who it is for if they want to, then
 * press how they pay. It becomes an ordinary order, so the receipt,
 * Accounts checking it and the store releasing the goods all happen
 * exactly as for an order from the app.
 */
const ICON = {
  cash: <svg viewBox="0 0 20 20" className="size-4" aria-hidden="true"><rect x="2" y="5" width="16" height="10" rx="2" fill="none" stroke="currentColor" strokeWidth="1.7" /><circle cx="10" cy="10" r="2.2" fill="none" stroke="currentColor" strokeWidth="1.7" /></svg>,
  momo: <svg viewBox="0 0 20 20" className="size-4" aria-hidden="true"><rect x="6" y="2" width="8" height="16" rx="2" fill="none" stroke="currentColor" strokeWidth="1.7" /><path d="M9 15h2" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" /></svg>,
  card: <svg viewBox="0 0 20 20" className="size-4" aria-hidden="true"><rect x="2" y="4" width="16" height="12" rx="2" fill="none" stroke="currentColor" strokeWidth="1.7" /><path d="M2 8h16" stroke="currentColor" strokeWidth="1.7" /></svg>,
  loan: <svg viewBox="0 0 20 20" className="size-4" aria-hidden="true"><path d="M3 7l7-4 7 4M4 8v7M8 8v7M12 8v7M16 8v7M2 17h16" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" strokeLinejoin="round" /></svg>,
};

export default function CounterSale() {
  const [products, setProducts] = useState(() => {
    const r = peek('/api/products');
    return r ? list(r.products) : null;
  });
  const [error, setError] = useState('');
  const [attempt, setAttempt] = useState(0);
  const [basket, setBasket] = useState([]); // [{ product, qty }]

  // Who it is for: null (walk-in), a customer picked from the list, or
  // { isNew, name, phone } for somebody new.
  const [who, setWho] = useState(null);
  const [how, setHow] = useState('pickup');
  const [address, setAddress] = useState('');
  // The picked customer's loan account, so the till can show what is left
  // and warn when a sale on credit goes over it.
  const [credit, setCredit] = useState(null);

  const [busy, setBusy] = useState(false);
  const [problem, setProblem] = useState('');
  const [blocked, setBlocked] = useState(null);
  const [paying, setPaying] = useState(null); // { order, method }
  const [done, setDone] = useState(null);
  const [lastMethod, setLastMethod] = useState('cash');
  const search = useRef(null);

  useEffect(() => {
    api('/api/products')
      .then((r) => { setProducts(list(r.products)); setError(''); })
      .catch((e) => setError(e.message));
  }, [attempt]);

  useEffect(() => { search.current?.focus(); }, []);

  // Load the loan account whenever a saved customer is picked.
  const knownId = who && !who.isNew ? who.id : 0;
  useEffect(() => {
    let live = true;
    setCredit(null);
    if (knownId) {
      api(`/api/credit/${knownId}?forSale=1`)
        .then((r) => { if (live) setCredit(r.account && r.account.status !== 'none' ? r.account : null); })
        .catch(() => {});
    }
    return () => { live = false; };
  }, [knownId]);

  function add(p) {
    setProblem('');
    setBasket((b) => {
      const line = b.find((l) => l.product.id === p.id);
      if (!line) return [...b, { product: p, qty: 1 }];
      if (line.qty >= Number(p.stock_available)) return b;
      return b.map((l) => (l.product.id === p.id ? { ...l, qty: l.qty + 1 } : l));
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

  function reset() {
    setBasket([]);
    setWho(null);
    setHow('pickup');
    setAddress('');
    setProblem('');
    setBlocked(null);
    search.current?.focus();
  }

  const known = who && !who.isNew ? who : null;
  const isNew = !!who?.isNew;
  const name = isNew ? who.name : '';
  const total = basket.reduce((s, l) => s + l.qty * Number(l.product.price || 0), 0);
  const ready =
    basket.length > 0 &&
    !busy &&
    (!isNew || (name.trim().length >= 2 && who.phone.replace(/\D/g, '').length >= 9)) &&
    (how !== 'delivery' || address.trim().length > 0);

  // Who can take it on credit: a saved customer whose credit is not
  // stopped. Late or above the limit only warns; the sale still goes.
  const creditLeft = credit ? Math.max(0, Number(credit.limit) - Number(credit.owed)) : 0;
  const creditBlock = !known
    ? 'Add a customer first'
    : !credit || credit.status !== 'active'
    ? 'No loan for this customer'
    : null;
  const creditOver = credit ? Number(credit.owed) + total - Number(credit.limit) : 0;
  const creditWarn = creditBlock || !basket.length
    ? null
    : Number(credit.overdue) > 0
    ? `${money(credit.overdue)} is late`
    : creditOver > 0
    ? `Above limit by ${money(creditOver)}`
    : null;

  async function ring(method, override) {
    if (!ready) return;
    setBusy(true);
    setProblem('');
    setBlocked(null);
    setLastMethod(method);
    try {
      const body = {
        items: basket.map((l) => ({ productId: l.product.id, quantity: l.qty })),
        fulfilment: how,
        address: how === 'delivery' ? address.trim() : '',
        ...(typeof override === 'string' ? { override } : {}),
      };
      if (known) body.customerId = known.id;
      else if (isNew) { body.phone = who.phone.trim(); body.name = name.trim(); body.welcome = true; }
      const r = await api('/api/cashier/orders', { method: 'POST', body });
      setPaying({ order: r.order, method });
    } catch (e) {
      if (e.code === 'ah_sale_blocked') setBlocked(e);
      else setProblem(e.message);
    } finally {
      setBusy(false);
    }
  }

  // ── After the sale ─────────────────────────────────────────────────
  if (done) {
    return (
      <Card className="mx-auto mt-4 max-w-md overflow-hidden">
        <div className="bg-navy px-4 py-4 text-center text-on-fill">
          <p className="text-[12px] font-bold tracking-[.12em] text-on-fill/75">{done.cancelled ? 'Cancelled' : done.waiting ? 'Saved · not paid' : 'Paid'}</p>
          <p className="tnum mt-1 font-mono text-[20px] font-bold text-on-fill">{done.orderNo}</p>
        </div>
        <div className="px-4 py-4 text-center">
          <p className="mx-auto max-w-sm text-[13px] leading-relaxed text-ink-2">
            {done.cancelled
              ? 'This sale is cancelled. Nothing was paid.'
              : done.waiting
              ? done.owner ? 'Waiting for the owner to allow the credit. It stays in Orders until they answer.' : 'Saved. Take the money from Orders.'
              : <>Receipt <strong className="tnum text-ink">{done.receiptNo}</strong>. The order went to the store.</>}
          </p>
          <div className="mt-5 flex flex-wrap justify-center gap-2">
            <Button size="lg" onClick={() => { setDone(null); reset(); }}>Next sale</Button>
            <Link href={done.waiting || done.cancelled ? '/accounts/orders' : '/accounts/receipts'} className="inline-flex h-11 items-center rounded-sm border border-line px-4 text-[13px] font-semibold text-ink hover:bg-surface-2">
              {done.waiting || done.cancelled ? 'Order queue' : 'Receipts'}
            </Link>
          </div>
        </div>
      </Card>
    );
  }

  // Who it is for, compact, at the top of the ticket.
  const customer = (
    <div className="space-y-2 border-b border-line bg-surface-2 px-3 py-2.5">
      {/* Pick a customer from the list, add a new one, or leave it: walk-in. */}
      <div className="flex">
        <CustomerPick value={who} onChange={setWho} />
      </div>
      <div className="flex h-8 overflow-hidden rounded-md border border-line text-[13px] font-semibold">
        {[['pickup', 'Takes now'], ['delivery', 'Deliver']].map(([k, l]) => (
          <button key={k} type="button" onClick={() => setHow(k)} className={cn('flex-1', how === k ? 'bg-navy text-on-fill' : 'bg-surface text-ink-2')}>{l}</button>
        ))}
      </div>
      {how === 'delivery' && (
        <input value={address} onChange={(e) => setAddress(e.target.value)} placeholder="Deliver to: Ntinda, behind the church" className="h-9 w-full rounded-md border border-line bg-surface px-2.5 text-[13px] outline-none focus:border-fill" />
      )}
      {/* The loan account at a glance: what is left, or why credit is shut. */}
      {known && (
        <div className={cn('rounded-md px-2.5 py-1.5 text-[12px] font-semibold',
          !credit || credit.status !== 'active' ? 'bg-surface text-ink-muted'
          : creditWarn ? 'bg-bad-bg text-bad' : 'bg-ok-bg text-ok')}>
          {!credit || credit.status !== 'active'
            ? 'No loan for this customer'
            : <>Loan left <span className="tnum">{money(creditLeft)}</span> of <span className="tnum">{money(credit.limit)}</span></>}
          {creditWarn && <span className="mt-0.5 block font-semibold">{creditWarn}. You can still sell on credit.</span>}
        </div>
      )}
    </div>
  );

  return (
    <>
      <div className="mb-3 flex flex-wrap items-center justify-between gap-2">
        <div>
          <h1 className="text-[16px] font-extrabold text-ink">Till · New sale</h1>
          <p className="text-[13px] text-ink-muted">Tap items, or type a code and press Enter.</p>
        </div>
        <Link href="/accounts/orders" className="text-[13px] font-semibold text-brand-dark hover:underline">Order queue →</Link>
      </div>

      {blocked && (
        <div className="mb-3">
          <SaleBlocked error={blocked} busy={busy} onOverride={(why) => ring(lastMethod, why)} onCancel={() => setBlocked(null)} />
        </div>
      )}

      <div className="grid grid-cols-[minmax(0,1fr)] gap-3 lg:h-[calc(100vh-150px)] lg:grid-cols-[minmax(0,1fr)_400px]">
        <div className="flex h-[60vh] min-h-0 flex-col lg:h-auto [&>*]:flex-1">
          <PosShelf
            products={products}
            basket={basket}
            onAdd={add}
            searchRef={search}
            loading={!products && !error}
            error={!products ? error : ''}
            onRetry={() => setAttempt((n) => n + 1)}
          />
        </div>
        <PosTicket
          basket={basket}
          onQty={setQty}
          onClear={reset}
          title="Counter sale"
          sub={known ? `For ${known.fullName}` : isNew && name.trim() ? `New customer · ${name.trim()}` : 'Walk-in customer'}
          top={customer}
          busy={busy}
          problem={problem}
          payKeys={[
            { key: 'cash', primary: true, icon: ICON.cash, label: `Cash · ${money(total)}`, onClick: () => ring('cash'), disabled: !ready },
            { key: 'momo', icon: ICON.momo, label: 'Mobile Money', onClick: () => ring('mobile_money'), disabled: !ready },
            { key: 'card', icon: ICON.card, label: 'Card', onClick: () => ring('card'), disabled: !ready },
            { key: 'loan', icon: ICON.loan, label: !known ? 'On credit (needs customer)' : creditBlock && basket.length > 0 ? creditBlock : 'On credit', onClick: () => ring('credit'), disabled: !ready || !known || !!creditBlock },
          ]}
        />
      </div>

      {paying && (
        <ReceivePayment
          order={paying.order}
          initialMethod={paying.method}
          onClose={() => {
            // Closed without paying: the sale is kept in the queue,
            // never silently thrown away, and never made twice.
            setDone({ orderNo: paying.order.order_no, waiting: true });
            setPaying(null);
          }}
          onDone={(receiptNo, more) => {
            setDone({ orderNo: paying.order.order_no, receiptNo, waiting: !!more?.waiting, owner: !!more?.waiting });
            setPaying(null);
          }}
          onCancelled={(orderNo) => {
            setDone({ orderNo, cancelled: true });
            setPaying(null);
          }}
        />
      )}
    </>
  );
}
