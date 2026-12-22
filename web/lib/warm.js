'use client';

import { api, peek } from '@/lib/api';

/**
 * Pages that are ready before they are opened.
 *
 * The shop's server takes about a second to answer anything. So once the
 * first screen is up and nobody is waiting, the lists behind the main
 * menu are asked for, one at a time, and a page opens with its list
 * already there. Pointing at a menu row asks for that one at once.
 *
 * Only to fill the first moment: every page still asks again when it
 * opens, so what is worked on is never old.
 */
const DATA = {
  '/manager': ['/api/manager/dashboard'],
  '/manager/orders': ['/api/orders?limit=100'],
  '/manager/products': ['/api/manager/products'],
  '/manager/stock': ['/api/manager/stock-in'],
  '/manager/approvals': ['/api/approvals?status=pending'],
  '/manager/credit': ['/api/credit'],
  '/manager/staff': ['/api/manager/staff'],
  '/accounts/today': ['/api/accounts/today'],
  '/accounts/orders': ['/api/cashier/queue', '/api/cashier/receipts'],
  '/accounts/sale': ['/api/products'],
  '/accounts/credit': ['/api/credit'],
};

const get = async (path) => {
  if (peek(path)) return;
  try { await api(path); } catch { /* the page itself will say what is wrong */ }
};

export const warmPage = (href) => { (DATA[href] || []).forEach(get); };

let done = false;
/** The main menu's lists, one after another. Not on a data-saving phone. */
export function warmMenu(items) {
  if (done || navigator.connection?.saveData) return () => {};
  let stop = false;
  const t = setTimeout(async () => {
    done = true;
    for (const path of [...new Set(items.filter((i) => !i.more).flatMap((i) => DATA[i.href] || []))]) {
      if (stop || document.hidden) return;
      await get(path);
    }
  }, 4000);
  return () => { stop = true; clearTimeout(t); };
}
