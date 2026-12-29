'use client';

import { useCallback, useEffect, useState } from 'react';
import { api, upload } from '@/lib/api';
import { list } from '@/lib/format';
import { confirmAction } from '@/components/Confirm';
import {
  Alert, Button, Card, CardHead, CardTitle, Field, Input, Loading, Modal, PageHead,
} from '@/components/ui';

/**
 * Backup, restore and start fresh. The manager only.
 *   Backup       one file with everything; download it and keep it safe.
 *   Restore      put a backup back exactly as it was.
 *   Start fresh  delete the test sales; keep products, stock, customers,
 *                staff and settings. A backup is always made first.
 */
export default function BackupPage() {
  const [saved, setSaved] = useState(null);
  const [error, setError] = useState('');
  const [notice, setNotice] = useState('');
  const [busy, setBusy] = useState('');
  const [restoring, setRestoring] = useState(null); // { saved?: name } or { file }
  const [fresh, setFresh] = useState(false);

  const load = useCallback(async () => {
    try {
      setSaved(list((await api('/api/manager/backup/list')).backups));
    } catch (e) {
      setError(e.message);
    }
  }, []);
  useEffect(() => { load(); }, [load]);

  async function download(file) {
    setError('');
    try {
      const res = await api(`/api/manager/backup/file?file=${encodeURIComponent(file)}`, { raw: true });
      if (!res.ok) throw new Error('The backup could not be downloaded.');
      const url = URL.createObjectURL(await res.blob());
      const a = document.createElement('a');
      a.href = url;
      a.download = file;
      a.click();
      setTimeout(() => URL.revokeObjectURL(url), 5000);
      return true;
    } catch (e) {
      setError(e.message);
      return false;
    }
  }

  async function remove(b) {
    const ok = await confirmAction({
      title: 'Delete this backup?',
      body: `Made on ${b.at}.`,
      points: [
        saved.length === 1 ? 'This is your only backup on the server.' : 'You cannot put it back after this.',
        'The shop does not change.',
      ],
    });
    if (!ok) return;
    setBusy(b.file);
    setError('');
    try {
      setSaved(list((await api('/api/manager/backup/delete', { method: 'POST', body: { file: b.file } })).backups));
      setNotice('Backup deleted.');
    } catch (e) {
      setError(e.message);
    } finally {
      setBusy('');
    }
  }

  async function backup() {
    setBusy('backup');
    setError('');
    try {
      // A big shop takes longer than an ordinary question.
      const r = await api('/api/manager/backup', { method: 'POST', timeout: 180000 });
      load();
      if (await download(r.file)) setNotice('Backup made and downloaded. Keep the file somewhere safe.');
      else setError('The backup is made and is in the list below, but it did not download. Press Download.');
    } catch (e) {
      setError(e.message);
    } finally {
      setBusy('');
    }
  }

  const kb = (n) => (n > 1048576 ? `${(n / 1048576).toFixed(1)} MB` : `${Math.ceil(n / 1024)} KB`);

  return (
    <>
      <PageHead title="Backup" sub="Keep a copy of everything." />
      <Alert>{error}</Alert>
      <Alert kind="ok" onDone={() => setNotice('')}>{notice}</Alert>

      <div className="grid gap-3 xl:grid-cols-3">
        <Card>
          <CardHead><CardTitle>1. Backup</CardTitle></CardHead>
          <div className="space-y-3 p-4 text-[13px] text-ink-2">
            <p>One file with everything.</p>
            <Button block disabled={!!busy} onClick={backup}>{busy === 'backup' ? 'Making the backup…' : 'Backup now'}</Button>
          </div>
        </Card>

        <Card>
          <CardHead><CardTitle>2. Restore</CardTitle></CardHead>
          <div className="space-y-3 p-4 text-[13px] text-ink-2">
            <p>Put a backup back.</p>
            <label className="flex cursor-pointer items-center justify-center rounded-xl border-2 border-dashed border-line-firm px-4 py-5 font-semibold text-ink hover:bg-surface-2">
              <input type="file" accept=".gz" className="sr-only" onChange={(e) => e.target.files?.[0] && setRestoring({ file: e.target.files[0] })} />
              Choose a backup file
            </label>
          </div>
        </Card>

        <Card>
          <CardHead><CardTitle>3. Start fresh</CardTitle></CardHead>
          <div className="space-y-3 p-4 text-[13px] text-ink-2">
            <p>Start the whole shop new: delete every order, receipt, payment, loan and credit limit, the cash book, the stock history, returns, discounts, expenses, purchases and reward points.</p>
            <p className="text-[13px] text-ink-muted">Products and prices, customers, staff and settings stay. Every product's stock is set to 0 to count in fresh. A backup is made first.</p>
            <Button block variant="danger" disabled={!!busy} onClick={() => setFresh(true)}>Start fresh</Button>
          </div>
        </Card>
      </div>

      <Card className="mt-4">
        <CardHead><CardTitle>Backups kept on the server</CardTitle></CardHead>
        {!saved ? (
          <Loading>Loading…</Loading>
        ) : saved.length === 0 ? (
          <p className="p-4 text-[13px] text-ink-muted">None yet. Tap Backup now.</p>
        ) : (
          <ul className="divide-y divide-line">
            {saved.map((b) => (
              <li key={b.file} className="flex flex-wrap items-center gap-3 px-4 py-3 text-[13px]">
                <span className="min-w-0 flex-1">
                  <b className="block text-ink">{b.at}</b>
                  <span className="text-[13px] text-ink-muted">
                    {b.file.includes('before-start-fresh') ? 'Made before Start fresh' : b.file.includes('before-restore') ? 'Made before a restore' : 'Backup'} · {kb(b.size)}
                  </span>
                </span>
                <Button size="sm" variant="outline" onClick={() => download(b.file)}>Download</Button>
                <Button size="sm" variant="outline" onClick={() => setRestoring({ saved: b.file, at: b.at })}>Put back</Button>
                <Button size="sm" variant="outline" className="text-bad" disabled={!!busy} onClick={() => remove(b)}>{busy === b.file ? 'Deleting…' : 'Delete'}</Button>
              </li>
            ))}
          </ul>
        )}
      </Card>

      {restoring && (
        <TypeToConfirm
          title="Put this backup back?"
          word="RESTORE"
          body={`Everything goes back to ${restoring.at ? `how it was on ${restoring.at}` : `the file “${restoring.file?.name}”`}. Anything done after that is lost. The shop as it is now is saved first, so this can be undone.`}
          button="Put it back"
          onClose={() => setRestoring(null)}
          run={async (word) => {
            if (restoring.file) {
              const fd = new FormData();
              fd.append('file', restoring.file);
              fd.append('confirm', word);
              return upload('/api/manager/backup/restore', fd);
            }
            return api('/api/manager/backup/restore', { method: 'POST', body: { saved: restoring.saved, confirm: word } });
          }}
          onDone={(r) => {
            setRestoring(null);
            setNotice(r.ok ? 'Backup put back. Sign in again if the panel asks.' : `Put back, but ${r.failed} steps failed. The shop before it is kept on the server.`);
            load();
          }}
        />
      )}

      {fresh && (
        <TypeToConfirm
          title="Start the whole shop new?"
          word="DELETE"
          body="Every order, receipt, payment, loan and credit limit, the cash book, stock history, returns, discounts, expenses, payslips, supplier bills and customers' reward points are deleted, and every product's stock is set to 0. Products and prices, customers, staff, workers and settings stay. A backup is made first. There is no undo."
          button="Start fresh"
          onClose={() => setFresh(false)}
          run={(word) => api('/api/manager/start-fresh', { method: 'POST', body: { confirm: word } })}
          onDone={(r) => {
            setFresh(false);
            setNotice(`Done. ${r.orders} orders deleted. A backup from just before is kept on the server.`);
            load();
          }}
        />
      )}
    </>
  );
}

/** A big step: the person types a word before it runs. */
function TypeToConfirm({ title, word, body, button, onClose, run, onDone }) {
  const [typed, setTyped] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  async function go() {
    setBusy(true);
    setError('');
    try {
      onDone(await run(typed.trim().toUpperCase()));
    } catch (e) {
      setError(e.message);
      setBusy(false);
    }
  }
  return (
    <Modal
      title={title}
      onClose={busy ? undefined : onClose}
      footer={<>
        <Button variant="outline" disabled={busy} onClick={onClose}>Cancel</Button>
        <Button variant="danger" disabled={busy || typed.trim().toUpperCase() !== word} onClick={go}>
          {busy ? 'Working… do not close' : button}
        </Button>
      </>}
    >
      <div className="space-y-3">
        <Alert>{error}</Alert>
        <p className="text-[13px] text-ink-2">{body}</p>
        <Field label={`Type ${word} to confirm`}>
          <Input value={typed} onChange={(e) => setTyped(e.target.value)} placeholder={word} autoFocus />
        </Field>
      </div>
    </Modal>
  );
}
