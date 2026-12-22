'use client';

import { useCallback, useEffect, useState } from 'react';
import { api } from '@/lib/api';
import { money, list } from '@/lib/format';
import { cn } from '@/lib/cn';
import { Icon } from '@/components/icons';
import {
  Alert, Button, Card, CardHead, CardTitle, Empty, Input, Loading, PageHead, Stat, Table, TableWrap, Td, Th, Tr,
} from '@/components/ui';
import DateInput from '@/components/DateInput';

const today = () => new Date(Date.now() - new Date().getTimezoneOffset() * 60000).toISOString().slice(0, 10);
const METHOD = { cash: 'Cash', mobile_money: 'Mobile Money', card: 'Card', credit: 'On credit' };

/**
 * The day's approved orders with their ECN numbers from Venus. The
 * manager checks this against Venus at the end of the day: every order
 * here should be in Venus under the same ECN, and the totals should
 * match.
 */
export default function EcnReport() {
  const [day, setDay] = useState(today());
  const [data, setData] = useState(null);
  const [error, setError] = useState('');

  const load = useCallback(async () => {
    setData(null);
    setError('');
    try {
      setData(await api(`/api/manager/ecn-report?date=${day}`));
    } catch (e) {
      setError(/no route/i.test(e.message) ? 'This report needs the new update. Upload the zip to the website first.' : e.message);
    }
  }, [day]);
  useEffect(() => { load(); }, [load]);

  const rows = list(data?.lines);
  const by = data?.byMethod || {};

  return (
    <>
      <PageHead title="Daily invoice report" sub="Every order approved on this day, with its invoice number.">
        <DateInput value={day} max={today()} onChange={(e) => setDay(e.target.value)} className="w-full sm:w-[250px]" />
        <Button variant="outline" size="sm" onClick={() => window.print()}>Print</Button>
      </PageHead>
      <Alert>{error}</Alert>

      {!data && !error && <Card><Loading>Adding up the day…</Loading></Card>}

      {data && (
        <>
          <div className="mb-3 grid grid-cols-2 gap-2.5 md:grid-cols-4">
            <Stat hero label="Approved this day" value={money(data.total)} note={`${data.orders} ${data.orders === 1 ? 'order' : 'orders'}`} icon={Icon.cash()} />
            <Stat label="Cash" value={money(by.cash || 0)} icon={Icon.cash()} />
            <Stat label="Mobile Money and card" value={money((by.mobile_money || 0) + (by.card || 0))} icon={Icon.receipt()} />
            <Stat
              label="No invoice number"
              value={String(data.withoutEcn)}
              note={data.withoutEcn ? 'from before the rule' : 'every order has one'}
              tone={data.withoutEcn ? 'warn' : 'ok'}
              icon={Icon.check()}
            />
          </div>

          <Card>
            <CardHead>
              <CardTitle>Orders and invoice numbers</CardTitle>
              <span className="text-[13.5px] text-ink-muted">{by.credit ? `${money(by.credit)} of it on loans` : ''}</span>
            </CardHead>
            {!rows.length ? (
              <Empty title="No orders approved on this day" />
            ) : (
              <TableWrap>
                <Table>
                  <thead>
                    <tr>
                      <Th>Time</Th><Th>Order</Th><Th>Customer</Th><Th>Invoice number</Th><Th>Paid by</Th><Th>Approved by</Th><Th num>Amount</Th>
                    </tr>
                  </thead>
                  <tbody>
                    {rows.map((r) => (
                      <Tr key={r.receipt} className={cn(r.sentBack && 'opacity-50')}>
                        <Td className="tnum">{r.time}</Td>
                        <Td className="font-semibold">{r.orderNo}</Td>
                        <Td>{r.customer}</Td>
                        <Td>
                          {r.ecn
                            ? <b className="tnum tracking-wide text-ink">{r.ecn}</b>
                            : <span className="rounded-full bg-warn-bg px-2 py-0.5 text-[13px] font-bold text-warn">No invoice</span>}
                        </Td>
                        <Td>{METHOD[r.method] || r.method}{r.sentBack ? ' · sent back' : ''}</Td>
                        <Td>{r.by}</Td>
                        <Td num className="font-bold">{money(r.amount)}</Td>
                      </Tr>
                    ))}
                    <Tr>
                      <Td colSpan={6} className="text-right font-bold">Total</Td>
                      <Td num className="font-extrabold">{money(data.total)}</Td>
                    </Tr>
                  </tbody>
                </Table>
              </TableWrap>
            )}
          </Card>
        </>
      )}
    </>
  );
}
