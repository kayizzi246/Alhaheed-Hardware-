'use client';

/**
 * Alerts, shared by the bell, the box on the first page and the computer
 * pop-ups. Also the "something changed" signal: when it fires, every
 * list on the screen loads again at once, without reloading the page.
 */

// The alerts worth showing at once: new orders, money, the store saying
// it does not have the goods. Not every small step.
export const POP = [
  'placed', 'payment_received', 'loan_payment_told', 'store_short',
  'store_closed', 'store_cancelled', 'discount_asked', 'approval_requested', 'return_asked',
];

// The box on the first page shows these too.
export const SHOW = [...POP, 'return_received', 'cancelled', 'rejected'];

/**
 * Where an alert about an order opens. The manager has a page for each
 * order; Accounts opens its desk with that order on top.
 */
export function orderHref(home, orderId) {
  if (!orderId) return home || '/notifications';
  return home === '/manager' ? `/manager/orders/${orderId}` : `${home || '/cashier'}?order=${orderId}`;
}

const EVENT = 'ah:changed';

/** Tell every screen something changed: load again now. */
export function changed() {
  if (typeof window !== 'undefined') window.dispatchEvent(new Event(EVENT));
}

/** Run `fn` whenever something changed. Returns the way to stop. */
export function onChanged(fn) {
  if (typeof window === 'undefined') return () => {};
  window.addEventListener(EVENT, fn);
  return () => window.removeEventListener(EVENT, fn);
}
