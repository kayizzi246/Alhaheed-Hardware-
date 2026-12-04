'use client';

import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { ApprovalsCard } from '@/components/Approvals';
import { DiscountsCard } from '@/components/Discounts';
import Link from 'next/link';
import { api, peek } from '@/lib/api';
import { money, shortMoney, time, statusLabel, list } from '@/lib/format';
import { cn } from '@/lib/cn';
import {
  Alert, Card, CardBody, CardHead, CardNote, CardTitle,
  Fresh, Segmented, Skeleton, StatusChip, PageHead } from '@/components/ui';
import { usePoll } from '@/lib/live';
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
      <PageHead
        eyebrow="Your shop today"
        title={new Date().toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long' })}
        sub={<Fresh at={at} failing={failing} />}
      >
        <HeroFig label="Sales today" value={money(d.salesToday)} note={delta === null ? (d.salesToday ? 'first sales this week' : 'nothing yet') : `${delta >= 0 ? '↑' : '↓'} ${Math.abs(delta)}% from usual`} up={delta === null ? null : delta >= 0} />
        <HeroFig label="Orders today" value={String(d.ordersToday)} note={waiting ? `${waiting} not finished` : 'all done'} />
        <HeroFig label="Loans not paid" value={shortMoney(Math.max(0, credit?.summary?.owed || 0))} note={credit?.summary?.overdue ? `${shortMoney(credit.summary.overdue)} late` : 'none late'} />
      </PageHead>

      <Alert>{error}</Alert>

      <DiscountsCard />
      <ApprovalsCard />

      {/* The big picture: money in over time, beside the latest orders. */}
      <div className="mb-3 grid gap-3 xl:grid-cols-[minmax(0,1fr)_340px]">
        <SalesCard week={days} />
        <Panel title="Latest orders" link={{ href: '/manager/orders', label: 'All' }}>
          <Latest rows={recent} />
        </Panel>
      </div>

      {/* Where things stand, as bars. */}
      <div className="mb-3 grid gap-3 md:grid-cols-2 xl:grid-cols-3">
        <BarsCard title="Orders not finished" link="/manager/orders" empty="All orders are finished." total={waiting} show={(n) => String(n)} rows={[
          { label: 'At Accounts (to pay)', value: (stage.cashier || 0) + (stage.accounts || 0) },
          { label: 'At the store (to give out)', value: stage.store || 0 },
        ]} />
        <BarsCard title="Loans not paid" link="/manager/credit" empty="All customers have paid." show={shortMoney} rows={list(credit?.accounts).filter((a) => a.owed > 0).slice(0, 4).map((a) => ({ label: a.name, value: a.owed, bad: a.overdue > 0 }))} />
        <BarsCard title="Low on stock" link="/manager/stock" empty="All stocked." show={(n) => `${n} left`} rows={low.slice(0, 4).map((p) => ({ label: p.name, value: Math.max(0, p.stock_available || 0), max: Math.max(1, (p.reorder_level || 0) * 2), bad: (p.stock_available || 0) <= 0 }))} />
      </div>

      {/* The owner's short list: what is wrong, in plain words. */}
      {shown.length > 0 && (
        <section className="mb-3 overflow-hidden rounded-xl border border-line bg-surface">
          <div className="flex items-center justify-between gap-3 border-b border-line px-3.5 py-2">
            <h2 className="flex items-center gap-2 font-display text-[13px] font-semibold text-ink">
              Check these
              <span className="tnum rounded-full bg-bad-bg px-2 py-px text-[11px] font-bold text-bad">{shown.length}</span>
            </h2>
            <div className="flex items-center gap-3">
              <button type="button" onClick={() => hide(shown.map((t) => t.text))} className="text-[12px] font-semibold text-ink-muted hover:text-bad hover:underline">Remove all</button>
              <Link href="/manager/stock" className="text-[12px] font-semibold text-brand hover:underline">See all</Link>
            </div>
          </div>
          <ul className="divide-y divide-line">
            {shown.slice(0, 5).map((t) => (
              <li key={t.text} className="flex items-stretch">
                <Link href={t.link.startsWith('#') ? `/manager/stock${t.link}` : t.link} className="flex min-w-0 flex-1 items-center gap-2.5 px-3.5 py-1.5 text-[12px] text-ink hover:bg-surface-2">
                  <span aria-hidden="true" className={cn('grid size-5 shrink-0 place-items-center rounded-md text-[12px] font-extrabold', t.level === 'bad' ? 'bg-bad-bg text-bad' : t.level === 'warn' ? 'bg-warn-bg text-warn' : 'bg-info-bg text-info')}>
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
    </>
  );
}

/* ── Pieces ───────────────────────────────────────────────────────── */

/** One figure inside the blue banner. */
function HeroFig({ label, value, note, up }) {
  return (
    <div className="min-w-[130px] rounded-xl bg-white/10 px-3.5 py-2 ring-1 ring-inset ring-white/15">
      <span className="block text-[10px] font-semibold uppercase tracking-[.08em] text-white/70">{label}</span>
      <b className="tnum block font-display text-[17px] font-bold leading-tight text-white">{value}</b>
      <span className={cn('block text-[11px]', up === true ? 'text-[#8dffbf]' : up === false ? 'text-[#ffc2c2]' : 'text-white/70')}>{note}</span>
    </div>
  );
}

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

/** Money taken, day by day, as a smooth line. */
function SalesCard({ week }) {
  const [range, setRange] = useState(7);
  const [more, setMore] = useState({});
  useEffect(() => {
    if (range === 7 || more[range]) return;
    const to = ymd(Date.now());
    const from = ymd(Date.now() - (range - 1) * 86400000);
    api(`/api/reports/sales?from=${from}&to=${to}`)
      .then((r) => setMore((m) => ({ ...m, [range]: list(r.byDay) })))
      .catch(() => setMore((m) => ({ ...m, [range]: [] })));
  }, [range, more]);

  const points = useMemo(() => {
    if (range === 7) return week.map((x) => ({ day: x.day, total: x.total }));
    const got = more[range];
    if (!got) return null;
    const by = Object.fromEntries(got.map((r) => [r.day, r.total]));
    return Array.from({ length: range }, (_, i) => {
      const day = ymd(Date.now() - (range - 1 - i) * 86400000);
      return { day, total: by[day] || 0 };
    });
  }, [range, week, more]);

  const sum = points ? points.reduce((n, p) => n + p.total, 0) : 0;
  return (
    <Card>
      <CardHead className="flex-wrap items-start gap-3 px-4 pt-3.5">
        <div className="min-w-0">
          <CardTitle>Sales</CardTitle>
          <b className="tnum mt-1 block font-display text-[22px] font-bold leading-tight text-ink">{points ? money(sum) : '…'}</b>
          <span className="text-[11.5px] text-ink-muted">Money taken in the last {range === 7 ? '7 days' : range === 365 ? 'year' : `${range} days`}</span>
        </div>
        <Segmented label="How long" value={range} onChange={setRange} options={RANGES} />
      </CardHead>
      <CardBody className="px-2 pb-3 pt-1 sm:px-3">
        {points ? <Curve points={points} /> : <Skeleton className="h-[230px]" />}
      </CardBody>
    </Card>
  );
}

const niceMax = (v) => {
  const p = 10 ** Math.floor(Math.log10(v));
  const m = v / p;
  return (m <= 1 ? 1 : m <= 2 ? 2 : m <= 5 ? 5 : 10) * p;
};

function Curve({ points }) {
  const box = useRef(null);
  const [at, setAt] = useState(null);
  const W = 1000, H = 230, top = 14, bottom = 26;
  const n = points.length;
  const max = niceMax(Math.max(100000, ...points.map((p) => p.total)));
  const x = (i) => (n === 1 ? W / 2 : (i / (n - 1)) * W);
  const y = (v) => top + (1 - v / max) * (H - top - bottom);
  let line = `M${x(0)},${y(points[0].total)}`;
  for (let i = 1; i < n; i++) {
    const mx = (x(i - 1) + x(i)) / 2;
    line += ` C${mx},${y(points[i - 1].total)} ${mx},${y(points[i].total)} ${x(i)},${y(points[i].total)}`;
  }
  const area = `${line} L${x(n - 1)},${H - bottom} L${x(0)},${H - bottom} Z`;
  const ticks = [0, 0.5, 1].map((k) => max * k);
  const every = Math.max(1, Math.ceil(n / 6));
  const fmtDay = (d) => new Date(d + 'T00:00:00').toLocaleDateString('en-GB', n <= 7 ? { weekday: 'short' } : { day: 'numeric', month: 'short' });
  const pct = (v, of) => `${(v / of) * 100}%`;

  const move = (e) => {
    const r = box.current.getBoundingClientRect();
    const i = Math.round(((e.clientX - r.left) / r.width) * (n - 1));
    setAt(Math.min(n - 1, Math.max(0, i)));
  };
  const p = at === null ? null : points[at];
  return (
    <div className="relative pl-12">
      {ticks.map((t) => (
        <span key={t} className="tnum absolute left-0 w-10 -translate-y-1/2 text-right text-[10px] text-ink-faint" style={{ top: pct(y(t), H) }}>{shortMoney(t).replace('UGX ', '')}</span>
      ))}
      <div ref={box} className="relative h-[230px] touch-pan-y" onPointerMove={move} onPointerDown={move} onPointerLeave={() => setAt(null)}>
        <svg viewBox={`0 0 ${W} ${H}`} preserveAspectRatio="none" className="absolute inset-0 size-full overflow-visible" aria-hidden="true">
          <defs>
            <linearGradient id="ah-sales" x1="0" y1="0" x2="0" y2="1">
              <stop offset="0%" stopColor="#1f5eff" stopOpacity="0.45" />
              <stop offset="100%" stopColor="#1f5eff" stopOpacity="0" />
            </linearGradient>
          </defs>
          {ticks.map((t) => <line key={t} x1="0" x2={W} y1={y(t)} y2={y(t)} stroke="currentColor" className="text-line" strokeDasharray="4 6" vectorEffect="non-scaling-stroke" />)}
          <path d={area} fill="url(#ah-sales)" />
          <path d={line} fill="none" stroke="#3d78ff" strokeWidth="2.5" vectorEffect="non-scaling-stroke" strokeLinejoin="round" />
        </svg>
        {p && (
          <>
            <span className="pointer-events-none absolute bottom-[26px] top-[14px] w-px bg-ink-faint/40" style={{ left: pct(x(at), W) }} />
            <span className="pointer-events-none absolute size-3 -translate-x-1/2 -translate-y-1/2 rounded-full border-2 border-white bg-[#1f5eff] shadow" style={{ left: pct(x(at), W), top: pct(y(p.total), H) }} />
            <span className={cn('pointer-events-none absolute top-0 z-10 whitespace-nowrap rounded-lg bg-navy px-2.5 py-1.5 text-[11px] text-white shadow-lg ring-1 ring-white/10', at > n / 2 ? '-translate-x-[calc(100%+10px)]' : 'translate-x-[10px]')} style={{ left: pct(x(at), W) }}>
              <span className="block text-white/60">{new Date(p.day + 'T00:00:00').toLocaleDateString('en-GB', { weekday: 'short', day: 'numeric', month: 'short' })}</span>
              <b className="tnum">{money(p.total)}</b>
            </span>
          </>
        )}
        <div className="absolute inset-x-0 bottom-0 h-[18px]">
          {points.map((q, i) => ((i % every === 0 && n - 1 - i >= every / 2) || i === n - 1) ? (
            <span key={q.day} className={cn('absolute bottom-0 whitespace-nowrap text-[10px] text-ink-faint', i === 0 ? '' : i === n - 1 ? '-translate-x-full' : '-translate-x-1/2')} style={{ left: pct(x(i), W) }}>{fmtDay(q.day)}</span>
          ) : null)}
        </div>
      </div>
    </div>
  );
}

/** A short list with a bar for each line. */
function BarsCard({ title, link, rows, total, show, empty }) {
  const top = Math.max(1, ...rows.map((r) => r.value));
  const none = !rows.length || (total !== undefined && !total);
  return (
    <Card>
      <CardHead className="items-center px-4 pt-3.5">
        <CardTitle>{title}</CardTitle>
        <Link href={link} className="whitespace-nowrap text-[11.5px] font-semibold text-brand hover:underline">Open →</Link>
      </CardHead>
      <CardBody className="space-y-3 px-4 pb-4 pt-1">
        {none ? <p className="py-3 text-[12px] text-ink-muted">{empty}</p> : rows.map((r) => (
          <div key={r.label}>
            <span className="mb-1 flex items-baseline justify-between gap-3 text-[11.5px]">
              <span className="min-w-0 truncate text-ink-2">{r.label}</span>
              <b className={cn('tnum shrink-0 font-semibold', r.bad ? 'text-bad' : 'text-ink')}>{show(r.value)}</b>
            </span>
            <span className="block h-1.5 overflow-hidden rounded-full bg-surface-sunk">
              <span className={cn('block h-full rounded-full', r.bad ? 'bg-bad' : 'bg-fill')} style={{ width: `${Math.min(100, (r.value / (r.max || total || top)) * 100)}%` }} />
            </span>
          </div>
        ))}
      </CardBody>
    </Card>
  );
}

function Panel({ title, note, link, flush, children }) {
  return (
    <Card>
      <CardHead className="items-center px-3.5 py-2 sm:px-3.5">
        <div className="min-w-0">
          <CardTitle>{title}</CardTitle>
          {note && <CardNote className="text-[12.5px]">{note}</CardNote>}
        </div>
        {link && (
          <Link
            href={link.href}
            className="whitespace-nowrap text-[12.5px] font-semibold text-brand-dark underline-offset-2 hover:underline"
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
  <p className="py-4 text-center text-[12.5px] text-ink-muted">{children}</p>
);

function Latest({ rows }) {
  if (!rows) return <None>Loading…</None>;
  if (!rows.length) return <None>No orders yet.</None>;

  return (
    <ul className="-my-1 divide-y divide-line">
      {rows.slice(0, 7).map((o) => (
        <li key={o.id}>
          <Link
            href={`/manager/orders/${o.id}`}
            className="block rounded-lg px-2 py-1.5 text-[12.5px] transition-colors duration-150 hover:bg-surface-2"
          >
            <span className="flex items-baseline justify-between gap-3">
              <span className="tnum font-bold text-ink">{o.order_no}</span>
              <span className="tnum font-semibold text-ink">{money(o.total)}</span>
            </span>
            <span className="mt-0.5 flex items-center justify-between gap-3">
              <span className="min-w-0 truncate text-[12.5px] text-ink-muted">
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
      <h1 className="mb-4 font-display text-[21px] font-black tracking-[-.02em] text-ink">The shop today</h1>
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
