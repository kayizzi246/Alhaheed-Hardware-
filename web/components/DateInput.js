'use client';

import { useEffect, useMemo, useRef, useState } from 'react';
import * as Pop from '@radix-ui/react-popover';
import { CalendarDays, ChevronLeft, ChevronRight } from 'lucide-react';
import { cn } from '@/lib/cn';

/**
 * A date box with our own calendar, the same on every computer and phone.
 * Used exactly like <Input type="date">: `value` is "2026-12-22", and
 * `onChange(e)` reads `e.target.value`. `min`, `max` and `disabled` work.
 *
 * The calendar: arrows for the month, tap the month name to pick a month
 * or a year, quick buttons (Today, Yesterday, 1st of the month), and the
 * arrow keys to move a day or a week.
 */
const DAYS = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
const LONG = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

const pad = (n) => String(n).padStart(2, '0');
const iso = (d) => `${d.getFullYear()}-${pad(d.getMonth() + 1)}-${pad(d.getDate())}`;
const parse = (s) => {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(String(s || ''));
  return m ? new Date(Number(m[1]), Number(m[2]) - 1, Number(m[3])) : null;
};
const addDays = (d, n) => new Date(d.getFullYear(), d.getMonth(), d.getDate() + n);
const show = (s) => {
  const d = parse(s);
  return d ? d.toLocaleDateString('en-GB', { weekday: 'short', day: 'numeric', month: 'short', year: 'numeric' }) : '';
};

