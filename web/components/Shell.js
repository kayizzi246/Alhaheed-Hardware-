'use client';

import { useCallback, useEffect, useRef, useState } from 'react';
import { GuideButton } from '@/components/Guide';
import { usePathname, useRouter } from 'next/navigation';
import Link from 'next/link';
import { api, getUser, clearSession, peek } from '@/lib/api';
import { NAV, HOME, DESK_LABEL } from '@/lib/roles';
import { Icon } from '@/components/icons';
import { usePoll, freshness } from '@/lib/live';
import { list, money } from '@/lib/format';
import { ThemeChoice } from '@/components/Theme';
import { cn } from '@/lib/cn';
import { ConfirmHost } from '@/components/Confirm';
import { Button, IconButton, Spinner } from '@/components/ui';
import { play, soundOn, setSound, soundReady, onSoundReady } from '@/lib/sound';
import { pop, popOn, askPop, canPop } from '@/lib/desktop';
import { toast } from 'sonner';
import { ALERTS, POP, changed, countNew, nextStep } from '@/lib/alerts';
import { AlertRow, AlertToast } from '@/components/AlertCard';
import { startWebPush, stopWebPush, optInWebPush, webPushLive } from '@/lib/webpush';

/**
 * The newest alert this person has already heard, kept on this computer:
 * changing page or reloading never loses one, and never rings twice.
 */
const heardKey = () => `ah.heard.${getUser()?.id || 0}`;
const lastHeard = () => {
  try { return Number(localStorage.getItem(heardKey())) || null; } catch { return null; }
};
const keepHeard = (id) => {
  try { localStorage.setItem(heardKey(), String(id)); } catch { /* private window */ }
};

const isNew = (n) => Date.now() - new Date(`${String(n.created_at).replace(' ', 'T')}Z`).getTime() < 120000;

/**
 * Show new alerts with their whole story, three at most: as cards over
 * the open page, or as computer boxes when the panel is out of sight.
 */
async function announce(fresh) {
  const role = getUser()?.role;
  // The goods and the reason come with the full list; without it the
  // short alert is still better than none.
  let full = [];
  try { full = list((await api(ALERTS)).notifications); } catch { /* the short ones do */ }
  const rows = fresh.map((x) => full.find((f) => f.id === x.id) || x);
  const here = document.visibilityState === 'visible';
  rows.slice(0, 3).forEach((n) => {
    if (here) {
      toast.custom((id) => <AlertToast n={n} role={role} onClose={() => toast.dismiss(id)} />, {
        id: `alert-${n.id}`, position: 'top-right', duration: n.todo ? 20000 : 10000, unstyled: true,
      });
      return;
    }
    // OneSignal already shows them on this computer: not twice.
    if (webPushLive()) return;
    const no = n.order_no || n.number;
    pop(
      no && !String(n.title).includes(no) ? `${n.title} · ${no}` : n.title,
      [n.customer, list(n.items).map((i) => `${i.qty} ${i.unit} ${i.name}`).join(', '), n.reason, n.amount > 0 ? money(n.amount) : ''].filter(Boolean).join(' · ') || n.body,
      nextStep(n, role)?.href
    );
  });
  if (rows.length > 3) {
    if (here) toast(`${rows.length - 3} more new alerts. Tap the bell.`, { position: 'top-right' });
    else if (!webPushLive()) pop(`${rows.length - 3} more new alerts`, '', '/notifications');
  }
}

/**
 * The chrome every desk sits in: a light rail on the left, a bar across
 * the top, the work in the middle.
 *
 * `allow` lists the roles that may open this section. Anyone else is
 * sent to their own desk, so a cashier cannot reach the manager's
 * reports by typing the URL — and the API enforces the same thing
 * server-side, because a guard that only exists in the browser is not
 * a guard.
 *
 * The rail is light rather than dark. A counter screen is looked at for
 * eight hours; a slab of navy down one side of it is a lot of contrast
 * to sit beside all day, and it pushes every page into feeling like a
 * dialog. The brand lives in the mark and the one orange action.
 */
