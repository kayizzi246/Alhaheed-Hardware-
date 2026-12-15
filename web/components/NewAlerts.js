'use client';

import { useCallback, useState } from 'react';
import Link from 'next/link';
import {
  Banknote, ChevronRight, HandCoins, Percent, RotateCcw, ShieldQuestion,
  ShoppingCart, Store, XCircle,
} from 'lucide-react';
import { api, getUser } from '@/lib/api';
import { HOME } from '@/lib/roles';
import { usePoll } from '@/lib/live';
import { time, list } from '@/lib/format';
import { SHOW, orderHref } from '@/lib/alerts';
import { cn } from '@/lib/cn';
import { Button } from '@/components/ui';

/**
 * New alerts, on top of the first page (manager and Accounts): new
 * orders, payments, the store short of goods, discounts, returns. They
 * come in by themselves, with no page reload. "Seen" clears the box.
 */
const LOOK = {
  placed: { Icon: ShoppingCart, tone: 'bg-info-bg text-info' },
  payment_received: { Icon: Banknote, tone: 'bg-ok-bg text-ok' },
  loan_payment_told: { Icon: HandCoins, tone: 'bg-ok-bg text-ok' },
  store_short: { Icon: Store, tone: 'bg-bad-bg text-bad' },
  store_closed: { Icon: Store, tone: 'bg-bad-bg text-bad' },
  store_cancelled: { Icon: Store, tone: 'bg-bad-bg text-bad' },
  discount_asked: { Icon: Percent, tone: 'bg-warn-bg text-warn' },
  approval_requested: { Icon: ShieldQuestion, tone: 'bg-warn-bg text-warn' },
  return_asked: { Icon: RotateCcw, tone: 'bg-warn-bg text-warn' },
  return_received: { Icon: RotateCcw, tone: 'bg-info-bg text-info' },
  cancelled: { Icon: XCircle, tone: 'bg-bad-bg text-bad' },
  rejected: { Icon: XCircle, tone: 'bg-bad-bg text-bad' },
};
const MOST = 5;

export function NewAlerts() {
  const [rows, setRows] = useState([]);
  const [busy, setBusy] = useState(false);

  const load = useCallback(async () => {
    const r = await api('/api/notifications');
    setRows(list(r.notifications).filter((x) => !Number(x.read) && !Number(x.mine) && SHOW.includes(x.action)
      // The manager has these in red, above (StoreAlerts).
      && !(getUser()?.role === 'manager' && x.action.startsWith('store_'))));
  }, []);
  usePoll(load, 20000);

  async function seen() {
    setBusy(true);
    try {
      await api('/api/notifications/read-all', { method: 'POST' });
      setRows([]);
    } catch { /* stays on screen; try again */ }
    setBusy(false);
  }

  if (!rows.length) return null;
  const home = HOME[getUser()?.role] || '';
  return (
    <section aria-label="New alerts" className="mb-6 overflow-hidden rounded-[24px] border border-line bg-surface animate-rise-in">
      <div className="flex items-center justify-between gap-3 border-b border-line px-5 py-3.5">
        <h2 className="flex items-center gap-2.5 font-display text-[18px] font-bold tracking-[-0.02em] text-ink">
          <span className="relative flex size-2.5">
            <span className="absolute inline-flex size-full animate-ping rounded-full bg-brand opacity-60 motion-reduce:animate-none" />
            <span className="relative inline-flex size-2.5 rounded-full bg-brand" />
          </span>
          New alerts · {rows.length}
        </h2>
        <div className="flex items-center gap-2">
          <Button size="sm" variant="outline" onClick={seen} disabled={busy}>Seen</Button>
          <Link href="/notifications" className="hidden items-center gap-1 text-[13px] font-semibold text-ink hover:text-brand sm:inline-flex">
            All alerts <ChevronRight className="size-4" />
          </Link>
        </div>
      </div>
      <ul className="divide-y divide-line">
        {rows.slice(0, MOST).map((n, i) => {
          const { Icon, tone } = LOOK[n.action] || LOOK.placed;
          return (
            <li key={n.id} className="animate-rise-in" style={{ animationDelay: `${i * 40}ms` }}>
              <Link href={orderHref(home, n.order_id)} className="flex items-center gap-3.5 px-5 py-3 transition-colors hover:bg-surface-2">
                <span className={cn('grid size-10 shrink-0 place-items-center rounded-2xl', tone)}>
                  <Icon className="size-5" strokeWidth={2.2} />
                </span>
                <span className="min-w-0 flex-1">
                  <b className="block truncate text-[14px] font-semibold text-ink">{n.title}</b>
                  {n.body && <span className="block truncate text-[13px] text-ink-muted">{n.body}</span>}
                </span>
                <span className="tnum shrink-0 text-[12.5px] text-ink-faint">{time(n.created_at)}</span>
                <ChevronRight className="size-4 shrink-0 text-ink-faint" />
              </Link>
            </li>
          );
        })}
      </ul>
      {rows.length > MOST && (
        <Link href="/notifications" className="block border-t border-line px-5 py-2.5 text-center text-[13px] font-semibold text-brand hover:bg-surface-2">
          {rows.length - MOST} more
        </Link>
      )}
    </section>
  );
}
