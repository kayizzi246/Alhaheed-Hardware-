'use client';

import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { api } from '@/lib/api';
import { list, money } from '@/lib/format';
import { usePoll } from '@/lib/live';
import { Icon } from '@/components/icons';
import { confirmAction } from '@/components/Confirm';
import { DataTable } from '@/components/DataTable';
import {
  Alert, Button, Card, CardBody, CardHead, CardTitle, Chip, Empty, Field, Input, Loading, Modal, PageHead, Segmented, Stat,
} from '@/components/ui';

const pts = (n) => Number(n || 0).toLocaleString('en-UG', { maximumFractionDigits: Math.abs(n) < 0.01 ? 4 : 2 });
const digits = (v) => v.replace(/[^\d.]/g, '');
const isNum = (v) => String(v).trim() !== '' && Number.isFinite(Number(v));

/** The level's mark: a number in a green circle, with its name. */
const Level = ({ n, name }) => (
  <span className="inline-flex items-center gap-2 whitespace-nowrap">
    <span className="tnum grid size-6 shrink-0 place-items-center rounded-full bg-fill text-[12px] font-bold text-on-fill">{n}</span>
    <span className="font-semibold text-ink">Level {n}</span>
    <span className="text-ink-muted">{name}</span>
  </span>
);

/** How far to the next level. */
const Way = ({ from = 0, bought, next }) => (
  <span className="block h-1.5 w-full overflow-hidden rounded-full bg-surface-sunk">
    <span
      className="block h-full rounded-full bg-fill"
      style={{ width: `${next ? Math.max(0, Math.min(100, ((bought - from) / (next - from)) * 100)) : 100}%` }}
    />
  </span>
);

/**
 * Rewards: every customer, their level and their points. They earn a
 * share of the profit (without VAT) on what they buy, get a gift when
 * they reach a level, and use the points as money off a later order.
 * The share is seen here only: with it a customer could work out what
 * the shop paid for the goods.
 */