export default function Shell({ allow, children }) {
  const pathname = usePathname();
  const router = useRouter();

  const [user, setUser] = useState(null);
  // The pages used now and then wait under More, closed.
  const [moreOpen, setMoreOpen] = useState(false);
  const [unread, setUnread] = useState(() => countNew(list(peek('/api/notifications')?.notifications)));
  const [menuOpen, setMenuOpen] = useState(false); // the phone rail
  const [accountOpen, setAccountOpen] = useState(false);

  // The first answer rings for everything missed, but only what just
  // happened (the last two minutes) also comes up as a card.
  const opening = useRef(true);
  const loadUnread = useCallback(async () => {
    try {
      const r = await api('/api/notifications');
      const rows = Array.isArray(r.notifications) ? r.notifications : [];
      const top = rows.reduce((m, x) => Math.max(m, Number(x.id) || 0), 0);
      // Anything newer than the last one heard rings. Never your own.
      const was = lastHeard();
      const fresh = was === null ? [] : rows.filter((x) => Number(x.id) > was
        && !Number(x.mine) && !Number(x.read) && (!x.action || POP.includes(x.action)));
      if (top > (was || 0)) keepHeard(top);
      if (fresh.length) play('alert');
      const boxes = opening.current ? fresh.filter(isNew) : fresh;
      opening.current = false;
      if (boxes.length) await announce(boxes);
      setUnread(countNew(rows));
    } catch { /* a failed badge must never block the page */ }
  }, []);

  useEffect(() => {
    const u = getUser();
    if (!u) { router.replace('/'); return; }
    // A session with no home here can only be stale.
    if (!HOME[u.role]) { clearSession(); router.replace('/'); return; }
    if (allow && !allow.includes(u.role)) { router.replace(HOME[u.role]); return; }
    setUser(u);
    loadUnread();
    startWebPush(u);
  }, [allow, router, loadUnread]);

  // The alert count keeps itself current the same way the desks do.
  //
  // There is no websocket. The Node API had one; WordPress on shared
  // hosting does not, and a "Live" dot that could never go green is
  // worse than no dot at all — so the rail says when it last checked.
  const { at, failing } = usePoll(loadUnread, 20000, { hidden: true });

  // Every few seconds, one small question: did anything happen? When
  // it did (a new order, a payment), every list on the screen loads at
  // once, with no page reload. Nothing changed: nothing more is asked.
  const pulse = useRef(null);
  const checkPulse = useCallback(async () => {
    const r = await api('/api/pulse');
    const was = pulse.current;
    pulse.current = Number(r.at) || 0;
    if (was !== null && pulse.current !== was) changed();
  }, []);
  // Also when the panel is behind another window: the sound must come.
  usePoll(checkPulse, 4000, { hidden: true });

  // A tap anywhere else closes the account menu, which is what every
  // menu on every other site does.
  useEffect(() => {
    if (!accountOpen) return;
    const close = () => setAccountOpen(false);
    window.addEventListener('click', close);
    return () => window.removeEventListener('click', close);
  }, [accountOpen]);

  // Changing page closes the phone rail; leaving it open over the new
  // page is the classic mobile-nav bug.
  useEffect(() => { setMenuOpen(false); }, [pathname]);

  // On a big screen the white page scrolls inside the black frame, so
  // a new page must start at its own top.
  const sheet = useRef(null);
  useEffect(() => { sheet.current?.scrollTo(0, 0); }, [pathname]);

  const signOut = () => {
    stopWebPush();
    clearSession();
    router.replace('/');
  };

  if (!user) {
    return (
      <div className="grid min-h-dvh place-items-center text-ink-muted">
        <Spinner className="size-6" />
      </div>
    );
  }

  const items = NAV[user.role] || [];

  // The longest matching nav item wins, not the first one found.
  // "/manager/orders" starts with "/manager/", so a first-match search
  // picked the dashboard and every sub-page was titled "Dashboard".
  const current = items
    .filter((i) => i.href && (pathname === i.href || (i.href !== '/' && pathname.startsWith(i.href + '/'))))
    .sort((a, b) => b.href.length - a.href.length)[0];

  const title = current?.label || DESK_LABEL[user.role];
  const home = pathname === HOME[user.role];
  const hour = new Date().getHours();
  const hello = hour < 12 ? 'Good morning' : hour < 17 ? 'Good afternoon' : 'Good evening';
  const first = String(user.fullName || '').trim().split(/\s+/)[0] || '';

  return (
    <div className="min-h-dvh lg:h-dvh lg:overflow-hidden lg:bg-navy lg:py-3 lg:pl-rail print:h-auto print:overflow-visible print:bg-transparent print:p-0" data-may-export={user.role === 'manager' ? 'yes' : 'no'}>
      <ConfirmHost />
      {/* ── The rail ──────────────────────────────────────────────── */}
      {/* The rail is the shop's dark warm navy, the same slab the
          sign-in page wears, so the brand is on screen the whole shift
          rather than only at the door. Everything inside it is set in
          white at varying strength — the orange is kept for the one
          row you are standing on, which is the only thing in here that
          needs to be found at a glance. */}
      <aside
        className={cn(
          'ah-rail fixed inset-y-0 left-0 z-40 flex w-rail flex-col bg-navy max-lg:border-r max-lg:border-white/[.06]',
          'transition-transform duration-200 ease-out',
          'max-lg:shadow-lg',
          menuOpen ? 'max-lg:translate-x-0' : 'max-lg:-translate-x-full'
        )}
      >
        {/* Who is signed in, at the top of the rail. */}
        <div className="flex shrink-0 items-center gap-3 px-6 pb-5 pt-7">
          <span className="grid size-[46px] shrink-0 place-items-center rounded-full bg-fill text-[15px] font-extrabold text-on-fill ring-[3px] ring-white/90 ring-offset-2 ring-offset-navy">
            {initials(user.fullName)}
          </span>
          <span className="min-w-0 leading-tight">
            <b className="block truncate font-display text-[16px] font-semibold capitalize text-white">{user.fullName}</b>
            <span className="block truncate text-[12.5px] text-white/55">{user.phone || DESK_LABEL[user.role]}</span>
          </span>
        </div>
        <p className="px-6 pt-1 text-[11.5px] font-semibold uppercase tracking-[.1em] text-white/45">Main menu</p>

        <nav className="flex-1 overflow-y-auto overflow-x-hidden pb-6 pl-4 pr-4 pt-5 lg:pr-0">
          {items.filter((i) => i.href && !i.more).map((item) => (
            <NavLink key={item.href} item={item} on={item === current} big />
          ))}
          {items.some((i) => i.more) && (
            <>
              <button
                type="button"
                onClick={() => setMoreOpen((m) => !m)}
                aria-expanded={moreOpen || !!current?.more}
                className="mt-3 flex w-full items-center gap-3.5 rounded-full px-4 py-2.5 font-display text-[13px] font-medium text-white/60 transition-colors duration-150 hover:bg-white/[.07] hover:text-white [&_svg]:size-[16px]"
              >
                <span className={cn('transition-transform duration-200', moreOpen || current?.more ? 'rotate-90' : '')}>
                  <svg viewBox="0 0 20 20" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d="M8 5l5 5-5 5" /></svg>
                </span>
                More
              </button>
              {(moreOpen || current?.more) &&
                items.filter((i) => i.href && i.more).map((item) => (
                  <NavLink key={item.href} item={item} on={item === current} />
                ))}
            </>
          )}
        </nav>

        <div className="mx-4 flex items-center justify-between gap-2 border-t border-white/[.08] px-2 py-4">
          <span className="font-display text-[14px] font-bold tracking-[-0.02em] text-white">
            Al Hadeed<span className="text-lime">.</span>
          </span>
          <span
            title="These screens re-check the shop on their own"
            className={cn('inline-flex items-center gap-2 text-[12.5px]', failing ? 'text-bad' : 'text-white/65')}
          >
            <i className={cn('size-1.5 rounded-full', failing ? 'bg-bad' : 'bg-ok')} />
            {freshness(at, failing)}
          </span>
        </div>
      </aside>

      {/* ── The page: a white sheet with round corners on the black. ── */}
      <div ref={sheet} className="min-h-dvh bg-bg lg:-ml-[2px] lg:mr-3 lg:h-full lg:min-h-0 lg:overflow-y-auto lg:overscroll-contain lg:rounded-[32px] print:m-0 print:h-auto print:overflow-visible print:rounded-none">
      <header data-scrolled="no" className="group/top sticky top-0 z-30 flex h-[64px] items-center gap-2 border-b border-transparent bg-bg/90 px-3 transition-[border-color] duration-200 data-[scrolled=yes]:border-line sm:h-[76px] sm:gap-3 sm:px-4 backdrop-blur-xl backdrop-saturate-150 lg:rounded-t-[32px] lg:px-9">
        <IconButton className="shrink-0 lg:hidden" onClick={() => setMenuOpen((m) => !m)} aria-label="Menu" aria-expanded={menuOpen}>
          {Icon.menu()}
        </IconButton>

        <div className="flex min-w-0 flex-1 items-baseline gap-x-5">
          <h1 className="min-w-0 truncate font-display text-[20px] leading-tight tracking-[-0.032em] text-ink sm:text-[26px]">
            {home ? <><span className="sm:hidden">Hi</span><span className="max-sm:hidden">{hello}</span>, <i className="capitalize">{first}</i> <span aria-hidden="true">👋</span></> : title}
          </h1>
          {home && (
            <Link href="/notifications" className="hidden shrink-0 text-[13px] text-ink-muted hover:text-ink md:inline">
              {unread ? <>You have <b className="font-semibold text-brand">{unread} new {unread === 1 ? 'alert' : 'alerts'}</b></> : 'No new alerts'}
            </Link>
          )}
        </div>

        <div className="flex shrink-0 items-center gap-1.5 sm:gap-2.5">
          <GuideButton />
          <Alerts unread={unread} role={user.role} onSeen={() => setUnread(0)} />

          <div className="relative" onClick={(e) => e.stopPropagation()}>
            <button
              type="button"
              onClick={() => setAccountOpen((o) => !o)}
              aria-expanded={accountOpen}
              className={cn(
                'group flex h-[40px] items-center gap-2.5 rounded-full border bg-surface-2 p-0.5 sm:h-[44px] sm:py-1 sm:pl-1 sm:pr-3.5',
                'transition-[border-color,transform] duration-150 ease-out active:scale-[.97]',
                accountOpen ? 'border-fill' : 'border-transparent hover:border-line-firm'
              )}
            >
              {/* Green ring, dark letters, and a dot that says "signed in". */}
              <span className="relative grid size-9 shrink-0 place-items-center rounded-full bg-fill text-[12.5px] font-extrabold tracking-[-0.01em] text-on-fill">
                {initials(user.fullName)}
                <span className="absolute bottom-0 right-0 size-[11px] rounded-full border-2 border-surface-2 bg-[#22c55e]" />
              </span>
              <span className="hidden min-w-0 flex-col text-left leading-[1.2] sm:flex">
                <b className="max-w-[160px] truncate text-[13.5px] font-semibold capitalize text-ink">{user.fullName}</b>
                <em className="flex items-center gap-1 text-[11.5px] font-medium not-italic text-ink-muted">
                  <span className="size-[5px] rounded-full bg-fill" />
                  {DESK_LABEL[user.role]}
                </em>
              </span>
              <svg
                viewBox="0 0 16 16"
                aria-hidden="true"
                className={cn(
                  'hidden size-3.5 shrink-0 text-ink-faint transition-transform duration-200 ease-out sm:block',
                  accountOpen && 'rotate-180 text-ink'
                )}
              >
                <path d="M4 6l4 4 4-4" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round" />
              </svg>
            </button>

            {accountOpen && (
              <div
                role="menu"
                className="absolute right-0 top-[calc(100%+8px)] z-30 w-60 origin-top-right animate-pop-in overflow-hidden rounded-[18px] border border-line bg-surface-2 shadow-lg"
              >
                <div className="flex items-center gap-3 border-b border-line px-4 py-3">
                  <span className="grid size-9 shrink-0 place-items-center rounded-full bg-fill text-[13px] font-extrabold text-on-fill">
                    {initials(user.fullName)}
                  </span>
                  <span className="min-w-0">
                    <b className="block truncate text-[13.5px] font-semibold capitalize text-ink">{user.fullName}</b>
                    <span className="block truncate text-[12px] text-ink-muted">{user.phone || user.email}</span>
                    <span className="mt-1 inline-block rounded-full bg-fill/20 px-2 py-px text-[11px] font-semibold text-brand-dark">
                      {DESK_LABEL[user.role]}
                    </span>
                  </span>
                </div>

                <ThemeChoice />
                <SoundChoice />
                <PopChoice />

                <button
                  type="button"
                  role="menuitem"
                  onClick={signOut}
                  className="flex w-full items-center gap-2.5 px-4 py-3 text-left text-[13px] font-medium text-bad transition-colors hover:bg-surface-2"
                >
                  {Icon.logout()} Sign out
                </button>
              </div>
            )}
          </div>
        </div>
        <ScrollProgress sheet={sheet} />
      </header>

      <Offline />
      <SoundAsleep />
      <main className="mx-auto max-w-[1600px] px-4 pb-12 pt-3 lg:px-9">{children}</main>
      <BackToTop sheet={sheet} />
      </div>

      {/* The veil only exists on a phone, where the rail slides over. */}
      {menuOpen && (
        <div
          className="fixed inset-0 z-30 bg-navy-deep/40 backdrop-blur-[1px] lg:hidden"
          onClick={() => setMenuOpen(false)}
        />
      )}
    </div>
  );
}

