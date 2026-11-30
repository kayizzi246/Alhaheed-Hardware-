'use client';

import { useEffect, useState } from 'react';
import { usePathname } from 'next/navigation';
import { cn } from '@/lib/cn';

/**
 * "How this page works": a few short steps for each page, in plain
 * words. It opens by itself the first time someone visits a page, and
 * again any time from the ? button in the top bar.
 */

const G = {
  '/manager': {
    title: 'Your dashboard',
    steps: [
      ['☀️', 'Today at a glance', 'The top boxes show today: money in, orders, and what waits.'],
      ['⚠️', 'Check these', 'Red and orange lines need you. Click one to see it.'],
      ['🏷️', 'Discount asked', 'A customer wants money off. Give it or refuse. They get an SMS.'],
      ['💰', 'Credit customers', 'Who owes the shop and how much. Click Open credit for more.'],
    ],
  },
  '/manager/ecn': {
    title: 'Daily ECN report',
    steps: [
      ['🧾', 'One ECN per order', 'Accounts types the ECN from Venus before approving each order.'],
      ['📅', 'Pick a day', 'Choose the date. You see every order approved that day.'],
      ['✅', 'Check with Venus', 'Each ECN and the total should match Venus. Print it if you want.'],
    ],
  },
  '/manager/credit': {
    title: 'Loans (credit)',
    steps: [
      ['🛒', 'Buy now, pay later', 'Every customer can take goods and pay later, up to their limit.'],
      ['📏', 'The limit', 'You choose the most each customer may owe. Click a name, then Change.'],
      ['📲', 'Payments to check', 'A customer says they paid by MoMo or bank. Look at your phone or bank, then click Received.'],
      ['✋', 'At the limit', 'They cannot buy more until they pay part back. You set the part in Settings.'],
    ],
  },
  '/cashier/credit': {
    title: 'Loans',
    steps: [
      ['📲', 'Payments to check', 'A customer says they paid. Check the money came, then click Received.'],
      ['🔎', 'Find a customer', 'Type a name or phone. Click it to take a payment.'],
      ['🧾', 'Receipt', 'Every payment makes a receipt and the customer gets an SMS.'],
    ],
  },
  '/manager/books': {
    title: 'Debts & books',
    steps: [
      ['⬅️', 'Customers owe us', 'Money customers still have to pay the shop.'],
      ['➡️', 'We owe suppliers', 'Money the shop still has to pay its suppliers.'],
      ['✅', 'Books add up', 'Green means every shilling is in the right place.'],
    ],
  },
  '/manager/approvals': {
    title: 'Owner approval',
    steps: [
      ['🙋', 'Someone is asking', 'A cashier wants to sell on loan, or pay a supplier. It waits for you.'],
      ['👍', 'Yes or no', 'Click Approve or Refuse. The person who asked sees your answer.'],
    ],
  },
  '/manager/staff': {
    title: 'Staff logins',
    steps: [
      ['👤', 'Who can sign in', 'Each worker who uses the panel or the app has a login here.'],
      ['➕', 'Hire someone', 'Click Hire someone. Choose their desk: Cashier, Accounts, Store or Manager.'],
      ['🔑', 'Open, Change, Delete', 'Open shows what they did. Change sets a new password or desk. Delete stops their login.'],
    ],
  },
  '/manager/stock': {
    title: 'Stock',
    steps: [
      ['📦', 'What is on the shelf', 'Each item shows how many are left. Red means almost finished.'],
      ['🚚', 'Goods arrived', 'Click an item, choose Goods arrived, and type how many came.'],
    ],
  },
  '/manager/products': {
    title: 'Products',
    steps: [
      ['🏷️', 'Prices', 'Set the sale price and the buy price for each item.'],
      ['➕', 'New item', 'Click Add product. A name and a price is enough to start.'],
    ],
  },
  '/manager/orders': {
    title: 'All orders',
    steps: [
      ['🧾', 'Every order', 'Each order goes: Cashier → Accounts → Store → Done.'],
      ['🔎', 'Find one', 'Type the order number, like AH-204, or the customer name.'],
    ],
  },
  '/cashier': {
    title: 'Orders to pay',
    steps: [
      ['🧍', 'Customers waiting', 'Each line is an order waiting to be paid.'],
      ['💵', 'Take the money', 'Click the order, choose Cash, MoMo, card or On account, then confirm.'],
      ['🧾', 'ECN from Venus', 'Type the ECN number from Venus last. Without it the order cannot be approved.'],
      ['📦', 'Then the store', 'When you approve, the order goes straight to the store.'],
      ['🏷️', 'Discount waiting', 'If it says wait for manager, the manager must answer first.'],
    ],
  },
  '/cashier/sale': {
    title: 'New sale',
    steps: [
      ['🔎', 'Add items', 'Type or click items to put them on the sale.'],
      ['🧍', 'Customer', 'Choose the customer, or leave it for a walk-in.'],
      ['💵', 'Take payment', 'Choose how they pay and finish. A receipt is made.'],
    ],
  },
  '/accounts': {
    title: 'Check payments',
    steps: [
      ['🔍', 'Is the money real?', 'Look at each payment. Check MoMo or bank shows it.'],
      ['✅', 'Verify', 'Click Verify when it is right. Send back when it is wrong, and say why.'],
    ],
  },
};

