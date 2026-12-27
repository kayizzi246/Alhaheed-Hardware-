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
  return home === '/manager' ? `/manager/orders/${orderId}` : `${home || '/accounts/orders'}?order=${orderId}`;
}

/** The list with the goods, the reason and how each one stands now. */
export const ALERTS = '/api/notifications?full=1';

/** What an alert is about: the filters on the Alerts page. */
export function kindOf(action = '') {
  if (/^return_/.test(action)) return 'returns';
  if (/^store_(short|closed|cancelled)$|^(stock|product|po_)/.test(action)) return 'store';
  if (/payment|^credit|^expense|^till|^bill|^discount|^approval|^price/.test(action)) return 'money';
  if (/^(placed|counter_sale|released|part_released|cancelled|rejected|verified|quantity_changed|ecn_changed|store_received|order)/.test(action)) return 'orders';
  return 'other';
}

/** The one button on an alert: what to do about it, or where to look. */
export function nextStep(n, role) {
  const manager = role === 'manager';
  if (/^return_/.test(n.action || '')) {
    if (n.todo) return { href: '/accounts/returns', label: 'Approve the return' };
    if (manager) return { href: '/manager/returns', label: 'See the return' };
  }
  if (n.action === 'loan_payment_told') {
    // Opens the "Did the money come?" window for that payment at once.
    if (n.todo) {
      const pay = n.number ? `?pay=${encodeURIComponent(n.number)}` : '';
      return { href: `${manager ? '/manager/credit' : '/accounts/credit'}${pay}`, label: 'Check the payment' };
    }
    return { href: manager ? '/manager/payments' : '/accounts/payments', label: 'See payments' };
  }
  if (n.action === 'approval_requested' && manager) return { href: '/manager/approvals', label: n.todo ? 'Answer' : 'See it' };
  if (n.action === 'discount_asked' && manager && n.todo) return { href: '/manager#discounts', label: 'Answer' };
  if (!n.order_id) return null;
  const href = orderHref(manager ? '/manager' : '/accounts/orders', n.order_id);
  // Accounts still has to take the money: its desk, with the order on top.
  // Anything else is to look at: the order pop-up, with the money checked.
  if (!manager && n.todo && !/^store_/.test(n.action || '')) return { href, label: 'Open order' };
  return { href, order: n.order_id, label: 'Open order' };
}

/**
 * One card for each order: its newest alert, with the older ones under
 * it. What still needs this person comes first, then the newest.
 */
export function byOrder(rows) {
  const cards = new Map();
  for (const n of rows) {
    const key = n.order_id ? `o${n.order_id}` : `e${n.id}`;
    const had = cards.get(key);
    if (had) had.earlier.push(n);
    else cards.set(key, { n, earlier: [] });
  }
  return [...cards.values()].sort((a, b) => Number(!!b.n.todo) - Number(!!a.n.todo) || b.n.id - a.n.id);
}

/** How many new alerts: the same number on the bell and on the box. */
export const countNew = (rows) => byOrder(rows.filter((x) => !Number(x.read) && !Number(x.mine) && SHOW.includes(x.action))).length;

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
