'use client';

import { useCallback, useState } from 'react';
import Link from 'next/link';
import { api, peek } from '@/lib/api';
import { usePoll } from '@/lib/live';
import { money, time, methodLabel, list } from '@/lib/format';
import { NewAlerts } from '@/components/NewAlerts';
import {
  Alert, Button, Card, CardHead, CardTitle, Empty, Loading, LoadFailed, PageHead,
} from '@/components/ui';

const PATH = '/api/accounts/today';

/**
 * Today, for Accounts: what was sold, the money in and out by how it
 * was paid, and every line of it. It loads again by itself when a new
 * payment comes in. Other days are in the cash book.
 */
export default function AccountsToday() {
  const [data, setData] = useState(() => peek(PATH));
  const [error, setError] = useState('');

  const load = useCallback(async () => {
    try {
      setData(await api(PATH));
      setError('');
    } catch (e) {
      // Keep what was on screen; the error says it is old.
      setError(e.message);
      throw e;
    }
  }, []);
  const { at, failing, refresh } = usePoll(load, 20000);

  if (!data) return error ? <LoadFailed onRetry={refresh}>{error}</LoadFailed> : <Loading>Adding up today…</Loading>;

  const sales = data.sales || {};
  const lines = list(data.lines);
  // Cash and Mobile Money always show; the others only when used today.
  const methods = list(data.methods).filter((m) => m.in || m.out || ['cash', 'mobile_money'].includes(m.method));

  return (
    <>
      <PageHead
        title="Today"
        sub={new Date(`${data.date}T12:00:00`).toLocaleDateString('en-GB', { weekday: 'long', day: 'numeric', month: 'long' })}
      >
        <Button asChild variant="outline"><Link href="/accounts/cash-book">Other days</Link></Button>
      </PageHead>

      <Alert>{error}</Alert>

      <MoneyCard data={data} sales={sales} methods={methods} />

      <NewAlerts folded />

      <Card>
        <CardHead>
          <CardTitle>All money today</CardTitle>
          <span className="text-[12.5px] text-ink-muted">{lines.length} {lines.length === 1 ? 'line' : 'lines'}</span>
        </CardHead>
        {lines.length === 0 ? (
          <Empty title="No money yet today">Each payment you take shows here by itself.</Empty>
        ) : (
          <ul className="divide-y divide-line">
            {lines.map((l) => (
              <li key={l.id} className="flex items-start gap-3 px-4 py-3 text-[13px]">
                <span className="tnum w-11 shrink-0 pt-px text-ink-muted">{time(l.at)}</span>
                <span className="min-w-0 flex-1">
                  <b className="block font-semibold text-ink [overflow-wrap:anywhere]">{l.details}</b>
                  <span className="block text-[12.5px] text-ink-muted [overflow-wrap:anywhere]">
                    {[l.customer, methodLabel(l.method), l.by && `by ${l.by}`].filter(Boolean).join(' · ')}
                  </span>
                </span>
                <b className={`tnum shrink-0 font-semibold ${l.out ? 'text-bad' : 'text-ok'}`}>
                  {l.out ? '−' : '+'}{money(l.out || l.in)}
                </b>
              </li>
            ))}
          </ul>
        )}
      </Card>
    </>
  );
}

// Each way of paying keeps one colour everywhere on the card.
const TONE = {
  cash: '#16a34a',
  mobile_money: '#f59e0b',
  mtn_momo: '#f59e0b',
  airtel_money: '#e11d48',
  bank: '#2563eb',
  cheque: '#7c3aed',
  card: '#0891b2',
};
const tone = (m) => TONE[m] || '#64748b';

/**
 * Money in and out today, in one card: the big numbers, a bar of how it
 * came, and three small boxes for sales and credit.
 */
function MoneyCard({ data, sales, methods }) {
  const moneyIn = Number(data.in) || 0;
  const moneyOut = Number(data.out) || 0;
  const left = moneyIn - moneyOut;
  const used = methods.filter((m) => Number(m.in) > 0);

  return (
    <Card className="mb-3 overflow-hidden p-0">
      <div className="grid md:grid-cols-[1.6fr_1fr]">
        {/* Money in, and how it came. */}
        <div className="p-5">
          <div className="flex items-center gap-2">
            <span className="grid h-7 w-7 place-items-center rounded-full bg-ok-bg text-ok">
              <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.6" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="M12 5v14M5 12l7 7 7-7" /></svg>
            </span>
            <p className="text-[13px] font-semibold text-ink-2">Money in</p>
          </div>
          <p className="tnum mt-2 font-display text-[34px] font-black leading-none tracking-tight text-ok sm:text-[40px]">
            {money(moneyIn)}
          </p>

          <div className="mt-4 flex h-2.5 w-full overflow-hidden rounded-full bg-surface-2" role="img" aria-label="How the money came">
            {used.map((m) => (
              <span
                key={m.method}
                className="h-full transition-[width] duration-500 ease-out first:rounded-l-full last:rounded-r-full"
                style={{ width: `${(Number(m.in) / (moneyIn || 1)) * 100}%`, background: tone(m.method) }}
              />
            ))}
          </div>

          <ul className="mt-3 grid gap-x-6 gap-y-1.5 sm:grid-cols-2">
            {methods.map((m) => (
              <li key={m.method} className="flex items-center gap-2 text-[13px]">
                <span className="h-2.5 w-2.5 shrink-0 rounded-full" style={{ background: tone(m.method) }} />
                <span className="text-ink-2">{methodLabel(m.method)}</span>
                <b className="tnum ml-auto font-semibold text-ink">{money(m.in)}</b>
                <span className="tnum w-10 text-right text-[12px] text-ink-muted">
                  {moneyIn ? `${Math.round((Number(m.in) / moneyIn) * 100)}%` : '0%'}
                </span>
              </li>
            ))}
          </ul>
        </div>

        {/* Money out, and what is left. */}
        <div className="grid grid-cols-2 border-t border-line md:grid-cols-1 md:border-l md:border-t-0">
          <div className="border-r border-line p-5 md:border-b md:border-r-0">
            <p className="text-[13px] font-semibold text-ink-2">Money out</p>
            <p className={`tnum mt-1.5 font-display text-[20px] font-black leading-none sm:text-[24px] ${moneyOut ? 'text-bad' : 'text-ink-muted'}`}>
              {moneyOut ? `−${money(moneyOut)}` : money(0)}
            </p>
          </div>
          <div className="bg-surface-2/60 p-5">
            <p className="text-[13px] font-semibold text-ink-2">Left today</p>
            <p className={`tnum mt-1.5 font-display text-[20px] font-black leading-none sm:text-[24px] ${left < 0 ? 'text-bad' : 'text-ink'}`}>
              {left < 0 ? `−${money(-left)}` : money(left)}
            </p>
          </div>
        </div>
      </div>

      {/* Sales and credit: three small boxes. */}
      <div className="grid grid-cols-3 divide-x divide-line border-t border-line">
        {[
          ['Sold', sales.total, 'text-ink'],
          ['On credit', sales.credit, 'text-warn'],
          ['Credit paid', data.loanPaid, 'text-ok'],
        ].map(([label, v, cls]) => (
          <div key={label} className="px-4 py-3">
            <p className="text-[12px] text-ink-muted">{label}</p>
            <p className={`tnum mt-0.5 text-[15px] font-bold ${cls}`}>{money(v)}</p>
          </div>
        ))}
      </div>
    </Card>
  );
}
