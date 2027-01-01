'use client';

import { useEffect, useRef } from 'react';
import { usePathname } from 'next/navigation';
import { getUser, waiting } from '@/lib/api';
import { HOME } from '@/lib/roles';
import { MARK_PATH } from '@/components/Mark';

/**
 * The loading screen: black as the menu, the mark in a
 * ring that fills up, the shop's name and a percent.
 *
 * It is plain HTML with a few lines of script, so it is on the screen
 * before React has arrived, which is the part worth covering. Moving
 * from one page to another inside the panel never shows it again.
 *
 * The ring creeps towards 90 while things load, and goes to 100 the
 * moment the first screen has its numbers. It never holds anybody up:
 * about a second after the panel has started it goes whatever the shop
 * is doing, and if the panel does not start at all it goes after
 * twelve, so whatever is underneath can be seen.
 *
 * The public pages (privacy, terms, deleting an account) are only words, so
 * they open without it.
 */
const SCRIPT = `(function(){
var d=document.getElementById('ah-splash');if(!d)return;
d.__ahLive=true;
var stuck=false,gone=false,at=0,goal=90,began=Date.now();
function leave(){if(gone||stuck)return;gone=true;clearInterval(t);d.className+=' ah-splash-out';setTimeout(function(){d.style.display='none'},380)}
function draw(){var n=Math.round(at);d.querySelector('em').textContent=n+'%';d.querySelector('.ah-splash-ring').style.strokeDashoffset=1-at/100;d.setAttribute('aria-valuenow',n)}
if(/^\\/(privacy|terms|delete-account)/.test(location.pathname)){gone=true;d.style.display='none';window.__ahReady=function(){};return}
var t=setInterval(function(){at+=goal===100?Math.max(5,(100-at)*.3):(goal-at)*.035;if(at>=100)at=100;draw();if(at===100)leave()},40);
// Its files never came (lib/again.js): say so, with a way to try again.
window.__ahStuck=function(){if(gone)return;stuck=true;clearInterval(t);d.className+=' ah-splash-stuck';d.querySelector('b').textContent='The page did not open';d.querySelector('p').textContent='Check your internet.';d.querySelector('button').hidden=false};
window.__ahReady=function(){if(stuck){stuck=false;leave();return}setTimeout(function(){goal=100},Math.max(0,400-(Date.now()-began)))};
setTimeout(leave,12000);
})();`;

// The mark (components/Mark.js) on a green disc, inside the ring.
const HTML = `<div class="ah-splash-mark"><span></span><svg viewBox="0 0 120 120" aria-hidden="true"><circle cx="60" cy="60" r="56" fill="none" stroke="#fff" stroke-opacity=".12" stroke-width="4"/><circle class="ah-splash-ring" cx="60" cy="60" r="56" fill="none" stroke="#92d050" stroke-width="4" stroke-linecap="round" pathLength="1" transform="rotate(-90 60 60)"/><circle cx="60" cy="60" r="44" fill="#92d050"/><path transform="translate(13.25 16) scale(1.375)" d="${MARK_PATH}" fill="#151916"/></svg></div>
<b>Al Hadeed</b><p>Loading <em>0%</em></p><button type="button" hidden onclick="location.reload()">Try again</button>
<noscript><style>#ah-splash{display:none}</style></noscript>`;

export default function Splash() {
  const pathname = usePathname();
  const started = useRef(0);

  useEffect(() => {
    window.__ahUp = true;
    // When the built page and the browser disagree, React draws everything
    // again, and a script it draws never runs: this would be a new loading
    // screen stuck at 0% on top of a working page. Take it away.
    const box = document.getElementById('ah-splash');
    if (box && !box.__ahLive) box.style.display = 'none';
    if (!started.current) started.current = Date.now();
    // Signed in but still on the sign-in page: their desk comes next.
    const user = getUser();
    const moving = pathname === '/' && user && HOME[user.role];
    let quiet = 0;
    const t = setInterval(() => {
      // The sign-in page is ready as it is; a desk waits for its numbers.
      quiet = !moving && (pathname === '/' || !waiting()) ? quiet + 1 : 0;
      if (quiet >= 3 || Date.now() - started.current > 1200) {
        clearInterval(t);
        window.__ahReady?.();
      }
    }, 60);
    return () => clearInterval(t);
  }, [pathname]);

  return (
    <>
      <div
        id="ah-splash"
        role="progressbar"
        aria-label="Loading"
        aria-valuemin={0}
        aria-valuemax={100}
        suppressHydrationWarning
        dangerouslySetInnerHTML={{ __html: HTML }}
      />
      <script dangerouslySetInnerHTML={{ __html: SCRIPT }} />
    </>
  );
}
