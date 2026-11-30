'use client';

import { useCallback, useEffect, useState } from 'react';
import Link from 'next/link';
import { api, peek, getUser } from '@/lib/api';
import { useBulk, BulkBar, BulkTick } from '@/components/BulkDelete';
import { PasswordField, SignInCard, makePassword, passwordProblem } from '@/components/StaffBits';
import { cn } from '@/lib/cn';
import { list, dateTime } from '@/lib/format';
import {
  Alert, Button, Card, CardHead, CardTitle, Chip, Empty, Field, Input, Loading,
  Modal, PageHead, Select, Table, TableWrap, Td, Th, Tr, LoadFailed } from '@/components/ui';
import { Icon } from '@/components/icons';

const ROLE_LABEL = {
  accounts: 'Accounts',
  store: 'Store Manager',
  manager: 'Manager',
};

const REACH = [
  ['Accounts', 'Takes the money, puts orders on loans, gives receipts and keeps the cash book. Then the order goes to the store.'],
  ['Store Manager', 'Gives the goods to the customer after payment.'],
  ['Manager', 'Sees and controls everything: prices, stock, staff and loans.'],
];

/**
 * Who works here and at which desk.
 *
 * Hire from here: name, number, desk and a password the manager hands
 * over in person. Open anyone to see what they have been doing.
 */
