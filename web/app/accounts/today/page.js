'use client';

import { useCallback, useState } from 'react';
import Link from 'next/link';
import { api, peek } from '@/lib/api';
import { usePoll } from '@/lib/live';
import { money, time, methodLabel, list } from '@/lib/format';
import { Icon } from '@/components/icons';
import { NewAlerts } from '@/components/NewAlerts';
import {
  Alert, Button, Card, CardHead, CardTitle, Empty, Fresh, Loading, LoadFailed,
  PageHead, Stat, Stats, Table, TableWrap, Td, Th, Tr,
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
        <Fresh at={at} failing={failing} />
        <Button asChild variant="outline"><Link href="/accounts/cash-book">Other days</Link></Button>
      </PageHead>

      <Alert>{error}</Alert>

      <Stats>
        <Stat label="Money in" value={money(data.in)} note="All money you got today" lead icon={Icon.cash()} />
        <Stat label="Money out" value={money(data.out)} note="Expenses and money given back" tone={data.out ? 'warn' : 'ok'} icon={Icon.receipt()} />
        <Stat label="Sold today" value={money(sales.total)} note={`${money(sales.paid)} paid · ${money(sales.credit)} on credit`} icon={Icon.box()} />
        <Stat label="Credit paid back" value={money(data.loanPaid)} note="Customers paying what they owe" tone="ok" icon={Icon.people()} href="/accounts/credit" />
      </Stats>

      <NewAlerts />

      <Card className="mb-4">
        <CardHead><CardTitle>How they paid</CardTitle></CardHead>
        <TableWrap>
          <Table>
            <thead><tr><Th>Paid by</Th><Th num>Money in</Th><Th num>Money out</Th></tr></thead>
            <tbody>
              {methods.map((m) => (
                <Tr key={m.method}>
                  <Td className="font-medium text-ink">{methodLabel(m.method)}</Td>
                  <Td num className={m.in ? 'font-semibold text-ok' : 'text-ink-faint'}>{money(m.in)}</Td>
                  <Td num className={m.out ? 'font-semibold text-bad' : 'text-ink-faint'}>{money(m.out)}</Td>
                </Tr>
              ))}
            </tbody>
            <tfoot>
              <tr className="bg-surface-2">
                <Td className="font-bold text-ink">Total</Td>
                <Td num className="font-bold text-ok">{money(data.in)}</Td>
                <Td num className="font-bold text-bad">{money(data.out)}</Td>
              </tr>
            </tfoot>
          </Table>
        </TableWrap>
      </Card>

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
              <li key={l.id} className="flex items-start gap-3 px-4 py-3 text-[13.5px]">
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
