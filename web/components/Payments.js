'use client';

import { useCallback, useEffect, useRef, useState } from 'react';
import Link from 'next/link';
import { Check, ChevronLeft, ChevronRight, Clock, Undo2, X } from 'lucide-react';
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
  received: { word: 'Received', Icon: Check, pill: 'bg-ok-bg text-ok', dot: 'bg-ok text-white', amount: 'text-ok' },
  waiting: { word: 'Not checked yet', Icon: Clock, pill: 'bg-warn-bg text-warn', dot: 'bg-warn text-white', amount: 'text-warn' },
  not: { word: 'Not received', Icon: X, pill: 'bg-bad-bg text-bad', dot: 'bg-bad text-white', amount: 'text-bad line-through decoration-1' },
  back: { word: 'Given back', Icon: Undo2, pill: 'bg-surface-sunk text-ink-2', dot: 'bg-ink-muted text-white', amount: 'text-ink-muted' },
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
  const pick = (key) => { setStatus((x) => (x === key ? '' : key)); setPage(1); };

  return (
    <>
      <PageHead title="Payments" sub="Every payment, and if we got the money.">
        <Fresh at={at} failing={failing} />
      </PageHead>
      <Alert>{data ? error : ''}</Alert>

      {s && (
        <div className="mb-5 grid grid-cols-2 gap-3 xl:grid-cols-4">
          {Object.keys(STATE).map((key) => (
            <Box key={key} state={STATE[key]} on={status === key} count={s[key].count} amount={s[key].amount} onClick={() => pick(key)} />
          ))}
        </div>
      )}

      <div className="mb-4 flex flex-wrap items-center gap-3">
        <Input
          type="search"
          value={typed}
          onChange={(e) => setTyped(e.target.value)}
          placeholder="PD number, name, phone or amount"
          aria-label="Find a payment"
          className="w-full sm:w-[320px]"
        />
        <Segmented label="Days" value={days} onChange={(v) => { setDays(v); setPage(1); }} options={DAYS} />
        {status && <Button variant="outline" size="sm" onClick={() => pick(status)}>Show all</Button>}
        {s?.missing > 0 && (
          <span className="text-[13px] text-ink-muted">
            Customers said <b className="text-bad">{money(s.missing)}</b> more than came.
          </span>
        )}
      </div>

      {!data ? (
        error ? <LoadFailed onRetry={refresh}>{error}</LoadFailed> : <Loading>Loading the payments…</Loading>
      ) : rows.length === 0 ? (
        <Card><Empty title="No payments here">Try other days, or other words.</Empty></Card>
      ) : (
        <>
          {byDay(rows).map(([label, items]) => (
            <section key={label} className="mb-5">
              <h2 className="mb-2 px-1 text-[15px] text-ink">{label}</h2>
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
              <span className="tnum text-[13px] text-ink-2">{data.page} / {data.pages}</span>
              <Button variant="outline" size="sm" aria-label="Next" disabled={data.page >= data.pages} onClick={() => setPage(data.page + 1)}><ChevronRight /></Button>
            </div>
          )}
        </>
      )}

      {open && <One p={open} onClose={() => setOpen(null)} />}
    </>
  );
}

/** One answer, its money and how many. Tap: only those. */
function Box({ state, on, count, amount, onClick }) {
  const { Icon, word, dot } = state;
  return (
    <button
      type="button"
      aria-pressed={on}
      onClick={onClick}
      className={cn(
        'flex min-w-0 flex-col rounded-[12px] border bg-surface p-4 text-left transition-[transform,border-color] duration-150 ease-out active:scale-[.98] [container-type:inline-size]',
        on ? 'border-ink' : 'border-line hover:border-line-firm'
      )}
    >
      <span className="flex items-center gap-2.5">
        <span className={cn('grid size-7 shrink-0 place-items-center rounded-full', dot)}><Icon className="size-4" strokeWidth={2.6} /></span>
        <span className="min-w-0 text-[13px] leading-tight text-ink-2">{word}</span>
      </span>
      <b className="tnum mt-3 font-display text-[clamp(11px,9cqi,21px)] leading-none tracking-[-0.03em] text-ink">{money(amount)}</b>
      <span className="mt-1.5 text-[12.5px] text-ink-muted">{count} {count === 1 ? 'payment' : 'payments'}</span>
    </button>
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

function Line({ p, onClick }) {
  const { Icon, dot, amount } = STATE[p.status];
  return (
    <li>
      <button type="button" onClick={onClick} className="flex w-full items-center gap-3.5 px-4 py-3.5 text-left transition-colors hover:bg-surface-2 sm:px-5">
        <span className={cn('grid size-9 shrink-0 place-items-center rounded-full max-sm:hidden', dot)}><Icon className="size-[18px]" strokeWidth={2.6} /></span>
        <span className="min-w-0 flex-1">
          <b className="tnum block font-display text-[15px] tracking-[-0.01em] text-ink">{p.number}</b>
          <span className="block text-[13.5px] text-ink-2 [overflow-wrap:anywhere]">{p.customer || 'Walk-in customer'}</span>
          <span className="block text-[12.5px] text-ink-muted [overflow-wrap:anywhere]">
            {[time(p.at), methodLabel(p.method), p.orderNo || 'Credit', p.ref].filter(Boolean).join(' · ')}
          </span>
        </span>
        <span className="flex shrink-0 flex-col items-end gap-1.5">
          <b className={cn('tnum font-display text-[15px]', amount)}>{money(p.status === 'received' ? p.got : p.told)}</b>
          <Pill p={p} />
          {p.missing > 0 && <span className="tnum text-[12px] text-bad">{money(p.missing)} not received</span>}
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
        <b className="tnum font-display text-[24px] tracking-[-0.03em] text-ink">{money(p.status === 'received' ? p.got : p.told)}</b>
        <Pill p={p} />
      </div>
      <dl className="divide-y divide-line text-[13.5px]">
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
      {manager && p.orderId && <Link href={`/manager/orders/${p.orderId}`} className="mt-3 inline-block text-[13.5px] font-semibold text-brand hover:underline">Open order {p.orderNo}</Link>}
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