export default function ManagerStaff() {
  const [staff, setStaff] = useState(() => {
    const r = peek('/api/manager/staff');
    return r ? list(r.staff) : null;
  });
  const [hiring, setHiring] = useState(false);
  const [changing, setChanging] = useState(null);
  const [removing, setRemoving] = useState(null);
  const [me, setMe] = useState(null);
  const [error, setError] = useState('');

  useEffect(() => { setMe(getUser()?.id ?? null); }, []);
  const [notice, setNotice] = useState('');
  // Everyone but yourself may be chosen for deleting.
  const bulk = useBulk((staff || []).filter((s) => s.id !== me));

  const load = useCallback(async () => {
    try {
      const r = await api('/api/manager/staff');
      setStaff(list(r.staff));
      setError('');
    } catch (e) {
      // On failure, keep what was on screen; the error says it is stale.
      setError(e.message);
    }
  }, []);

  useEffect(() => { load(); }, [load]);


  return (
    <>
      <PageHead
        title="Staff logins"
        sub="Workers who can sign in, and what each one does."
      >
        <Button onClick={() => setHiring(true)}>Hire someone</Button>
      </PageHead>

      <Alert>{error}</Alert>
      <Alert kind="ok" onDone={() => setNotice('')}>{notice}</Alert>

      <Card className="mb-4">
        <CardHead><CardTitle>Who can sign in</CardTitle></CardHead>
        {!staff ? (
          error ? <LoadFailed onRetry={load}>{error}</LoadFailed> : <Loading>Loading staff…</Loading>
        ) : staff.length === 0 ? (
          <Empty
            title="No staff accounts yet"
            action={<Button onClick={() => setHiring(true)}>Hire someone</Button>}
          >
            A name, a phone number and a desk is all it takes.
          </Empty>
        ) : (
          <>
          <BulkBar bulk={bulk} what="logins" onDone={load}
            note="They can no longer sign in. What they did stays in History under their name."
            send={async (ids) => {
              let deleted = 0;
              for (const id of ids) {
                await api(`/api/manager/staff/${id}/delete`, { method: 'POST' });
                deleted++;
              }
              return { deleted };
            }} />
          <TableWrap>
            <Table>
              <thead>
                <tr>{bulk.boss && <Th className="w-10" />}<Th>Name</Th><Th>Desk</Th><Th>Phone</Th><Th>Last signed in</Th><Th>Status</Th><Th /></tr>
              </thead>
              <tbody>
                {staff.map((s) => (
                  <Tr key={s.id}>
                    {bulk.boss && <Td>{s.id !== me && <BulkTick bulk={bulk} id={s.id} label={s.fullName} />}</Td>}
                    <Td>
                      <Link href={`/manager/staff/${s.id}`} className="font-semibold text-ink hover:text-brand hover:underline">
                        {s.fullName}
                      </Link>
                    </Td>
                    <Td>{ROLE_LABEL[s.role] || (s.role === 'cashier' ? 'Accounts' : s.role)}</Td>
                    <Td className="tnum">{s.phone || ''}</Td>
                    <Td className="tnum text-ink-muted">{s.lastSeen ? dateTime(s.lastSeen) : 'not yet'}</Td>
                    <Td>
                      <Chip tone={s.status === 'active' ? 'good' : 'grey'}>
                        {s.status === 'active' ? 'Active' : 'Suspended'}
                      </Chip>
                    </Td>
                    <Td>
                      <div className="flex justify-end gap-2">
                        <Button variant="outline" size="sm" onClick={() => setChanging(s)}>
                          Change
                        </Button>
                        <Link
                          href={`/manager/staff/${s.id}`}
                          className="inline-flex h-8 items-center rounded-sm bg-fill px-3 text-[11.5px] font-semibold text-on-fill hover:bg-fill-dark"
                        >
                          Open
                        </Link>
                        {s.id !== me && (
                          <Button variant="outline" size="sm" onClick={() => setRemoving(s)} className="text-bad hover:bg-bad-bg">
                            Delete
                          </Button>
                        )}
                      </div>
                    </Td>
                  </Tr>
                ))}
              </tbody>
            </Table>
          </TableWrap>
          </>
        )}
      </Card>

      {hiring && (
        <HireDialog
          onClose={() => setHiring(false)}
          onDone={(msg) => { setHiring(false); setNotice(msg); load(); }}
        />
      )}

      {changing && (
        <ChangeDialog
          person={changing}
          onClose={() => setChanging(null)}
          onDone={(msg) => { setChanging(null); setNotice(msg); load(); }}
        />
      )}

      {removing && (
        <DeleteDialog
          person={removing}
          onClose={() => setRemoving(null)}
          onDone={(msg) => { setRemoving(null); setNotice(msg); load(); }}
        />
      )}

      <Card>
        <CardHead><CardTitle>What each job does</CardTitle></CardHead>
        <TableWrap>
          <Table>
            <tbody>
              {REACH.map(([desk, what]) => (
                <Tr key={desk}>
                  <Td className="w-[150px] align-top font-semibold text-ink">{desk}</Td>
                  <Td>{what}</Td>
                </Tr>
              ))}
            </tbody>
          </Table>
        </TableWrap>
      </Card>
    </>
  );
}

const DESKS = [
  ['accounts', 'Accounts'],
  ['store', 'Store Manager'],
  ['manager', 'Manager'],
];

/**
 * Put somebody on a desk, with a password the manager chooses.
 *
 * The manager hands it over in person, and can sign in as them with it
 * to see their screen. It is shown once, after saving, and never sent
 * by SMS.
 */