export default function RewardsPage() {
  const [data, setData] = useState(null);
  const [pct, setPct] = useState('');
  const [gifts, setGifts] = useState({});
  const [show, setShow] = useState('all'); // all | points | new
  const [openId, setOpenId] = useState(null);
  const [busy, setBusy] = useState('');
  const [error, setError] = useState('');
  const [note, setNote] = useState('');
  // What is being typed is never replaced by a refresh.
  const typing = useRef({ pct: false, gifts: false });

  const take = useCallback((r) => {
    setData(r);
    if (!typing.current.pct) setPct(String(r.pct));
    if (!typing.current.gifts) setGifts(Object.fromEntries(list(r.levels).map((l) => [l.n, String(l.points)])));
  }, []);

  const load = useCallback(async () => {
    try {
      take(await api('/api/manager/rewards'));
      setError('');
    } catch (e) {
      setError(/no route/i.test(e.message) ? 'Upload the new plugin first.' : e.message);
      throw e;
    }
  }, [take]);
  // New customers come in by themselves.
  usePoll(load, 30000);

  const levels = list(data?.levels);
  const shopPct = data?.pct ?? 0;
  const typed = Number(pct);
  const good = isNum(pct) && typed >= 0 && typed <= 100;
  const giving = levels.filter((l) => l.n > 1);
  const giftsGood = giving.every((l) => isNum(gifts[l.n]) && Number(gifts[l.n]) <= 1000);
  const giftsNew = giving.some((l) => Number(gifts[l.n]) !== Number(l.points));

  async function save(what, body, ask) {
    if (!(await confirmAction({ ...ask, confirm: 'Save', tone: 'ok' }))) return;
    setBusy(what);
    setError('');
    setNote('');
    try {
      const r = await api('/api/manager/rewards', { method: 'POST', body });
      typing.current[what] = false;
      take(r);
      setNote('Saved.');
    } catch (e) {
      setError(e.message);
    } finally {
      setBusy('');
    }
  }

  const all = list(data?.customers);
  const withPoints = all.filter((c) => c.balance > 0);
  const fresh = all.filter((c) => c.isNew);
  const rows = show === 'points' ? withPoints : show === 'new' ? fresh : all;

  const columns = useMemo(() => [
    {
      id: 'name', header: 'Customer', sort: (c) => c.name.toLowerCase(), find: (c) => `${c.name} ${c.phone} ${c.phone.replace('+256', '0')}`,
      cell: (c) => (
        <>
          <span className="inline-flex items-center gap-2 font-semibold text-ink">{c.name}{c.isNew && <Chip tone="good" dot={false}>New</Chip>}</span>
          <br /><span className="tnum text-ink-muted">{c.phone}</span>
        </>
      ),
    },
    {
      id: 'level', header: 'Level', sort: (c) => c.bought, find: (c) => `level ${c.level} ${c.levelName}`,
      cell: (c) => (
        <span className="block min-w-[190px] max-w-[260px]">
          <Level n={c.level} name={c.levelName} />
          <span className="mt-2 block"><Way from={levels[c.level - 1]?.from} bought={c.bought} next={c.next} /></span>
          <span className="tnum mt-1 block text-[12px] text-ink-muted">
            {c.next ? `${money(c.next - c.bought)} more to Level ${c.level + 1}` : 'Top level'}
          </span>
        </span>
      ),
    },
    { id: 'bought', header: 'Bought', num: true, sort: (c) => c.bought, className: 'whitespace-nowrap', cell: (c) => money(c.bought) },
    {
      id: 'points', header: 'Points', num: true, sort: (c) => c.balance, className: 'whitespace-nowrap',
      cell: (c) => <><span className="font-bold text-ink">{pts(c.points)}</span><br /><span className="text-[12px] text-ink-muted">{money(c.balance)}</span></>,
    },
    { id: 'used', header: 'Used', num: true, sort: (c) => c.used, cell: (c) => pts(c.usedPoints) },
    {
      // Their own percent, dark; the shop's, grey.
      id: 'pct', header: 'Earns', num: true, sort: (c) => c.pct ?? shopPct,
      cell: (c) => (c.pct == null ? `${shopPct}%` : <span className="font-bold text-ink">{c.pct}%</span>),
    },
    {
      id: 'change', header: '', num: true,
      cell: (c) => <Button size="sm" variant="outline" aria-label={`Change points: ${c.name}`} onClick={() => setOpenId(c.customerId)}>Change points</Button>,
    },
  ], [levels, shopPct]);

  // The same sum the server does, on UGX 100,000 sold and 90,000 bought.
  const vat = data?.vatIncluded ? 1.18 : 1;
  const profit = 100000 / vat - 90000 / vat;
  const gives = Math.round((profit * (good ? typed : 0)) / 100);

  return (
    <>
      <PageHead title="Rewards" sub="Customers get points when they buy. They use them to pay less." />
      <Alert>{error}</Alert>
      <Alert kind="ok" onDone={() => setNote('')}>{note}</Alert>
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
            <CardHead>
              <CardTitle>All customers</CardTitle>
              <Segmented
                label="Which customers"
                value={show}
                onChange={setShow}
                options={[
                  { value: 'all', label: `All ${all.length}` },
                  { value: 'points', label: `With points ${withPoints.length}` },
                  { value: 'new', label: `New ${fresh.length}` },
                ]}
              />
            </CardHead>
            <DataTable
              key={show}
              data={rows}
              columns={columns}
              onRow={(c) => setOpenId(c.customerId)}
              search="Name or phone"
              empty={<Empty title={all.length ? 'No customer found' : 'No customers yet'} />}
            />
          </Card>

          <div className="grid gap-4 lg:grid-cols-2">
            {levels.length > 0 && (
              <Card>
                <CardHead><CardTitle>Points for each level</CardTitle></CardHead>
                <CardBody>
                  <div className="divide-y divide-line/70">
                    {levels.map((l) => (
                      <div key={l.n} className="flex flex-wrap items-center justify-between gap-x-4 gap-y-2 py-3 first:pt-0">
                        <div className="text-[13px]">
                          <Level n={l.n} name={l.name} />
                          <p className="tnum mt-1 text-ink-muted">
                            {l.n === 1 ? 'Every new customer' : `Bought ${money(l.from)}`} · {l.customers} {l.customers === 1 ? 'customer' : 'customers'} now
                          </p>
                        </div>
                        {l.n > 1 && (
                          <div className="w-[120px]">
                            <Input
                              inputMode="decimal"
                              aria-label={`Points for Level ${l.n}`}
                              className="tnum text-right"
                              value={gifts[l.n] ?? ''}
                              onChange={(e) => { typing.current.gifts = true; setGifts((g) => ({ ...g, [l.n]: digits(e.target.value) })); }}
                            />
                            <p className="tnum mt-1 text-right text-[12px] text-ink-muted">{money(Math.round(Number(gifts[l.n] || 0) * data.pointWorth) || 0)}</p>
                          </div>
                        )}
                      </div>
                    ))}
                  </div>
                  <div className="mt-3 flex flex-wrap items-center justify-between gap-3">
                    <p className="max-w-[340px] text-[13px] text-ink-muted">The customer gets these points once, when they reach the level.</p>
                    <Button
                      disabled={!!busy || !giftsGood || !giftsNew}
                      onClick={() => save('gifts', { levels: Object.fromEntries(giving.map((l) => [l.n, Number(gifts[l.n])])) }, {
                        title: 'Save the points for each level?',
                        body: 'This is for customers who reach a level from now on.',
                      })}
                    >
                      {busy === 'gifts' ? 'Saving…' : 'Save'}
                    </Button>
                  </div>
                </CardBody>
              </Card>
            )}

            <Card>
              <CardHead><CardTitle>Points for buying</CardTitle></CardHead>
              <CardBody>
                <div className="flex flex-wrap items-end gap-3">
                  <Field label="Part of the profit (%)" className="w-full sm:w-[220px]">
                    <Input inputMode="decimal" value={pct} onChange={(e) => { typing.current.pct = true; setPct(digits(e.target.value)); }} />
                  </Field>
                  <Button
                    disabled={!!busy || !good || typed === Number(data.pct)}
                    onClick={() => save('pct', { pct: typed }, { title: `Give ${typed}% of the profit?`, body: 'This is for new orders. Old points stay. Customers with their own % keep it.' })}
                  >
                    {busy === 'pct' ? 'Saving…' : 'Save'}
                  </Button>
                </div>
                <div className="mt-4 rounded-xl bg-surface-2 p-4 text-[13px] text-ink-2">
                  <p className="font-bold text-ink">Example</p>
                  <p className="tnum mt-1">Sell {money(100000)}, buy {money(90000)}.</p>
                  <p className="tnum">Profit{data.vatIncluded ? ' without VAT' : ''}: {money(Math.round(profit))}.</p>
                  <p className="tnum font-bold text-ink">Customer gets {pts(gives / data.pointWorth)} points ({money(gives)}).</p>
                </div>
                <p className="mt-3 text-[13px] text-ink-muted">Every sale counts: from the app and from the shop. 1 point is {money(data.pointWorth)}. Customers do not see this %. To give one customer another %, tap Change points.</p>
              </CardBody>
            </Card>
          </div>
        </>
      )}

      {openId && <Points id={openId} onClose={() => setOpenId(null)} onSaved={() => { load().catch(() => {}); }} />}
    </>
  );
}