/**
 * What scrolls: on a big screen the white sheet scrolls inside the black
 * frame; on a phone it is the window. Whichever has moved is the one.
 */
function scroller(sheet) {
  const el = sheet.current;
  if (el && el.scrollHeight > el.clientHeight + 1 && getComputedStyle(el).overflowY !== 'visible') return el;
  return null;
}

/** Follows the scroll without re-rendering: one frame per change, at most. */
function useScroll(sheet, onMove) {
  useEffect(() => {
    let frame = 0;
    const run = () => {
      frame = 0;
      const el = scroller(sheet);
      const top = el ? el.scrollTop : window.scrollY;
      const room = el ? el.scrollHeight - el.clientHeight : document.documentElement.scrollHeight - window.innerHeight;
      onMove(top, room);
    };
    const tick = () => { if (!frame) frame = requestAnimationFrame(run); };
    const el = sheet.current;
    el?.addEventListener('scroll', tick, { passive: true });
    window.addEventListener('scroll', tick, { passive: true });
    window.addEventListener('resize', tick);
    run();
    return () => {
      if (frame) cancelAnimationFrame(frame);
      el?.removeEventListener('scroll', tick);
      window.removeEventListener('scroll', tick);
      window.removeEventListener('resize', tick);
    };
  }, [sheet, onMove]);
}