function HireDialog({ onClose, onDone }) {
  const [form, setForm] = useState({ fullName: '', phone: '', email: '', desk: 'accounts', password: makePassword(), workerId: '' });
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [hired, setHired] = useState(null);
  const [workers, setWorkers] = useState(null);
  const set = (k) => (e) => setForm({ ...form, [k]: e.target.value });

  // People already on the payroll who have no desk login yet.
  useEffect(() => {
    api('/api/manager/workers')
      .then((r) => setWorkers(list(r.workers).filter((w) => w.status === 'active' && !w.userId)))
      .catch(() => setWorkers([]));
  }, []);

  // A job title usually says which desk: "Cashier", "Accounts clerk", "Storekeeper".
  const deskFor = (job = '') => {
    const j = String(job || '').toLowerCase();
    if (j.includes('account')) return 'accounts';
    if (j.includes('store')) return 'store';
    if (j.includes('manag')) return 'manager';
    return 'accounts';
  };

  function pick(id) {
    const w = (workers || []).find((x) => String(x.id) === String(id));
    if (!w) {
      setForm((f) => ({ ...f, workerId: '', fullName: '', phone: '' }));
      return;
    }
    setForm((f) => ({ ...f, workerId: w.id, fullName: w.fullName, phone: w.phone || '', desk: deskFor(w.job) }));
  }

  async function submit(e) {
    e.preventDefault();
    setBusy(true);
    setError('');
    try {
      const r = await api('/api/manager/staff/create', { method: 'POST', body: form });
      // Only a password the server says it saved is shown. A site still on
      // the older plugin ignores the field and makes its own; showing the
      // typed one there would hand the person a password that fails.
      setHired({
        name: r.staff.fullName,
        id: r.staff.id,
        phone: r.signInWith || r.staff.phone,
        password: r.passwordSet === true ? form.password : null,
      });
    } catch (err) {
      setError(err.message);
      setBusy(false);
    }
  }

  const deskName = DESKS.find(([v]) => v === form.desk)?.[1];

  if (hired) {
    const finish = () => onDone(`${hired.name} is on the ${deskName} desk.`);
    return (
      <Modal
        title={`${hired.name} is on the ${deskName} desk`}
        description="Give them these. They have been texted that their account is ready, not the password."
        onClose={finish}
        footer={
          <>
            <Link
              href={`/manager/staff/${hired.id}`}
              className="inline-flex h-10 items-center rounded-sm border border-line px-4 text-[12.5px] font-semibold text-ink hover:bg-surface-2"
            >
              Open their page
            </Link>
            <Button onClick={finish}>Done</Button>
          </>
        }
      >
        {hired.password ? (
          <SignInCard phone={hired.phone} password={hired.password} />
        ) : (
          <p className="text-[12px] leading-relaxed text-ink-2">
            They sign in with <strong className="tnum">{hired.phone}</strong> and a code texted to that phone.
            This site is on an older version of the plugin, which does not take a password from here.
            Upload the latest one to set passwords when hiring.
          </p>
        )}
      </Modal>
    );
  }

  return (
    <Modal
      title="Hire someone"
      description="Their sign-in is ready as soon as you save. You hand them the password."
      onClose={onClose}
      footer={
        <>
          <Button type="button" variant="outline" onClick={onClose}>Cancel</Button>
          <Button
            type="submit"
            form="hire"
            disabled={busy || !form.fullName.trim() || !form.phone.trim() || !form.password || !!passwordProblem(form.password)}
          >
            {busy ? 'Adding…' : 'Add them'}
          </Button>
        </>
      }
    >
      <form id="hire" onSubmit={submit} className="space-y-4">
        <Alert>{error}</Alert>

        <Field
          label="Pick from your workers"
          hint={
            workers === null ? 'Loading your workers…'
              : workers.length ? 'Their name and phone fill in, and the login is linked to them.'
                : 'Everyone on the Workers list already has a login, or nobody is there yet. Type the details below.'
          }
        >
          <Select value={form.workerId} onChange={(e) => pick(e.target.value)} disabled={!workers?.length}>
            <option value="">{workers?.length ? 'Choose a worker' : 'No workers without a login'}</option>
            {(workers || []).map((w) => (
              <option key={w.id} value={w.id}>{w.fullName}{w.job ? ` · ${w.job}` : ''}{w.phone ? ` · ${w.phone}` : ''}</option>
            ))}
          </Select>
        </Field>

        <Field label="Their name">
          <Input value={form.fullName} onChange={set('fullName')} placeholder="Aisha Nakabugo" />
        </Field>

        <div className="grid gap-3 sm:grid-cols-2">
          <Field label="Phone" hint="They sign in with this.">
            <Input value={form.phone} onChange={set('phone')} placeholder="0772 500 100" inputMode="tel" className="tnum" />
          </Field>
          <Field label="Email (optional)">
            <Input type="email" value={form.email} onChange={set('email')} placeholder="aisha@alhadeed.ug" />
          </Field>
        </div>

        <Field label="Which desk">
          <Select value={form.desk} onChange={set('desk')}>
            {DESKS.map(([v, l]) => <option key={v} value={v}>{l}</option>)}
          </Select>
        </Field>

        <PasswordField
          value={form.password}
          onChange={(v) => setForm((f) => ({ ...f, password: v }))}
          hint="Already made for you. Change it if you like. You can set a new one later."
        />
      </form>
    </Modal>
  );
}

