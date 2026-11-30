'use client';

import { useCallback, useState } from 'react';
import { ApprovalsCard } from '@/components/Approvals';
import { DiscountsCard } from '@/components/Discounts';
import Link from 'next/link';
import { api, peek } from '@/lib/api';
import { money, shortMoney, time, statusLabel, list } from '@/lib/format';
import { cn } from '@/lib/cn';
import {
  Alert, Button, Card, CardBody, CardHead, CardNote, CardTitle,
  Fresh, Skeleton, StatusChip } from '@/components/ui';
import { usePoll } from '@/lib/live';
import { Icon } from '@/components/icons';
import { useDismissed } from '@/lib/dismissed';
import { RemoveLine } from '@/components/RemoveLine';

/**
 * The manager's console.
 *
 * Dense on purpose. A manager standing in the shop wants the whole
 * position in one look, not six clicks, so everything that fits above
 * the fold is there: what we took, where it is stuck, what sells, and
 * what just happened.
 *
 * It reads from three endpoints in parallel. If one of them fails the
 * other two still draw, because a dashboard that goes blank because a
 * single report timed out is worse than one that is partly complete
 * and says so.
 *
 * On colour: the chrome is the shop's red and orange. The three
 * payment slices are orange, red and plum — a third warm hue would sit
 * on top of the other two for anyone with the commonest form of colour
 * blindness, so the third one steps out of the family. Every figure is
 * written beside its colour regardless.
 */