/** A thin green line under the top bar: how far down the page you are. */
function ScrollProgress({ sheet }) {
  const bar = useRef(null);
  const move = useCallback((top, room) => {
    const b = bar.current;
    if (!b) return;
    b.style.transform = `scaleX(${room > 0 ? Math.min(1, top / room) : 0})`;
    b.style.opacity = top > 4 && room > 0 ? '1' : '0';
    b.parentElement?.setAttribute('data-scrolled', top > 4 ? 'yes' : 'no');
  }, []);
  useScroll(sheet, move);
  return (
    <span
      ref={bar}
      aria-hidden="true"
      className="pointer-events-none absolute inset-x-0 -bottom-px h-[2px] origin-left rounded-full bg-fill opacity-0 transition-opacity duration-200 print:hidden"
      style={{ transform: 'scaleX(0)' }}
    />
  );
}

/** Back to the top, once the page is long enough to need it. */
function BackToTop({ sheet }) {
  const [show, setShow] = useState(false);
  const move = useCallback((top) => setShow((s) => (s === top > 600 ? s : top > 600)), []);
  useScroll(sheet, move);
  const up = () => {
    const smooth = !window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    (scroller(sheet) || window).scrollTo({ top: 0, behavior: smooth ? 'smooth' : 'auto' });
  };
  return (
    <button
      type="button"
      onClick={up}
      aria-label="Back to the top"
      tabIndex={show ? 0 : -1}
      className={cn(
        'fixed bottom-5 right-5 z-30 grid size-11 place-items-center rounded-full bg-fill text-on-fill lg:bottom-7 lg:right-10 print:hidden',
        'transition-[opacity,transform] duration-200 ease-out hover:-translate-y-0.5 active:scale-95',
        show ? 'opacity-100' : 'pointer-events-none translate-y-3 opacity-0'
      )}
    >
      <svg viewBox="0 0 20 20" className="size-5" fill="none" stroke="currentColor" strokeWidth="2.2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
        <path d="M10 16V4M4.5 9.5 10 4l5.5 5.5" />
      </svg>
    </button>
  );
}

