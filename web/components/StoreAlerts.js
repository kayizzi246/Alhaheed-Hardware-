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
    <section aria-label="Store alerts" className="mb-4 overflow-hidden rounded-2xl border border-bad/35 bg-bad-bg">
      <Alert>{error}</Alert>
      {/* One line each. Open the order for the items. */}
      <ul className="divide-y divide-bad/20">
        {(all ? rows : rows.slice(0, MOST)).map((a) => {
          const missing = list(a.items).reduce((n, i) => n + (Number(i.missing) || 0), 0);
          return (
            <li key={a.id} role="alert" className="flex flex-wrap items-start gap-3 p-4 sm:items-center sm:py-3">
              <span className="grid size-9 shrink-0 place-items-center rounded-xl bg-bad text-white"><Store className="size-[18px]" strokeWidth={2.2} /></span>
              <div className="min-w-0 flex-1">
                <p className="text-[14px] font-semibold text-bad [overflow-wrap:anywhere]">{a.orderNo && `${a.orderNo} · `}{a.title}</p>
                <p className="text-[13px] text-ink-2 [overflow-wrap:anywhere]">
                  {[
                    a.customer,
                    missing > 0 && `${missing} not given`,
                    a.reason && `Why: ${a.reason}`,
                    a.moneyBack > 0 && `Give back ${money(a.moneyBack)}`,
                    a.offLoan > 0 && `Off credit ${money(a.offLoan)}`,
                    dateTime(a.at),
                  ].filter(Boolean).join(' · ')}
                </p>
              </div>
              <div className="flex w-full shrink-0 gap-2 pl-12 sm:w-auto sm:pl-0">
                {a.orderId && <Button variant="outline" size="sm" onClick={() => setOpen(a.orderId)}>Open</Button>}
                <Button size="sm" variant="ghost" className="text-bad" disabled={!!busy} onClick={() => remove(a.id)}>{busy === a.id ? '…' : 'Delete'}</Button>
              </div>
            </li>
          );
        })}
      </ul>
      {!all && rows.length > MOST && (
        <button type="button" className="block w-full border-t border-bad/20 py-2.5 text-center text-[13px] font-semibold text-bad hover:bg-bad/5" onClick={() => setAll(true)}>
          Show {rows.length - MOST} more
        </button>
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
