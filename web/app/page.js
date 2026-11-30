'use client';
import { ThemeToggle } from '@/components/Theme';
import { list } from '@/lib/format';
import { Alert, Button, Checkbox, Input, Spinner } from '@/components/ui';
import { Icon } from '@/components/icons';
import { useCallback, useEffect, useRef, useState } from 'react';
import { useRouter } from 'next/navigation';
import { api, setSession, getUser, clearSession } from '@/lib/api';
import { HOME } from '@/lib/roles';

/**
 * Signing in.
 *
 * Split screen: the shop on the left, the form on the right. The left
 * half is not decoration — it carries the three numbers that say the
 * system is alive and reachable, pulled from the only two endpoints
 * that need no account. If the API is down, that panel says so before
 * anybody types a password and wonders why it was rejected.
 *
 * Two ways in, because a worker who has forgotten a password at seven
 * in the morning should not have to find the manager:
 *
 *   • phone or email, plus password
 *   • a six-digit code by SMS, to the number on the account
 *
 * Both end in the same place. The API decides which desk the person
 * belongs to; this page only knows where each desk lives.
 */
export default function LoginPage() {
  const router = useRouter();
  const firstField = useRef(null);

  const [mode, setMode] = useState('password'); // 'password' | 'code'
  const [identifier, setIdentifier] = useState('');
  const [password, setPassword] = useState('');
  const [showPassword, setShowPassword] = useState(false);
  const [remember, setRemember] = useState(true);

  const [phone, setPhone] = useState('');
  const [code, setCode] = useState('');
  const [codeSent, setCodeSent] = useState(false);
  const [devCode, setDevCode] = useState('');

  const [shop, setShop] = useState(null);
  const [slide, setSlide] = useState(0);
  const [reachable, setReachable] = useState(null);
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);
  const [note, setNote] = useState('');
  const [forgot, setForgot] = useState(false);

  // Sent here because a session ran out? Say so, instead of the person
  // wondering why the screen they were on has gone.
  useEffect(() => {
    if (typeof window === 'undefined') return;
    if (new URLSearchParams(window.location.search).get('ended')) {
      setNote('Your session has ended. Sign in again to carry on.');
      window.history.replaceState(null, '', '/');
    }
  }, []);

  // ── Already signed in? ──────────────────────────────────────────────
  useEffect(() => {
    const u = getUser();
    if (!u) { firstField.current?.focus(); return; }
    if (!HOME[u.role]) { clearSession(); return; }
    router.replace(HOME[u.role]);
  }, [router]);

  // ── Is the shop there? ──────────────────────────────────────────────
  useEffect(() => {
    let alive = true;
    (async () => {
      try {
        // One small request. The counts used to come from downloading
        // the whole product list — every name, price and picture — to
        // draw two numbers on a page whose job is to take a password.
        const health = await api('/api/health');
        if (!alive) return;
        let counts = { products: health.products, inStock: health.inStock };
        // A site still on the older plugin has no counts on /health.
        if (typeof counts.products !== 'number') {
          const products = list((await api('/api/products')).products);
          counts = { products: products.length, inStock: products.filter((x) => x.stock_available > 0).length };
        }
        if (!alive) return;
        setShop({ name: health.shop, currency: health.currency, ...counts });
        setReachable(true);
      } catch {
        if (alive) setReachable(false);
      }
    })();
    return () => { alive = false; };
  }, []);


  // The panel's line changes every seven seconds. Slow on purpose: a
  // login screen is looked at for ten seconds and anything livelier
  // than this is a distraction while somebody types a password. It
  // stops entirely for anyone who has asked their machine for less
  // motion, and clicking a dot takes over from it.
  useEffect(() => {
    if (typeof window === 'undefined') return;
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
    const t = setInterval(() => setSlide((n) => (n + 1) % SLIDES.length), 7000);
    return () => clearInterval(t);
  }, []);

  const land = useCallback((r) => {
    if (!HOME[r.user.role]) {
      // Say where to go, not just "no". A store manager hired a minute
      // ago has the right password and needs to hear it is the phone app.
      throw new Error(
        r.user.role === 'store'
          ? 'Store Manager accounts sign in on the Al Hadeed phone app, not here. Use the same number and password there.'
          : r.user.role === 'customer'
            ? 'This is a customer account. Customers order on the Al Hadeed phone app.'
            : 'This account has no desk on the staff panel.'
      );
    }
    setSession(r.token, r.user, { remember });
    router.replace(HOME[r.user.role]);
  }, [remember, router]);

  async function signInWithPassword(e) {
    e.preventDefault();
    setError(''); setBusy(true);
    try {
      land(await api('/api/auth/staff/login', {
        method: 'POST',
        body: { identifier: identifier.trim(), password },
      }));
    } catch (err) {
      setError(err.message);
      setBusy(false);
      setPassword('');   // never leave a wrong password sitting there
    }
  }

  async function requestCode(e) {
    e.preventDefault();
    setError(''); setBusy(true);
    try {
      const r = await api('/api/auth/otp/request', { method: 'POST', body: { phone: phone.trim() } });
      setCodeSent(true);
      setDevCode(r.devCode || '');
      setBusy(false);
    } catch (err) { setError(err.message); setBusy(false); }
  }

  async function signInWithCode(e) {
    e.preventDefault();
    setError(''); setBusy(true);
    try {
      land(await api('/api/auth/otp/verify', {
        method: 'POST',
        body: { phone: phone.trim(), code: code.trim() },
      }));
    } catch (err) { setError(err.message); setBusy(false); setCode(''); }
  }

  const label = 'mb-2 block text-[14px] font-semibold text-ink';
  const box =
    'h-[52px] rounded-xl border-line bg-surface text-[16px] sm:text-[16px] shadow-none ' +
    'hover:border-line-firm focus:border-brand focus:ring-4 focus:ring-brand/15';

  return (
    <div className="flex min-h-dvh bg-surface lg:p-3">
      {/* ── The form ─────────────────────────────────────────────── */}
      <main className="relative flex flex-1 flex-col px-5 py-6 sm:px-10">
        <header className="flex items-center justify-between">
          <div className="flex items-center gap-2.5">
            <span className="grid size-10 place-items-center rounded-xl bg-fill text-[13px] font-extrabold text-on-fill">
              AH
            </span>
            <span className="font-display text-[22px] font-black tracking-[-.02em] text-ink">Al Hadeed</span>
          </div>
          <ThemeToggle />
        </header>

        <div className="mx-auto flex w-full max-w-[400px] flex-1 flex-col justify-center py-10">
          <h1 className="font-display text-[34px] font-black leading-[1.1] tracking-[-.03em] text-ink sm:text-[40px]">
            Sign in
          </h1>
          <p className="mt-2 text-[16px] text-ink-muted">
            {reachable === false ? 'The shop cannot be reached just now.' : 'Staff panel. Welcome back.'}
          </p>

          {/* One control, two ways in. */}
          <div role="tablist" aria-label="How to sign in" className="mt-8 grid grid-cols-2 rounded-xl bg-surface-sunk p-1">
            {[
              ['password', 'Password', Icon.key()],
              ['code', 'SMS code', Icon.phone()],
            ].map(([key, text, icon]) => (
              <button
                key={key}
                type="button"
                role="tab"
                aria-selected={mode === key}
                onClick={() => {
                  setMode(key);
                  setError('');
                  if (key === 'code') { setForgot(false); setNote(''); }
                }}
                className={[
                  'flex h-11 items-center justify-center gap-2 rounded-lg text-[15px] font-semibold',
                  'transition-[background-color,color,box-shadow] duration-150 ease-out [&_svg]:size-[18px]',
                  mode === key
                    ? 'bg-surface text-ink shadow-[0_1px_2px_rgba(16,24,40,.08)] ring-1 ring-line'
                    : 'text-ink-muted hover:text-ink',
                ].join(' ')}
              >
                {icon}
                {text}
              </button>
            ))}
          </div>

          <div aria-live="polite" className="mt-6 empty:hidden">
            {note && !error && <Alert kind="ok">{note}</Alert>}
            {forgot && mode === 'code' && !error && (
              <p className="mb-4 rounded-xl bg-surface-2 px-4 py-3 text-[14px] leading-relaxed text-ink-2">
                Sign in with a code sent to your phone. Then ask the manager for a new password.
              </p>
            )}
            {error && <Alert>{error}</Alert>}
            {reachable === false && !error && (
              <Alert>Can&rsquo;t reach the shop. Check the connection, then try again.</Alert>
            )}
          </div>

          {mode === 'password' ? (
            <form onSubmit={signInWithPassword} noValidate className="mt-6 space-y-5">
              <div>
                <label htmlFor="identifier" className={label}>Phone number</label>
                <Input
                  id="identifier"
                  ref={firstField}
                  value={identifier}
                  onChange={(e) => setIdentifier(e.target.value)}
                  placeholder="0772 123 456"
                  autoComplete="username"
                  autoCapitalize="none"
                  spellCheck="false"
                  enterKeyHint="next"
                  className={box}
                  required
                />
              </div>

              <div>
                <div className="mb-2 flex items-center justify-between">
                  <label htmlFor="password" className="text-[14px] font-semibold text-ink">Password</label>
                  <button
                    type="button"
                    onClick={() => { setMode('code'); setForgot(true); setError(''); setNote(''); }}
                    className="text-[14px] font-semibold text-brand-dark hover:underline"
                  >
                    Forgot?
                  </button>
                </div>
                <div className="relative">
                  <Input
                    id="password"
                    type={showPassword ? 'text' : 'password'}
                    value={password}
                    onChange={(e) => setPassword(e.target.value)}
                    placeholder="Your password"
                    autoComplete="current-password"
                    enterKeyHint="go"
                    className={box + ' pr-12'}
                    required
                  />
                  <button
                    type="button"
                    onClick={() => setShowPassword((s) => !s)}
                    aria-label={showPassword ? 'Hide password' : 'Show password'}
                    aria-pressed={showPassword}
                    tabIndex={-1}
                    className="absolute inset-y-0 right-0 grid w-12 place-items-center text-ink-muted hover:text-ink [&_svg]:size-5"
                  >
                    {showPassword ? Icon.eyeOff() : Icon.eye()}
                  </button>
                </div>
              </div>

              <Checkbox label="Keep me signed in" checked={remember} onChange={(e) => setRemember(e.target.checked)} />

              <Button
                size="lg"
                block
                className="h-[52px] rounded-xl text-[16px] font-bold"
                disabled={busy || !identifier.trim() || !password}
              >
                {busy && <Spinner />}
                {busy ? 'Signing in…' : 'Sign in'}
              </Button>
            </form>
          ) : (
            <form onSubmit={codeSent ? signInWithCode : requestCode} noValidate className="mt-6 space-y-5">
              <div>
                <label htmlFor="phone" className={label}>Phone number</label>
                <Input
                  id="phone"
                  value={phone}
                  onChange={(e) => setPhone(e.target.value)}
                  placeholder="0772 123 456"
                  inputMode="tel"
                  autoComplete="tel"
                  disabled={codeSent}
                  enterKeyHint="go"
                  className={box}
                  required
                />
              </div>

              {codeSent && (
                <div>
                  <label htmlFor="code" className={label}>Code from the SMS</label>
                  <Input
                    id="code"
                    value={code}
                    onChange={(e) => setCode(e.target.value.replace(/\D/g, '').slice(0, 6))}
                    inputMode="numeric"
                    autoComplete="one-time-code"
                    maxLength={6}
                    autoFocus
                    required
                    className={box + ' tnum text-center text-[24px] font-bold tracking-[.4em]'}
                  />
                  <p className="mt-2 text-[13.5px] text-ink-muted">
                    {devCode ? `Test mode: your code is ${devCode}` : '6 numbers. Check your messages.'}
                  </p>
                </div>
              )}

              <Button
                size="lg"
                block
                className="h-[52px] rounded-xl text-[16px] font-bold"
                disabled={busy || (codeSent ? code.length !== 6 : phone.trim().length < 9)}
              >
                {busy && <Spinner />}
                {busy ? 'Please wait…' : codeSent ? 'Sign in' : 'Send me a code'}
              </Button>

              {codeSent && (
                <Button
                  type="button"
                  variant="ghost"
                  block
                  onClick={() => { setCodeSent(false); setCode(''); setDevCode(''); setError(''); }}
                >
                  Use a different number
                </Button>
              )}
            </form>
          )}

          <p className="mt-8 text-center text-[14px] text-ink-muted">
            No account? <span className="font-semibold text-ink-2">Ask the manager.</span>
          </p>
        </div>

        <footer className="text-center text-[12.5px] text-ink-faint">© {new Date().getFullYear()} Al Hadeed Hardware</footer>
      </main>

      {/* ── The shop: an inset, rounded panel ───────────────────── */}
      <aside className="relative hidden w-[46%] max-w-[720px] overflow-hidden rounded-[28px] bg-gradient-to-br from-[rgb(var(--panel-from))] to-[rgb(var(--panel-to))] p-10 text-white lg:flex lg:flex-col lg:items-center lg:justify-center xl:p-14">
        <div className="relative w-full max-w-[440px]">
          <OrderFlowArt />

          <h2 className="mt-12 text-center font-display text-[28px] font-black leading-[1.15] tracking-[-.02em]">
            {SLIDES[slide].title}
          </h2>
          <p className="mx-auto mt-3 max-w-sm text-center text-[15px] leading-relaxed text-white/65">
            {SLIDES[slide].line}
          </p>

          <div className="mt-8 flex items-center justify-center gap-2">
            {SLIDES.map((s, i) => (
              <button
                key={s.title}
                type="button"
                onClick={() => setSlide(i)}
                aria-label={s.title}
                aria-current={i === slide}
                className={[
                  'h-1.5 rounded-full transition-all duration-300 ease-out',
                  i === slide ? 'w-6 bg-brand' : 'w-1.5 bg-white/25 hover:bg-white/40',
                ].join(' ')}
              />
            ))}
          </div>

          <div className="mt-11 flex items-stretch justify-center divide-x divide-white/10 border-t border-white/10 pt-7">
            <Figure value={shop?.products} label="Products" first />
            <Figure value={shop?.inStock} label="In stock" />
            <Figure value={shop?.currency ?? 'UGX'} label="Currency" />
          </div>
        </div>
      </aside>
    </div>
  );
}