/**
 * The bell, and what is behind it.
 *
 * A separate page for "three things happened" is a page too many: you
 * glance, you see, you carry on. So the bell opens a panel in place and
 * the list is read where you are standing.
 *
 * The list is only fetched when the panel opens. A badge that polls is
 * cheap; forty rows of text pulled down every twenty seconds for a
 * panel nobody has opened is not.
 *
 * Opening it marks everything read, because opening it is what reading
 * means. The pip clears immediately rather than after the round trip —
 * if the call fails the next poll puts it back, and in the meantime the
 * screen has told the truth about what the person just did.
 */
function Alerts({ unread, role, onSeen }) {
  const [open, setOpen] = useState(false);
  const [rows, setRows] = useState(null);
  const [failed, setFailed] = useState(false);

  const openPanel = async () => {
    setOpen(true);
    setFailed(false);
    try {
      const r = await api(ALERTS);
      setRows(list(r.notifications));
      if (list(r.notifications).some((n) => !n.read)) {
        onSeen();
        api('/api/notifications/read-all', { method: 'POST' }).catch(() => {});
      }
    } catch {
      setFailed(true);
    }
  };

  // Clicking anywhere else, or pressing Escape, closes it — the two
  // things every menu on every other site does.
  useEffect(() => {
    if (!open) return;
    const away = () => setOpen(false);
    const key = (e) => { if (e.key === 'Escape') setOpen(false); };
    window.addEventListener('click', away);
    window.addEventListener('keydown', key);
    return () => {
      window.removeEventListener('click', away);
      window.removeEventListener('keydown', key);
    };
  }, [open]);

  return (
    <div className="relative" onClick={(e) => e.stopPropagation()}>
      <IconButton
        className="size-[40px] rounded-full bg-surface-2 hover:border-line-firm hover:bg-surface-2 sm:size-[44px]"
        onClick={() => (open ? setOpen(false) : openPanel())}
        aria-expanded={open}
        aria-haspopup="true"
        aria-label={unread ? `Alerts, ${unread} unread` : 'Alerts'}
      >
        {/* Keyed on the count, so the bell rings once each time it rises. */}
        <span key={unread} className={cn('grid place-items-center', unread > 0 && 'origin-top animate-bell')}>
          {Icon.bell()}
        </span>
        {unread > 0 && (
          <>
            <span aria-hidden="true" className="pointer-events-none absolute -right-1 -top-1 size-[18px] animate-ping rounded-full bg-fill/60 [animation-duration:1.8s]" />
            <b
              aria-hidden="true"
              className="tnum absolute -right-1 -top-1 grid h-[18px] min-w-[18px] place-items-center rounded-full border-2 border-surface-2 bg-fill px-1 text-[11px] font-bold text-on-fill"
            >
              {unread}
            </b>
          </>
        )}
      </IconButton>

      {open && (
        <div
          role="dialog"
          aria-label="Alerts"
          className="absolute right-0 top-[calc(100%+8px)] z-30 w-[440px] max-w-[calc(100vw-28px)] origin-top-right animate-pop-in overflow-hidden rounded-lg border border-line bg-surface shadow-lg"
        >
          <div className="flex items-center justify-between border-b border-line bg-surface-2 py-3 pl-4 pr-2.5">
            <div>
              <b className="font-display text-[13.5px] font-bold text-ink">Alerts</b>
              <span className="ml-2 text-[12.5px] text-ink-faint">
                {rows === null ? '' : rows.length === 0 ? 'nothing new' : `last ${Math.min(rows.length, SHOWN)}`}
              </span>
            </div>
            <IconButton className="size-[30px]" onClick={() => setOpen(false)} aria-label="Close">
              {Icon.close()}
            </IconButton>
          </div>

          <div className="max-h-[min(70vh,560px)] overflow-y-auto">
            {rows === null && !failed && (
              <div className="space-y-2.5 px-4 py-4">
                <div className="h-3 animate-shimmer rounded bg-surface-sunk" />
                <div className="h-3 w-[72%] animate-shimmer rounded bg-surface-sunk" />
                <div className="h-3 w-[54%] animate-shimmer rounded bg-surface-sunk" />
              </div>
            )}

            {failed && (
              <p className="px-4 py-8 text-center">
                <b className="block text-[13.5px] font-semibold text-ink">Could not reach the shop.</b>
                <span className="mt-1.5 block text-[12.5px] leading-relaxed text-ink-muted">
                  The alerts are still there. Try again in a moment.
                </span>
              </p>
            )}

            {rows !== null && rows.length === 0 && (
              <p className="px-4 py-8 text-center">
                <b className="block text-[13.5px] font-semibold text-ink">Nothing to catch up on.</b>
                <span className="mt-1.5 block text-[12.5px] leading-relaxed text-ink-muted">
                  When an order moves between desks, it shows up here.
                </span>
              </p>
            )}

            {rows !== null && rows.length > 0 &&
              groupByDay(rows.slice(0, SHOWN)).map(([day, items], g) => (
                <section key={day}>
                  <p className="sticky top-0 z-[1] border-y border-line bg-surface-2/90 px-4 py-1.5 font-display text-[11.5px] font-bold uppercase tracking-[.07em] text-ink-faint backdrop-blur">
                    {day}
                  </p>
                  {items.map((n, i) => (
                    <div key={n.id} className={cn('animate-rise-in border-b border-line px-4 py-3.5', !n.read && 'shadow-[inset_4px_0_0_rgb(var(--brand))]')} style={{ animationDelay: `${Math.min(g * 3 + i, 8) * 30}ms` }}>
                      <AlertRow n={n} role={role} onOpen={() => setOpen(false)} />
                    </div>
                  ))}
                </section>
              ))}
          </div>

          <div className="border-t border-line bg-surface-2 px-4 py-2.5 text-center">
            <Button asChild variant="ghost" size="sm">
              <Link href="/notifications" onClick={() => setOpen(false)}>See everything</Link>
            </Button>
          </div>
        </div>
      )}
    </div>
  );
}

