'use client';

/**
 * OneSignal on the computer, for the manager and Accounts.
 *
 * The panel tells OneSignal who is signed in ("ah-<user id>", the same
 * name the phone app uses). The shop then sends a message to that
 * person, and it shows on this computer even when the panel is closed.
 * If OneSignal is not set up, nothing happens and the panel's own
 * pop-ups still work.
 */
import { api } from '@/lib/api';

const SDK = 'https://cdn.onesignal.com/sdks/web/v16/OneSignalSDK.page.js';
let started = null; // the appId, once started
let live = false;   // this computer is taking OneSignal messages

function os(fn) {
  window.OneSignalDeferred = window.OneSignalDeferred || [];
  window.OneSignalDeferred.push(fn);
}

/** Start OneSignal and say who this is. Safe to call more than once. */
export async function startWebPush(user) {
  if (typeof window === 'undefined' || !user?.id) return;
  if (!['manager', 'accounts', 'cashier'].includes(user.role)) return;
  if (!('serviceWorker' in navigator) || !('Notification' in window)) return;
  try {
    if (!started) {
      const { appId } = await api('/api/push/config');
      if (!appId) return;
      started = appId;
      const s = document.createElement('script');
      s.src = SDK;
      s.defer = true;
      document.head.appendChild(s);
      os(async (OneSignal) => {
        await OneSignal.init({ appId, allowLocalhostAsSecureOrigin: true });
        const read = () => { live = !!OneSignal.User?.PushSubscription?.optedIn; };
        read();
        OneSignal.User?.PushSubscription?.addEventListener?.('change', read);
      });
    }
    os(async (OneSignal) => {
      await OneSignal.login(`ah-${user.id}`);
      // Already allowed in the browser: take messages without asking again.
      if (Notification.permission === 'granted') await OneSignal.User.PushSubscription.optIn();
      live = !!OneSignal.User?.PushSubscription?.optedIn;
    });
  } catch { /* no OneSignal: the panel's own pop-ups still work */ }
}

/** The browser said yes: take OneSignal messages on this computer. */
export function optInWebPush() {
  if (!started) return;
  os(async (OneSignal) => {
    try {
      await OneSignal.User.PushSubscription.optIn();
      live = !!OneSignal.User?.PushSubscription?.optedIn;
    } catch { /* ignore */ }
  });
}

/** Signed out: this computer stops getting that person's messages. */
export function stopWebPush() {
  live = false;
  if (!started) return;
  os(async (OneSignal) => { try { await OneSignal.logout(); } catch { /* ignore */ } });
}

/** OneSignal shows the alerts here, so the panel need not pop its own. */
export const webPushLive = () => live;