const WHAT = {
  earned: 'Bought', taken: 'Order changed', used: 'Points used', back: 'Points given back',
  level: 'Level gift', gift: 'You gave', removed: 'You took away',
};

/** One customer: the level, the points, give or take some, every change. */
function Points({ id, onClose, onSaved }) {
  const [c, setC] = useState(null);
  const [way, setWay] = useState('give'); // give | take
  const [points, setPoints] = useState('');
  const [why, setWhy] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [note, setNote] = useState('');
  const [pct, setPct] = useState('');

  useEffect(() => {
    let on = true;
    api(`/api/manager/rewards/${id}`)
      .then((r) => { if (on) { setC(r); setPct(r.pct == null ? '' : String(r.pct)); } })
      .catch((e) => { if (on) setError(/no route/i.test(e.message) ? 'Upload the new plugin first.' : e.message); });
    return () => { on = false; };
  }, [id]);

  const n = Number(points);
  const worth = isNum(points) ? Math.round(n * (c?.pointWorth || 0)) : 0;
  const tooMany = way === 'take' && worth > (c?.balance || 0);
  const good = worth > 0 && n <= 1000 && !tooMany;

  const pctGood = pct.trim() === '' || (isNum(pct) && Number(pct) <= 100);
  const pctNew = pct.trim() === '' ? c?.pct != null : Number(pct) !== c?.pct;

  async function savePct() {
    const own = pct.trim() !== '';
    if (!(await confirmAction({
      title: own ? `Give ${c.name} ${Number(pct)}% of the profit?` : `Give ${c.name} the shop's ${c.shopPct}%?`,
      body: 'This is for new orders. Old points stay.', confirm: 'Save', tone: 'ok',
    }))) return;
    setBusy(true);
    setError('');
    setNote('');
    try {
      const r = await api(`/api/manager/rewards/${id}`, { method: 'POST', body: { pct: pct.trim() } });
      setC(r);
      setPct(r.pct == null ? '' : String(r.pct));
      setNote('Saved.');
      onSaved();
    } catch (e) {
      setError(e.message);
    } finally {
      setBusy(false);
    }
  }

  async function save() {
    const title = way === 'give' ? `Give ${pts(n)} points to ${c.name}?` : `Take ${pts(n)} points from ${c.name}?`;
    if (!(await confirmAction({ title, body: `Worth ${money(worth)}.`, confirm: way === 'give' ? 'Give' : 'Take away', tone: way === 'give' ? 'ok' : 'danger' }))) return;
    setBusy(true);
    setError('');
    setNote('');
    try {
      setC(await api(`/api/manager/rewards/${id}`, { method: 'POST', body: { points: way === 'give' ? n : -n, note: why } }));
      setPoints('');
      setWhy('');
      setNote('Saved.');
      onSaved();
    } catch (e) {
      setError(e.message);
    } finally {
      setBusy(false);
    }
  }

  const l = c?.level;
  return (
    <Modal title={c ? c.name : 'Points'} description={c?.phone || undefined} onClose={onClose} wide>
      <Alert>{error}</Alert>
      <Alert kind="ok" onDone={() => setNote('')}>{note}</Alert>
      {!c && !error && <Loading>Getting the points…</Loading>}
      {c && (
        <>
          <div className="grid gap-3 sm:grid-cols-2">
            <div className="rounded-xl bg-fill p-4 text-on-fill">
              <p className="text-[13px] font-semibold">Points now</p>
              <p className="tnum mt-1 text-[26px] font-extrabold leading-tight">{pts(c.points)}</p>
              <p className="tnum text-[13px]">Worth {money(c.balance)}</p>
            </div>
            <div className="rounded-xl bg-surface-2 p-4 text-[13px]">
              <Level n={l.n} name={l.name} />
              <p className="tnum mt-2 text-ink-2">Bought {money(l.bought)}</p>
              <div className="my-2"><Way from={l.from} bought={l.bought} next={l.next} /></div>
              <p className="tnum text-ink-muted">{l.next ? `${money(l.next - l.bought)} more to Level ${l.n + 1}` : 'Top level'}</p>
            </div>
          </div>

          {/* An older plugin does not know this yet. */}
          {c.shopPct !== undefined && (
            <>
              <h3 className="mb-2 mt-5 text-[14px] font-bold text-ink">Part of the profit for this customer (%)</h3>
              <div className="flex flex-wrap items-start gap-3">
                <Field className="w-[140px]" error={pctGood ? undefined : 'From 0 to 100'}>
                  <Input inputMode="decimal" aria-label="Part of the profit for this customer (%)" placeholder={String(c.shopPct)}
                    value={pct} onChange={(e) => setPct(digits(e.target.value))} />
                </Field>
                <Button onClick={savePct} disabled={busy || !pctGood || !pctNew}>Save</Button>
              </div>
              <p className="mt-1.5 text-[13px] text-ink-muted">
                {c.pct == null ? `Now: the same as the shop, ${c.shopPct}%.` : `Now: ${c.pct}%. The shop gives ${c.shopPct}%. Leave it empty to use the shop's.`} The customer does not see this.
              </p>
            </>
          )}

          <h3 className="mb-2 mt-5 text-[14px] font-bold text-ink">Change points</h3>
          <Segmented label="Give or take away" value={way} onChange={setWay}
            options={[{ value: 'give', label: 'Give points' }, { value: 'take', label: 'Take away' }]} />
          <div className="mt-3 flex flex-wrap items-start gap-3">
            <Field label="Points" className="w-full sm:w-[140px]"
              error={tooMany ? `Only ${pts(c.points)}` : n > 1000 ? 'Up to 1,000' : undefined}
              hint={worth > 0 ? money(worth) : `1 = ${money(c.pointWorth)}`}>
              <Input inputMode="decimal" value={points} onChange={(e) => setPoints(digits(e.target.value))} />
            </Field>
            <Field label="Why" className="w-full sm:w-auto sm:flex-1" hint="The customer sees this.">
              <Input value={why} maxLength={100} onChange={(e) => setWhy(e.target.value)} />
            </Field>
            <Button className="sm:mt-[26px]" onClick={save} disabled={busy || !good}>{busy ? 'Saving…' : way === 'give' ? 'Give' : 'Take away'}</Button>
          </div>

          <h3 className="mb-1 mt-5 text-[14px] font-bold text-ink">All changes</h3>
          {!list(c.history).length ? (
            <p className="py-3 text-[13px] text-ink-muted">No points yet.</p>
          ) : (
            <ul className="divide-y divide-line/70">
              {list(c.history).map((h) => (
                <li key={h.id} className="flex items-center justify-between gap-4 py-2.5 text-[13px]">
                  <span className="min-w-0">
                    <span className="block font-semibold text-ink">{WHAT[h.kind] || 'Points'}</span>
                    <span className="tnum block break-words text-ink-muted">{h.date} · {h.note}</span>
                  </span>
                  <span className="tnum shrink-0 text-right">
                    <span className={h.amount > 0 ? 'block font-bold text-ok' : 'block font-bold text-ink'}>{h.amount > 0 ? '+' : '−'}{pts(Math.abs(h.points))}</span>
                    <span className="block text-[12px] text-ink-muted">{money(Math.abs(h.amount))}</span>
                  </span>
                </li>
              ))}
            </ul>
          )}
        </>
      )}
    </Modal>
  );
}
