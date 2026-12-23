'use client';

import { useEffect, useMemo, useState } from 'react';
import dynamic from 'next/dynamic';
import Link from 'next/link';
import { useQuery } from '@tanstack/react-query';
import { motion, animate, MotionConfig } from 'motion/react';
import { toast } from 'sonner';
import * as Tooltip from '@radix-ui/react-tooltip';
import {
  Banknote, Check, ChevronLeft, ChevronRight, CircleAlert, CircleCheck, HandCoins,
  Info, PackageOpen, Receipt, ShoppingCart, Store, Wallet, X,
} from 'lucide-react';
import { ApprovalsCard } from '@/components/Approvals';
import { DiscountsCard } from '@/components/Discounts';
import { NewAlerts } from '@/components/NewAlerts';
import { StoreAlerts } from '@/components/StoreAlerts';
import { api, peek } from '@/lib/api';
import { money, shortMoney, statusLabel, list } from '@/lib/format';
import { cn } from '@/lib/cn';
import { Alert, Card, CardBody, CardHead, CardTitle, Segmented, Skeleton, StatusChip } from '@/components/ui';
import { useDismissed } from '@/lib/dismissed';
import { usePrefs } from '@/lib/prefs';

const SalesChart = dynamic(() => import('@/components/SalesChart'), { ssr: false, loading: () => <Skeleton className="h-full" /> });

/**
 * The manager's Today page.
 *
 * Four reads, each its own React Query. If one fails the others still
 * draw: a dashboard that goes blank because one report timed out is
 * worse than one that is partly complete and says so. Every query
 * re-checks every 20 seconds while the tab is open, and not at all
 * while it is hidden.
 */
const EVERY = 20000;
const live = (key, path, pick = (x) => x) => ({
  queryKey: key,
  queryFn: () => api(path),
  initialData: () => peek(path) ?? undefined,
  initialDataUpdatedAt: 0, // what peek gave is old: fetch at once
  refetchInterval: EVERY,
  refetchIntervalInBackground: false,
  select: pick,
});

