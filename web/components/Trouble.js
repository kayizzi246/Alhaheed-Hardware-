'use client';

/**
 * Every page that says something went wrong: no such page, a screen that
 * broke, files that did not arrive, no internet.
 *
 * It carries its own styles and uses nothing but plain elements, because
 * the stylesheet or the component set may be the very thing that failed.
 * Green in both themes, the same as the loading screen.
 *
 * When files of the panel did not arrive (it was being updated, or the
 * line dropped) it opens the page again by itself, twice at most, and
 * only then asks for help. See lib/again.js.
 */

import { useEffect, useState } from 'react';
import { MARK_PATH } from '@/components/Mark';

const CSS = `
.tb{box-sizing:border-box;display:flex;flex-direction:column;align-items:center;justify-content:center;min-height:100vh;min-height:100dvh;padding:32px 20px;background:#92d050;color:#151916;text-align:center;font-family:var(--font-main),system-ui,-apple-system,'Segoe UI',Roboto,sans-serif;line-height:1.5}
.tb *{box-sizing:border-box}
.tb-in{min-height:min(640px,72vh);border-radius:16px}
.tb-pic{width:min(320px,82vw);height:auto;display:block}
.tb h1{margin:22px 0 0;font-family:var(--font-head),var(--font-main),system-ui,sans-serif;font-size:clamp(28px,4.2vw,36px);line-height:1.12;letter-spacing:-.025em;font-weight:600;text-wrap:balance}
.tb-say{margin:12px 0 0;max-width:34ch;font-size:16px;color:#2b322d}
.tb-do{display:flex;flex-wrap:wrap;justify-content:center;gap:10px;margin-top:26px}
.tb-do a,.tb-do button{display:inline-flex;align-items:center;justify-content:center;min-height:48px;padding:0 24px;border-radius:10px;border:1.5px solid #151916;background:transparent;color:#151916;font-family:inherit;font-size:16px;font-weight:600;line-height:1;text-decoration:none;cursor:pointer;transition:transform 120ms ease-out,background-color 150ms ease}
.tb-do a:hover,.tb-do button:hover{background:rgb(255 255 255/.35)}
.tb-do a:active,.tb-do button:active{transform:scale(.97)}
.tb-do .tb-go,.tb-do .tb-go:hover{border:0;background:#fff;color:#151916}
.tb a:focus-visible,.tb button:focus-visible,.tb summary:focus-visible{outline:3px solid #151916;outline-offset:3px}
.tb-bar{width:min(256px,70vw);height:4px;margin-top:28px;border-radius:4px;overflow:hidden;background:rgb(255 255 255/.55)}
.tb-bar i{display:block;width:40%;height:100%;border-radius:4px;background:#151916;animation:tb-run 1.1s cubic-bezier(.77,0,.175,1) infinite alternate}
.tb-more{margin-top:30px;max-width:min(520px,86vw);font-size:14px;color:#2b322d}
.tb-more summary{cursor:pointer;padding:6px}
.tb-more code{display:block;margin-top:8px;padding:12px 14px;border-radius:10px;background:rgb(255 255 255/.5);color:#151916;font-size:13px;text-align:left;overflow-wrap:anywhere}
.tb-turn{animation:tb-turn 1.8s cubic-bezier(.77,0,.175,1) infinite alternate}
.tb-disc{transform-origin:160px 100px;animation:tb-disc 5s linear infinite}
.tb-gone{animation:tb-gone 1.6s ease-in-out infinite alternate}
.tb-near{animation:tb-near 1.3s cubic-bezier(.77,0,.175,1) infinite alternate}
@keyframes tb-run{from{transform:translateX(0)}to{transform:translateX(150%)}}
@keyframes tb-turn{from{transform:rotate(-78deg)}to{transform:rotate(-38deg)}}
@keyframes tb-disc{to{transform:rotate(360deg)}}
@keyframes tb-gone{from{opacity:1}to{opacity:.45}}
@keyframes tb-near{from{transform:none}to{transform:translateX(9px)}}
@media (prefers-reduced-motion:reduce){.tb *{animation:none!important}.tb-turn{transform:rotate(-60deg)}.tb-bar i{width:100%}}
`;

// An open spanner; its jaw holds the nut below exactly.
const SPANNER = 'M151 88v58a9 9 0 0 0 18 0V88a22 22 0 0 0 7-38v17l-16 9-16-9V50a22 22 0 0 0 7 38Z';
const GREEN = '#ffffff';
const STEEL = '#3a423d';
const DIM = '#7ab53c';

