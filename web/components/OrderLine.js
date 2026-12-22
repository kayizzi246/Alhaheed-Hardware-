'use client';

import { money } from '@/lib/format';

const qty = (n) => (Math.round(Number(n || 0) * 100) / 100).toString();

/**
 * How many of a line the customer ordered. When the store or Accounts gives
 * less, the order still says what was ordered; the gap is "not given".
 * An older shop sends only what is left and what was not given.
 */
export const ordered = (i) => (i.qty_ordered != null ? Number(i.qty_ordered) : Number(i.quantity || 0) + Number(i.qty_not_given || 0));

/** "10 pc × UGX 5,000", and under it "Not given 3 · − UGX 15,000" when the store gave less. */
export function LineSum({ i }) {
  const gap = Number(i.qty_not_given || 0);
  return (
    <>
      <span className="tnum block text-[12.5px] text-ink-muted">
        {qty(ordered(i))} {i.unit || ''} × {money(i.unit_price)}
      </span>
      {gap > 0 && (
        <span className="tnum block text-[12.5px] font-semibold text-warn">
          Not given {qty(gap)} · − {money(Math.round(gap * Number(i.unit_price || 0)))}
        </span>
      )}
    </>
  );
}

/** The order as made, less what was not given: the sum Accounts checks. */
export function GapSum({ order }) {
  const items = order?.items || [];
  const notGiven = order?.not_given_total != null
    ? Number(order.not_given_total)
    : items.reduce((s, i) => s + Math.round(Number(i.qty_not_given || 0) * Number(i.unit_price || 0)), 0);
  if (!(notGiven > 0)) return null;
  const was = order?.ordered_total != null ? Number(order.ordered_total) : Number(order?.total || 0) + notGiven;
  return (
    <div className="space-y-1 rounded-lg bg-warn-bg px-3 py-2 text-[13px]">
      <p className="flex justify-between"><span className="text-ink-2">Ordered</span><b className="tnum text-ink">{money(was)}</b></p>
      <p className="flex justify-between text-warn"><span>Not given</span><b className="tnum">− {money(notGiven)}</b></p>
      <p className="flex justify-between border-t border-line pt-1"><span className="font-bold text-ink">To pay</span><b className="tnum text-ink">{money(order?.total)}</b></p>
    </div>
  );
}
