'use client';

import Link from 'next/link';
import {
  Banknote, Bell, CheckCheck, ChevronRight, HandCoins, Package, Percent,
  RotateCcw, ShieldQuestion, ShoppingCart, Store, Truck, Wallet, X, XCircle,
} from 'lucide-react';
import { ago, money, list } from '@/lib/format';
import { nextStep } from '@/lib/alerts';
import { openOrder } from '@/components/OrderModal';
import { cn } from '@/lib/cn';
import { Button } from '@/components/ui';

/** The picture and colour of each kind of alert. */
const LOOK = {
  placed: [ShoppingCart, 'info'],
  counter_sale: [ShoppingCart, 'info'],
  payment_received: [Banknote, 'ok'],
  credit_payment: [Banknote, 'ok'],
  loan_payment_told: [HandCoins, 'ok'],
  loan_payment_refused: [XCircle, 'bad'],
  store_short: [Store, 'bad'],
  store_closed: [Store, 'bad'],
  store_cancelled: [Store, 'bad'],
  store_received: [Store, 'info'],
  discount_asked: [Percent, 'warn'],
  approval_requested: [ShieldQuestion, 'warn'],
  return_asked: [RotateCcw, 'warn'],
  return_received: [RotateCcw, 'info'],
  return_refunded: [RotateCcw, 'ok'],
  return_refused: [RotateCcw, 'bad'],
  released: [Truck, 'ok'],
  part_released: [Truck, 'info'],
  verified: [CheckCheck, 'ok'],
  cancelled: [XCircle, 'bad'],
  rejected: [XCircle, 'bad'],
};
const look = (action = '') => LOOK[action]
  || (/^discount/.test(action) ? [Percent, 'info']
    : /^(credit|expense|till|bill)/.test(action) ? [Wallet, 'info']
      : /^(stock|product|po_|price|category)/.test(action) ? [Package, 'info'] : [Bell, 'off']);

const TONE = {
  ok: 'bg-ok-bg text-ok',
  warn: 'bg-warn-bg text-warn',
  bad: 'bg-bad-bg text-bad',
  info: 'bg-info-bg text-info',
  off: 'bg-surface-sunk text-ink-2',
};

const qty = (n) => Number(n || 0).toLocaleString('en-UG', { maximumFractionDigits: 2 });

/** "4 pc", "2.5 m": a small box for each kind of goods. */
function Goods({ n }) {
  const items = list(n.items);
  if (!items.length) return null;
  return (
    <ul className="mt-2 flex flex-wrap gap-1.5">
      {items.map((i, k) => (
        <li key={k} className="max-w-full rounded-lg bg-surface-sunk px-2 py-1 text-[12.5px] leading-snug text-ink-2 [overflow-wrap:anywhere]">
          <b className="tnum font-semibold text-ink">{qty(i.qty)} {i.unit}</b> {i.name}
          {i.missing > 0 && <span className="tnum font-semibold text-bad"> · {qty(i.missing)} not given</span>}
        </li>
      ))}
      {n.more > 0 && <li className="px-1 py-1 text-[12.5px] text-ink-muted">+ {n.more} more</li>}
    </ul>
  );
}

/**
 * One alert with its whole story: which order, whose, what goods, why,
 * how much, who did it, how it stands now, and the next thing to do.
 *
 * `earlier` are older alerts about the same order, in one line each.
 */