export default function ManagerConsole() {
  const dash = useQuery(live(['manager', 'dashboard'], '/api/manager/dashboard'));
  const orders = useQuery(live(['orders', 'latest'], '/api/orders?limit=10', (r) => list(r.orders).slice(0, 10)));
  const stock = useQuery(live(['stock', 'control'], '/api/manager/stock/control', (r) => list(r.todo)));
  const credit = useQuery(live(['credit'], '/api/credit'));
  const { hide, show, visible } = useDismissed();

  const d = dash.data;
  if (dash.isError && !d) return <Alert>{dash.error.message}</Alert>;
  if (!d) return <ConsoleSkeleton />;

  const days = list(d.last7Days);
  const earlier = days.slice(0, -1);
  const average = earlier.length ? Math.round(earlier.reduce((s, x) => s + x.total, 0) / earlier.length) : 0;
  const delta = average ? Math.round(((d.salesToday - average) / average) * 100) : null;

  const stage = d.byStage || {};
  const toPay = (stage.cashier || 0) + (stage.accounts || 0);
  const atStore = stage.store || 0;
  const done = stage.done || 0;
  const all = toPay + atStore + done;
  const low = list(d.lowStock);
  const out = low.filter((p) => (p.stock_available || 0) <= 0).length;
  const shown = visible(stock.data);
  const owed = Math.max(0, credit.data?.summary?.owed || 0);
  const late = credit.data?.summary?.overdue || 0;
  const debtors = list(credit.data?.accounts).filter((x) => x.owed > 0).sort((a, b) => b.owed - a.owed);
  const payments = days.reduce((n, x) => n + (x.receipts || 0), 0);
  const share = (n) => (all ? Math.round((n / all) * 100) : 0);

  // Removing lines says so, with a way back.
  const remove = (texts) => {
    hide(texts);
    toast(texts.length === 1 ? 'Line removed' : `${texts.length} lines removed`, {
      action: { label: 'Undo', onClick: () => show(texts) },
    });
  };

  return (
    <MotionConfig reducedMotion="user" transition={{ type: 'spring', duration: 0.5, bounce: 0 }}>
      <Tooltip.Provider delayDuration={250} skipDelayDuration={400}>
        {dash.isError && <Alert kind="warn">Not updating. Check the internet.</Alert>}
        {orders.isError && <Alert kind="warn">Latest orders did not load.</Alert>}

        {/* Today in four figures, half on the green band. */}
        <div className="mb-4 grid grid-cols-2 gap-2.5 sm:gap-3 xl:grid-cols-4">
          <Cell href="/manager/reports" Icon={Banknote} label="Sales today" value={d.salesToday} format={shortMoney}
            note={delta === null ? (d.salesToday ? 'First sales this week' : 'Nothing sold yet') : `${Math.abs(delta)}% ${delta >= 0 ? 'more' : 'less'} than usual`} />
          <Cell href="/manager/orders" Icon={ShoppingCart} label="Orders today" value={d.ordersToday}
            note={toPay + atStore ? `${toPay + atStore} not finished` : 'All finished'} />
          <Cell href="/manager/credit" Icon={HandCoins} label="Credit not paid" value={owed} format={shortMoney} bad={late > 0}
            note={late ? `${shortMoney(late)} is late` : 'Nothing late'} />
          <Cell href="/manager/stock" Icon={PackageOpen} label="Low on stock" value={low.length} bad={out > 0}
            note={out ? `${out} finished (0 left)` : low.length ? 'Order more soon' : 'All stocked'} />
        </div>

        {/* Red, and they stay: orders the store did not give in full. */}
        <StoreAlerts />
        {/* New orders, payments and store problems, as they come. */}
        <NewAlerts folded />
        <div id="discounts" className="scroll-mt-24"><DiscountsCard /></div>
        <ApprovalsCard />

        {/* Everything else, folded: open when needed. */}
        <details className="group mt-2">
          <summary className="mb-3 flex cursor-pointer list-none items-center justify-between rounded-2xl border border-line bg-surface px-5 py-3.5 text-[14px] font-semibold text-ink">
            More: sales, credit, latest orders, stock
            <span className="text-ink-muted transition-transform group-open:rotate-180">▾</span>
          </summary>
        {/* The sales line, and who owes the most. */}
        <div className="mb-4 grid gap-4 xl:grid-cols-[minmax(0,1.6fr)_minmax(340px,1fr)]">
          <SalesCard week={days} />
          <TopDebtors rows={debtors} loading={!credit.data} />
        </div>

        {/* Where the orders are now. */}
        <div className="mb-4 grid grid-cols-2 gap-2.5 sm:gap-3 xl:grid-cols-4">
          <Cell plain href="/manager/orders" Icon={Wallet} label="To pay" value={toPay} note={`${share(toPay)}% of orders, at Accounts`} />
          <Cell plain href="/manager/orders" Icon={Store} label="At the store" value={atStore} note={`${share(atStore)}% of orders, to give out`} />
          <Cell plain href="/manager/orders" Icon={CircleCheck} label="Finished" value={done} note={`${share(done)}% given to customers`} />
          <Cell plain href="/manager/reports" Icon={Receipt} label="Payments" value={payments} note="In the last 7 days" />
        </div>

        <OrdersTable rows={orders.data} />

        <div className="mt-5 grid gap-5 xl:grid-cols-[minmax(0,1.6fr)_minmax(340px,1fr)]">
          <CheckThese rows={shown} remove={remove} loading={!stock.data} />
          <BarsCard title="Low on stock" link="/manager/stock" empty="All stocked." show={(n) => `${n} left`}
            rows={low.slice(0, 5).map((p) => ({ label: p.name, value: Math.max(0, p.stock_available || 0), max: Math.max(1, (p.reorder_level || 0) * 2), bad: (p.stock_available || 0) <= 0 }))} />
        </div>
        </details>
      </Tooltip.Provider>
    </MotionConfig>
  );
}

/* ── Layout ───────────────────────────────────────────────────────── */

