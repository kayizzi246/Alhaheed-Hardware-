'use client';

import { useCallback, useEffect, useState } from 'react';
import { Smartphone } from 'lucide-react';
import { api } from '@/lib/api';
import { confirmAction } from '@/components/Confirm';
import {
  Alert, Button, Card, CardBody, CardHead, CardTitle, Chip, Field, Input, Loading, PageHead, Segmented,
} from '@/components/ui';

const NONE = '1.0.0';
const PLAY = 'https://play.google.com/';

/** -1, 0 or 1: "1.2.0" against "1.10.0". */
function compare(a, b) {
  const x = String(a).split('.').map(Number);
  const y = String(b).split('.').map(Number);
  for (let i = 0; i < 3; i += 1) {
    const d = (x[i] || 0) - (y[i] || 0);
    if (d) return Math.sign(d);
  }
  return 0;
}

/**
 * A new app is in the Play Store: the manager types its version here and
 * phones with an older one are asked to update. They can press Later, or
 * they must update first: the manager chooses.
 */
export default function AppUpdatePage() {
  const [now, setNow] = useState(null);
  const [version, setVersion] = useState('');
  const [url, setUrl] = useState('');
  const [news, setNews] = useState('');
  const [must, setMust] = useState(false);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [note, setNote] = useState('');

  const show = useCallback((r) => {
    setNow(r);
    // An app forced from the WordPress page has only the oldest one set.
    const asked = r.latest || (r.min !== NONE ? r.min : '');
    setVersion(asked);
    setUrl(r.url || '');
    setNews(r.news || '');
    setMust(!!asked && compare(r.min, asked) >= 0);
  }, []);

  const load = useCallback(() => {
    setError('');
    return api('/api/manager/app-update').then(show)
      .catch((e) => setError(/no route/i.test(e.message) ? 'Upload the new plugin first.' : e.message));
  }, [show]);
  useEffect(() => { load(); }, [load]);

  async function send(body, said) {
    setBusy(true);
    setError('');
    try {
      show(await api('/api/manager/app-update', { method: 'POST', body }));
      setNote(said);
    } catch (e) { setError(e.message); }
    setBusy(false);
  }

  async function save() {
    if (must) {
      const ok = await confirmAction({
        title: `Stop every app older than ${version.trim()}?`,
        body: `Those people cannot order until they update. First check that ${version.trim()} is live in the Play Store.`,
        confirm: 'Must update',
        tone: 'ask',
      });
      if (!ok) return;
    }
    send({ version: version.trim(), url: url.trim(), news: news.trim(), must }, must ? 'Saved. Old apps must update.' : 'Saved. People are told to update.');
  }

  const asked = now && (now.latest || (now.min !== NONE ? now.min : ''));
  const forced = asked && compare(now.min, asked) >= 0;
  const good = /^\d{1,4}(\.\d{1,4}){0,2}$/.test(version.trim()) && url.trim().startsWith(PLAY);

  return (
    <>
      <PageHead title="App update" sub="Tell people a new app is in the Play Store." />
      <Alert>{error}</Alert>
      {note && <Alert kind="ok" onDone={() => setNote('')}>{note}</Alert>}
      {!now && !error && <Card><Loading>Loading…</Loading></Card>}
      {!now && error && <Button variant="outline" onClick={load}>Try again</Button>}

      {now && (
        <div className="grid items-start gap-4 lg:grid-cols-[minmax(0,1fr)_320px]">
          <Card>
            <CardHead>
              <CardTitle>New app</CardTitle>
              {asked
                ? <Chip tone={forced ? 'bad' : 'good'}>{forced ? `Must have ${asked}` : `Telling people: ${asked}`}</Chip>
                : <Chip>Off</Chip>}
            </CardHead>
            <CardBody className="space-y-4">
              <Field label="New version" hint="The same number as in the new app. The app shows it at the bottom of Account.">
                <Input value={version} onChange={(e) => setVersion(e.target.value.replace(/[^\d.]/g, ''))} placeholder="1.2.0" className="sm:w-[200px]" />
              </Field>
              <Field label="Play Store link" hint={url.trim() && !url.trim().startsWith(PLAY) ? 'It must start with https://play.google.com' : 'Open your app in the Play Store, press Share, copy the link.'}>
                <Input value={url} onChange={(e) => setUrl(e.target.value)} placeholder="https://play.google.com/store/apps/details?id=…" />
              </Field>
              <Field label="What is new (not a must)" hint={`${news.length}/120`}>
                <Input value={news} maxLength={120} onChange={(e) => setNews(e.target.value)} placeholder="Example: Ordering is faster." />
              </Field>
              <Field label="Must they update?" hint={must ? 'Old apps stop until they update.' : 'They can press Later. They are asked again the next day.'}>
                <Segmented
                  label="Must they update?"
                  value={must ? 'must' : 'later'}
                  onChange={(v) => setMust(v === 'must')}
                  options={[{ value: 'later', label: 'Can wait' }, { value: 'must', label: 'Must update' }]}
                />
              </Field>
              <div className="flex flex-wrap gap-2 border-t border-line pt-4">
                <Button onClick={save} disabled={busy || !good}>{busy ? 'Saving…' : 'Save'}</Button>
                {asked && <Button variant="outline" onClick={() => send({ off: true }, 'Off. Nobody is asked.')} disabled={busy}>Turn off</Button>}
              </div>
            </CardBody>
          </Card>

          {/* What people with an old app see. */}
          <Card>
            <CardHead><CardTitle>On their phone</CardTitle></CardHead>
            <CardBody>
              <div className="rounded-2xl border border-line bg-surface-2 px-5 pb-5 pt-7 text-center">
                <span className="mx-auto grid size-14 place-items-center rounded-2xl bg-fill text-on-fill"><Smartphone className="size-7" strokeWidth={1.8} /></span>
                <p className="mt-4 text-[18px] font-bold text-ink">{must ? 'Update the app' : 'A new app is ready'}</p>
                <p className="mt-1.5 text-[14px] leading-relaxed text-ink-2 [overflow-wrap:anywhere]">
                  {must ? `A new app is ready. ${news.trim() || 'Please update.'}` : news.trim() || 'Please update it in the Play Store.'}
                </p>
                <span className="mt-5 grid h-11 place-items-center rounded-lg bg-fill text-[14px] font-semibold text-on-fill">Update now</span>
                {!must && <span className="mt-3 block text-[14px] font-semibold text-ink-2">Later</span>}
              </div>
            </CardBody>
          </Card>
        </div>
      )}
    </>
  );
}