/** How many of the most recent alerts the panel shows. */
const SHOWN = 15;

/**
 * "Today", "Yesterday", then the day, then the date.
 *
 * Fifteen lines of timestamps is a wall. Grouped under the day they
 * happened, the same fifteen read as "this morning" and "last night",
 * which is how people actually ask about them.
 */
export function groupByDay(rows) {
  const out = [];
  for (const n of rows) {
    const label = dayLabel(n.created_at);
    const last = out[out.length - 1];
    if (last && last[0] === label) last[1].push(n);
    else out.push([label, [n]]);
  }
  return out;
}

function dayLabel(stamp) {
  const d = asDate(stamp);
  if (!d) return 'Earlier';

  const midnight = (x) => new Date(x.getFullYear(), x.getMonth(), x.getDate()).getTime();
  const days = Math.round((midnight(new Date()) - midnight(d)) / 86400000);

  if (days <= 0) return 'Today';
  if (days === 1) return 'Yesterday';
  if (days < 7) return d.toLocaleDateString('en-GB', { weekday: 'long' });
  return d.toLocaleDateString('en-GB', { day: 'numeric', month: 'long' });
}

/** The API sends times in UTC without saying so. */
function asDate(stamp) {
  if (!stamp) return null;
  const s = String(stamp);
  const d = new Date(s.replace(' ', 'T') + (s.endsWith('Z') ? '' : 'Z'));
  return Number.isNaN(d.getTime()) ? null : d;
}

