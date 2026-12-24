'use client';

import { useCallback, useEffect, useRef, useState } from 'react';
import Link from 'next/link';
import { Check, ChevronLeft, ChevronRight, Clock, TriangleAlert, Undo2, X } from 'lucide-react';
import { api, getUser, peek } from '@/lib/api';
import { usePoll } from '@/lib/live';
import { money, time, methodLabel, list } from '@/lib/format';
import { cn } from '@/lib/cn';
import { openDoc } from '@/components/DocButtons';
import {
  Alert, Button, Card, Empty, Fresh, Input, Loading, LoadFailed, Modal, PageHead, Segmented,
} from '@/components/ui';

/** The four answers, each with its word, its colour and its mark. */
const STATE = {
  received: { word: 'Received', short: 'Received', Icon: Check, pill: 'bg-ok-bg text-ok', dot: 'bg-ok text-white', amount: 'text-ok' },
  waiting: { word: 'Not checked yet', short: 'Not checked', Icon: Clock, pill: 'bg-warn-bg text-warn', dot: 'bg-warn text-white', amount: 'text-warn' },
  not: { word: 'Not received', short: 'Not received', Icon: X, pill: 'bg-bad-bg text-bad', dot: 'bg-bad text-white', amount: 'text-bad line-through decoration-1' },
  back: { word: 'Given back', short: 'Given back', Icon: Undo2, pill: 'bg-surface-sunk text-ink-2', dot: 'bg-ink-muted text-white', amount: 'text-ink-muted' },
};

const DAYS = [
  { value: 'today', label: 'Today' },
  { value: 'week', label: '7 days' },
  { value: 'month', label: '30 days' },
  { value: 'all', label: 'All' },
];
const local = (d) => d.toLocaleDateString('en-CA');
const since = (key) => {
  if (key === 'all') return '';
  const d = new Date();
  d.setDate(d.getDate() - ({ today: 0, week: 6, month: 29 })[key]);
  return local(d);
};

/**
 * Every payment, newest first, each with its PD number and if the shop
 * received it. The boxes on top are also the filter.
 */
