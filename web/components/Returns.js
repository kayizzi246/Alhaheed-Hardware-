'use client';

import { useCallback, useEffect, useState } from 'react';
import { api, getUser, peek } from '@/lib/api';
import { money, dateTime, list } from '@/lib/format';
import { confirmAction } from '@/components/Confirm';
import {
  Alert, Button, Card, CardHead, CardTitle, Chip, Field, Input, Loading, Modal, PageHead,
} from '@/components/ui';

/**
 * Goods a customer brings back.
 *   1. The customer asks in the app.
 *   2. The store receives them and takes a photo (in the app).
 *   3. Accounts approves here: off the loan, back into stock.
 */
const TABS = [
  ['received', 'To approve'],
  ['asked', 'Waiting for the store'],
  ['refunded', 'Done'],
  ['refused', 'Refused'],
];

const TONE = { asked: 'warn', received: 'info', refunded: 'good', refused: 'bad' };

export default function Returns() {
  const [status, setStatus] = useState('received');
  const [data, setData] = useState(null);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');
  const [refusing, setRefusing] = useState(null);
  const role = getUser()?.role;

  const load = useCallback(async () => {
    try {
      setData(await api(`/api/returns?status=${status}`));
      setError('');
    } catch (e) {
      setError(e.message);
    }
  }, [status]);

  useEffect(() => { setData(peek(`/api/returns?status=${status}`)); load(); }, [load, status]);

  async function approve(r) {
    const ok = await confirmAction({
      title: `Approve the return from ${r.customer}?`,
      body: `${money(r.amount)} comes off their loan, and the goods go back into stock.`,
      confirm: 'Approve',
      tone: 'good',
    });
    if (!ok) return;
    try {
      await api(`/api/returns/${r.id}/approve`, { method: 'POST' });
      setNotice(`Approved. ${money(r.amount)} is off ${r.customer}'s loan. The goods are back in stock.`);
      load();
    } catch (e) {
      setError(e.message);
    }
  }

  const rows = list(data?.returns);
  const counts = data?.counts || {};

  return (
    <>
      <PageHead title="Returns" sub="Goods customers bring back. The store receives them, then you approve." />
      <Alert>{error}</Alert>
      <Alert kind="ok" onDone={() => setNotice('')}>{notice}</Alert>

      <div className="mb-3 flex flex-wrap gap-2">
        {TABS.map(([k, label]) => (
          <Button key={k} size="sm" variant={status === k ? 'primary' : 'outline'} onClick={() => setStatus(k)}>
            {label}{k === 'received' && counts.received ? ` (${counts.received})` : k === 'asked' && counts.asked ? ` (${counts.asked})` : ''}
          </Button>
        ))}
      </div>

      {!data ? (
        <Loading>Loading returns…</Loading>
      ) : rows.length === 0 ? (
        <Card><p className="p-6 text-center text-[14px] text-ink-muted">Nothing here.</p></Card>
      ) : (
        <div className="grid gap-3 xl:grid-cols-2">
          {rows.map((r) => (
            <Card key={r.id}>
              <CardHead>
                <CardTitle>{r.orderNo} · {r.customer}</CardTitle>
                <Chip tone={TONE[r.status] || 'grey'}>{r.statusLabel}</Chip>
              </CardHead>
              <div className="space-y-3 p-4 text-[14px]">
                <ul className="space-y-1">
                  {list(r.items).map((i) => (
                    <li key={i.id} className="flex justify-between gap-3">
                      <span className="text-ink">{i.qty} {i.unit} · {i.name}</span>
                      {i.unitPrice !== undefined && <span className="tnum text-ink-muted">{money(i.unitPrice * i.qty)}</span>}
                    </li>
                  ))}
                </ul>
                {r.amount !== undefined && (
                  <p className="flex justify-between border-t border-line pt-2 font-semibold text-ink">
                    <span>Off the loan</span><span className="tnum">{money(r.amount)}</span>
                  </p>
                )}
                <p className="text-ink-2"><b>Why:</b> {r.reason}</p>
                <p className="text-[13.5px] text-ink-muted">Asked {dateTime(r.askedAt)}{r.phone ? ` · ${r.phone}` : ''}</p>
                {r.receivedAt && (
                  <p className="text-[13.5px] text-ink-muted">Received at the store by <b className="text-ink">{r.receivedBy}</b> · {dateTime(r.receivedAt)}</p>
                )}
                {r.storeNote && <p className="rounded-lg bg-warn-bg px-3 py-2 font-semibold text-warn">“{r.storeNote}”</p>}
                {r.hasPhoto && <ReturnPhoto id={r.id} />}
                {r.decidedAt && <p className="text-[13.5px] text-ink-muted">{r.status === 'refused' ? 'Refused' : 'Approved'} by <b className="text-ink">{r.decidedBy}</b> · {dateTime(r.decidedAt)}</p>}
                {r.reply && <p className="text-bad">“{r.reply}”</p>}
                {['asked', 'received'].includes(r.status) && (
                  <div className="flex flex-wrap justify-end gap-2 pt-1">
                    <Button variant="outline" size="sm" onClick={() => setRefusing(r)}>Refuse</Button>
                    {r.status === 'received' && role !== 'store' && (
                      <Button variant="good" size="sm" onClick={() => approve(r)}>Approve: off the loan</Button>
                    )}
                  </div>
                )}
              </div>
            </Card>
          ))}
        </div>
      )}

      {refusing && (
        <Refuse r={refusing} onClose={() => setRefusing(null)} onDone={() => { setRefusing(null); setNotice('Refused. The customer was told.'); load(); }} />
      )}
    </>
  );
}

function Refuse({ r, onClose, onDone }) {
  const [why, setWhy] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  async function go() {
    setBusy(true);
    try {
      await api(`/api/returns/${r.id}/refuse`, { method: 'POST', body: { reason: why.trim() } });
      onDone();
    } catch (e) {
      setError(e.message);
      setBusy(false);
    }
  }
  return (
    <Modal
      title={`Refuse the return from ${r.customer}?`}
      onClose={onClose}
      footer={<>
        <Button variant="outline" onClick={onClose}>Cancel</Button>
        <Button variant="danger" disabled={busy || why.trim().length < 3} onClick={go}>{busy ? 'Saving…' : 'Refuse'}</Button>
      </>}
    >
      <Alert>{error}</Alert>
      <Field label="Why? The customer reads this">
        <Input value={why} onChange={(e) => setWhy(e.target.value)} placeholder="Used / damaged by the customer" autoFocus />
      </Field>
    </Modal>
  );
}

function ReturnPhoto({ id }) {
  const [src, setSrc] = useState('');
  useEffect(() => {
    let url = '';
    let live = true;
    api(`/api/returns/${id}/photo`, { raw: true })
      .then(async (res) => {
        if (!res.ok) return;
        url = URL.createObjectURL(await res.blob());
        if (live) setSrc(url);
      })
      .catch(() => {});
    return () => { live = false; if (url) URL.revokeObjectURL(url); };
  }, [id]);
  if (!src) return <div className="h-32 animate-pulse rounded-xl bg-surface-2" />;
  return (
    <a href={src} target="_blank" rel="noreferrer">
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img src={src} alt="Returned goods" className="max-h-64 w-full rounded-xl object-cover" />
    </a>
  );
}