function initials(name) {
  const parts = String(name || '').trim().split(/\s+/).filter(Boolean);
  if (!parts.length) return '?';
  return (parts[0][0] + (parts[1]?.[0] || '')).toUpperCase();
}

/**
 * Lost the connection? Say so, once, at the top — before somebody
 * presses Confirm on a payment and wonders why nothing happened.
 *
 * The browser's own online/offline signal: it knows when the Wi-Fi or
 * the mobile data has dropped. It cannot know when the shop's server
 * is down; that is what each screen's own error message is for.
 */
function Offline() {
  const [down, setDown] = useState(false);
  const [back, setBack] = useState(false);

  useEffect(() => {
    if (typeof navigator === 'undefined') return undefined;
    setDown(navigator.onLine === false);
    let t;
    const off = () => { setDown(true); setBack(false); };
    const on = () => {
      setDown(false);
      setBack(true);
      clearTimeout(t);
      t = setTimeout(() => setBack(false), 4000);
    };
    window.addEventListener('offline', off);
    window.addEventListener('online', on);
    return () => {
      window.removeEventListener('offline', off);
      window.removeEventListener('online', on);
      clearTimeout(t);
    };
  }, []);

  if (!down && !back) return null;
  return (
    <div
      role="status"
      className={cn(
        'sticky top-14 z-20 px-4 py-2.5 text-center text-[12.5px] font-medium lg:px-8',
        down ? 'bg-warn-bg text-warn' : 'bg-ok-bg text-ok'
      )}
    >
      {down
        ? 'You are offline. Nothing you do now will save. It will work again once the internet is back.'
        : 'Back online.'}
    </div>
  );
}

