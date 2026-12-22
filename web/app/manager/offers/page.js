'use client';

import { useCallback, useEffect, useState } from 'react';
import { ImagePlus, Trash2 } from 'lucide-react';
import { api, upload } from '@/lib/api';
import { list } from '@/lib/format';
import { shrinkImage } from '@/lib/ocr';
import { confirmAction } from '@/components/Confirm';
import {
  Alert, Button, Card, CardBody, CardHead, CardTitle, Empty, Field, Input, Loading, PageHead, Select,
} from '@/components/ui';

const MOST = 8;

/**
 * Offers: pictures that slide on top of the shop in the customer app.
 * A picture, a few words, and if wanted the product it is about (a tap
 * in the app opens it). The manager only.
 */
export default function OffersPage() {
  const [rows, setRows] = useState(null);
  const [products, setProducts] = useState([]);
  const [file, setFile] = useState(null);
  const [preview, setPreview] = useState(null);
  const [title, setTitle] = useState('');
  const [line, setLine] = useState('');
  const [productId, setProductId] = useState('');
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState('');
  const [note, setNote] = useState('');

  const load = useCallback(async () => {
    try {
      setRows(list((await api('/api/manager/banners')).banners));
      setError('');
    } catch (e) {
      setError(/no route/i.test(e.message) ? 'Offers need the new update. Upload the zip to the website first.' : e.message);
      setRows((r) => r || []);
    }
  }, []);

  useEffect(() => {
    load();
    api('/api/products')
      .then((r) => setProducts(list(r.products).slice().sort((a, b) => String(a.name).localeCompare(String(b.name)))))
      .catch(() => {});
  }, [load]);

  function pick(e) {
    const f = e.target.files?.[0];
    e.target.value = '';
    if (!f) return;
    if (!f.type.startsWith('image/')) { setError('That is not a picture. Use a JPG, PNG or WEBP.'); return; }
    setFile(f);
    setPreview(URL.createObjectURL(f));
    setError('');
  }

  async function add() {
    if (!file) { setError('Choose a picture first.'); return; }
    setBusy(true);
    setError('');
    try {
      const small = await shrinkImage(file, 1400);
      const body = new FormData();
      body.append('file', small, small.name || 'offer.jpg');
      body.append('title', title.trim());
      body.append('line', line.trim());
      if (productId) body.append('productId', productId);
      const r = await upload('/api/manager/banners', body);
      setRows(list(r.banners));
      setFile(null);
      setPreview(null);
      setTitle('');
      setLine('');
      setProductId('');
      setNote('Added. Customers see it on top of the shop.');
    } catch (e) {
      setError(e.message);
    }
    setBusy(false);
  }

  async function remove(b) {
    const ok = await confirmAction({
      title: `Remove "${b.title || 'this offer'}"?`,
      body: 'It stops showing in the app.',
      confirm: 'Remove',
    });
    if (!ok) return;
    try {
      const r = await api(`/api/manager/banners/${b.id}/delete`, { method: 'POST' });
      setRows(list(r.banners));
      setNote('Removed.');
    } catch (e) {
      setError(e.message);
    }
  }

  const full = (rows?.length || 0) >= MOST;

  return (
    <>
      <PageHead title="Offers in the app" sub="Pictures that slide on top of the shop. Tap one in the app to open its product." />
      <Alert>{error}</Alert>
      {note && <Alert kind="ok" onDone={() => setNote('')}>{note}</Alert>}

      <div className="grid gap-5 xl:grid-cols-[minmax(0,420px)_minmax(0,1fr)]">
        <Card>
          <CardHead><CardTitle>Add an offer</CardTitle></CardHead>
          <CardBody className="space-y-4">
            <label className="relative grid aspect-[2/1] w-full cursor-pointer place-items-center overflow-hidden rounded-2xl border-2 border-dashed border-line-firm bg-surface-2 text-center transition-colors hover:border-brand">
              {preview ? (
                // eslint-disable-next-line @next/next/no-img-element
                <img src={preview} alt="" className="absolute inset-0 size-full object-cover" />
              ) : (
                <span className="text-ink-muted">
                  <ImagePlus className="mx-auto mb-2 size-8" />
                  <b className="block text-[13.5px] text-ink">Choose a picture</b>
                  <span className="text-[12.5px]">Wide pictures look best</span>
                </span>
              )}
              <input type="file" accept="image/*" className="sr-only" onChange={pick} disabled={full} />
            </label>
            <Field label="Big words (not a must)" hint={`${title.length}/40`}>
              <Input value={title} maxLength={40} onChange={(e) => setTitle(e.target.value)} placeholder="Example: Cement 10% off" />
            </Field>
            <Field label="Small words (not a must)" hint={`${line.length}/70`}>
              <Input value={line} maxLength={70} onChange={(e) => setLine(e.target.value)} placeholder="Example: This week only" />
            </Field>
            <Field label="Open this product (not a must)">
              <Select value={productId} onChange={(e) => setProductId(e.target.value)}>
                <option value="">No product</option>
                {products.map((p) => <option key={p.id} value={p.id}>{p.name}</option>)}
              </Select>
            </Field>
            <Button block onClick={add} disabled={busy || !file || full}>
              {busy ? 'Adding…' : full ? `${MOST} offers already: remove one` : 'Add offer'}
            </Button>
          </CardBody>
        </Card>

        <Card>
          <CardHead><CardTitle>In the app now{rows ? ` · ${rows.length}` : ''}</CardTitle></CardHead>
          {!rows ? (
            <Loading>Loading offers…</Loading>
          ) : !rows.length ? (
            <Empty title="No offers yet">Add a picture on the left. It shows on top of the shop in the app.</Empty>
          ) : (
            <ul className="grid gap-4 p-4 sm:grid-cols-2">
              {rows.map((b) => (
                <li key={b.id} className="overflow-hidden rounded-2xl border border-line bg-surface">
                  <div className="relative aspect-[2/1] bg-surface-2">
                    {/* eslint-disable-next-line @next/next/no-img-element */}
                    <img src={b.image} alt="" className="absolute inset-0 size-full object-cover" />
                    {(b.title || b.line) && (
                      <div className="absolute inset-x-0 bottom-0 bg-gradient-to-t from-black/70 to-transparent px-3 pb-2.5 pt-8 text-white">
                        {b.title && <b className="block text-[14.5px] font-bold leading-tight">{b.title}</b>}
                        {b.line && <span className="block text-[12.5px] opacity-90">{b.line}</span>}
                      </div>
                    )}
                  </div>
                  <div className="flex items-center justify-between gap-3 px-3 py-2.5">
                    <span className="min-w-0 truncate text-[12.5px] text-ink-muted">
                      {b.productName ? `Opens: ${b.productName}` : 'Opens no product'}
                    </span>
                    <Button variant="danger" size="sm" onClick={() => remove(b)}><Trash2 /> Remove</Button>
                  </div>
                </li>
              ))}
            </ul>
          )}
        </Card>
      </div>
    </>
  );
}