export default function Payments() {
  const [days, setDays] = useState('all');
  const [status, setStatus] = useState('');
  const [typed, setTyped] = useState('');
  const [q, setQ] = useState('');
  const [page, setPage] = useState(1);
  const [data, setData] = useState(null);
  const [error, setError] = useState('');
  const [open, setOpen] = useState(null);

  // Ask once the typing stops.
  useEffect(() => {
    const t = setTimeout(() => { setQ(typed.trim()); setPage(1); }, 300);
    return () => clearTimeout(t);
  }, [typed]);

  // Only the newest question's answer is shown, however slow an older one.
  const asked = useRef(0);
  const load = useCallback(async () => {
    const n = ++asked.current;
    try {
      const p = new URLSearchParams({ page, status, q, from: since(days) });
      const last = peek(`/api/payments?${p}`);
      if (last) setData(last);
      const r = await api(`/api/payments?${p}`);
      if (n !== asked.current) return;
      setData(r);
      setError('');
    } catch (e) {
      if (n !== asked.current) return;
      setError(e.message);
      throw e;
    }
  }, [page, status, q, days]);
  const { at, failing, refresh } = usePoll(load, 20000);
  useEffect(() => { load().catch(() => {}); }, [load]);

  const s = data?.summary;
  const rows = list(data?.payments);
  const allCount = s ? Object.keys(STATE).reduce((n, k) => n + (Number(s[k]?.count) || 0), 0) : 0;
  const tabs = s ? [
    { value: '', label: `All · ${allCount}` },
    ...Object.keys(STATE)
      .filter((k) => k === 'received' || Number(s[k]?.count) > 0)
      .map((k) => ({ value: k, label: `${STATE[k].short} · ${s[k].count}` })),
  ] : [];
  const shown = s ? (status ? s[status] : s.received) : null;

  return (
    <>
      <PageHead title="Payments" sub="Money that came in.">
        <Fresh at={at} failing={failing} />
      </PageHead>
      <Alert>{data ? error : ''}</Alert>

      {s && (() => {
        const st = status ? STATE[status] : STATE.received;
        const Ic = st?.Icon || Check;
        return (
        <Card className="mb-3 overflow-hidden">
          <div className="flex flex-wrap items-start justify-between gap-4 p-4">
            <div className="flex min-w-0 items-start gap-3">
              <span className={cn('grid size-11 shrink-0 place-items-center rounded-[12px] [&>svg]:size-[22px]', st?.pill || 'bg-ok-bg text-ok')}>
                <Ic strokeWidth={2.4} aria-hidden="true" />
              </span>
              <div className="min-w-0">
                <p className="text-[12.5px] font-semibold text-ink-muted">{st?.word || 'Received'}</p>
                <p className={cn('tnum font-display text-[clamp(22px,6.8vw,30px)] font-black leading-none tracking-[-0.025em] [overflow-wrap:anywhere]', status ? st.amount.replace(/line-through.*/, '') : 'text-ink')}>{money(shown?.amount || 0)}</p>
                <p className="mt-1.5 text-[12.5px] font-semibold text-ink-muted">{shown?.count || 0} {Number(shown?.count) === 1 ? 'payment' : 'payments'}</p>
              </div>
            </div>
            {!status && Number(s.waiting?.count) > 0 && (
              <button
                type="button"
                onClick={() => { setStatus('waiting'); setPage(1); }}
                className="group flex items-center gap-2.5 rounded-[12px] border border-warn/30 bg-warn-bg px-3.5 py-2.5 text-left text-warn shadow-sm transition-transform active:scale-[.98]"
              >
                <span className="tnum grid size-7 shrink-0 place-items-center rounded-full bg-warn text-[12.5px] font-bold text-white">{s.waiting.count}</span>
                <span className="leading-tight">
                  <span className="block text-[13px] font-semibold">Not checked yet</span>
                  <span className="tnum block text-[12px] font-bold">{money(s.waiting.amount)}</span>
                </span>
                <ChevronRight className="size-4 shrink-0 transition-transform group-hover:translate-x-0.5" />
              </button>
            )}
          </div>
          {s.missing > 0 && (
            <div className="flex items-center gap-2 border-t border-bad/20 bg-bad-bg px-4 py-2.5 text-[13px] font-semibold text-bad">
              <TriangleAlert className="size-4 shrink-0" strokeWidth={2.3} aria-hidden="true" />
              <span>Customers said {money(s.missing)} more than came.</span>
            </div>
          )}
        </Card>
        );
      })()}

      <div className="mb-4 space-y-2">
        {s && <div className="-mx-1 overflow-x-auto px-1 pb-1 [&_button]:whitespace-nowrap"><Segmented label="Show" value={status} onChange={(v) => { setStatus(v); setPage(1); }} options={tabs} /></div>}
        <div className="flex flex-wrap items-center gap-2">
          <Input
            type="search"
            value={typed}
            onChange={(e) => setTyped(e.target.value)}
            placeholder="Name, phone, PD number or amount"
            aria-label="Find a payment"
            className="w-full sm:w-[300px]"
          />
          <Segmented label="Days" value={days} onChange={(v) => { setDays(v); setPage(1); }} options={DAYS} />
        </div>
      </div>

      {!data ? (
        error ? <LoadFailed onRetry={refresh}>{error}</LoadFailed> : <Loading>Loading the payments…</Loading>
      ) : rows.length === 0 ? (
        <Card><Empty title="No payments here">Try other days, or other words.</Empty></Card>
      ) : (
        <>
          {byDay(rows).map(([label, items]) => (
            <section key={label} className="mb-4">
              <div className="mb-1.5 flex items-baseline justify-between px-1">
                <h2 className="text-[14.5px] text-ink">{label}</h2>
                <span className="tnum text-[12.5px] text-ink-muted">
                  {money(items.filter((p) => p.status === 'received').reduce((n, p) => n + (Number(p.got) || 0), 0))}
                </span>
              </div>
              <Card>
                <ul className="divide-y divide-line">
                  {items.map((p) => <Line key={p.key} p={p} onClick={() => setOpen(p)} />)}
                </ul>
              </Card>
            </section>
          ))}
          {data.pages > 1 && (
            <div className="flex items-center justify-center gap-3 py-2">
              <Button variant="outline" size="sm" aria-label="Back" disabled={data.page <= 1} onClick={() => setPage(data.page - 1)}><ChevronLeft /></Button>
              <span className="tnum text-[12.5px] text-ink-2">{data.page} / {data.pages}</span>
              <Button variant="outline" size="sm" aria-label="Next" disabled={data.page >= data.pages} onClick={() => setPage(data.page + 1)}><ChevronRight /></Button>
            </div>
          )}
        </>
      )}

      {open && <One p={open} onClose={() => setOpen(null)} />}
    </>
  );
}

function Pill({ p }) {
  const { word, pill, Icon } = STATE[p.status];
  return (
    <span className={cn('inline-flex items-center gap-1.5 whitespace-nowrap rounded-full px-2.5 py-1 text-[12px] font-semibold', pill)}>
      <Icon className="size-3.5" strokeWidth={2.6} /> {word}
    </span>
  );
}