const KEY = 'ah.guide.seen.';

function guideFor(path) {
  if (G[path]) return [path, G[path]];
  const keys = Object.keys(G).sort((a, b) => b.length - a.length);
  const k = keys.find((p) => path.startsWith(p + '/'));
  return k ? [k, G[k]] : [null, null];
}

export function GuideButton() {
  const path = usePathname() || '';
  const [key, guide] = guideFor(path);
  const [open, setOpen] = useState(false);
  const [i, setI] = useState(0);

  // A new page starts its own guide from the first step, closed. The
  // step number from the last page must never carry over: a page with
  // fewer steps would have nothing at that number.
  useEffect(() => {
    setI(0);
    setOpen(false);
  }, [key]);

  // First visit to a page: show it once by itself.
  useEffect(() => {
    if (!key) return;
    let seen = true;
    try { seen = !!localStorage.getItem(KEY + key); } catch {}
    if (!seen) {
      const t = setTimeout(() => { setI(0); setOpen(true); }, 700);
      return () => clearTimeout(t);
    }
  }, [key]);

  function close() {
    setOpen(false);
    try { localStorage.setItem(KEY + key, '1'); } catch {}
  }

  useEffect(() => {
    if (!open) return;
    const onKey = (e) => {
      if (e.key === 'Escape') close();
      if (e.key === 'ArrowRight') setI((n) => Math.min(n + 1, guide.steps.length - 1));
      if (e.key === 'ArrowLeft') setI((n) => Math.max(n - 1, 0));
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  });

  if (!guide || !guide.steps.length) return null;
  const at = Math.min(Math.max(i, 0), guide.steps.length - 1);
  const [icon, head, text] = guide.steps[at];
  const last = at === guide.steps.length - 1;

  return (
    <>
      <button
        type="button"
        onClick={() => { setI(0); setOpen(true); }}
        aria-label="How this page works"
        title="How this page works"
        className="grid size-9 place-items-center rounded-full border border-line bg-surface text-[15px] font-extrabold text-brand transition-[border-color,transform] duration-150 hover:border-brand active:scale-95"
      >
        ?
      </button>

      {open && (
        <div className="fixed inset-0 z-[60] grid place-items-center bg-black/40 p-4 backdrop-blur-[2px]" onClick={close}>
          <div
            role="dialog"
            aria-modal="true"
            aria-label={guide.title}
            onClick={(e) => e.stopPropagation()}
            className="w-full max-w-[420px] animate-[guideIn_220ms_cubic-bezier(.23,1,.32,1)] rounded-[22px] bg-surface p-6 shadow-2xl"
          >
            <div className="flex items-center justify-between">
              <span className="text-[12px] font-bold uppercase tracking-wide text-ink-muted">{guide.title} · {at + 1} of {guide.steps.length}</span>
              <button type="button" onClick={close} className="text-[13px] font-semibold text-ink-muted hover:text-ink">Skip</button>
            </div>
            <div key={at} className="animate-[guideIn_200ms_ease-out]">
              <div className="mt-5 grid size-16 place-items-center rounded-2xl bg-brand-soft text-[32px]">{icon}</div>
              <h2 className="mt-4 text-[24px] leading-tight text-ink">{head}</h2>
              <p className="mt-2 text-[16px] leading-relaxed text-ink-2">{text}</p>
            </div>
            <div className="mt-6 flex items-center gap-1.5">
              {guide.steps.map((_, n) => (
                <span key={n} className={cn('h-2 rounded-full transition-all duration-200', n === at ? 'w-6 bg-brand' : 'w-2 bg-line-firm')} />
              ))}
              <div className="ml-auto flex gap-2">
                {at > 0 && (
                  <button type="button" onClick={() => setI(at - 1)} className="h-11 rounded-xl border border-line px-4 text-[15px] font-semibold text-ink hover:border-line-firm">Back</button>
                )}
                <button
                  type="button"
                  onClick={() => (last ? close() : setI(at + 1))}
                  className="h-11 rounded-xl bg-fill px-5 text-[15px] font-bold text-on-fill transition-transform active:scale-[.97]"
                >
                  {last ? 'Got it' : 'Next'}
                </button>
              </div>
            </div>
          </div>
        </div>
      )}
    </>
  );
}
