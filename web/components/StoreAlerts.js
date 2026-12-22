'use client';

import { useCallback, useState } from 'react';
import OrderModal from '@/components/OrderModal';
import { Store } from 'lucide-react';
import { api, getUser, peek } from '@/lib/api';
import { usePoll } from '@/lib/live';
import { money, dateTime, list } from '@/lib/format';
import { Alert, Button } from '@/components/ui';

const PATH = '/api/manager/store-alerts';
const MOST = 3;

/**
 * Red alerts for the manager: the store did not give all of an order.
 * Each one shows everything and stays here until the manager deletes
 * it. "Seen" and "Delete all" do not touch them.
 */
export function StoreAlerts() {
  const [rows, setRows] = useState(() => list(peek(PATH)?.alerts));
  const [busy, setBusy] = useState(0);
  const [error, setError] = useState('');
  const [all, setAll] = useState(false);
  const [open, setOpen] = useState(0);

  const load = useCallback(async () => {
    if (getUser()?.role !== 'manager') return;
    setRows(list((await api(PATH)).alerts));
  }, []);
  const { refresh } = usePoll(load, 20000);

  async function remove(id) {
    setBusy(id);
    setError('');
    try {
      await api(`${PATH}/${id}/delete`, { method: 'POST' });
      setRows((r) => r.filter((x) => x.id !== id));
      refresh();
    } catch (e) {
      setError(e.message);
    }
    setBusy(0);
  }

  if (!rows.length) return null;
  return (
    <section aria-label="Store alerts" className="mb-6 space-y-3">
      <Alert>{error}</Alert>
      {(all ? rows : rows.slice(0, MOST)).map((a) => (
        <article key={a.id} role="alert" className="animate-rise-in overflow-hidden rounded-[12px] border-2 border-bad bg-bad-bg">
          <div className="flex items-start gap-3.5 px-5 pb-3 pt-4">
            <span className="grid size-10 shrink-0 place-items-center rounded-2xl bg-bad text-white"><Store className="size-5" strokeWidth={2.2} /></span>
            <div className="min-w-0 flex-1">
              <h2 className="font-display text-[17px] font-bold leading-snug text-bad">{a.orderNo && `${a.orderNo} · `}{a.title}</h2>
              <p className="mt-0.5 text-[13.5px] text-ink-2 [overflow-wrap:anywhere]">
                {[a.customer, a.phone].filter(Boolean).join(' · ')}
              </p>
            </div>
          </div>

          {list(a.items).length > 0 ? (
            <div className="mx-5 overflow-x-auto rounded-[10px] bg-surface">
              <table className="w-full text-[13.5px]">
                <thead>
                  <tr className="border-b border-line text-left text-[12px] text-ink-muted">
                    <th className="px-3 py-2 font-semibold">Item</th>
                    <th className="px-3 py-2 text-right font-semibold">Ordered</th>
                    <th className="px-3 py-2 text-right font-semibold">Given</th>
                    <th className="px-3 py-2 text-right font-semibold">Not given</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-line">
                  {a.items.map((i, n) => (
                    <tr key={n}>
                      <td className="px-3 py-2 font-medium text-ink [overflow-wrap:anywhere]">{i.name}</td>
                      <td className="tnum whitespace-nowrap px-3 py-2 text-right">{i.ordered} {i.unit}</td>
                      <td className="tnum px-3 py-2 text-right">{i.given}</td>
                      <td className={`tnum px-3 py-2 text-right font-bold ${i.missing ? 'text-bad' : 'text-ink-faint'}`}>{i.missing}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          ) : (
            <p className="mx-5 text-[13.5px] text-ink">{a.note}</p>
          )}

          <dl className="grid gap-x-6 gap-y-1.5 px-5 pt-3 text-[13.5px] sm:grid-cols-2">
            <Fact k="Why" v={a.reason} />
            <Fact k="Store person" v={a.by} />
            <Fact k="When" v={dateTime(a.at)} />
            {a.moneyBack > 0 && <Fact k="Give back to customer" v={money(a.moneyBack)} />}
            {a.offLoan > 0 && <Fact k="Taken off the credit" v={money(a.offLoan)} />}
          </dl>

          <div className="flex flex-wrap items-center justify-end gap-2 px-5 pb-4 pt-3">
            {a.orderId && <Button variant="outline" size="sm" onClick={() => setOpen(a.orderId)}>Open the order</Button>}
            <Button size="sm" variant="danger" disabled={!!busy} onClick={() => remove(a.id)}>{busy === a.id ? 'Deleting…' : 'Delete this alert'}</Button>
          </div>
        </article>
      ))}
      {!all && rows.length > MOST && (
        <Button variant="outline" className="w-full text-bad" onClick={() => setAll(true)}>Show {rows.length - MOST} more red alerts</Button>
      )}
      {open > 0 && <OrderModal id={open} onClose={() => setOpen(0)} />}
    </section>
  );
}

function Fact({ k, v }) {
  if (!v) return null;
  return (
    <div className="flex gap-2">
      <dt className="shrink-0 text-ink-muted">{k}:</dt>
      <dd className="min-w-0 font-semibold text-ink [overflow-wrap:anywhere]">{v}</dd>
    </div>
  );
}