export default function ManagerConsole() {
  // Started from what this screen showed last time, if anything, so
  // coming back to it is instant; the fresh figures replace it a
  // moment later.
  const [d, setD] = useState(() => peek('/api/manager/dashboard'));
  const [recent, setRecent] = useState(() => {
    const r = peek('/api/orders?limit=7');
    return r ? list(r.orders).slice(0, 7) : null;
  });
  const [error, setError] = useState('');
  const [todo, setTodo] = useState(() => peek('/api/manager/stock/control')?.todo || null);
  const [credit, setCredit] = useState(() => peek('/api/credit') || null);
  const { hide, visible } = useDismissed();

  const load = useCallback(async () => {
    const [dash, orders, stock, owed] = await Promise.allSettled([
      api('/api/manager/dashboard'),
      api('/api/orders?limit=7'),
      api('/api/manager/stock/control'),
      api('/api/credit'),
    ]);
    if (stock.status === 'fulfilled') setTodo(list(stock.value.todo));
    if (owed.status === 'fulfilled') setCredit(owed.value);

    if (dash.status === 'fulfilled') setD(dash.value);
    if (orders.status === 'fulfilled') setRecent(list(orders.value.orders).slice(0, 7));

    const failed = [dash, orders].filter((r) => r.status === 'rejected');
    setError(failed.length === 2 ? failed[0].reason.message : '');
    if (dash.status === 'rejected') throw dash.reason; // lets the poll back off
  }, []);

  const { at, failing } = usePoll(load, 20000);

  if (error && !d) return <Alert>{error}</Alert>;
  if (!d) return <ConsoleSkeleton />;

  const days = list(d.last7Days);
  const earlier = days.slice(0, -1);
  const average = earlier.length
    ? Math.round(earlier.reduce((s, x) => s + x.total, 0) / earlier.length)
    : 0;
  const delta = average ? Math.round(((d.salesToday - average) / average) * 100) : null;

  const stage = d.byStage || {};
  const waiting = (stage.cashier || 0) + (stage.accounts || 0) + (stage.store || 0);
  const low = list(d.lowStock);
  const shown = visible(todo);

  return (
    <>
      <header className="mb-3 flex flex-wrap items-center justify-between gap-3">
        <div className="min-w-0">
          <h1 className="font-display text-[30px] font-black leading-tight tracking-[-.02em] text-ink">Today</h1>
          <p className="text-[13px] text-ink-muted">
            {new Date().toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long' })}
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-2">
          <Fresh at={at} failing={failing} />
          <Button asChild variant="outline" size="sm"><Link href="/manager/reports">Reports</Link></Button>
          <Button asChild size="sm"><Link href="/manager/orders">All orders</Link></Button>
        </div>
      </header>

      {/* The owner's short list: what is wrong, in plain words. */}
      {shown.length > 0 && (
        <section className="mb-3 overflow-hidden rounded-xl border border-line bg-surface">
          <div className="flex items-center justify-between gap-3 border-b border-line px-3.5 py-2">
            <h2 className="flex items-center gap-2 font-display text-[18px] font-extrabold text-ink">
              Check these
              <span className="tnum rounded-full bg-bad-bg px-2 py-px text-[13px] font-bold text-bad">{shown.length}</span>
            </h2>
            <div className="flex items-center gap-3">
              <button type="button" onClick={() => hide(shown.map((t) => t.text))} className="text-[13px] font-semibold text-ink-muted hover:text-bad hover:underline">Remove all</button>
              <Link href="/manager/stock" className="text-[13px] font-semibold text-brand hover:underline">See all</Link>
            </div>
          </div>
          <ul className="divide-y divide-line">
            {shown.slice(0, 5).map((t) => (
              <li key={t.text} className="flex items-stretch">
                <Link href={t.link.startsWith('#') ? `/manager/stock${t.link}` : t.link} className="flex min-w-0 flex-1 items-center gap-2.5 px-3.5 py-1.5 text-[13px] text-ink hover:bg-surface-2">
                  <span aria-hidden="true" className={cn('grid size-5 shrink-0 place-items-center rounded-md text-[13px] font-extrabold', t.level === 'bad' ? 'bg-bad-bg text-bad' : t.level === 'warn' ? 'bg-warn-bg text-warn' : 'bg-info-bg text-info')}>
                    {t.level === 'bad' ? '!' : 'i'}
                  </span>
                  <span className="min-w-0 flex-1">{t.text}</span>
                  <span aria-hidden="true" className="text-ink-faint">›</span>
                </Link>
                <RemoveLine onClick={() => hide([t.text])} />
              </li>
            ))}
          </ul>
        </section>
      )}

      <Alert>{error}</Alert>

      {/* ── The row of figures ─────────────────────────────────────── */}
      {/* Two across on a phone, the day's sales across the top. One per
          row put five tiles between the manager and everything else. */}
      <div className="mb-3 grid grid-cols-2 gap-2.5 md:grid-cols-3 2xl:grid-cols-4">
        {/* Sales across the top until there is room for all five in a row,
            so no width leaves an empty gap. */}
        <Tile wide hero icon={Icon.cash()} label="Sales today" value={money(d.salesToday)} note={delta === null ? (d.salesToday ? 'first sales this week' : 'nothing yet') : `${delta >= 0 ? '↑' : '↓'} ${Math.abs(delta)}% vs average`} href="/manager/reports" />
        <Tile icon={Icon.receipt()} label="Orders today" value={String(d.ordersToday)} note={waiting ? `${waiting} still open` : 'all done'} href="/manager/orders" />
        <Tile icon={Icon.clock()} label="Waiting" value={String(waiting)} note="at Accounts or the store" tone={waiting ? 'warn' : 'ok'} href="/manager/orders" />
        <Tile icon={Icon.box()} label="Low on stock" value={String(low.length)} note={low.length ? 'buy soon' : 'all stocked'} tone={low.length ? 'bad' : 'ok'} href="/manager/stock" />
      </div>

      <DiscountsCard />
      <ApprovalsCard />
      {credit?.summary && <CreditCard c={credit} />}

      {/* Kept short on purpose: charts and long lists live in Reports
          and Stock. Here, only the latest orders. */}
      <Panel title="Latest orders" link={{ href: '/manager/orders', label: 'All orders' }}>
        <Latest rows={recent} />
      </Panel>
    </>
  );
}

/* ── Pieces ───────────────────────────────────────────────────────── */

/** Customers who owe the shop: the money out on credit at a glance. */
function CreditCard({ c }) {
  const s = c.summary;
  const top = list(c.accounts).filter((a) => a.owed > 0).slice(0, 4);
  const max = Math.max(1, ...top.map((a) => a.owed));
  const fig = (label, value, tone) => (
    <div className="min-w-0">
      <span className="block text-[13px] font-semibold text-ink-muted">{label}</span>
      <b className={cn('tnum block truncate font-display text-[19px] font-extrabold sm:text-[21px]', tone || 'text-ink')}>{value}</b>
    </div>
  );
  return (
    <section className="mb-3 overflow-hidden rounded-xl border border-line bg-surface">
      <div className="flex items-center justify-between border-b border-line px-3.5 py-2">
        <h2 className="font-display text-[18px] font-extrabold text-ink">Loans</h2>
        <Link href="/manager/credit" className="text-[13px] font-semibold text-brand-dark hover:underline">Open loans →</Link>
      </div>
      <div className="grid gap-4 p-3.5 2xl:grid-cols-[1.1fr_1fr]">
        <div className="grid grid-cols-2 gap-3 sm:grid-cols-4">
          {fig('Not paid yet', money(Math.max(0, s.owed)))}
          {fig('Late', money(s.overdue), s.overdue ? 'text-bad' : 'text-ok')}
          {fig('Taken on loan today', money(s.soldToday))}
          {fig('Paid in today', money(s.paidToday), 'text-ok')}
          <p className="col-span-2 text-[13px] text-ink-muted sm:col-span-4">
            {s.owing} not paid · {s.overdueCount} late{s.paidAhead > 0 ? ` · ${money(s.paidAhead)} paid ahead` : ''}
          </p>
        </div>
        <ul className="space-y-1.5">
          {!top.length && <li className="text-[13px] text-ink-muted">Nobody owes the shop.</li>}
          {top.map((a) => (
            <li key={a.customerId} className="flex items-center gap-2.5 text-[13px]">
              <span className="w-[110px] shrink-0 truncate text-ink-2">{a.name}</span>
              <span className="h-1.5 flex-1 overflow-hidden rounded-full bg-surface-sunk">
                <span className={cn('block h-full rounded-full', a.overdue ? 'bg-bad' : 'bg-fill')} style={{ width: `${(a.owed / max) * 100}%` }} />
              </span>
              <span className="tnum w-[92px] shrink-0 text-right font-semibold text-ink">{shortMoney(a.owed)}</span>
            </li>
          ))}
        </ul>
      </div>
    </section>
  );
}

/** One small figure. Small on purpose: the whole day fits on one screen. */
function Tile({ label, value, note, hero, tone, href, icon, wide }) {
  const chip = hero
    ? 'bg-on-fill/10 text-on-fill'
    : tone === 'bad' ? 'bg-bad-bg text-bad' : tone === 'warn' ? 'bg-warn-bg text-warn' : tone === 'ok' ? 'bg-ok-bg text-ok' : 'bg-brand-soft text-brand';
  const body = (
    <>
      <span className="flex items-center justify-between gap-2">
        <span className={cn('text-[13px] font-semibold', hero ? 'text-on-fill/80' : 'text-ink-muted')}>{label}</span>
        {icon && <span className={cn('grid size-7 shrink-0 place-items-center rounded-lg [&>svg]:size-4', chip)}>{icon}</span>}
      </span>
      <span className={cn('tnum mt-1 block truncate font-display text-[23px] sm:text-[26px] font-extrabold leading-tight tracking-tight', hero ? 'text-on-fill' : tone === 'bad' ? 'text-bad' : tone === 'warn' ? 'text-warn' : 'text-ink')}>{value}</span>
      {note && <span className={cn('mt-0.5 block truncate text-[13px]', hero ? 'text-on-fill/75' : 'text-ink-muted')}>{note}</span>}
    </>
  );
  const cls = cn(
    'block min-w-0 rounded-xl border px-3.5 py-3 transition-[background-color,transform] duration-150 active:scale-[0.98]',
    wide && 'col-span-2 md:col-span-4 2xl:col-span-1',
    hero ? 'border-transparent bg-fill hover:bg-[#86c445]' : 'border-line bg-surface hover:border-line-firm hover:bg-surface-2'
  );
  return href ? <Link href={href} className={cls}>{body}</Link> : <div className={cls}>{body}</div>;
}


function Panel({ title, note, link, flush, children }) {
  return (
    <Card>
      <CardHead className="items-center px-3.5 py-2 sm:px-3.5">
        <div className="min-w-0">
          <CardTitle>{title}</CardTitle>
          {note && <CardNote className="text-[13px]">{note}</CardNote>}
        </div>
        {link && (
          <Link
            href={link.href}
            className="whitespace-nowrap text-[13px] font-semibold text-brand-dark underline-offset-2 hover:underline"
          >
            {link.label} →
          </Link>
        )}
      </CardHead>
      {flush ? children : <CardBody className="p-3.5 sm:p-3.5">{children}</CardBody>}
    </Card>
  );
}

const None = ({ children }) => (
  <p className="py-4 text-center text-[13px] text-ink-muted">{children}</p>
);

function Latest({ rows }) {
  if (!rows) return <None>Loading…</None>;
  if (!rows.length) return <None>No orders yet.</None>;

  return (
    <ul className="-my-1 divide-y divide-line">
      {rows.slice(0, 5).map((o) => (
        <li key={o.id}>
          <Link
            href={`/manager/orders/${o.id}`}
            className="block rounded-lg px-2 py-1.5 text-[13px] transition-colors duration-150 hover:bg-surface-2"
          >
            <span className="flex items-baseline justify-between gap-3">
              <span className="tnum font-bold text-ink">{o.order_no}</span>
              <span className="tnum font-semibold text-ink">{money(o.total)}</span>
            </span>
            <span className="mt-0.5 flex items-center justify-between gap-3">
              <span className="min-w-0 truncate text-[13px] text-ink-muted">
                {o.company_name || o.ordered_by_name} · {time(o.created_at)}
              </span>
              <StatusChip status={o.status}>{statusLabel(o.status)}</StatusChip>
            </span>
          </Link>
        </li>
      ))}
    </ul>
  );
}

function ConsoleSkeleton() {
  return (
    <>
      <h1 className="mb-4 font-display text-[30px] font-black tracking-[-.02em] text-ink">The shop today</h1>
      <div className="mb-4 grid grid-cols-2 gap-3 lg:gap-3 xl:grid-cols-5">
        {[0, 1, 2, 3, 4].map((i) => <Skeleton key={i} className={i === 0 ? 'col-span-2 h-[150px] rounded-2xl sm:col-span-1' : 'h-[150px] rounded-2xl'} />)}
      </div>
      <div className="grid gap-3 xl:grid-cols-2">
        <Skeleton className="h-[250px]" />
        <Skeleton className="h-[250px]" />
      </div>
    </>
  );
}