/** One payment: who, the PD line, the money. Only trouble gets a word. */
function Line({ p, onClick }) {
  const { amount, short, pill } = STATE[p.status];
  return (
    <li>
      <button type="button" onClick={onClick} className="flex w-full items-center gap-3 px-4 py-3 text-left transition-colors hover:bg-surface-2">
        <span className="min-w-0 flex-1">
          <b className="block truncate text-[14.5px] text-ink">{p.customer || 'Walk-in customer'}</b>
          <span className="tnum block truncate text-[12.5px] text-ink-muted">
            {[p.number, methodLabel(p.method), time(p.at), p.orderNo || 'Credit'].filter(Boolean).join(' · ')}
          </span>
        </span>
        <span className="flex shrink-0 flex-col items-end gap-1">
          <b className={cn('tnum text-[15px]', amount)}>{money(p.status === 'received' ? p.got : p.told)}</b>
          {p.status === 'received'
            ? (p.missing > 0
              ? <span className="tnum text-[12px] font-semibold text-bad">{money(p.missing)} short</span>
              : <span className="text-[12px] font-semibold text-ok">✓</span>)
            : <span className={cn('rounded-full px-2 py-0.5 text-[11.5px] font-semibold', pill)}>{short}</span>}
        </span>
      </button>
    </li>
  );
}

/** One payment in full, with its receipt. */
function One({ p, onClose }) {
  const [error, setError] = useState('');
  const manager = getUser()?.role === 'manager';
  return (
    <Modal
      title={p.number}
      onClose={onClose}
      footer={
        <>
          <Button variant="outline" onClick={onClose}>Close</Button>
          {p.status === 'waiting' && p.for === 'credit' && (
            <Button asChild><Link href={`${manager ? '/manager/credit' : '/accounts/credit'}${/^PD-/.test(p.number || '') ? `?pay=${encodeURIComponent(p.number)}` : ''}`}>Check this payment</Link></Button>
          )}
          {p.receipt && <Button onClick={() => openDoc('receipt', p.receipt, false).catch((e) => setError(e.message))}>Open receipt</Button>}
        </>
      }
    >
      <Alert>{error}</Alert>
      <div className="mb-4 flex flex-wrap items-center justify-between gap-3">
        <b className="tnum font-display text-[22px] tracking-[-0.03em] text-ink">{money(p.status === 'received' ? p.got : p.told)}</b>
        <Pill p={p} />
      </div>
      <dl className="divide-y divide-line text-[13px]">
        <Row k="Customer" v={p.customer || 'Walk-in customer'} />
        <Row k="Phone" v={p.phone} />
        <Row k="Paid for" v={p.for === 'credit' ? `Credit${p.orderNo ? ` · ${p.orderNo}` : ''}` : `Order ${p.orderNo}`} />
        <Row k="Paid by" v={methodLabel(p.method)} />
        <Row k="Code" v={p.ref} />
        {p.missing > 0 && <Row k="Customer said" v={money(p.told)} />}
        {p.missing > 0 && <Row k="Not received" v={<span className="text-bad">{money(p.missing)}</span>} />}
        <Row k="When" v={`${dayName(p.at)}, ${time(p.at)}`} />
        <Row k={p.status === 'not' ? 'Checked by' : 'Taken by'} v={p.by} />
        <Row k="Why" v={p.status === 'not' ? p.reason : ''} />
      </dl>
      {manager && p.orderId && <Link href={`/manager/orders/${p.orderId}`} className="mt-3 inline-block text-[13px] font-semibold text-brand hover:underline">Open Order {p.orderNo}</Link>}
    </Modal>
  );
}

function Row({ k, v }) {
  if (!v) return null;
  return (
    <div className="flex justify-between gap-4 py-2">
      <dt className="shrink-0 text-ink-muted">{k}</dt>
      <dd className="tnum m-0 text-right font-semibold text-ink [overflow-wrap:anywhere]">{v}</dd>
    </div>
  );
}

function dayName(stamp) {
  const day = String(stamp).slice(0, 10);
  const d = new Date();
  if (day === local(d)) return 'Today';
  d.setDate(d.getDate() - 1);
  if (day === local(d)) return 'Yesterday';
  return new Date(`${day}T12:00:00`).toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' });
}

function byDay(rows) {
  const out = [];
  for (const p of rows) {
    const label = dayName(p.at);
    const last = out[out.length - 1];
    if (last && last[0] === label) last[1].push(p);
    else out.push([label, [p]]);
  }
  return out;
}
