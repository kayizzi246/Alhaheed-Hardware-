import { optInWebPush } from '@/lib/webpush';

/**
 * Alerts on the computer: a small box in the corner of the screen when a
 * new order or payment comes in, even when the panel is behind another
 * window. The browser asks once; the answer is kept by the browser.
 */

export function canPop() {
  return typeof window !== 'undefined' && 'Notification' in window;
}

export function popOn() {
  return canPop() && Notification.permission === 'granted';
}

/** Ask the browser (it shows its own Allow / Block box). */
export async function askPop() {
  if (!canPop()) return false;
  if (Notification.permission === 'granted') return true;
  if (Notification.permission === 'denied') return false;
  try {
    return (await Notification.requestPermission()) === 'granted';
  } catch {
    return false;
  }
}

/** Show one alert. A click brings the panel to the front and opens `href`. */
export function pop(title, body, href) {
  if (!popOn()) return;
  try {
    const n = new Notification(title, {
      body: body || '',
      tag: `ah-${title}-${body}`.slice(0, 60),
    });
    n.onclick = () => {
      window.focus();
      if (href) window.location.assign(href);
      n.close();
    };
  } catch { /* some browsers only allow it from a service worker */ }
}

// The first click on the page asks, once, so nobody has to find a setting.
if (typeof window !== 'undefined' && canPop() && Notification.permission === 'default') {
  const ask = () => {
    window.removeEventListener('pointerdown', ask);
    askPop().then((yes) => { if (yes) optInWebPush(); });
  };
  window.addEventListener('pointerdown', ask);
}