/** A number that counts up to its value, and glides when it changes. */
function CountUp({ value, format = (n) => String(Math.round(n)) }) {
  const [n, setN] = useState(0);
  useEffect(() => {
    const c = animate(n, value || 0, { duration: 0.9, ease: [0.23, 1, 0.32, 1], onUpdate: setN });
    return () => c.stop();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [value]);
  return <>{format(Math.round(n))}</>;
}

/** A short line that appears on hover or keyboard focus. */
function Tip({ text, children }) {
  return (
    <Tooltip.Root>
      <Tooltip.Trigger asChild>{children}</Tooltip.Trigger>
      <Tooltip.Portal>
        <Tooltip.Content
          sideOffset={6}
          className="z-50 animate-pop-in rounded-lg bg-[#141412] px-2.5 py-1.5 text-[12.5px] font-medium text-white"
        >
          {text}
          <Tooltip.Arrow className="fill-[#141412]" />
        </Tooltip.Content>
      </Tooltip.Portal>
    </Tooltip.Root>
  );
}

/* ── The figures ──────────────────────────────────────────────────── */

/** One figure in a strip: a thin icon and its name, the number, a line. */
function Cell({ href, Icon, label, value, format, note, bad, plain }) {
  // A soft coloured tile (blue, pink, orange, green in turn); `plain` is a
  // white card with only the picture in colour.
  return (
    <Link href={href} {...(bad ? { 'data-tone': 'bad' } : {})}
      className={cn('ah-tile group flex min-w-0 flex-col gap-3 rounded-[16px] p-3.5 transition-[filter,transform] duration-150 hover:brightness-[.97] active:scale-[.985] sm:p-4 [container-type:inline-size]', plain && 'ah-plain')}>
      <span className="flex min-w-0 items-center gap-3">
        <span className="ah-tile-ico grid size-9 shrink-0 place-items-center rounded-[12px] sm:size-10"><Icon className="size-[18px] sm:size-5" strokeWidth={1.8} /></span>
        <span className={cn('min-w-0 flex-1 text-[13px] font-bold leading-tight sm:truncate sm:text-[14.5px]', plain ? 'text-ink' : 'ah-tile-word')}>{label}</span>
        <ChevronRight className={cn('hidden size-5 shrink-0 sm:block transition-transform duration-150 group-hover:translate-x-0.5', plain ? 'text-ink-faint' : 'ah-tile-word')} strokeWidth={2} />
      </span>
      <span className="min-w-0">
        <b className="tnum block text-[22px] font-display font-black leading-none tracking-[-0.03em] text-ink sm:text-[26px]">
          <CountUp value={value} format={format} />
        </b>
        <span className={cn('mt-1.5 block truncate text-[12.5px] font-semibold', bad ? 'text-bad' : 'text-ink-muted')}>{note}</span>
      </span>
    </Link>
  );
}

/** The customer who owes the most, big; the next ones in a short list. */
function TopDebtors({ rows, loading }) {
  return (
    <Card className="flex flex-col">
      <CardHead className="items-center px-6 pb-3 pt-5">
        <CardTitle>Owes the most</CardTitle>
        <PillLink href="/manager/credit">See all</PillLink>
      </CardHead>
      <div className="flex-1 space-y-2.5 px-6 pb-6">
        {loading && [0, 1, 2, 3].map((k) => <Skeleton key={k} className="h-[62px]" />)}
        {!loading && !rows.length && <None>All customers have paid.</None>}
        {!loading && rows.slice(0, 5).map((x) => (
          <Link key={x.customerId} href="/manager/credit" className="flex items-center gap-3 rounded-[10px] border border-line px-3.5 py-3 transition-colors duration-150 hover:bg-surface-2">
            <Face name={x.name} />
            <span className="min-w-0 flex-1">
              <b className="block truncate text-[14px] font-medium text-ink">{x.name}</b>
              <span className={cn('tnum block truncate text-[12.5px]', x.overdue > 0 ? 'text-bad' : 'text-ink-muted')}>{x.overdue > 0 ? `${shortMoney(x.overdue)} is late` : x.phone}</span>
            </span>
            <b className="tnum shrink-0 text-[14.5px] font-medium text-ink">{shortMoney(x.owed)}</b>
          </Link>
        ))}
      </div>
    </Card>
  );
}

/** The first letters of a name. */
function Face({ name }) {
  const parts = String(name || '?').trim().split(/\s+/);
  const letters = ((parts[0]?.[0] || '?') + (parts[1]?.[0] || '')).toUpperCase();
  return <span className="grid size-9 shrink-0 place-items-center rounded-[8px] bg-brand-soft text-[12.5px] font-semibold text-brand-dark">{letters}</span>;
}

/* ── Latest orders ────────────────────────────────────────────────── */

/** How far an order has come: to pay, paid, at the store, given out. */
const STEP = { pending_payment: 25, paid: 50, payment_verified: 75, released: 100 };
const STEP_WORDS = {
  pending_payment: 'Waiting to pay at Accounts',
  paid: 'Paid. Accounts to send it to the store',
  payment_verified: 'At the store, to give out',
  released: 'Given to the customer',
};
const RING = {
  pending_payment: 'rgb(var(--amber))',
  paid: 'rgb(var(--blue))',
  payment_verified: 'rgb(var(--blue))',
  released: 'rgb(var(--green))',
};

function Ring({ status }) {
  const p = STEP[status] ?? 0;
  const r = 15;
  return (
    <Tip text={STEP_WORDS[status] || statusLabel(status)}>
      <span tabIndex={0} className="relative inline-grid size-[40px] place-items-center rounded-full outline-none focus-visible:ring-2 focus-visible:ring-brand">
        <svg viewBox="0 0 40 40" className="absolute inset-0 size-full -rotate-90" aria-hidden="true">
          <circle cx="20" cy="20" r={r} fill="none" stroke="rgb(var(--border))" strokeWidth="3.5" />
          {p > 0 && (
            <motion.circle
              cx="20" cy="20" r={r} fill="none" stroke={RING[status]} strokeWidth="3.5" strokeLinecap="round"
              pathLength={1} strokeDasharray="1 1"
              initial={{ strokeDashoffset: 1 }} animate={{ strokeDashoffset: 1 - p / 100 }} transition={{ duration: 0.8, ease: [0.23, 1, 0.32, 1] }}
            />
          )}
        </svg>
        {/* Finished: a tick. Else the step, small enough to sit inside the ring. */}
        {p >= 100 ? (
          <Check className="relative size-[18px] text-ok" strokeWidth={3} aria-label="Finished" />
        ) : (
          <b className="tnum relative text-[9.5px] font-bold tracking-tight text-ink">{p ? `${p}%` : '–'}</b>
        )}
      </span>
    </Tip>
  );
}

function PillLink({ href, children }) {
  return (
    <Link href={href} className="inline-flex items-center gap-1 text-[13.5px] text-ink underline decoration-line-firm underline-offset-4 transition-colors hover:decoration-ink">
      {children}
    </Link>
  );
}

const PAGE = 5;

function OrdersTable({ rows }) {
  const [page, setPage] = useState(0);
  const pages = rows ? Math.max(1, Math.ceil(rows.length / PAGE)) : 1;
  const at = Math.min(page, pages - 1);
  const pick = rows ? rows.slice(at * PAGE, at * PAGE + PAGE) : [];
  return (
    <Card className="pb-5">
      <CardHead className="items-center px-6 pb-3 pt-5">
        <CardTitle>Latest orders</CardTitle>
        <PillLink href="/manager/orders">All orders</PillLink>
      </CardHead>
      <div className="mx-6 overflow-x-auto rounded-[10px] border border-line">
        {!rows ? (
          <div className="space-y-3 p-5">{[0, 1, 2, 3].map((k) => <Skeleton key={k} className="h-10" />)}</div>
        ) : !rows.length ? (
          <None>No orders yet.</None>
        ) : (
          <table className="w-full min-w-[720px] text-[13px]">
            <thead>
              <tr className="bg-surface-2 text-left text-[12.5px] text-ink-muted">
                <th className="py-3.5 pl-5 pr-3 font-semibold">Customer</th>
                <th className="py-3.5 pr-3 font-semibold">Order</th>
                <th className="py-3.5 pr-3 font-semibold">Date</th>
                <th className="py-3.5 pr-3 text-right font-semibold">Total</th>
                <th className="py-3.5 pr-3 font-semibold">Status</th>
                <th className="py-3.5 pr-5 text-center font-semibold">Progress</th>
              </tr>
            </thead>
            <tbody>
              {pick.map((o, k) => (
                <motion.tr
                  key={o.id}
                  initial={{ opacity: 0, x: -6 }}
                  animate={{ opacity: 1, x: 0 }}
                  transition={{ delay: 0.05 + k * 0.04 }}
                  className="group border-t border-line transition-colors hover:bg-surface-2"
                >
                  <td className="py-3 pl-5 pr-3">
                    <Link href={`/manager/orders/${o.id}`} className="flex min-w-0 items-center gap-3">
                      <Face name={o.company_name || o.ordered_by_name} />
                      <span className="min-w-0">
                        <b className="block max-w-[200px] truncate font-semibold text-ink group-hover:text-brand">{o.company_name || o.ordered_by_name}</b>
                        <span className="tnum block text-[12.5px] text-ink-muted">{o.ordered_by_phone}</span>
                      </span>
                    </Link>
                  </td>
                  <td className="tnum py-3 pr-3 font-medium text-ink">{o.order_no}</td>
                  <td className="tnum py-3 pr-3 text-ink-2">{shortDate(o.created_at)}</td>
                  <td className="tnum py-3 pr-3 text-right font-semibold text-ink">{money(o.total)}</td>
                  <td className="py-3 pr-3"><StatusChip status={o.status}>{statusLabel(o.status)}</StatusChip></td>
                  <td className="py-2 pr-5 text-center"><Ring status={o.status} /></td>
                </motion.tr>
              ))}
            </tbody>
          </table>
        )}
      </div>
      {rows && rows.length > PAGE && (
        <div className="mt-4 flex items-center justify-end gap-2 px-6 text-[13px]">
          <span className="mr-2 text-ink-muted">{at * PAGE + 1}–{Math.min(rows.length, at * PAGE + PAGE)} of {rows.length}</span>
          <PageBtn label="Back" disabled={at === 0} onClick={() => setPage(at - 1)}><ChevronLeft className="size-4" /></PageBtn>
          {Array.from({ length: pages }, (_, n) => (
            <PageBtn key={n} label={`Page ${n + 1}`} on={n === at} onClick={() => setPage(n)}>{n + 1}</PageBtn>
          ))}
          <PageBtn label="Next" disabled={at >= pages - 1} onClick={() => setPage(at + 1)}><ChevronRight className="size-4" /></PageBtn>
        </div>
      )}
    </Card>
  );
}

function PageBtn({ on, disabled, label, onClick, children }) {
  return (
    <button
      type="button"
      aria-label={label}
      aria-current={on ? 'page' : undefined}
      disabled={disabled}
      onClick={onClick}
      className={cn(
        'tnum grid size-9 place-items-center rounded-[8px] border font-medium transition-colors disabled:opacity-40',
        on ? 'border-transparent ah-run' : 'border-line text-ink hover:bg-surface-2'
      )}
    >
      {children}
    </button>
  );
}

function shortDate(stamp) {
  if (!stamp) return '';
  const d = new Date(String(stamp).replace(' ', 'T'));
  if (Number.isNaN(d.getTime())) return '';
  return d.toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' });
}

/* ── Check these ──────────────────────────────────────────────────── */

function CheckThese({ rows, remove, loading }) {
  const [tab, setTab] = useState('all');
  const bad = rows.filter((t) => t.level === 'bad');
  const rest = rows.filter((t) => t.level !== 'bad');
  const pick = tab === 'bad' ? bad : tab === 'rest' ? rest : rows;
  const tabs = [['all', 'All', rows.length], ['bad', 'Fix now', bad.length], ['rest', 'Check', rest.length]];
  return (
    <Card>
      <CardHead className="items-center px-6 pb-0 pt-5">
        <CardTitle>Check these</CardTitle>
        <div className="flex items-center gap-2">
          {pick.length > 0 && (
            <button type="button" onClick={() => remove(pick.map((t) => t.text))} className="rounded-full px-3 py-2 text-[13px] font-semibold text-ink-muted transition-colors hover:bg-bad-bg hover:text-bad">
              Remove all
            </button>
          )}
          <PillLink href="/manager/stock">See all</PillLink>
        </div>
      </CardHead>
      <div role="tablist" className="mx-5 mt-3 flex gap-1 border-b border-line">
        {tabs.map(([k, label, n]) => (
          <button
            key={k}
            type="button"
            role="tab"
            aria-selected={tab === k}
            onClick={() => setTab(k)}
            className={cn('relative flex items-center gap-2 px-3 pb-2.5 pt-1 text-[13px] transition-colors', tab === k ? 'font-semibold text-ink' : 'text-ink-muted hover:text-ink')}
          >
            {label}
            <span className={cn('tnum rounded-full px-1.5 py-px text-[11.5px] font-bold', k === 'bad' && n ? 'bg-bad-bg text-bad' : 'bg-brand-soft text-brand')}>{n}</span>
            {/* The line under the open tab slides to it. */}
            {tab === k && <motion.span layoutId="check-tab" className="absolute inset-x-0 -bottom-px h-0.5 rounded-full bg-ink" />}
          </button>
        ))}
      </div>
      <ul className="px-3 pb-4 pt-2">
        {loading && <li className="space-y-2 px-2 py-3">{[0, 1, 2].map((i) => <Skeleton key={i} className="h-8" />)}</li>}
        {!loading && pick.length === 0 && <li className="px-2 py-8 text-center text-[13.5px] text-ink-muted">Nothing here. All good.</li>}
        {pick.slice(0, 6).map((t) => {
          const Mark = t.level === 'bad' ? CircleAlert : Info;
          return (
            <motion.li
              key={t.text}
              layout
              initial={{ opacity: 0, y: 4 }}
              animate={{ opacity: 1, y: 0 }}
              className="flex items-center rounded-xl transition-colors hover:bg-surface-2"
            >
              <Link href={t.link.startsWith('#') ? `/manager/stock${t.link}` : t.link} className="flex min-w-0 flex-1 items-center gap-3 px-2 py-2 text-[13px] text-ink">
                <Mark className={cn('size-[20px] shrink-0', t.level === 'bad' ? 'text-bad' : t.level === 'warn' ? 'text-[#c9921a]' : 'text-[#5b8def]')} strokeWidth={2.2} />
                <span className="min-w-0 flex-1 truncate">{t.text}</span>
                <span className={cn('hidden shrink-0 rounded-full px-2.5 py-1 text-[12.5px] font-semibold sm:inline', t.level === 'bad' ? 'bg-bad-bg text-bad' : t.level === 'warn' ? 'bg-warn-bg text-warn' : 'bg-info-bg text-info')}>
                  {t.level === 'bad' ? 'Fix now' : 'Check'}
                </span>
              </Link>
              <button
                type="button"
                onClick={() => remove([t.text])}
                aria-label="Remove"
                className="mr-1 grid size-8 shrink-0 place-items-center rounded-full text-ink-faint transition-colors hover:bg-bad/10 hover:text-bad"
              >
                <X className="size-4" />
              </button>
            </motion.li>
          );
        })}
      </ul>
    </Card>
  );
}

/* ── Sales, as an area chart ──────────────────────────────────────── */

const RANGES = [
  { value: 7, label: '1W' },
  { value: 30, label: '1M' },
  { value: 90, label: '3M' },
  { value: 365, label: '1Y' },
];
const ymd = (t) => {
  const x = new Date(t);
  return `${x.getFullYear()}-${String(x.getMonth() + 1).padStart(2, '0')}-${String(x.getDate()).padStart(2, '0')}`;
};

function SalesCard({ week }) {
  // Kept on this computer: the chart opens on the range last chosen.
  const range = usePrefs((s) => s.salesRange);
  const setRange = usePrefs((s) => s.setSalesRange);

  const more = useQuery({
    queryKey: ['sales', range],
    enabled: range !== 7,
    staleTime: 5 * 60000,
    queryFn: () => {
      const to = ymd(Date.now());
      const from = ymd(Date.now() - (range - 1) * 86400000);
      return api(`/api/reports/sales?from=${from}&to=${to}`).then((r) => list(r.byDay));
    },
  });

  const points = useMemo(() => {
    if (range === 7) return week.map((x) => ({ day: x.day, total: x.total }));
    if (!more.data) return null;
    const by = Object.fromEntries(more.data.map((r) => [r.day, r.total]));
    return Array.from({ length: range }, (_, i) => {
      const day = ymd(Date.now() - (range - 1 - i) * 86400000);
      return { day, total: by[day] || 0 };
    });
  }, [range, week, more.data]);

  const sum = points ? points.reduce((n, p) => n + p.total, 0) : 0;

  return (
    <Card>
      <CardHead className="flex-wrap items-start gap-3 px-6 pt-5">
        <div className="min-w-0">
          <CardTitle>Sales</CardTitle>
          <b className="tnum mt-1.5 block text-[23px] font-medium leading-tight tracking-[-0.02em] text-ink">
            {points ? <CountUp value={sum} format={money} /> : '…'}
          </b>
          <span className="text-[12.5px] text-ink-muted">Money taken in the last {range === 7 ? '7 days' : range === 365 ? 'year' : `${range} days`}</span>
        </div>
        <Segmented label="How long" value={range} onChange={setRange} options={RANGES} />
      </CardHead>
      <CardBody className="px-2 pb-4 pt-2 sm:px-3">
        {more.isError ? (
          <None>The sales for this time could not be loaded.</None>
        ) : !points ? (
          <Skeleton className="h-[300px]" />
        ) : (
          <div className="h-[300px]">
            <SalesChart points={points} range={range} />
          </div>
        )}
      </CardBody>
    </Card>
  );
}

/* ── Short lists with a bar each ──────────────────────────────────── */

function BarsCard({ title, link, rows, total, show, empty }) {
  const top = Math.max(1, ...rows.map((r) => r.value));
  const none = !rows.length || (total !== undefined && !total);
  return (
    <Card>
      <CardHead className="items-center px-6 pb-3 pt-5">
        <CardTitle>{title}</CardTitle>
        <Link href={link} className="whitespace-nowrap text-[13.5px] text-ink underline decoration-line-firm underline-offset-4 hover:decoration-ink">
          Open
        </Link>
      </CardHead>
      <CardBody className="space-y-3.5 px-6 pb-6 pt-1">
        {none ? <p className="py-3 text-[12.5px] text-ink-muted">{empty}</p> : rows.map((r) => (
          <div key={r.label}>
            <span className="mb-1 flex items-baseline justify-between gap-3 text-[12.5px]">
              <span className="min-w-0 truncate text-ink-2">{r.label}</span>
              <b className={cn('tnum shrink-0 font-semibold', r.bad ? 'text-bad' : 'text-ink')}>{show(r.value)}</b>
            </span>
            <span className="block h-1.5 overflow-hidden rounded-full bg-surface-sunk">
              <motion.span
                className={cn('block h-full rounded-full', r.bad ? 'bg-bad' : 'bg-fill')}
                initial={{ width: 0 }}
                animate={{ width: `${Math.min(100, (r.value / (r.max || total || top)) * 100)}%` }}
                transition={{ duration: 0.8, ease: [0.23, 1, 0.32, 1] }}
              />
            </span>
          </div>
        ))}
      </CardBody>
    </Card>
  );
}

const None = ({ children }) => (
  <p className="py-6 text-center text-[13.5px] text-ink-muted">{children}</p>
);

function ConsoleSkeleton() {
  return (
    <>
      <div className="mb-4 grid grid-cols-2 gap-2.5 sm:gap-3 xl:grid-cols-4">
        {[0, 1, 2, 3].map((i) => <div key={i} className="space-y-2.5 rounded-[18px] bg-surface-2 px-5 py-5"><Skeleton className="h-5 w-4/5" /><Skeleton className="h-3.5 w-1/2" /></div>)}
      </div>
      <div className="grid gap-5 xl:grid-cols-[minmax(0,1.6fr)_minmax(340px,1fr)]">
        <Skeleton className="h-[420px] rounded-[12px]" />
        <Skeleton className="h-[420px] rounded-[12px]" />
      </div>
    </>
  );
}