/** Move somebody to another desk, or stop them signing in. */
function ChangeDialog({ person, onClose, onDone }) {
  const [desk, setDesk] = useState(person.role);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const suspended = person.status !== 'active';

  async function save(body, msg) {
    setBusy(true);
    setError('');
    try {
      await api(`/api/manager/staff/${person.id}`, { method: 'PATCH', body });
      onDone(msg);
    } catch (err) {
      setError(err.message);
      setBusy(false);
    }
  }

  return (
    <Modal
      title={person.fullName}
      description={`${ROLE_LABEL[person.role] || person.role}${person.phone ? ' · ' + person.phone : ''}`}
      onClose={onClose}
      footer={
        <>
          <Button variant="outline" onClick={onClose}>Cancel</Button>
          <Button
            variant={suspended ? 'good' : 'danger'}
            disabled={busy}
            onClick={() =>
              save(
                { status: suspended ? 'active' : 'suspended' },
                suspended
                  ? `${person.fullName} can sign in again.`
                  : `${person.fullName} can no longer sign in.`
              )
            }
          >
            {suspended ? 'Let them back in' : 'Suspend'}
          </Button>
          <Button
            disabled={busy || desk === person.role}
            onClick={() => save({ desk }, `${person.fullName} moved to ${DESKS.find(([v]) => v === desk)?.[1]}.`)}
          >
            Move desk
          </Button>
        </>
      }
    >
      <div className="space-y-4">
        <Alert>{error}</Alert>

        <Field label="Desk">
          <Select value={desk} onChange={(e) => setDesk(e.target.value)}>
            {DESKS.map(([v, l]) => <option key={v} value={v}>{l}</option>)}
          </Select>
        </Field>

        <p className="text-[11.5px] leading-relaxed text-ink-muted">
          Suspending stops them signing in until you let them back. For somebody who
          has left for good, use Delete on the list instead.
        </p>
      </div>
    </Modal>
  );
}

/**
 * Remove a desk login for good, after saying plainly what happens.
 */
function DeleteDialog({ person, onClose, onDone }) {
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');

  async function go() {
    setBusy(true);
    setError('');
    try {
      await api(`/api/manager/staff/${person.id}/delete`, { method: 'POST' });
      onDone(`${person.fullName}'s login is deleted. Their number is free to give to somebody else.`);
    } catch (err) {
      setError(err.message);
      setBusy(false);
    }
  }

  return (
    <Modal
      title={`Delete ${person.fullName}?`}
      description={`${ROLE_LABEL[person.role] || person.role}${person.phone ? ' · ' + person.phone : ''}`}
      onClose={onClose}
      footer={
        <>
          <Button variant="outline" onClick={onClose}>Cancel</Button>
          <Button variant="danger" disabled={busy} onClick={go}>
            {busy ? 'Deleting…' : 'Delete login'}
          </Button>
        </>
      }
    >
      <div className="space-y-3 text-[12px] leading-relaxed text-ink">
        <Alert>{error}</Alert>
        <p>They are signed out now and can never sign in again. This cannot be undone.</p>
        <p className="text-ink-muted">
          Their phone number and email are freed, so you can give them to somebody new.
          Receipts, expenses and the audit trail still show their name against what they did.
        </p>
      </div>
    </Modal>
  );
}