export default function DateInput({ value, onChange, min, max, disabled, className, placeholder = 'Pick a day', clearable, id, name, 'aria-label': label }) {
  const [open, setOpen] = useState(false);
  const picked = parse(value);
  const todayIso = iso(new Date());
  const [view, setView] = useState(() => picked || new Date()); // month shown
  const [mode, setMode] = useState('days'); // days | months | years
  const [focus, setFocus] = useState(value || todayIso); // day the keys move
  const grid = useRef(null);

  useEffect(() => {
    if (!open) return;
    const d = parse(value) || new Date();
    setView(new Date(d.getFullYear(), d.getMonth(), 1));
    setFocus(value || todayIso);
    setMode('days');
  }, [open]); // eslint-disable-line react-hooks/exhaustive-deps

  const allowed = (s) => (!min || s >= min) && (!max || s <= max);
  const pick = (s) => {
    if (!allowed(s)) return;
    onChange?.({ target: { value: s, name } });
    setOpen(false);
  };

  // Six weeks, Monday first, so the box never jumps in height.
  const cells = useMemo(() => {
    const first = new Date(view.getFullYear(), view.getMonth(), 1);
    const start = addDays(first, -((first.getDay() + 6) % 7));
    return Array.from({ length: 42 }, (_, i) => addDays(start, i));
  }, [view]);

  const moveMonth = (by) => setView((v) => new Date(v.getFullYear(), v.getMonth() + by, 1));

  function keys(e) {
    const step = { ArrowLeft: -1, ArrowRight: 1, ArrowUp: -7, ArrowDown: 7 }[e.key];
    if (step) {
      e.preventDefault();
      const next = addDays(parse(focus) || new Date(), step);
      setFocus(iso(next));
      if (next.getMonth() !== view.getMonth() || next.getFullYear() !== view.getFullYear()) setView(new Date(next.getFullYear(), next.getMonth(), 1));
    } else if (e.key === 'PageUp' || e.key === 'PageDown') {
      e.preventDefault();
      moveMonth(e.key === 'PageUp' ? -1 : 1);
    } else if (e.key === 'Enter' || e.key === ' ') {
      e.preventDefault();
      pick(focus);
    }
  }

  useEffect(() => {
    if (open && mode === 'days') grid.current?.querySelector(`[data-day="${focus}"]`)?.focus({ preventScroll: true });
  }, [focus, open, mode, view]);

  const now = new Date();
  const quick = [
    ['Today', todayIso],
    ['Yesterday', iso(addDays(now, -1))],
    ['1st of month', iso(new Date(now.getFullYear(), now.getMonth(), 1))],
  ];
  const yearStart = view.getFullYear() - (view.getFullYear() % 12);

  return (
    <Pop.Root open={open} onOpenChange={(v) => !disabled && setOpen(v)}>
      <Pop.Trigger asChild>
        <button
          type="button"
          id={id}
          disabled={disabled}
          aria-label={label}
          className={cn(
            'group flex h-10 w-full min-w-[170px] items-center gap-2.5 rounded-[10px] border border-line bg-surface px-3 text-left text-[14px] text-ink',
            'transition-[border-color,box-shadow] duration-150 hover:border-line-firm focus-visible:outline-none focus-visible:ring-[3px] focus-visible:ring-brand/25',
            'data-[state=open]:border-brand data-[state=open]:ring-[3px] data-[state=open]:ring-brand/20 disabled:cursor-not-allowed disabled:opacity-50',
            className
          )}
        >
          <span className="grid size-6 shrink-0 place-items-center rounded-md bg-brand-soft text-brand"><CalendarDays className="size-[15px]" /></span>
          <span className={cn('tnum min-w-0 flex-1 truncate', !value && 'text-ink-faint')}>{value ? show(value) : placeholder}</span>
          {value === todayIso && <span className="rounded-full bg-ok-bg px-2 py-0.5 text-[11px] font-semibold text-ok">Today</span>}
        </button>
      </Pop.Trigger>
      <Pop.Portal>
        <Pop.Content
          align="start"
          sideOffset={6}
          collisionPadding={10}
          className="z-[80] w-[min(318px,calc(100vw-20px))] origin-[var(--radix-popover-content-transform-origin)] animate-pop-in rounded-[16px] border border-line bg-surface p-3 text-ink shadow-[0_18px_50px_-12px_rgb(0_0_0/.35)]"
        >
          {/* Month, and the arrows. Tap the name for months or years. */}
          <div className="mb-2 flex items-center gap-1">
            <Nav label="Before" onClick={() => (mode === 'years' ? setView((v) => new Date(v.getFullYear() - 12, v.getMonth(), 1)) : mode === 'months' ? setView((v) => new Date(v.getFullYear() - 1, v.getMonth(), 1)) : moveMonth(-1))}><ChevronLeft className="size-4" /></Nav>
            <button
              type="button"
              onClick={() => setMode(mode === 'days' ? 'months' : mode === 'months' ? 'years' : 'days')}
              className="flex-1 rounded-lg py-1.5 text-[14.5px] font-semibold transition-colors hover:bg-surface-2"
            >
              {mode === 'days' && `${LONG[view.getMonth()]} ${view.getFullYear()}`}
              {mode === 'months' && view.getFullYear()}
              {mode === 'years' && `${yearStart} – ${yearStart + 11}`}
            </button>
            <Nav label="After" onClick={() => (mode === 'years' ? setView((v) => new Date(v.getFullYear() + 12, v.getMonth(), 1)) : mode === 'months' ? setView((v) => new Date(v.getFullYear() + 1, v.getMonth(), 1)) : moveMonth(1))}><ChevronRight className="size-4" /></Nav>
          </div>

          {mode === 'days' && (
            <>
              <div className="grid grid-cols-7 text-center text-[11.5px] font-semibold text-ink-muted">
                {DAYS.map((d) => <span key={d} className="py-1">{d}</span>)}
              </div>
              <div ref={grid} role="grid" onKeyDown={keys} className="grid grid-cols-7 gap-0.5">
                {cells.map((d) => {
                  const s = iso(d);
                  const inMonth = d.getMonth() === view.getMonth();
                  const on = s === value;
                  const ok = allowed(s);
                  const weekend = d.getDay() === 0;
                  return (
                    <button
                      key={s}
                      type="button"
                      data-day={s}
                      tabIndex={s === focus ? 0 : -1}
                      disabled={!ok}
                      aria-pressed={on}
                      aria-label={show(s)}
                      onClick={() => pick(s)}
                      onFocus={() => setFocus(s)}
                      className={cn(
                        'tnum relative grid aspect-square place-items-center rounded-[10px] text-[13.5px] transition-[background-color,transform] duration-100 active:scale-95',
                        'focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-brand',
                        on ? 'ah-run font-bold' : ok ? 'hover:bg-surface-2' : '',
                        !on && !inMonth && 'text-ink-faint',
                        !on && inMonth && (weekend ? 'text-bad' : 'text-ink'),
                        !ok && 'cursor-not-allowed opacity-30',
                        s === todayIso && !on && 'font-bold ring-1 ring-inset ring-brand'
                      )}
                    >
                      {d.getDate()}
                    </button>
                  );
                })}
              </div>
            </>
          )}

          {mode === 'months' && (
            <div className="grid grid-cols-3 gap-1.5">
              {MONTHS.map((m, i) => {
                const on = picked && picked.getFullYear() === view.getFullYear() && picked.getMonth() === i;
                return (
                  <button key={m} type="button" onClick={() => { setView(new Date(view.getFullYear(), i, 1)); setMode('days'); }}
                    className={cn('rounded-[10px] py-3 text-[13.5px] font-medium transition-colors', on ? 'ah-run font-bold' : 'hover:bg-surface-2')}>{m}</button>
                );
              })}
            </div>
          )}

          {mode === 'years' && (
            <div className="grid grid-cols-3 gap-1.5">
              {Array.from({ length: 12 }, (_, i) => yearStart + i).map((y) => (
                <button key={y} type="button" onClick={() => { setView(new Date(y, view.getMonth(), 1)); setMode('months'); }}
                  className={cn('tnum rounded-[10px] py-3 text-[13.5px] font-medium transition-colors', picked?.getFullYear() === y ? 'ah-run font-bold' : 'hover:bg-surface-2', y === now.getFullYear() && picked?.getFullYear() !== y && 'ring-1 ring-inset ring-brand')}>{y}</button>
              ))}
            </div>
          )}

          {/* Quick days. */}
          <div className="mt-3 flex flex-wrap items-center gap-1.5 border-t border-line pt-3">
            {quick.map(([k, s]) => (
              <button key={k} type="button" disabled={!allowed(s)} onClick={() => pick(s)}
                className={cn('rounded-full border border-line px-2.5 py-1 text-[12.5px] font-medium transition-colors hover:bg-surface-2 disabled:opacity-40', s === value && 'border-brand text-brand')}>{k}</button>
            ))}
            {clearable && value && (
              <button type="button" onClick={() => { onChange?.({ target: { value: '', name } }); setOpen(false); }}
                className="ml-auto rounded-full px-2.5 py-1 text-[12.5px] font-medium text-bad hover:bg-bad-bg">Clear</button>
            )}
          </div>
        </Pop.Content>
      </Pop.Portal>
    </Pop.Root>
  );
}

const Nav = ({ label, onClick, children }) => (
  <button type="button" aria-label={label} onClick={onClick}
    className="grid size-8 place-items-center rounded-lg text-ink-2 transition-colors hover:bg-surface-2 hover:text-ink active:scale-95">
    {children}
  </button>
);
