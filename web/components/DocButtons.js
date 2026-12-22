'use client';

import { useEffect, useState } from 'react';
import { FileText } from 'lucide-react';
import { api } from '@/lib/api';
import { list } from '@/lib/format';
import { Button } from '@/components/ui';

/**
 * The same PDFs the customer gets: order summary, a receipt for every
 * recorded payment, and the loan statement. Each opens from a link that
 * works for ten minutes; print or save it from there.
 */
export async function openDoc(type, id, download) {
  const r = await api(`/api/docs/link?type=${type}&id=${encodeURIComponent(id)}`);
  window.open(download ? `${r.url}&download=1` : r.url, '_blank', 'noopener');
}

/** One button for each paper. */
export default function DocButtons({ orderId }) {
  const [d, setD] = useState(null);
  const [error, setError] = useState('');
  useEffect(() => { api(`/api/orders/${orderId}/documents`).then(setD).catch(() => {}); }, [orderId]);
  const go = (type, id) => openDoc(type, id, false).catch((e) => setError(e.message));
  const Doc = ({ type, id, children }) => (
    <Button size="sm" variant="outline" onClick={() => go(type, id)}>
      <FileText className="size-4" aria-hidden />{children}
    </Button>
  );
  return (
    <div>
      <div className="flex flex-wrap gap-2">
        <Doc type="order" id={orderId}>Order</Doc>
        {list(d?.receipts).map((r) => (
          <Doc key={r.receiptNo} type="receipt" id={r.receiptNo}>Receipt {r.receiptNo}</Doc>
        ))}
        {d?.statement && <Doc type="statement" id={d.statement}>Statement</Doc>}
      </div>
      {error && <p className="mt-2 text-[12.5px] text-bad">{error}</p>}
    </div>
  );
}
