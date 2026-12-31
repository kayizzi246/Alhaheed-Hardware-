'use client';

import { useCallback, useEffect, useState } from 'react';
import { api } from '@/lib/api';
import { list, dateTime } from '@/lib/format';
import { Alert, Button, Chip, Field, Input, Loading } from '@/components/ui';

/** +256772123456 the way people write it: 0772123456. */
export const localPhone = (p) => String(p || '').replace(/^\+256/, '0');

/** "Moses · 0772123456" when one of the customer's people ordered, else ''. */
export function orderedBy(o) {
  const by = o?.placed_by;
  return by?.name ? [by.name, localPhone(by.phone)].filter(Boolean).join(' · ') : '';
}

/**
 * The people who can order on a customer's account, each from their own
 * phone. The manager adds, stops and removes them; Accounts can look.
 */
export default function People({ customerId, canChange, onChanged }) {
  const [people, setPeople] = useState(null);
  const [form, setForm] = useState({ name: '', phone: '' });
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');
  const [removing, setRemoving] = useState(null);
  const url = `/api/customers/${customerId}/people`;

  const load = useCallback(() => {
    api(url)
      .then((r) => setPeople(list(r.people)))
      .catch((e) => {
        setPeople([]);
        setError(/no route/i.test(e.message) ? 'Upload the new plugin zip first.' : e.message);
      });
  }, [url]);
  useEffect(load, [load]);

  async function send(path, body, said) {
    setBusy(true);
    setError('');
    setNotice('');
    try {
      const r = await api(path, { method: 'POST', body });
      setPeople(list(r.people));
      setNotice(said(r));
      setRemoving(null);
      onChanged?.();
      return true;
    } catch (e) {
      setError(e.message);
      return false;
    } finally {
      setBusy(false);
    }
  }

  async function add(e) {
    e.preventDefault();
    const name = form.name.trim();
    const ok = await send(url, form, (r) => `${name} can order now.${r.smsSent ? ' SMS sent.' : ' The SMS did not go. Tell them to sign in with their number.'}`);
    if (ok) setForm({ name: '', phone: '' });
  }
  const set = (p, status, said) => send(`${url}/${p.id}`, { status }, () => said);
  const ready = !busy && form.name.trim().length >= 2 && form.phone.replace(/\D/g, '').length >= 9;

  return (
    <div className="space-y-3">
      <p className="text-[13px] text-ink-muted">They sign in to the app with their own number. Their orders go on this account.</p>
      <Alert>{error}</Alert>
      <Alert kind="ok" onDone={() => setNotice('')}>{notice}</Alert>
      {canChange && (
        <form onSubmit={add} className="grid items-end gap-2 rounded-xl border border-line bg-surface-2 p-3 sm:grid-cols-[1fr_1fr_auto]">
          <Field label="Name"><Input value={form.name} onChange={(e) => setForm((f) => ({ ...f, name: e.target.value }))} placeholder="Moses Okello" /></Field>
          <Field label="Phone"><Input value={form.phone} onChange={(e) => setForm((f) => ({ ...f, phone: e.target.value }))} placeholder="0772 123 456" inputMode="tel" className="tnum" /></Field>
          <Button type="submit" disabled={!ready}>{busy ? 'Saving…' : 'Add and send SMS'}</Button>
        </form>
      )}
      {people === null ? <Loading>Loading…</Loading> : people.length === 0 ? (
        <p className="rounded-sm border border-dashed border-line px-4 py-8 text-center text-[13px] text-ink-muted">Nobody added yet.</p>
      ) : (
        <ul className="divide-y divide-line rounded-xl border border-line">
          {people.map((p) => (
            <li key={p.id} className="flex flex-wrap items-center gap-x-3 gap-y-2 px-4 py-3">
              <span className="min-w-0 max-sm:basis-full sm:flex-1">
                <b className="block truncate text-[14px] font-semibold text-ink">{p.name}</b>
                <span className="tnum block text-[13px] text-ink-muted">
                  {localPhone(p.phone)} · {p.lastLogin ? `signed in ${dateTime(p.lastLogin)}` : 'not signed in yet'}
                </span>
              </span>
              <Chip tone={p.status === 'active' ? 'good' : 'grey'}>{p.status === 'active' ? 'Can order' : 'Stopped'}</Chip>
              {canChange && (removing === p.id ? (
                <span className="flex items-center gap-2">
                  <span className="text-[13px] font-semibold text-ink">Remove?</span>
                  <Button size="sm" variant="outline" onClick={() => setRemoving(null)}>No</Button>
                  <Button size="sm" variant="danger" disabled={busy} onClick={() => set(p, 'removed', `${p.name} is removed.`)}>Remove</Button>
                </span>
              ) : (
                <span className="flex gap-2">
                  {p.status === 'active'
                    ? <Button size="sm" variant="outline" disabled={busy} onClick={() => set(p, 'stopped', `${p.name} is stopped.`)}>Stop</Button>
                    : <Button size="sm" disabled={busy} onClick={() => set(p, 'active', `${p.name} can order again.`)}>Allow</Button>}
                  <Button size="sm" variant="outline" disabled={busy} onClick={() => setRemoving(p.id)}>Remove</Button>
                </span>
              ))}
            </li>
          ))}
        </ul>
      )}
    </div>
  );
}

/** The manager changes a customer's name or number, or stops them. */
export function EditCustomer({ customer, onSaved, onCancel }) {
  const [form, setForm] = useState({ fullName: customer.fullName || '', phone: localPhone(customer.phone) });
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const stopped = customer.status === 'suspended';

  async function save(body, said) {
    setBusy(true);
    setError('');
    try {
      const r = await api(`/api/customers/${customer.id}/edit`, { method: 'POST', body });
      onSaved(r.customer, said);
    } catch (e) {
      setError(/no route/i.test(e.message) ? 'Upload the new plugin zip first.' : e.message);
      setBusy(false);
    }
  }

  return (
    <form
      onSubmit={(e) => { e.preventDefault(); save(form, 'Saved.'); }}
      className="space-y-3 rounded-xl border border-line bg-surface-2 p-3"
    >
      <Alert>{error}</Alert>
      <div className="grid gap-2 sm:grid-cols-2">
        <Field label="Name"><Input value={form.fullName} onChange={(e) => setForm((f) => ({ ...f, fullName: e.target.value }))} /></Field>
        <Field label="Phone" hint="A new number signs everybody out."><Input value={form.phone} onChange={(e) => setForm((f) => ({ ...f, phone: e.target.value }))} inputMode="tel" className="tnum" /></Field>
      </div>
      <div className="flex flex-wrap gap-2">
        <Button type="submit" disabled={busy || form.fullName.trim().length < 2 || form.phone.replace(/\D/g, '').length < 9}>{busy ? 'Saving…' : 'Save'}</Button>
        <Button type="button" variant="outline" onClick={onCancel}>Cancel</Button>
        <Button
          type="button"
          variant={stopped ? 'outline' : 'danger'}
          disabled={busy}
          className="sm:ml-auto"
          onClick={() => save({ status: stopped ? 'active' : 'suspended' }, stopped ? 'They can order again.' : 'Stopped. They cannot sign in.')}
        >
          {stopped ? 'Allow again' : 'Stop customer'}
        </Button>
      </div>
    </form>
  );
}
