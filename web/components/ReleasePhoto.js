'use client';

import { useEffect, useState } from 'react';
import { api } from '@/lib/api';

/** One release's photo of the goods on the truck, fetched with the login. */
export default function ReleasePhoto({ orderId, n }) {
  const [src, setSrc] = useState('');
  const [error, setError] = useState('');
  useEffect(() => {
    let url = '';
    let live = true;
    api(`/api/orders/${orderId}/release-photo?n=${n}`, { raw: true })
      .then(async (res) => {
        if (!res.ok) throw new Error('The photo could not be loaded.');
        url = URL.createObjectURL(await res.blob());
        if (live) setSrc(url);
      })
      .catch((e) => live && setError(e.message));
    return () => { live = false; if (url) URL.revokeObjectURL(url); };
  }, [orderId, n]);
  if (error) return <p className="text-[12.5px] text-ink-muted">{error}</p>;
  if (!src) return <div className="h-40 animate-pulse rounded-xl bg-surface-2" />;
  return (
    <a href={src} target="_blank" rel="noreferrer">
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img src={src} alt="Goods on the truck" className="max-h-72 w-full rounded-xl object-cover" />
    </a>
  );
}