export function AlertRow({ n, role, earlier = [], onRemove, onOpen, busy, children }) {
  const [Icon, tone] = look(n.action);
  const go = nextStep(n, role);
  const no = n.order_no || n.number;
  const who = [n.customer, n.phone].filter(Boolean).join(' · ');
  // An older server sends only the two lines.
  const note = 'note' in n ? n.note : (n.body !== n.title ? n.body : '');
  return (
    <div className="flex items-start gap-3.5">
      {children}
      <span className={cn('mt-0.5 grid size-10 shrink-0 place-items-center rounded-2xl', TONE[tone])}>
        <Icon className="size-5" strokeWidth={2.2} />
      </span>
      <div className="min-w-0 flex-1">
        <div className="flex flex-wrap items-start justify-between gap-x-4 gap-y-1">
          <div className="min-w-0">
            <p className="flex flex-wrap items-center gap-x-2 gap-y-1 text-[15.5px] font-bold leading-snug text-ink">
              {n.title}
              {!!no && !String(n.title).includes(no) && <span className="tnum rounded-md bg-ink px-2 py-0.5 text-[12px] font-bold text-surface">{no}</span>}
            </p>
            {who && <p className="mt-0.5 text-[12.5px] text-ink-2 [overflow-wrap:anywhere]">{who}</p>}
          </div>
          <div className="flex flex-wrap items-center gap-2">
            {n.amount > 0 && <span className="tnum text-[14.5px] font-semibold text-ink">{money(n.amount)}</span>}
            {n.state && <span className={cn('whitespace-nowrap rounded-full px-2.5 py-1 text-[12px] font-semibold', TONE[n.tone] || TONE.off)}>{n.state}</span>}
          </div>
        </div>

        <Goods n={n} />

        {(n.reason || note) && (
          <p className="mt-2 text-[12.5px] leading-relaxed text-ink-2 [overflow-wrap:anywhere]">
            {n.reason && <><span className="text-ink-muted">Why:</span> <b className="font-semibold text-ink">{n.reason}</b></>}
            {n.reason && note && note !== n.reason && ' · '}
            {note && note !== n.reason && note}
          </p>
        )}

        {earlier.length > 0 && (
          <ul className="mt-2 space-y-1 border-l-2 border-line pl-3">
            {earlier.slice(0, 3).map((e) => (
              <li key={e.id} className="text-[12.5px] text-ink-muted">{e.title} · <span className="tnum">{ago(e.created_at)}</span></li>
            ))}
            {earlier.length > 3 && <li className="text-[12.5px] text-ink-muted">+ {earlier.length - 3} more before</li>}
          </ul>
        )}

        <div className="mt-2.5 flex flex-wrap items-center justify-between gap-2">
          <span className="tnum text-[12.5px] text-ink-muted">{ago(n.created_at)}{n.by && n.by !== n.customer && ` · by ${n.by}`}</span>
          <span className="flex items-center gap-2">
            {onRemove && (
              <button type="button" disabled={busy} onClick={onRemove} className="rounded-[9px] border border-bad/25 bg-bad-bg px-3.5 py-2 text-[13px] font-bold text-bad transition-[transform,border-color] duration-150 hover:border-bad/55 active:scale-[.97]">
                Delete
              </button>
            )}
            {go?.order && (
              <Button size="sm" variant={n.todo ? undefined : 'outline'} onClick={() => { onOpen?.(); openOrder(go.order); }}>
                {go.label} <ChevronRight className="size-4" />
              </Button>
            )}
            {go && !go.order && (
              <Button asChild size="sm" variant={n.todo ? undefined : 'outline'}>
                <Link href={go.href} onClick={onOpen}>{go.label} <ChevronRight className="size-4" /></Link>
              </Button>
            )}
          </span>
        </div>
      </div>
    </div>
  );
}

/** A new alert sliding in over whatever page is open. */
export function AlertToast({ n, role, onClose }) {
  const [, tone] = look(n.action);
  return (
    <div
      role="alert"
      className={cn(
        'relative w-[400px] font-sans max-w-[calc(100vw-32px)] rounded-[12px] border bg-surface p-4 pr-11 shadow-lg',
        tone === 'bad' ? 'border-2 border-bad' : 'border-line'
      )}
    >
      <AlertRow n={n} role={role} onOpen={onClose} />
      <button type="button" aria-label="Close" onClick={onClose} className="absolute right-2.5 top-2.5 grid size-8 place-items-center rounded-full text-ink-muted hover:bg-surface-sunk hover:text-ink">
        <X className="size-4" />
      </button>
    </div>
  );
}