const PICTURE = {
  // The tool board in the shop, with one tool not on its hook.
  missing: (
    <>
      <rect x="20" y="22" width="280" height="156" rx="16" fill="#a9dc74" />
      {[...Array(6)].flatMap((_, y) => [...Array(12)].map((__, x) => (
        <circle key={`${x}-${y}`} cx={39 + x * 22} cy={42 + y * 23.5} r="2" fill={DIM} />
      )))}
      <rect x="69" y="66" width="12" height="88" rx="6" fill="#e8a24a" />
      <path d="M50 52h40a6 6 0 0 1 6 6v10a6 6 0 0 1-6 6H62c-8 0-12-4-18-4V58c0-4 2-6 6-6Z" fill={STEEL} />
      <path className="tb-gone" d={SPANNER} fill="none" stroke={GREEN} strokeWidth="3" strokeDasharray="7 6" strokeLinecap="round" />
      <rect x="236" y="48" width="22" height="50" rx="9" fill="#ffffff" />
      <path d="M244 98h6v44l3 5v9h-12v-9l3-5V98Z" fill={STEEL} />
    </>
  ),
  // A spanner working on a loose nut.
  broken: (
    <g transform="translate(104 66) scale(1.35)">
      <g className="tb-turn">
        <g transform="translate(-160 -57)">
          <path d={SPANNER} fill={STEEL} />
          <path d="M160 39.5 175.2 48.3v17.4L160 74.5l-15.2-8.8V48.3Z" fill={GREEN} />
          <circle cx="160" cy="57" r="7.5" fill="#151916" />
        </g>
      </g>
    </g>
  ),
  // A plug that has come out of its socket.
  offline: (
    <>
      <path d="M0 148c44 0 30-48 62-48" fill="none" stroke={DIM} strokeWidth="9" strokeLinecap="round" />
      <path d="M320 52c-44 0-30 48-62 48" fill="none" stroke={DIM} strokeWidth="9" strokeLinecap="round" />
      <g className="tb-near">
        <path d="M60 86h18V74a8 8 0 0 1 8-8h30v68H86a8 8 0 0 1-8-8v-12H60a6 6 0 0 1-6-6V92a6 6 0 0 1 6-6Z" fill={STEEL} />
        <rect x="116" y="80" width="22" height="9" rx="3" fill="#151916" />
        <rect x="116" y="111" width="22" height="9" rx="3" fill="#151916" />
      </g>
      <path d="M260 86h-18V74a8 8 0 0 0-8-8h-34v68h34a8 8 0 0 0 8-8v-12h18a6 6 0 0 0 6-6V92a6 6 0 0 0-6-6Z" fill={GREEN} />
      <rect x="200" y="80" width="22" height="9" rx="3" fill="#151916" />
      <rect x="200" y="111" width="22" height="9" rx="3" fill="#151916" />
    </>
  ),
  // The mark on its turning disc, as on the loading screen.
  again: (
    <>
      <defs>
        <linearGradient id="tb-run-of-green"><stop offset="0" stopColor="#ffffff" /><stop offset="1" stopColor={GREEN} /></linearGradient>
      </defs>
      <circle className="tb-disc" cx="160" cy="100" r="70" fill="url(#tb-run-of-green)" />
      <path transform="translate(85.6 30) scale(2.1875)" d={MARK_PATH} fill="#151916" />
    </>
  ),
};

const WORDS = {
  missing: ['Page not found', 'The link is old or wrong.'],
  broken: ['This page has a problem', 'The shop’s records are safe. Try again.'],
  files: ['The page did not open', 'Check your internet. Then open it again.'],
  offline: ['No internet', 'The page opens by itself when the internet is back.'],
  again: ['Opening again…', 'Please wait a moment.'],
};

/** Files of the panel that did not arrive, not a mistake in the page. */
const lostFiles = (e) => /ChunkLoadError|Loading (CSS )?chunk|dynamically imported module|module script/i.test(`${e?.name} ${e?.message}`);

export default function Trouble({ error, missing, inside }) {
  const [kind, setKind] = useState(missing ? 'missing' : lostFiles(error) ? 'again' : 'broken');

  useEffect(() => {
    if (missing) return undefined;
    // Still for whoever looks after the website.
    console.error('This page could not be shown:', error);
    if (!lostFiles(error)) return undefined;
    if (navigator.onLine === false) setKind('offline');
    else if (!window.__ahAgain?.()) setKind('files');
    const back = () => window.location.reload();
    window.addEventListener('online', back);
    return () => window.removeEventListener('online', back);
  }, [missing, error]);

  const [title, say] = WORDS[kind];
  const detail = [error?.message, error?.digest].filter(Boolean).join(' · ');
  return (
    <div className={inside ? 'tb tb-in' : 'tb'} role={missing ? undefined : 'alert'}>
      <style dangerouslySetInnerHTML={{ __html: CSS }} />
      <svg className="tb-pic" viewBox="0 0 320 200" aria-hidden="true">{PICTURE[kind] || PICTURE.offline}</svg>
      <h1>{title}</h1>
      <p className="tb-say">{say}</p>
      {kind === 'again' ? <div className="tb-bar"><i /></div> : (
        <div className="tb-do">
          {!missing && <button type="button" className="tb-go" onClick={() => window.location.reload()}>Try again</button>}
          {/* A plain link: it loads everything fresh, whatever broke. */}
          <a href="/" className={missing ? 'tb-go' : undefined}>Go to my desk</a>
        </div>
      )}
      {detail && kind !== 'again' && (
        <details className="tb-more">
          <summary>Show this to your website person</summary>
          <code>{detail}</code>
        </details>
      )}
    </div>
  );
}
