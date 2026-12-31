'use client';

import { onChanged } from '@/lib/alerts';
import { Suspense, useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { usePathname, useRouter, useSearchParams } from 'next/navigation';
import { api, getUser, peek } from '@/lib/api';
import { money, list, dateTime } from '@/lib/format';
import { cn } from '@/lib/cn';
import { DataTable } from '@/components/DataTable';
import { Icon } from '@/components/icons';
import { MoneyField } from '@/components/Fields';
import { confirmAction } from '@/components/Confirm';
import {
  Alert, Button, Card, Checkbox, CardHead, CardTitle, Empty, Field, Input, Loading, LoadFailed, Modal, PageHead,
  Segmented, Select, Stat, Table, TableWrap, Td, Th, Tr,
} from '@/components/ui';
import DateInput from '@/components/DateInput';

// How a payment came in, for the statement detail.
const PAY_METHOD = { cash: 'Cash', mobile_money: 'Mobile Money', bank: 'Bank', card: 'Card' };

/**
 * Customers who buy on credit.
 *
 * Like the shop's notebook: who owes, how much, since when, and what came
 * in today. The manager opens credit, sets the limit and the days to pay,
 * and can stop it. The cashier takes payments on it. Every line is kept.
 */

const day = (d) => (d ? new Date(`${d}T00:00:00`).toLocaleDateString('en-GB', { day: 'numeric', month: 'short', year: 'numeric' }) : '');
const STATUS = { active: 'Can buy', hold: 'Stopped', closed: 'Closed', none: 'No loan' };
const AGES = [
  ['current', 'Up to 7 days', '#92D050'],
  ['d30', '8 to 30 days', '#d9b13b'],
  ['d60', '31 to 60 days', '#d98a2b'],
  ['d90', '61 to 90 days', '#c8622d'],
  ['over90', 'Over 90 days', '#b22c28'],
];

function UsedBar({ owed, limit }) {
  const pct = limit > 0 ? Math.min(100, (owed / limit) * 100) : owed > 0 ? 100 : 0;
  return (
    <div className="h-1.5 w-full overflow-hidden rounded-full bg-line">
      <div
        className={cn('h-full rounded-full', pct >= 100 ? 'bg-bad' : pct >= 80 ? 'bg-warn' : 'bg-fill')}
        style={{ width: `${pct}%` }}
      />
    </div>
  );
}

function StatusChip({ a }) {
  const tone = a.status === 'hold' || a.status === 'closed'
    ? 'bg-bad-bg text-bad'
    : a.overdue > 0 ? 'bg-warn-bg text-warn'
    : a.status === 'active' ? 'bg-ok-bg text-ok' : 'bg-surface-sunk text-ink-muted';
  const label = a.status === 'active' && a.overdue > 0 ? 'Late' : STATUS[a.status] || a.status;
  return <span className={cn('rounded-full px-2 py-0.5 text-[12px] font-bold', tone)}>{label}</span>;
}

/** The aging bar: how old the money owed is. */
function Aging({ aging, total }) {
  if (!total) return <p className="text-[13px] text-ink-muted">All paid.</p>;
  return (
    <div>
      <div className="flex h-3 overflow-hidden rounded-full bg-line">
        {AGES.map(([k, , c]) => (aging[k] > 0 ? <span key={k} style={{ flexGrow: aging[k], background: c }} /> : null))}
      </div>
      <ul className="mt-3 grid grid-cols-2 gap-x-4 gap-y-1.5 text-[13px] sm:grid-cols-5">
        {AGES.map(([k, label, c]) => (
          <li key={k}>
            <span className="flex items-center gap-1.5 text-ink-muted"><i className="size-2 rounded-full" style={{ background: c }} />{label}</span>
            <b className="tnum text-[13px] text-ink">{money(aging[k] || 0)}</b>
          </li>
        ))}
      </ul>
    </div>
  );
}

// ─────────────────────────────────────────────────────────────────────

export default function Credit() {
  const manager = getUser()?.role === 'manager';
  const [data, setData] = useState(() => peek('/api/credit'));
  const [days, setDays] = useState(null);
  const [error, setError] = useState('');
  const [show, setShow] = useState('owing');
  const [q, setQ] = useState('');
  const [open, setOpen] = useState(null); // customer id
  const [giving, setGiving] = useState(false);
  const [note, setNote] = useState('');
  const [picked, setPicked] = useState([]); // customer ids
  const [deleting, setDeleting] = useState(false);

  const load = useCallback(async () => {
    try {
      setData(await api('/api/credit'));
      if (manager) setDays(list((await api('/api/manager/credit/days')).days));
      setError('');
    } catch (e) {
      setError(/no route/i.test(e.message) ? 'Upload the new plugin first.' : e.message);
    }
  }, [manager]);
  useEffect(() => { load(); return onChanged(load); }, [load]);

  const accounts = list(data?.accounts);
  const rows = useMemo(() => accounts.filter((a) => {
    if (show === 'owing' && a.owed <= 0) return false;
    if (show === 'late' && a.overdue <= 0) return false;
    if (show === 'near' && !(a.used >= 80)) return false;
    if (show === 'stopped' && a.status !== 'hold') return false;
    const t = q.trim().toLowerCase();
    return !t || `${a.name} ${a.phone}`.toLowerCase().includes(t);
  }), [accounts, show, q]);

  const s = data?.summary;

  return (
    <>
      <PageHead title="Credit" sub="Take now, pay later.">
        {manager && <SalesReportButton />}
        {manager && <Button size="sm" onClick={() => setGiving(true)}>Set a limit</Button>}
      </PageHead>
      <Alert>{error}</Alert>
      {note && <Alert kind="ok" onDone={() => setNote('')}>{note}</Alert>}

      {!data && !error && <Card><Loading>Loading…</Loading></Card>}
      {!data && error && !manager && (
        <Card><p className="p-4 text-[13px] text-ink-2">Find the customer under <b>Customers</b> to take a payment on their loan.</p></Card>
      )}

      <PayChecks always onDone={(msg) => { setNote(msg); load(); }} />

      {s && (
        <>
          <div className="mb-4 grid grid-cols-2 gap-3 sm:gap-4 lg:grid-cols-4">
            <Stat hero label="To pay" value={money(Math.max(0, s.owed))} note={`${s.owing} ${s.owing === 1 ? 'customer' : 'customers'}`} icon={Icon.cash()} />
            <Stat label="Late" value={money(s.overdue)} note={`${s.overdueCount} ${s.overdueCount === 1 ? 'customer' : 'customers'}`} tone={s.overdue ? 'bad' : 'ok'} icon={Icon.clock()} />
            <Stat label="Taken today" value={money(s.soldToday)} note="on loan" icon={Icon.receipt()} />
            <Stat label="Paid today" value={money(s.paidToday)} note={s.paid != null ? `${money(s.paid)} so far` : 'money in'} tone="ok" icon={Icon.check()} />
          </div>

          <Card>
            <div className="flex flex-wrap items-center gap-2 border-b border-line px-4 py-2.5">
              <Segmented
                label="Show"
                value={show}
                onChange={setShow}
                options={[
                  { value: 'owing', label: `Owe (${s.owing})` },
                  { value: 'late', label: `Late (${s.overdueCount})` },
                  { value: 'stopped', label: `Stopped (${s.onHold})` },
                  { value: 'all', label: `All (${accounts.length})` },
                ]}
              />
              {manager && picked.length > 0 && (
                <Button size="sm" variant="danger" onClick={() => setDeleting(true)}>Delete {picked.length}</Button>
              )}
              <Input value={q} onChange={(e) => setQ(e.target.value)} placeholder="Name or phone" className="w-full sm:ml-auto sm:w-[220px]" />
            </div>
            {!rows.length ? (
              <Empty title={accounts.length ? 'Nobody here' : 'No loan customers yet'}>
                {accounts.length ? 'Try another one above.' : manager ? 'Press Set a limit to start a loan for a customer.' : 'The manager starts loans for customers.'}
              </Empty>
            ) : (
              // Tap a row to open the customer. Tap a heading to sort.
              <DataTable
                data={rows}
                onRow={(a) => setOpen(a.customerId)}
                columns={[
                  ...(manager ? [{
                    id: 'pick',
                    headClassName: 'w-8',
                    header: (
                      <Checkbox
                        label=""
                        aria-label="Tick all"
                        checked={rows.length > 0 && rows.every((a) => picked.includes(a.customerId))}
                        onChange={(e) => setPicked(e.target.checked ? rows.map((a) => a.customerId) : [])}
                      />
                    ),
                    cell: (a) => (
                      <span onClick={(e) => e.stopPropagation()}>
                        <Checkbox
                          label=""
                          aria-label={`Tick ${a.name}`}
                          checked={picked.includes(a.customerId)}
                          onChange={(e) => setPicked((p) => (e.target.checked ? [...p, a.customerId] : p.filter((x) => x !== a.customerId)))}
                        />
                      </span>
                    ),
                  }] : []),
                  {
                    id: 'name', header: 'Customer', sort: (a) => (a.name || '').toLowerCase(),
                    cell: (a) => (
                      <>
                        <b className="block text-[13px] text-ink">{a.name}</b>
                        <span className="tnum text-[13px] text-ink-muted">{a.phone}</span>
                      </>
                    ),
                  },
                  { id: 'paid', header: 'Paid so far', num: true, className: 'font-semibold text-ok', sort: (a) => Number(a.paid) || 0, cell: (a) => (a.paid == null ? '-' : money(a.paid)) },
                  { id: 'owed', header: 'To pay', num: true, className: 'text-[14px] font-bold text-ink', sort: (a) => Number(a.owed) || 0, cell: (a) => money(a.owed) },
                  {
                    id: 'used', header: 'Can still take', className: 'hidden min-w-[160px] md:table-cell', headClassName: 'hidden md:table-cell', sort: (a) => Number(a.available) || 0,
                    cell: (a) => (
                      <>
                        <span className="tnum block text-[13px] font-semibold text-ink">{money(a.available)}</span>
                        <UsedBar owed={a.owed} limit={a.limit} />
                        <span className="tnum mt-1 block text-[12px] text-ink-muted">limit {money(a.limit)}</span>
                      </>
                    ),
                  },
                  { id: 'status', header: 'Status', sort: (a) => a.status, cell: (a) => <StatusChip a={a} /> },
                ]}
              />
            )}
          </Card>

          {manager && (
            <details className="group mt-4 rounded-2xl border border-line bg-surface">
              <summary className="flex cursor-pointer list-none items-center justify-between px-4 py-3 text-[13px] font-semibold text-ink">
                More numbers
                <span className="text-ink-muted transition-transform group-open:rotate-180">▾</span>
              </summary>
              <div className="space-y-4 border-t border-line p-4">
                <p className="text-[13px] text-ink-2">
                  This month: taken <b className="tnum text-ink">{money(s.soldMonth)}</b> · paid <b className="tnum text-ok">{money(s.paidMonth)}</b> ·
                  near the limit <b className="tnum text-ink">{s.nearLimit}</b> · all limits <b className="tnum text-ink">{money(s.limits)}</b>
                </p>
                <div>
                  <p className="mb-2 text-[13px] font-semibold text-ink">How long not paid</p>
                  <Aging aging={s.aging} total={s.owed} />
                </div>
                <div>
                  <p className="mb-2 text-[13px] font-semibold text-ink">Day by day</p>
                  <TableWrap className="max-h-[260px] overflow-y-auto rounded-xl border border-line">
                    <Table>
                      <thead><tr><Th>Day</Th><Th num>Cash sales</Th><Th num>Loan sales</Th><Th num>Paid in</Th><Th num>Not paid at end</Th></tr></thead>
                      <tbody>
                        {list(days).map((d) => (
                          <Tr key={d.day}>
                            <Td className="whitespace-nowrap text-ink">{day(d.day)}</Td>
                            <Td num>{money(d.cashSales)}</Td>
                            <Td num className="font-semibold text-ink">{money(d.creditSales)}</Td>
                            <Td num className="text-ok">{money(d.paidIn)}</Td>
                            <Td num className="font-semibold text-ink">{money(d.closing)}</Td>
                          </Tr>
                        ))}
                      </tbody>
                    </Table>
                  </TableWrap>
                </div>
              </div>
            </details>
          )}
        </>
      )}

      {open && (
        <CreditAccount
          customerId={open}
          onClose={() => setOpen(null)}
          onChanged={(msg) => { if (msg) setNote(msg); load(); }}
        />
      )}
      {deleting && (
        <DeleteLoans
          people={accounts.filter((a) => picked.includes(a.customerId))}
          onClose={() => setDeleting(false)}
          onDone={(msg) => { setDeleting(false); setPicked([]); setNote(msg); load(); }}
        />
      )}
      {giving && (
        <GiveCredit
          onClose={() => setGiving(false)}
          onDone={(id, msg) => { setGiving(false); setNote(msg); load(); setOpen(id); }}
        />
      )}
    </>
  );
}

// ─────────────────────────────────────────────────────────────────────

/** Open credit for a customer: pick them, set the limit and days. */
function GiveCredit({ onClose, onDone }) {
  const [people, setPeople] = useState(null);
  const [q, setQ] = useState('');
  const [who, setWho] = useState(null);
  const [limit, setLimit] = useState('');
  const [terms, setTerms] = useState('30');
  const [opening, setOpening] = useState('');
  const [why, setWhy] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');

  useEffect(() => { api('/api/customers').then((r) => setPeople(list(r.customers))).catch((e) => setError(e.message)); }, []);
  const found = list(people).filter((c) => !q.trim() || `${c.fullName} ${c.phone}`.toLowerCase().includes(q.trim().toLowerCase())).slice(0, 8);

  async function save() {
    setBusy(true);
    setError('');
    try {
      await api(`/api/manager/credit/${who.id}`, { method: 'POST', body: { limit: Number(limit), termsDays: Number(terms), openingBalance: Number(opening || 0), note: why } });
      onDone(who.id, `${who.fullName} can now buy on loan up to ${money(Number(limit))}.`);
    } catch (e) {
      setError(e.message);
      setBusy(false);
    }
  }

  return (
    <Modal
      title="Give a customer a loan"
      description="They can buy now and pay later, up to the limit."
      onClose={onClose}
      footer={<><Button variant="outline" onClick={onClose}>Cancel</Button><Button disabled={!who || !(Number(limit) > 0) || busy} onClick={save}>{busy ? 'Saving…' : 'Start loan'}</Button></>}
    >
      <div className="space-y-4">
        <Alert>{error}</Alert>
        {!who ? (
          <Field label="Which customer?" hint="Not in the list? Add them under Customers first.">
            <Input autoFocus value={q} onChange={(e) => setQ(e.target.value)} placeholder="Name or phone" />
            <ul className="mt-2 max-h-56 divide-y divide-line overflow-y-auto rounded-lg border border-line">
              {!people && <li className="px-3 py-2 text-[13px] text-ink-muted">Loading…</li>}
              {found.map((c) => (
                <li key={c.id}>
                  <button type="button" onClick={() => setWho(c)} className="flex w-full items-center justify-between px-3 py-2 text-left text-[13px] hover:bg-surface-2">
                    <span><b className="text-ink">{c.fullName}</b> <span className="text-ink-muted">{c.phone}</span></span>
                    <span className="text-[13px] text-ink-muted">{c.orderCount || 0} orders</span>
                  </button>
                </li>
              ))}
            </ul>
          </Field>
        ) : (
          <div className="flex items-center justify-between rounded-xl border border-line bg-surface-2 px-4 py-3">
            <span><b className="text-ink">{who.fullName}</b> <span className="text-[13px] text-ink-muted">{who.phone}</span></span>
            <button type="button" onClick={() => setWho(null)} className="text-[13px] font-semibold text-brand hover:underline">Change</button>
          </div>
        )}
        <div className="grid gap-3 sm:grid-cols-2">
          <Field label="Loan limit">
            <MoneyField value={limit} onChange={setLimit} placeholder="5,000,000" strong />
          </Field>
          <Field label="Pay each bill within">
            <Select value={terms} onChange={(e) => setTerms(e.target.value)}>
              {[1, 3, 7, 14, 30, 45, 60, 90].map((d) => <option key={d} value={d}>{d} {d === 1 ? 'day' : 'days'}</option>)}
            </Select>
          </Field>
        </div>
        <Field label="Old loan from before? (optional)" hint="What your notebook says is not paid.">
          <MoneyField value={opening} onChange={setOpening} placeholder="0" />
        </Field>
        <Field label="Note (optional)">
          <Input value={why} onChange={(e) => setWhy(e.target.value)} placeholder="Trader, buys plates every day, pays Fridays" />
        </Field>
      </div>
    </Modal>
  );
}

// ─────────────────────────────────────────────────────────────────────

/** The payments that came, newest first. */
function Received({ rows }) {
  if (!rows.length) return null;
  return (
    <div>
      <h3 className="mb-1.5 text-[14px] font-bold tracking-wide text-ink-muted">Payments received ({rows.length})</h3>
      <TableWrap className="max-h-[220px] overflow-y-auto rounded-lg border border-line">
        <Table>
          <thead><tr><Th>Date</Th><Th>Receipt</Th><Th>How</Th><Th num>Paid</Th></tr></thead>
          <tbody>
            {rows.map((p) => (
              <Tr key={p.id}>
                <Td className="whitespace-nowrap">{day(p.date)}</Td>
                <Td className="tnum">{p.ref || '-'}</Td>
                <Td>{PAY_METHOD[p.method] || (p.method === 'cheque' ? 'Cheque' : '-')}</Td>
                <Td num className="font-semibold text-ok">{money(p.received || p.credit)}</Td>
              </Tr>
            ))}
          </tbody>
        </Table>
      </TableWrap>
    </div>
  );
}

/**
 * One customer's credit: what they owe, the bills still open, the full
 * statement, and taking a payment. The manager can change the limit,
 * stop credit, and correct the balance.
 */
export function CreditAccount({ customerId, onClose, onChanged }) {
  const manager = getUser()?.role === 'manager';
  const [d, setD] = useState(null);
  const [error, setError] = useState('');
  const [mode, setMode] = useState(null); // 'pay' | 'edit' | 'adjust' | 'owe' | 'delete'

  const load = useCallback(() => {
    api(`/api/credit/${customerId}`).then(setD).catch((e) => setError(e.message));
  }, [customerId]);
  useEffect(() => { load(); return onChanged(load); }, [load]);

  const a = d?.account;
  const done = (msg) => { setMode(null); load(); onChanged?.(msg); };

  return (
    <Modal
      wide
      title={a ? a.name : 'Loan'}
      description={a ? `${a.phone || ''}${a.openedAt ? ` · loan since ${day(a.openedAt)}` : ''}` : null}
      onClose={onClose}
      footer={a && (
        <>
          {manager && (
            <div className="mr-auto flex flex-wrap gap-2">
              <Button variant="ghost" onClick={() => setMode('edit')}>Limit and days</Button>
              <Button variant="outline" onClick={() => setMode('owe')}>Add old loan</Button>
              <Button variant="ghost" onClick={() => setMode('adjust')}>Fix amount</Button>
              <Button variant="ghost" onClick={() => exportStatement(customerId).catch((e) => setError(e.message))}>Download statement</Button>
              <Button variant="ghost" className="text-bad hover:text-bad" onClick={() => setMode('delete')}>Delete</Button>
            </div>
          )}
          <Button variant="outline" onClick={onClose}>Close</Button>
          <Button variant="outline" className="border-fill font-bold text-brand" onClick={() => setMode('statement')}>
            {Icon.receipt()} Statement
          </Button>
          <Button onClick={() => setMode('pay')}>Take payment</Button>
        </>
      )}
    >
      <Alert>{error}</Alert>
      {!d && !error && <Loading>Loading…</Loading>}
      {a && (
        <div className="space-y-4">
          <div className="grid grid-cols-2 gap-2.5 sm:grid-cols-5">
            {[
              ...(a.paid != null ? [['Paid so far', money(a.paid), 'text-ok']] : []),
              a.owed < 0 ? ['Paid in advance', money(-a.owed), 'text-ok'] : ['To pay', money(a.owed), a.owed > a.limit ? 'text-bad' : 'text-ink'],
              ['Loan limit', money(a.limit), 'text-ink'],
              ['Left to use', money(a.available), a.available > 0 ? 'text-ok' : 'text-bad'],
              ['Late', a.overdue ? money(a.overdue) : 'Nothing', a.overdue ? 'text-bad' : 'text-ok'],
            ].map(([k, v, c]) => (
              <div key={k} className="rounded-xl border border-line bg-surface-2 px-3.5 py-2.5 last:odd:col-span-2 sm:last:odd:col-span-1">
                <span className="block text-[13px] font-semibold text-ink-muted">{k}</span>
                <b className={cn('tnum text-[14px]', c)}>{v}</b>
              </div>
            ))}
          </div>
          <div>
            <UsedBar owed={a.owed} limit={a.limit} />
            <p className="mt-1.5 flex flex-wrap gap-x-3 text-[13px] text-ink-muted">
              <StatusChip a={a} />
              <span>Pay each bill within {a.termsDays} days</span>
              {a.nextDue && <span>Next due {day(a.nextDue)}</span>}
              {a.lastPayment && <span>Last paid {money(a.lastPayment.amount)} on {day(a.lastPayment.date)}</span>}
            </p>
            {a.blocked && <p className="mt-2 rounded-lg bg-warn-bg px-3 py-2 text-[13px] font-semibold text-warn">Cannot buy more on loan now: {a.blocked}</p>}
            {a.note && <p className="mt-2 text-[13px] text-ink-2">Note: {a.note}</p>}
          </div>

          {a.owed > 0 && <Aging aging={a.aging} total={a.owed} />}

          <Received rows={list(d.statement).filter((l) => l.kind === 'payment')} />

          {list(d.bills).length > 0 && (
            <div>
              <h3 className="mb-1.5 text-[14px] font-bold tracking-wide text-ink-muted">To pay</h3>
              <TableWrap className="rounded-lg border border-line">
                <Table>
                  <thead><tr><Th>Date</Th><Th>Receipt</Th><Th num>Bill</Th><Th num>Not paid yet</Th><Th>Due</Th></tr></thead>
                  <tbody>
                    {list(d.bills).map((b) => {
                      const late = b.due < new Date().toISOString().slice(0, 10);
                      return (
                        <Tr key={b.id}>
                          <Td className="whitespace-nowrap">{day(b.date)}</Td>
                          <Td className="tnum">{b.ref || '-'}</Td>
                          <Td num>{money(b.amount)}</Td>
                          <Td num className="font-semibold text-ink">{money(b.left)}</Td>
                          <Td className={cn('whitespace-nowrap', late && 'font-semibold text-bad')}>{late ? `Late since ${day(b.due)}` : day(b.due)}</Td>
                        </Tr>
                      );
                    })}
                  </tbody>
                </Table>
              </TableWrap>
            </div>
          )}

          <div>
            <h3 className="mb-0.5 text-[14px] font-bold tracking-wide text-ink-muted">Statement</h3>
            <p className="mb-1.5 text-[13px] text-ink-muted"><b className="text-ink">Credit</b> = goods they took. <b className="text-ink">Debit</b> = money they paid. <b className="text-ink">Balance</b> = what they owe now.</p>
            <TableWrap className="max-h-[320px] overflow-y-auto rounded-lg border border-line">
              <Table>
                <thead><tr><Th>Date</Th><Th>What</Th><Th>Ref</Th><Th>Order / Your no.</Th><Th num>Credit (goods)</Th><Th num>Debit (paid)</Th><Th num>Balance</Th></tr></thead>
                <tbody>
                  {list(d.statement).map((l) => (
                    <Tr key={l.id}>
                      <Td className="whitespace-nowrap">{day(l.date)}</Td>
                      <Td>
                        <span className="text-ink">{l.what}{l.kind === 'payment' && PAY_METHOD[l.method] ? ` · ${PAY_METHOD[l.method]}` : ''}</span>
                        {l.orderedBy && <span className="block text-[12px] font-semibold text-brand-dark">Ordered by {l.orderedBy}</span>}
                        {(l.note || l.by) && <span className="block text-[12px] text-ink-muted">{[l.orderNo, l.note && l.note !== l.orderNo ? l.note : null, l.by].filter(Boolean).join(' · ')}</span>}
                      </Td>
                      <Td className="tnum text-[13px]">{l.ref || '-'}</Td>
                      <Td className="tnum text-[13px]">{l.theirRef || '-'}</Td>
                      <Td num className={l.debit ? 'text-ink' : 'text-ink-faint'}>{l.debit ? money(l.debit) : '-'}</Td>
                      <Td num className={l.credit ? 'font-semibold text-ok' : 'text-ink-faint'}>{l.credit ? money(l.credit) : '-'}</Td>
                      <Td num className="font-bold text-ink">{money(l.balance)}</Td>
                    </Tr>
                  ))}
                </tbody>
              </Table>
            </TableWrap>
          </div>
        </div>
      )}

      {mode === 'statement' && a && <StatementBox a={a} customerId={customerId} onClose={() => setMode(null)} />}
      {mode === 'pay' && a && <TakePayment a={a} onClose={() => setMode(null)} onDone={done} />}
      {mode === 'edit' && a && <EditAccount a={a} onClose={() => setMode(null)} onDone={done} />}
      {mode === 'adjust' && a && <Adjust a={a} onClose={() => setMode(null)} onDone={done} />}
      {mode === 'owe' && a && <Adjust a={a} startKind="opening" onClose={() => setMode(null)} onDone={done} />}
      {mode === 'delete' && a && (
        <DeleteLoans
          people={[a]}
          onClose={() => setMode(null)}
          onDone={(msg) => { setMode(null); onChanged?.(msg); onClose(); }}
        />
      )}
    </Modal>
  );
}

function TakePayment({ a, onClose, onDone }) {
  const [amount, setAmount] = useState('');
  const [method, setMethod] = useState('cash');
  const [ref, setRef] = useState('');
  const [note, setNote] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  // Set when the server stops what looks like the same payment twice.
  const [twice, setTwice] = useState(false);
  const [again, setAgain] = useState(false);
  const n = Number(amount || 0);
  const needRef = method !== 'cash';

  async function go() {
    setBusy(true);
    setError('');
    try {
      const r = await api(`/api/credit/${a.customerId}/payment`, { method: 'POST', body: { amount: n, method, ref, note, again } });
      onDone(`${a.name} paid ${money(n)}. Receipt ${r.receiptNo}. Not paid now: ${money(r.account.owed)}.`);
    } catch (e) {
      if (e.code === 'ah_paid_twice') setTwice(true);
      setError(e.message);
      setBusy(false);
    }
  }

  return (
    <Modal
      title={`Payment from ${a.name}`}
      description={a.owed > 0 ? `Not paid: ${money(a.owed)}. The oldest bill is paid first.` : 'Nothing to pay. Extra is kept for next time.'}
      onClose={onClose}
      footer={<><Button variant="outline" onClick={onClose}>Cancel</Button><Button disabled={busy || n <= 0 || (needRef && ref.trim().length < 3)} onClick={go}>{busy ? 'Saving…' : `Receive ${money(n)}`}</Button></>}
    >
      <div className="space-y-4">
        <Alert>{error}</Alert>
        <Field label="Amount paid">
          <MoneyField value={amount} onChange={setAmount} placeholder="0" strong autoFocus />
        </Field>
        <div className="flex flex-wrap gap-2">
          {[a.owed, a.overdue, Math.round(a.owed / 2)].filter((v, i, x) => v > 0 && x.indexOf(v) === i).map((v) => (
            <button key={v} type="button" onClick={() => setAmount(String(v))} className="rounded-full border border-line px-3 py-1 text-[13px] font-semibold text-ink-2 hover:border-fill hover:text-brand">
              {v === a.owed ? 'All' : v === a.overdue ? 'Late part' : 'Half'} · {money(v)}
            </button>
          ))}
        </div>
        <Field label="How did they pay?">
          <Segmented label="Method" value={method} onChange={setMethod} options={[{ value: 'cash', label: 'Cash' }, { value: 'mobile_money', label: 'Mobile Money' }, { value: 'bank', label: 'Bank' }, { value: 'cheque', label: 'Cheque' }]} />
        </Field>
        {needRef && (
          <Field label={method === 'cheque' ? 'Cheque number' : method === 'bank' ? 'Slip number' : 'Code in the SMS'}>
            <Input value={ref} onChange={(e) => setRef(e.target.value)} />
          </Field>
        )}
        <Field label="Note (optional)"><Input value={note} onChange={(e) => setNote(e.target.value)} /></Field>
        {twice && <Checkbox label="It is a second payment, not the same one again" checked={again} onChange={(e) => setAgain(e.target.checked)} />}
        {n > 0 && (
          <p className="rounded-lg bg-surface-2 px-3 py-2 text-[13px] text-ink-2">
            {a.owed - n >= 0
              ? <>After this, not paid: <b className="tnum text-ink">{money(a.owed - n)}</b>.</>
              : <>All paid, and <b className="tnum text-ok">{money(n - a.owed)}</b> is kept for their next loan order.</>}
            {' '}It goes in the cash book with a receipt.
          </p>
        )}
      </div>
    </Modal>
  );
}

/**
 * Payments customers sent: a customer said in the app that they sent money
 * for their credit (Mobile Money, bank, or someone bringing cash). Each has
 * its own number (PD-00012). Look for the money, type how much really came,
 * then Received (off the credit, with a receipt) or Not found (the customer
 * gets an SMS saying why). Two lists: Not approved and Approved.
 */
export function PayChecks({ onDone, always = false }) {
  const [show, setShow] = useState('pending');
  const [all, setAll] = useState(false);
  const [rows, setRows] = useState([]);
  const [waiting, setWaiting] = useState(0);
  const [busy, setBusy] = useState(0);
  const [taking, setTaking] = useState(null);
  const [got, setGot] = useState('');
  const [refusing, setRefusing] = useState(null);
  const [why, setWhy] = useState('');
  const [error, setError] = useState('');
  // Opened from an alert (?pay=PD-00802): the payment to open at once.
  const [want, setWant] = useState('');
  const [loaded, setLoaded] = useState('');
  const box = useRef(null);

  const load = useCallback(async () => {
    try {
      const r = await api(`/api/credit/notices?status=${show}`);
      setRows(list(r.notices));
      setWaiting(Number(r.pending) || 0);
    } catch { setRows([]); }
    setLoaded(show);
  }, [show]);
  useEffect(() => { load(); return onChanged(load); }, [load]);

  const pick = useCallback((number) => {
    setWant(number);
    setLoaded('');
    if (show === 'pending') load();
    else setShow('pending');
  }, [show, load]);

  useEffect(() => {
    if (!want || loaded !== 'pending' || show !== 'pending') return;
    setWant('');
    const n = rows.find((x) => x.number === want);
    if (!n) { onDone(`${want} was already checked.`); return; }
    setTaking(n);
    setGot(String(n.amount));
    setError('');
    box.current?.scrollIntoView({ behavior: 'smooth', block: 'center' });
  }, [want, loaded, show, rows, onDone]);

  async function received() {
    const n = taking;
    const amount = Number(got) || 0;
    setBusy(n.id);
    setError('');
    try {
      const r = await api(`/api/credit/notices/${n.id}/confirm`, { method: 'POST', body: { amount } });
      setTaking(null);
      onDone(`${n.number} · ${n.customer}: ${money(amount)} taken off the credit. Receipt ${r.receiptNo}.`);
      load();
    } catch (e) { setError(e.message); }
    setBusy(0);
  }

  async function refuse() {
    const n = refusing;
    setBusy(n.id);
    setError('');
    try {
      await api(`/api/credit/notices/${n.id}/reject`, { method: 'POST', body: { note: why.trim() } });
      setRefusing(null);
      setWhy('');
      onDone(`${n.number} · ${n.customer} was told the payment was not found.`);
      load();
    } catch (e) { setError(e.message); }
    setBusy(0);
  }

  const asked = <Suspense fallback={null}><PayAsked onPick={pick} /></Suspense>;
  // Nothing waiting and nothing to look back at: stay out of the way.
  if (!always && show === 'pending' && !rows.length) return asked;
  const v = Number(got) || 0;
  return (
    <>
    {asked}
    <Card className="mb-4" ref={box}>
      <CardHead>
        <CardTitle>Payments customers sent</CardTitle>
        <Segmented
          label="Show"
          value={show}
          onChange={setShow}
          options={[
            { value: 'pending', label: waiting ? `Not approved · ${waiting}` : 'Not approved' },
            { value: 'confirmed', label: 'Approved' },
          ]}
        />
      </CardHead>
      <Alert>{error}</Alert>
      {!rows.length ? (
        <p className="px-4 py-4 text-[13px] text-ink-muted">{show === 'pending' ? 'No payments to check.' : 'No approved payments yet.'}</p>
      ) : (
        <ul className="divide-y divide-line">
          {(all ? rows : rows.slice(0, 3)).map((n) => (
            <li key={n.id} className="flex flex-wrap items-center gap-3 px-3 py-2.5">
              <span className="tnum shrink-0 rounded-sm bg-surface-2 px-2 py-1 text-[13px] font-bold text-ink">{n.number}</span>
              <div className="min-w-0 flex-1">
                <p className="truncate text-[13px] font-semibold text-ink">{n.customer} <span className="font-normal text-ink-muted">· {n.phone}</span></p>
                <p className="truncate text-[13px] text-ink-2">
                  {n.how === 'someone' ? `Cash · ${n.payer}${n.payerPhone ? ` · ${n.payerPhone}` : ''}${n.payerPlate ? ` · Car ${n.payerPlate}` : ''}` : `${n.howLabel} · ${n.ref}`}
                  <span className="text-ink-muted"> · {dateTime(n.createdAt)}</span>
                </p>
                {n.status === 'confirmed' && (
                  <p className="text-[13px] font-semibold text-ok">Receipt {n.receipt}{n.decidedBy ? ` · by ${n.decidedBy}` : ''}{n.decidedAt ? ` · ${dateTime(n.decidedAt)}` : ''}</p>
                )}
              </div>
              <b className="text-[13px] tabular-nums text-ink">{money(n.amount)}</b>
              {n.status === 'pending' && (
                <div className="flex gap-1.5">
                  <Button size="sm" variant="outline" disabled={busy === n.id} onClick={() => { setRefusing(n); setWhy(''); }}>Not found</Button>
                  <Button size="sm" variant="good" disabled={busy === n.id} onClick={() => { setTaking(n); setGot(String(n.amount)); setError(''); }}>{busy === n.id ? '…' : 'Received'}</Button>
                </div>
              )}
            </li>
          ))}
          {rows.length > 3 && (
            <li className="px-3 py-2">
              <Button size="sm" variant="ghost" onClick={() => setAll((x) => !x)}>
                {all ? 'Show less' : `Show all ${rows.length}`}
              </Button>
            </li>
          )}
        </ul>
      )}
      {taking && (
        <Modal
          title={`Did the money come? · ${taking.number}`}
          onClose={() => setTaking(null)}
          footer={<><Button variant="outline" onClick={() => setTaking(null)}>Not yet</Button><Button variant="good" disabled={v < 1 || busy} onClick={received}>{busy ? 'Saving…' : `Yes, ${money(v)} came`}</Button></>}
        >
          <div className="space-y-3">
            <Alert>{error}</Alert>
            <p className="text-[13px] text-ink-2">
              {taking.how === 'someone'
                ? `${taking.payer} brings cash for ${taking.customer}.`
                : `Check your ${taking.how === 'bank' ? 'bank' : 'phone'}: code ${taking.ref}, from ${taking.customer}.`}
              {' '}The customer said {money(taking.amount)}.
            </p>
            <Field label="Money received" hint={v > 0 && v !== Number(taking.amount) ? 'Not the same as the customer said.' : 'Type what really came.'}>
              <MoneyField value={got} onChange={setGot} strong />
            </Field>
          </div>
        </Modal>
      )}
      {refusing && (
        <Modal title="Payment not found" onClose={() => setRefusing(null)} footer={<><Button variant="outline" onClick={() => setRefusing(null)}>Back</Button><Button variant="danger" disabled={why.trim().length < 3 || busy} onClick={refuse}>Tell the customer</Button></>}>
          <div className="space-y-3">
            <p className="text-[13px] text-ink-2">{refusing.number} · {refusing.customer} · {money(refusing.amount)}. The customer reads this in the app.</p>
            <div className="flex flex-wrap gap-1.5">
              {['Money not found', 'Wrong amount', 'Nobody came'].map((t) => (
                <Button key={t} size="sm" variant={why === t ? 'primary' : 'outline'} onClick={() => setWhy(t)}>{t}</Button>
              ))}
            </div>
            <Field label="Why"><Input value={why} onChange={(e) => setWhy(e.target.value)} /></Field>
          </div>
        </Modal>
      )}
    </Card>
    </>
  );
}

/** Reads ?pay=PD-00802 from the address, hands it on once, then clears it. */
function PayAsked({ onPick }) {
  const pay = useSearchParams().get('pay');
  const router = useRouter();
  const path = usePathname();
  const had = useRef('');
  useEffect(() => {
    if (!pay) { had.current = ''; return; }
    if (had.current === pay) return;
    had.current = pay;
    onPick(pay);
    router.replace(path, { scroll: false });
  }, [pay, onPick, router, path]);
  return null;
}

function EditAccount({ a, onClose, onDone }) {
  const [limit, setLimit] = useState(String(a.limit || ''));
  const [terms, setTerms] = useState(String(a.termsDays || 30));
  const [status, setStatus] = useState(a.status === 'none' ? 'active' : a.status);
  const [note, setNote] = useState(a.note || '');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');

  async function go() {
    setBusy(true);
    setError('');
    try {
      await api(`/api/manager/credit/${a.customerId}`, { method: 'POST', body: { limit: Number(limit), termsDays: Number(terms), status, note } });
      onDone(`${a.name}: saved.`);
    } catch (e) {
      setError(e.message);
      setBusy(false);
    }
  }

  return (
    <Modal title={`Loan for ${a.name}`} onClose={onClose} footer={<><Button variant="outline" onClick={onClose}>Cancel</Button><Button disabled={busy || !(Number(limit) >= 0)} onClick={go}>{busy ? 'Saving…' : 'Save'}</Button></>}>
      <div className="space-y-4">
        <Alert>{error}</Alert>
        <div className="grid gap-3 sm:grid-cols-2">
          <Field label="Loan limit"><MoneyField value={limit} onChange={setLimit} strong /></Field>
          <Field label="Pay each bill within">
            <Select value={terms} onChange={(e) => setTerms(e.target.value)}>
              {[...new Set([1, 3, 7, 14, 30, 45, 60, 90, Number(terms)])].sort((x, y) => x - y).map((d) => <option key={d} value={d}>{d} {d === 1 ? 'day' : 'days'}</option>)}
            </Select>
          </Field>
        </div>
        <Field label="Can they buy on loan?">
          <Segmented label="Status" value={status} onChange={setStatus} options={[{ value: 'active', label: 'Yes' }, { value: 'hold', label: 'Stop for now' }, { value: 'closed', label: 'Close loan' }]} />
        </Field>
        <Field label="Note"><Input value={note} onChange={(e) => setNote(e.target.value)} /></Field>
        <p className="text-[13px] text-ink-muted">They can still pay.</p>
      </div>
    </Modal>
  );
}

function Adjust({ a, onClose, onDone, startKind = 'adjustment' }) {
  const [kind, setKind] = useState(startKind);
  const [way, setWay] = useState('add');
  const [amount, setAmount] = useState('');
  const [reason, setReason] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const n = Number(amount || 0);
  const signed = kind === 'writeoff' ? -n : kind === 'opening' ? n : way === 'add' ? n : -n;

  async function go() {
    setBusy(true);
    setError('');
    try {
      await api(`/api/manager/credit/${a.customerId}/adjust`, { method: 'POST', body: { kind, amount: signed, reason } });
      onDone(`${a.name}: loan changed by ${money(signed)}.`);
    } catch (e) {
      setError(e.message);
      setBusy(false);
    }
  }

  return (
    <Modal title={startKind === 'opening' ? `Add old loan for ${a.name}` : `Correct loan for ${a.name}`} description={`Not paid now: ${money(a.owed)}. Every correction is kept with your name.`} onClose={onClose} footer={<><Button variant="outline" onClick={onClose}>Cancel</Button><Button disabled={busy || n <= 0 || reason.trim().length < 3} onClick={go}>{busy ? 'Saving…' : 'Save'}</Button></>}>
      <div className="space-y-4">
        <Alert>{error}</Alert>
        <Field label="What is it?">
          <Segmented label="Kind" value={kind} onChange={setKind} options={[{ value: 'adjustment', label: 'Correction' }, { value: 'opening', label: 'Old loan from before' }, { value: 'writeoff', label: 'Write off' }]} />
        </Field>
        {kind === 'adjustment' && (
          <Segmented label="Way" value={way} onChange={setWay} options={[{ value: 'add', label: 'Add to the loan' }, { value: 'take', label: 'Take off' }]} />
        )}
        <Field label="Amount"><MoneyField value={amount} onChange={setAmount} strong /></Field>
        <Field label="Why?"><Input value={reason} onChange={(e) => setReason(e.target.value)} placeholder={kind === 'writeoff' ? 'Customer left the country, cannot be found' : 'From the notebook, 25 Nov'} /></Field>
        {n > 0 && <p className="rounded-lg bg-surface-2 px-3 py-2 text-[13px] text-ink-2">After this, not paid: <b className="tnum text-ink">{money(a.owed + signed)}</b>.</p>}
      </div>
    </Modal>
  );
}

/** Delete loan accounts, after saying what is still owed on them. */
function DeleteLoans({ people, onClose, onDone }) {
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const owed = people.reduce((n, p) => n + Math.max(0, p.owed || 0), 0);
  async function go() {
    setBusy(true);
    setError('');
    try {
      const r = await api('/api/manager/credit/delete', { method: 'POST', body: { ids: people.map((p) => p.customerId) } });
      onDone(`${r.deleted} loan ${r.deleted === 1 ? 'account' : 'accounts'} deleted.${r.kept ? ` ${r.why}.` : ''}`);
    } catch (e) {
      setError(e.message);
      setBusy(false);
    }
  }
  return (
    <Modal
      title={people.length === 1 ? `Delete ${people[0].name}'s loan account?` : `Delete ${people.length} loan accounts?`}
      description="The credit goes. The customer stays."
      onClose={onClose}
      footer={<><Button variant="outline" onClick={onClose}>Keep</Button><Button variant="danger" disabled={busy} onClick={go}>{busy ? 'Deleting…' : 'Delete'}</Button></>}
    >
      <div className="space-y-3">
        <Alert>{error}</Alert>
        {owed > 0 ? (
          <p className="rounded-lg bg-bad-bg px-3 py-2 text-[13px] font-semibold text-bad">
            Not paid: {money(owed)}. Delete and this money is forgotten. To keep a record, use Write off.
          </p>
        ) : (
          <p className="text-[13px] text-ink-2">Nothing is left to pay on {people.length === 1 ? 'it' : 'them'}.</p>
        )}
        <ul className="max-h-[200px] divide-y divide-line overflow-y-auto rounded-lg border border-line text-[13px]">
          {people.map((p) => (
            <li key={p.customerId} className="flex justify-between gap-3 px-3 py-1.5">
              <span className="text-ink">{p.name}</span>
              <span className="tnum text-ink-2">{money(p.owed || 0)}</span>
            </li>
          ))}
        </ul>
        <p className="text-[13px] text-ink-muted">History keeps who deleted it and what was not paid.</p>
      </div>
    </Modal>
  );
}

// ─────────────────────────────────────────────────────────────────────

/** Everything since they started, on the shop's statement paper. */
async function exportStatement(customerId) {
  const r = await api(`/api/docs/link?${new URLSearchParams({ type: 'statement', id: String(customerId), from: '2020-01-01', to: localDay() })}`);
  window.open(`${r.url}&download=1`, '_blank', 'noopener');
}

/** The report on screen: three totals, then cash or loan sales, line by line. */
function SalesReportView({ d, part, setPart }) {
  const cash = list(d.cash);
  const loan = list(d.credit);
  const sum = (rows) => rows.reduce((n, r) => n + (Number(r.amount) || 0), 0);
  const rows = part === 'cash' ? cash : loan;
  const tiles = [
    ['Cash sales', sum(cash), 'cash'],
    ['Loan sales', sum(loan), 'loan'],
    ['All sales', sum(cash) + sum(loan), null],
  ];
  return (
    <div className="mt-4">
      <div className="grid grid-cols-3 gap-2">
        {tiles.map(([k, v, key]) => (
          <button
            key={k}
            type="button"
            disabled={!key}
            onClick={() => key && setPart(key)}
            className={cn(
              'rounded-lg border px-3 py-2 text-left',
              key && part === key ? 'border-fill bg-brand/10' : 'border-line bg-surface',
              !key && 'cursor-default'
            )}
          >
            <div className="text-[13px] text-ink-muted">{k}</div>
            <div className="font-display text-[14px] font-semibold text-ink">{money(v)}</div>
          </button>
        ))}
      </div>
      <div className="mt-3 max-h-[46vh] overflow-auto rounded-lg border border-line">
        <table className="w-full text-[13px]">
          <thead className="sticky top-0 bg-surface-2 text-left text-ink-muted">
            <tr>
              <th className="px-2.5 py-2 font-medium">Date</th>
              <th className="px-2.5 py-2 font-medium">Ref</th>
              <th className="px-2.5 py-2 font-medium">Customer</th>
              <th className="px-2.5 py-2 font-medium">Item</th>
              <th className="px-2.5 py-2 text-right font-medium">Qty</th>
              <th className="px-2.5 py-2 text-right font-medium">Price</th>
              <th className="px-2.5 py-2 text-right font-medium">Amount</th>
            </tr>
          </thead>
          <tbody>
            {rows.length === 0 && (
              <tr><td colSpan={7} className="px-2.5 py-6 text-center text-ink-muted">No {part === 'cash' ? 'cash' : 'loan'} sales on these days.</td></tr>
            )}
            {rows.map((r, i) => (
              <tr key={i} className="border-t border-line">
                <td className="whitespace-nowrap px-2.5 py-1.5">{r.date}</td>
                <td className="whitespace-nowrap px-2.5 py-1.5 text-ink-muted">{r.reference}</td>
                <td className="px-2.5 py-1.5">{r.customer}</td>
                <td className="px-2.5 py-1.5">{r.item}</td>
                <td className="px-2.5 py-1.5 text-right tabular-nums">{r.qty}</td>
                <td className="px-2.5 py-1.5 text-right tabular-nums">{money(r.unitPrice)}</td>
                <td className="px-2.5 py-1.5 text-right font-medium tabular-nums">{money(r.amount)}</td>
              </tr>
            ))}
          </tbody>
          {rows.length > 0 && (
            <tfoot className="sticky bottom-0 bg-surface-2 font-semibold">
              <tr className="border-t border-line">
                <td colSpan={6} className="px-2.5 py-2">Total {part === 'cash' ? 'cash' : 'loan'} sales</td>
                <td className="px-2.5 py-2 text-right tabular-nums">{money(sum(rows))}</td>
              </tr>
            </tfoot>
          )}
        </table>
      </div>
    </div>
  );
}

/** The "Cash and Credit Sales Detailed Report", for any days. */
/** Today on this computer's clock (not UTC: late at night that is yesterday). */
function localDay() {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}

/**
 * The customer statement PDF: the same paper the shop prints, for one
 * day (today) or the days chosen. Print opens it; Download saves it.
 */
function StatementBox({ a, customerId, onClose }) {
  const [from, setFrom] = useState(localDay());
  const [to, setTo] = useState(localDay());
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  async function open(download) {
    setBusy(true);
    setError('');
    try {
      const r = await api(`/api/docs/link?${new URLSearchParams({ type: 'statement', id: String(customerId), from, to })}`);
      window.open(download ? `${r.url}&download=1` : r.url, '_blank', 'noopener');
    } catch (e) {
      setError(e.message);
    }
    setBusy(false);
  }
  return (
    <Modal
      title={`Statement for ${a.name}`}
      description="Choose the day. Today is already chosen."
      onClose={onClose}
      footer={<>
        <Button variant="outline" onClick={onClose}>Close</Button>
        <Button variant="outline" disabled={busy || from > to} onClick={() => open(false)}>Print</Button>
        <Button disabled={busy || from > to} onClick={() => open(true)}>Download PDF</Button>
      </>}
    >
      <Alert>{error}</Alert>
      <div className="grid gap-3 sm:grid-cols-2">
        <Field label="From"><DateInput value={from} onChange={(e) => { setFrom(e.target.value); if (e.target.value > to) setTo(e.target.value); }} /></Field>
        <Field label="To"><DateInput value={to} onChange={(e) => setTo(e.target.value)} /></Field>
      </div>
      <p className="mt-2 text-[13px] text-ink-muted">The first line is what they owed before this day (B/F).</p>
    </Modal>
  );
}

function SalesReportButton() {
  const [open, setOpen] = useState(false);
  const today = new Date().toISOString().slice(0, 10);
  const [from, setFrom] = useState(today);
  const [to, setTo] = useState(today);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [seen, setSeen] = useState(null);
  const [part, setPart] = useState('cash');

  async function view() {
    setBusy(true);
    setError('');
    try {
      setSeen(await api(`/api/manager/credit/sales-report?${new URLSearchParams({ from, to })}`));
    } catch (e) {
      setError(e.message);
    }
    setBusy(false);
  }

  async function go() {
    setBusy(true);
    setError('');
    try {
      const { exportSalesReport } = await import('@/lib/exports');
      await exportSalesReport({ from, to });
      setOpen(false);
    } catch (e) {
      setError(e.message);
    }
    setBusy(false);
  }

  return (
    <>
      <Button variant="outline" size="sm" onClick={() => setOpen(true)}>Cash & loan report</Button>
      {open && (
        <Modal
          title="Cash and loan sales report"
          description="Every item sold. Cash sales and loan sales apart, with totals."
          wide={!!seen}
          onClose={() => { setOpen(false); setSeen(null); }}
          footer={<>
            <Button variant="outline" onClick={() => { setOpen(false); setSeen(null); }}>Close</Button>
            <Button variant="outline" disabled={busy || from > to} onClick={view}>{busy && !seen ? 'Loading…' : 'View'}</Button>
            <Button disabled={busy || from > to} onClick={go}>{busy && seen ? 'Making it…' : 'Download'}</Button>
          </>}
        >
          <Alert>{error}</Alert>
          <div className="grid gap-3 sm:grid-cols-2">
            <Field label="From"><DateInput value={from} onChange={(e) => { setFrom(e.target.value); setSeen(null); }} /></Field>
            <Field label="To"><DateInput value={to} onChange={(e) => { setTo(e.target.value); setSeen(null); }} /></Field>
          </div>
          {seen && <SalesReportView d={seen} part={part} setPart={setPart} />}
        </Modal>
      )}
    </>
  );
}
