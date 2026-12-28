'use client';

import { useCallback, useEffect, useState } from 'react';
import { api } from '@/lib/api';
import { list, money } from '@/lib/format';
import { Icon } from '@/components/icons';
import { confirmAction } from '@/components/Confirm';
import {
  Alert, Button, Card, CardBody, CardHead, CardTitle, Empty, Field, Input, Loading, PageHead, Stat, Table, TableWrap, Td, Th, Tr,
} from '@/components/ui';

const pts = (n) => Number(n || 0).toLocaleString('en-UG', { maximumFractionDigits: Math.abs(n) < 0.01 ? 4 : 2 });

/**
 * Rewards: the points customers have. They earn a share of the profit
 * (without VAT) on what they buy, and use it as money off a later order.
 * The share is seen here only: with it a customer could work out what
 * the shop paid for the goods.
 */
export default function RewardsPage() {
  const [data, setData] = useState(null);
  const [pct, setPct] = useState('');
  const [find, setFind] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [note, setNote] = useState('');

  const load = useCallback(async () => {
    try {
      const r = await api('/api/manager/rewards');
      setData(r);
      setPct(String(r.pct));
      setError('');
    } catch (e) {
      setError(/no route/i.test(e.message) ? 'Upload the new plugin first.' : e.message);
    }
  }, []);
  useEffect(() => { load(); }, [load]);

  const typed = Number(pct);
  const good = pct.trim() !== '' && typed >= 0 && typed <= 100;

  async function save() {
    if (!good) { setError('Type a number from 0 to 100.'); return; }
    if (!(await confirmAction({ title: `Give ${typed}% of the profit?`, body: 'This is for new orders. Old points stay.', confirm: 'Save', tone: 'ok' }))) return;
    setBusy(true);
    setError('');
    setNote('');
    try {
      const r = await api('/api/manager/rewards', { method: 'POST', body: { pct: typed } });
      setData(r);
      setPct(String(r.pct));
      setNote('Saved.');
    } catch (e) {
      setError(e.message);
    } finally {
      setBusy(false);
    }
  }

  const q = find.trim().toLowerCase();
  const rows = list(data?.customers).filter((c) => !q || `${c.name} ${c.phone}`.toLowerCase().includes(q));

  // The same sum the server does, on UGX 100,000 sold and 90,000 bought.
  const vat = data?.vatIncluded ? 1.18 : 1;
  const profit = 100000 / vat - 90000 / vat;
  const gives = Math.round((profit * (good ? typed : 0)) / 100);

  return (
    <>
      <PageHead title="Rewards" sub="Customers get points when they buy. They use them to pay less." />
      <Alert>{error}</Alert>
      <Alert kind="ok">{note}</Alert>
      {!data && !error && <Card><Loading>Getting the points…</Loading></Card>}

      {data && (
        <>
          <div className="mb-4 grid grid-cols-2 gap-3 sm:gap-4 lg:grid-cols-4">
            <Stat hero label="Points not used yet" value={pts(data.leftPoints)} note={`Worth ${money(data.left)}`} icon={Icon.tag()} />
            <Stat label="Points used" value={pts(data.usedPoints)} note={`Worth ${money(data.used)}`} icon={Icon.check()} />
            <Stat label="Shop profit this month" value={money(data.monthProfit)} note="Goods given out, no VAT" icon={Icon.chart()} />
            <Stat label="Points given this month" value={pts(data.monthPoints)} note={`Worth ${money(data.monthGiven)}`} icon={Icon.people()} />
          </div>

          {data.noCost > 0 && (
            <Alert kind="warn">
              {`${data.noCost} ${data.noCost === 1 ? 'product has' : 'products have'} no buying price. They give no points. Add the price in Products.`}
            </Alert>
          )}

          <Card className="mb-4">
            <CardHead><CardTitle>How much to give</CardTitle></CardHead>
            <CardBody>
              <div className="flex flex-wrap items-end gap-3">
                <Field label="Part of the profit (%)" className="w-full sm:w-[220px]">
                  <Input inputMode="decimal" value={pct} onChange={(e) => setPct(e.target.value.replace(/[^\d.]/g, ''))} />
                </Field>
                <Button onClick={save} disabled={busy || !good || typed === Number(data.pct)}>{busy ? 'Saving…' : 'Save'}</Button>
              </div>
              <div className="mt-4 rounded-xl bg-surface-2 p-4 text-[13px] text-ink-2">
                <p className="font-bold text-ink">Example</p>
                <p className="tnum mt-1">Sell {money(100000)}, buy {money(90000)}.</p>
                <p className="tnum">Profit{data.vatIncluded ? ' without VAT' : ''}: {money(Math.round(profit))}.</p>
                <p className="tnum font-bold text-ink">Customer gets {pts(gives / data.pointWorth)} points ({money(gives)}).</p>
              </div>
              <p className="mt-3 text-[13px] text-ink-muted">Every sale counts: from the app and from the shop. 1 point is {money(data.pointWorth)}. Customers do not see this %.</p>
            </CardBody>
          </Card>

          <Card>
            <CardHead>
              <CardTitle>Customers with points</CardTitle>
              <Input aria-label="Find a customer" placeholder="Name or phone" value={find} onChange={(e) => setFind(e.target.value)} className="w-full sm:w-[240px]" />
            </CardHead>
            {!rows.length ? (
              <Empty title={q ? 'No customer found' : 'No points yet'} />
            ) : (
              <TableWrap>
                <Table>
                  <thead>
                    <tr><Th>Customer</Th><Th num>Points</Th><Th num>Worth</Th><Th num>Used</Th><Th>Last change</Th></tr>
                  </thead>
                  <tbody>
                    {rows.map((c) => (
                      <Tr key={c.customerId}>
                        <Td><span className="font-semibold">{c.name}</span><br /><span className="text-[13px] text-ink-muted">{c.phone}</span></Td>
                        <Td num className="font-bold">{pts(c.points)}</Td>
                        <Td num>{money(c.balance)}</Td>
                        <Td num>{pts(c.usedPoints)}</Td>
                        <Td className="tnum whitespace-nowrap">{c.lastDay}</Td>
                      </Tr>
                    ))}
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