/** One row of the menu. The everyday ones are bigger. */
function NavLink({ item, on, big }) {
  return (
    <Link
      href={item.href}
      aria-current={on ? 'page' : undefined}
      className={cn(
        'relative mb-1.5 flex items-center gap-3.5 rounded-full px-4 font-display transition-[background-color,color,transform] duration-150 ease-out active:scale-[.98]',
        big ? 'py-[11px] text-[14px] [&_svg]:size-[17px]' : 'py-[8px] text-[13px] [&_svg]:size-[15px]',
        on
          // On a big screen the open row runs into the page, joined by two
          // curved corners, as if the page reached out to it.
          ? 'bg-white font-semibold text-[#141412] lg:rounded-r-none lg:bg-bg lg:text-ink lg:active:scale-100'
          : 'font-medium text-white/70 hover:bg-white/[.07] hover:text-white'
      )}
    >
      {on && (
        <>
          <span aria-hidden="true" className="pointer-events-none absolute -top-5 right-0 hidden size-5 bg-[radial-gradient(circle_at_0_0,transparent_19.5px,rgb(var(--bg))_20px)] lg:block" />
          <span aria-hidden="true" className="pointer-events-none absolute -bottom-5 right-0 hidden size-5 bg-[radial-gradient(circle_at_0_100%,transparent_19.5px,rgb(var(--bg))_20px)] lg:block" />
        </>
      )}
      <span className={cn('shrink-0', on ? 'text-[#3f7a12] lg:text-brand' : 'text-white/55')}>{Icon[item.icon]?.()}</span>
      {item.label}
    </Link>
  );
}

/**
 * A browser keeps a page quiet until it is clicked once. Until then this
 * line says so; any click anywhere turns the sound on and it goes away.
 */
function SoundAsleep() {
  const [asleep, setAsleep] = useState(false);
  useEffect(() => {
    // A moment's wait: a page that may play says so at once.
    const read = () => setAsleep(soundOn() && !soundReady());
    let stop = () => {};
    const t = setTimeout(() => { stop = onSoundReady(read); }, 800);
    return () => { clearTimeout(t); stop(); };
  }, []);
  if (!asleep) return null;
  return (
    <div className="px-4 pt-2 lg:px-9 print:hidden">
      <button
        type="button"
        className="flex w-full items-center justify-between gap-3 rounded-2xl bg-warn-bg px-4 py-3 text-left text-[14px] font-semibold text-warn transition-transform duration-150 ease-out active:scale-[.99]"
      >
        <span>The alert sound is asleep.</span>
        <span className="shrink-0 rounded-full bg-warn px-3.5 py-1.5 text-[13px] text-white">Turn on sound</span>
      </button>
    </div>
  );
}

/** Sounds on or off, kept on this computer. Turning them on plays one. */
function SoundChoice() {
  const [on, setOn] = useState(true);
  useEffect(() => { setOn(soundOn()); }, []);
  const flip = () => {
    const next = !on;
    setSound(next);
    setOn(next);
    if (next) play('alert');
  };
  return (
    <button
      type="button"
      role="menuitemcheckbox"
      aria-checked={on}
      onClick={flip}
      className="flex w-full items-center justify-between gap-2.5 border-b border-line px-4 py-3 text-left text-[13px] font-medium text-ink transition-colors hover:bg-surface"
    >
      <span>Sounds</span>
      <span
        aria-hidden="true"
        className={cn('relative h-5 w-9 rounded-full transition-colors duration-200', on ? 'bg-fill' : 'bg-line-firm')}
      >
        <span
          className={cn(
            'absolute top-0.5 size-4 rounded-full bg-white transition-transform duration-200 ease-out',
            on ? 'translate-x-[18px]' : 'translate-x-0.5'
          )}
        />
      </span>
    </button>
  );
}

/**
 * Alerts on the computer: a box in the corner of the screen for each new
 * order or payment. The browser asks once; if it was blocked, the line
 * says where to allow it.
 */
function PopChoice() {
  const [state, setState] = useState('off');
  const read = () => setState(!canPop() ? 'none' : popOn() ? 'on' : Notification.permission === 'denied' ? 'blocked' : 'off');
  useEffect(read, []);
  if (state === 'none') return null;
  const turnOn = async (e) => {
    e.stopPropagation();
    if (state === 'on') { pop('Computer alerts are on', 'New orders and payments show here.'); return; }
    await askPop();
    read();
    if (popOn()) optInWebPush();
    if (popOn()) pop('Computer alerts are on', 'New orders and payments show here.');
  };
  return (
    <button
      type="button"
      role="menuitem"
      onClick={turnOn}
      className="flex w-full items-center justify-between gap-2.5 border-b border-line px-4 py-3 text-left text-[13px] font-medium text-ink transition-colors hover:bg-surface"
    >
      <span>Computer alerts</span>
      <span className={cn('text-[12px] font-semibold', state === 'on' ? 'text-ok' : state === 'blocked' ? 'text-bad' : 'text-brand')}>
        {state === 'on' ? 'On' : state === 'blocked' ? 'Blocked: allow in the browser' : 'Turn on'}
      </span>
    </button>
  );
}

