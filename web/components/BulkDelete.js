'use client';
import { useState } from 'react';
import { api, getUser } from '@/lib/api';
import { Button } from '@/components/ui';
import { confirmAction } from '@/components/Confirm';

/**
 * Select all, then Delete: the same on every list, for the manager only.
 *
 *   const bulk = useBulk(rows);
 *   <BulkBar bulk={bulk} what="suppliers" path="/api/manager/suppliers/delete" onDone={load} />
 *   <Th><BulkAll bulk={bulk} /></Th>   ...   <Td><BulkTick bulk={bulk} id={row.id} /></Td>
 *
 * Nobody else sees the boxes or the button.
 */
export function useBulk(rows, key = 'id') {
  const [ticked, setTicked] = useState([]);
  const ids = (rows || []).map((r) => r[key]);
  const on = ticked.filter((id) => ids.includes(id));
  const allOn = ids.length > 0 && ids.every((id) => on.includes(id));
  return {
    boss: getUser()?.role === 'manager',
    on,
    allOn,
    has: (id) => on.includes(id),
    toggle: (id) => setTicked((t) => (t.includes(id) ? t.filter((x) => x !== id) : [...t, id])),
    toggleAll: () => setTicked(allOn ? [] : ids),
    clear: () => setTicked([]),
  };
}

const box = 'size-[18px] cursor-pointer accent-[rgb(var(--fill))]';

export function BulkAll({ bulk }) {
  if (!bulk.boss) return null;
  return <input type="checkbox" aria-label="Select all" title="Select all" checked={bulk.allOn} onChange={bulk.toggleAll} className={box} />;
}

export function BulkTick({ bulk, id, label }) {
  if (!bulk.boss) return null;
  return (
    <input
      type="checkbox"
      aria-label={label ? `Select ${label}` : 'Select'}
      checked={bulk.has(id)}
      onChange={() => bulk.toggle(id)}
      onClick={(e) => e.stopPropagation()}
      className={box}
    />
  );
}

/**
 * The bar above a list: Select all, how many are chosen, and Delete.
 * `send(ids)` can replace `path` when a list deletes one by one.
 */
export function BulkBar({ bulk, what, path, send, onDone, note }) {
  const [busy, setBusy] = useState(false);
  const [msg, setMsg] = useState('');
  if (!bulk.boss) return null;
  const n = bulk.on.length;

  async function go() {
    const ok = await confirmAction({
      title: `Delete ${n} ${what}?`,
      body: note || 'This cannot be undone. History keeps who deleted them.',
      confirm: `Delete ${n}`,
      danger: true,
    });
    if (!ok) return;
    setBusy(true);
    setMsg('');
    try {
      const r = send ? await send(bulk.on) : await api(path, { method: 'POST', body: { ids: bulk.on } });
      const kept = r?.kept ? ` ${r.why || r.kept + ' kept'}.` : '';
      setMsg(`${r?.deleted ?? n} deleted.${kept}`);
      bulk.clear();
      await onDone?.();
    } catch (e) {
      setMsg(e.message);
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="flex flex-wrap items-center gap-3 border-b border-line bg-surface-2 px-4 py-2.5">
      <label className="flex cursor-pointer items-center gap-2 text-[13.5px] font-semibold text-ink">
        <BulkAll bulk={bulk} />
        Select all
      </label>
      {n > 0 && <span className="text-[13.5px] text-ink-muted">{n} chosen</span>}
      {msg && <span className="text-[13.5px] font-semibold text-ink-2">{msg}</span>}
      <div className="ml-auto">
        <Button size="sm" variant="danger" disabled={!n || busy} onClick={go}>
          {busy ? 'Deleting…' : n ? `Delete ${n}` : 'Delete'}
        </Button>
      </div>
    </div>
  );
}