/* ── Pieces ───────────────────────────────────────────────────────── */

const SLIDES = [
  {
    title: 'Every order, end to end.',
    line: 'From the customer’s phone to Accounts, then the store. Nobody writes a slip.',
  },
  {
    title: 'The till adds itself up.',
    line: 'Every payment lands in the cash book as it is taken, so the end of the day is a glance, not an evening.',
  },
  {
    title: 'Nothing leaves unrecorded.',
    line: 'Stock comes off the shelf when the goods do, and every move has a name and a time against it.',
  },
];


/**
 * The picture on the dark panel.
 *
 * Not a stock illustration of people pointing at a laptop: it is the
 * four desks an order actually passes through, drawn as the cards they
 * are on the screens behind this one. Somebody signing in for the
 * first time can read what the system does off it.
 */
function OrderFlowArt() {
  const desks = [
    ['Customer', 'orders on the app', 'AH-204'],
    ['Accounts', 'takes the money, approves', 'UGX 185,000'],
    ['Store', 'releases the goods', 'Collected'],
  ];

  return (
    <div className="relative mx-auto w-full max-w-[380px]" aria-hidden="true">
      <ul className="relative space-y-2.5">
        {desks.map(([who, what, badge], i) => (
          <li
            key={who}
            className={[
              'flex items-center gap-3 rounded-xl border border-white/10 bg-white/[.06] px-3.5 py-3 backdrop-blur-sm',
              // A gentle stagger, so it reads as a sequence rather than a stack.
              i === 1 ? 'ml-6' : i === 2 ? 'ml-12' : i === 3 ? 'ml-[72px]' : '',
            ].join(' ')}
          >
            <span
              className={[
                'tnum grid size-7 shrink-0 place-items-center rounded-lg text-[13.5px] font-extrabold',
                i === 0 ? 'bg-fill text-on-fill' : 'bg-white/12 text-white/70',
              ].join(' ')}
            >
              {i + 1}
            </span>
            <span className="min-w-0 flex-1">
              <b className="block text-[14px] font-semibold leading-tight">{who}</b>
              <em className="block text-[13.5px] not-italic text-white/50">{what}</em>
            </span>
            <span className="tnum shrink-0 rounded-md bg-white/10 px-2 py-1 text-[13px] font-semibold text-white/75">
              {badge}
            </span>
          </li>
        ))}
      </ul>
    </div>
  );
}

/** One figure on the brand panel: the number, then what it counts. */
function Figure({ value, label, first }) {
  const known = value !== undefined && value !== null;
  return (
    <div className={first ? 'pr-6' : 'px-4'}>
      <strong
        className={[
          'tnum block min-h-[22px] text-center font-display text-[22px] font-extrabold leading-none',
          'transition-opacity duration-200 ease-out',
          known ? 'opacity-100' : 'opacity-0',
        ].join(' ')}
      >
        {known ? String(value) : ' '}
      </strong>
      <span className="mt-1.5 block text-center text-[13.5px] text-white/50">{label}</span>
    </div>
  );
}
