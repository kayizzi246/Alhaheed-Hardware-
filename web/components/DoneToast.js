'use client';

/**
 * "It worked": a card that floats over the page, so it is seen however
 * far down the page you are, and nothing under it jumps.
 *
 * showDone('Order deleted.')  a title, and the rest of the words under it.
 * showStock({ ... })          the number before, the number now, and what
 *                             it means: 0 left must not look like good news.
 */

import { toast } from 'sonner';
import { ArrowRight, X } from 'lucide-react';
import { cn } from '@/lib/cn';

let last; // one card at a time: the newest is the one that matters

function show(card, ms) {
  if (last) toast.dismiss(last);
  last = toast.custom((id) => card(() => toast.dismiss(id)), {
    position: 'top-center', duration: ms, unstyled: true, className: 'ah-done-wrap',
  });
}

/** The card itself: near-black with a green edge in both themes, with the time left as a line. */
function Card({ ms, title, text, onClose, children }) {
  return (
    <div className="ah-done relative w-[420px] max-w-[calc(100vw-32px)] overflow-hidden rounded-[16px] font-sans text-white">
      <div className="flex items-start gap-3.5 p-4 pr-12">
        <span className="ah-run grid size-10 shrink-0 place-items-center rounded-full">
          <svg viewBox="0 0 24 24" className="size-[22px]" fill="none" stroke="currentColor" strokeWidth="3" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
            <path className="ah-done-tick" pathLength="1" d="M5 12.5 10 17.5 19 7.5" />
          </svg>
        </span>
        <div className={cn('min-w-0 flex-1', !text && 'self-center')}>
          <p className="text-[15px] font-bold leading-snug [overflow-wrap:anywhere]">{title}</p>
          {text && <p className="mt-0.5 text-[13px] leading-relaxed text-white/75 [overflow-wrap:anywhere]">{text}</p>}
        </div>
      </div>
      <button type="button" aria-label="Close" onClick={onClose} className="absolute right-2.5 top-2.5 grid size-9 place-items-center rounded-full text-white/70 transition-colors hover:bg-white/10 hover:text-white">
        <X className="size-[18px]" />
      </button>
      {children}
      <i aria-hidden="true" className="ah-done-time" style={{ animationDuration: `${ms}ms` }} />
    </div>
  );
}

export function showDone(message) {
  const words = String(message).trim();
  // The first sentence is the news; the rest explains it.
  const cut = words.match(/^(.{4,}?[.!?])\s+([A-Z0-9][\s\S]*)$/);
  const title = (cut ? cut[1] : words).replace(/\.$/, '');
  const ms = Math.min(12000, 4000 + words.length * 40);
  show((close) => <Card ms={ms} title={title} text={cut?.[2]} onClose={close} />, ms);
}

const LEVEL = {
  out: ['Out of stock', 'bg-[#ffd9d4] text-[#8c1717]'],
  low: ['Low', 'bg-[#ffe6ae] text-[#6b3a00]'],
  ok: ['In stock', 'bg-[#c9fbdc] text-[#0b4f3a]'],
};
const n2 = (n) => Number(n || 0).toLocaleString('en-UG', { maximumFractionDigits: 2 });

export function showStock({ name, unit, before, after, reorder = 0, onHistory, onChange }) {
  const level = after <= 0 ? 'out' : reorder > 0 && after <= reorder ? 'low' : 'ok';
  const [label, look] = LEVEL[level];
  const diff = Math.round((after - before) * 100) / 100;
  const ms = 9000;
  const act = 'h-11 text-[13.5px] font-semibold text-white transition-colors hover:bg-white/10';
  show((close) => (
    <Card ms={ms} title="Stock saved" text={name} onClose={close}>
      <div className="mx-4 mb-4 rounded-[12px] bg-white/[0.07] px-4 py-3.5">
        <div className="flex flex-wrap items-center justify-between gap-x-4 gap-y-2">
          <p className="tnum flex items-center gap-2.5 text-[16px] text-white/65">
            {diff !== 0 && <><span className="sr-only">Before</span>{n2(before)}<ArrowRight className="size-4" aria-hidden="true" /><span className="sr-only">now</span></>}
            <b className="text-[30px] font-bold leading-none tracking-[-0.02em] text-white">{n2(after)}</b>
            <span className="text-[13.5px]">{unit}</span>
          </p>
          <span className={cn('whitespace-nowrap rounded-full px-3 py-1 text-[12.5px] font-bold', look)}>{label}</span>
        </div>
        <p className="mt-2 text-[13px] text-white/75">
          {diff === 0 ? 'Same number as before.' : `${n2(Math.abs(diff))} ${unit} ${diff > 0 ? 'added' : 'taken off'}.`}
          {level === 'out' && ' Customers cannot buy it now.'}
          {level === 'low' && ' Buy more soon.'}
        </p>
      </div>
      <div className="grid grid-cols-2 divide-x divide-white/15 border-t border-white/15">
        <button type="button" className={act} onClick={() => { close(); onHistory(); }}>See history</button>
        <button type="button" className={act} onClick={() => { close(); onChange(); }}>Change again</button>
      </div>
    </Card>
  ), ms);
}
