'use client';

import { useEffect, useState } from 'react';
import { usePathname } from 'next/navigation';
import { createPortal } from 'react-dom';
import { cn } from '@/lib/cn';
import { Icon } from '@/components/icons';

/**
 * "How this page works": a few short steps for each page, in plain
 * words. It opens by itself the first time someone visits a page, and
 * again any time from the ? button in the top bar.
 *
 * A step is [icon, heading, text] or [icon, heading, text, flow], where
 * flow is a short list of stages drawn as a little diagram.
 */

const G = {
  '/manager': {
    title: 'Your dashboard',
    steps: [
      ['chart', 'Today at a glance', 'The top boxes show today: money in, orders, and what waits.'],
      ['alert', 'Check these', 'Red and orange lines need you. Click one to see it.'],
      ['tag', 'Discount asked', 'A customer wants money off. Give it or refuse. They get an SMS.'],
      ['cash', 'Loans', 'Who has not paid the shop, and how much. Click Loans for more.'],
    ],
  },
  '/manager/ecn': {
    title: 'Daily invoice report',
    steps: [
      ['receipt', 'One invoice per order', 'Accounts types the invoice number for each order.'],
      ['calendar', 'Pick a day', 'Choose the date. You see every order approved that day.'],
      ['check', 'Check with Venus', 'Each invoice number and the total should match Venus. Print it if you want.'],
    ],
  },
  '/manager/credit': {
    title: 'Loans',
    steps: [
      ['box', 'Buy now, pay later', 'Every customer can take goods and pay later, up to their limit.'],
      ['scales', 'The limit', 'You set a loan limit for each customer. Click a name, then Change.'],
      ['phone', 'Payments to check', 'A customer says they paid by MoMo or bank. Check your phone or bank, then click Received.'],
      ['lock', 'At the limit', 'They cannot buy more until they pay part back. You set the part in Settings.'],
    ],
  },
  '/accounts/credit': {
    title: 'Loans',
    steps: [
      ['phone', 'Payments to check', 'A customer says they paid. Check the money came, then click Received.'],
      ['search', 'Find a customer', 'Type a name or phone. Click it to take a payment.'],
      ['receipt', 'Receipt', 'Every payment makes a receipt.'],
    ],
  },
  '/manager/books': {
    title: 'Debts & books',
    steps: [
      ['people', 'Customers not paid', 'Money customers still have to pay the shop.'],
      ['truck', 'To pay suppliers', 'Money the shop still has to pay its suppliers.'],
      ['check', 'Books add up', 'Green means every shilling is in the right place.'],
    ],
  },
  '/manager/approvals': {
    title: 'Approve',
    steps: [
      ['user', 'Someone is asking', 'Accounts wants to sell on loan, or pay a supplier. It waits for you.'],
      ['check', 'Yes or no', 'Click Approve or Refuse. The person who asked sees your answer.'],
    ],
  },
  '/manager/staff': {
    title: 'Staff',
    steps: [
      ['people', 'Who can sign in', 'Each worker who uses the panel or the app has a login here.'],
      ['plus', 'Hire someone', 'Click Hire someone. Choose their desk: Accounts, Store or Manager.'],
      ['key', 'Open, Change, Delete', 'Open shows what they did. Change sets a new password or desk. Delete stops their login.'],
    ],
  },
  '/manager/stock': {
    title: 'Add stock',
    steps: [
      ['plus', 'Add stock', 'Click Add stock. Find each item, type how many came, the buying and the selling price.'],
      ['truck', 'Send to the store', 'The store counts it and says if any came less.'],
      ['box', 'Accounts approves', 'Accounts types the Venus invoice. Then the stock goes up by itself.'],
    ],
  },
  '/manager/products': {
    title: 'Products',
    steps: [
      ['tag', 'Prices', 'Set the sale price and the buy price for each item.'],
      ['plus', 'New item', 'Click Add product. A name and a price is enough to start.'],
    ],
  },
  '/manager/orders': {
    title: 'All orders',
    steps: [
      ['receipt', 'How an order moves', 'Accounts takes the money. The store gives the goods.', ['Accounts', 'Store', 'Done']],
      ['search', 'Find one', 'Type the order number, like AH-204, or the customer name.'],
    ],
  },
  '/accounts/today': {
    title: 'Today',
    steps: [
      ['cash', 'Money in', 'All the money you took today: cash, Mobile Money, bank, card.'],
      ['receipt', 'Every line', 'Each payment in and out today, newest on top.'],
    ],
  },
  '/accounts/orders': {
    title: 'Orders',
    steps: [
      ['people', 'Customers waiting', 'Each line is an order waiting to be paid.'],
      ['cash', 'Take the money', 'Click the order, choose Cash, MoMo, card or On credit, then confirm.'],
      ['receipt', 'Invoice number', 'Type the invoice number last. Without it the order cannot be approved.'],
      ['box', 'Then the store', 'When you approve, the order goes straight to the store.', ['Paid', 'Store', 'Done']],
      ['tag', 'Discount waiting', 'If it says wait for manager, the manager must answer first.'],
    ],
  },
  '/accounts/sale': {
    title: 'New sale',
    steps: [
      ['search', 'Add items', 'Type or click items to put them on the sale.'],
      ['user', 'Customer', 'Choose the customer, or leave it for a walk-in.'],
      ['cash', 'Take payment', 'Choose how they pay and finish. A receipt is made.'],
    ],
  },
  '/accounts': {
    title: 'Check payments',
    steps: [
      ['search', 'Is the money real?', 'Look at each payment. Check MoMo or bank shows it.'],
      ['check', 'OK', 'Click OK when it is right. Click Reject when it is wrong, and say why.'],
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

/** The stages an order passes, as a row of numbered stops. */
function Flow({ stages }) {
  return (
    <ol className="mt-5 flex items-center rounded-xl border border-line bg-surface-2 px-3 py-3">
      {stages.map((s, n) => (
        <li key={s} className="flex flex-1 items-center last:flex-none">
          <span className="flex items-center gap-2">
            <span
              className={cn(
                'grid size-6 shrink-0 place-items-center rounded-full text-[12.5px] font-bold',
                n === stages.length - 1 ? 'bg-fill text-on-fill' : 'bg-brand-soft text-brand',
              )}
            >
              {n === stages.length - 1 ? <Icon.check width={14} height={14} strokeWidth={2.4} /> : n + 1}
            </span>
            <span className="text-[13.5px] font-semibold text-ink">{s}</span>
          </span>
          {n < stages.length - 1 && <span className="mx-2.5 h-px flex-1 bg-line-firm" />}
        </li>
      ))}
    </ol>
  );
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
  const total = guide.steps.length;
  const at = Math.min(Math.max(i, 0), total - 1);
  const [icon, head, text, flow] = guide.steps[at];
  const Pic = Icon[icon] || Icon.check;
  const last = at === total - 1;

  return (
    <>
      <button
        type="button"
        onClick={() => { setI(0); setOpen(true); }}
        aria-label="How this page works"
        title="How this page works"
        className="grid size-[40px] shrink-0 place-items-center rounded-full border border-line bg-surface text-[16px] font-semibold text-ink transition-[background-color,transform] duration-150 hover:bg-surface-2 active:scale-95 sm:size-[48px]"
      >
        ?
      </button>

      {open && typeof document !== 'undefined' && createPortal(
        <div className="fixed inset-0 z-[60] grid place-items-center bg-ink/40 p-4 backdrop-blur-[3px]" onClick={close}>
          <div
            role="dialog"
            aria-modal="true"
            aria-label={guide.title}
            onClick={(e) => e.stopPropagation()}
            className="w-full max-w-[440px] origin-center animate-[guideIn_220ms_cubic-bezier(.23,1,.32,1)] overflow-hidden rounded-2xl border border-line bg-surface"
          >
            {/* Head: which page, which step, close. */}
            <div className="flex items-center gap-3 border-b border-line px-5 py-3.5">
              <span className="grid size-7 place-items-center rounded-lg bg-brand-soft text-[13px] font-extrabold text-brand">?</span>
              <div className="min-w-0 flex-1">
                <p className="truncate text-[13.5px] font-bold text-ink">{guide.title}</p>
                <p className="text-[12.5px] text-ink-muted">How this page works</p>
              </div>
              <span className="rounded-full bg-surface-2 px-2.5 py-1 text-[12.5px] font-semibold tabular-nums text-ink-2">
                {at + 1} / {total}
              </span>
              <button
                type="button"
                onClick={close}
                aria-label="Close"
                className="grid size-8 place-items-center rounded-lg text-ink-muted transition-colors hover:bg-surface-2 hover:text-ink"
              >
                <Icon.close width={18} height={18} />
              </button>
            </div>

            {/* Progress: one bar per step. */}
            <div className="flex gap-1 px-5 pt-4" aria-hidden="true">
              {guide.steps.map((_, n) => (
                <span
                  key={n}
                  className={cn('h-1 flex-1 rounded-full transition-colors duration-200', n <= at ? 'bg-fill' : 'bg-line')}
                />
              ))}
            </div>

            {/* The step. */}
            <div key={at} className="animate-[guideIn_200ms_ease-out] px-5 pb-2 pt-5">
              <div className="flex items-start gap-4">
                <span className="grid size-12 shrink-0 place-items-center rounded-xl bg-brand-soft text-brand ring-1 ring-inset ring-brand/10">
                  <Pic width={24} height={24} strokeWidth={1.8} />
                </span>
                <div className="min-w-0 pt-0.5">
                  <h2 className="text-[18px] leading-tight text-ink">{head}</h2>
                  <p className="mt-1.5 text-[14.5px] leading-relaxed text-ink-2">{text}</p>
                </div>
              </div>
              {flow && <Flow stages={flow} />}
            </div>

            {/* Foot: Back / Next. */}
            <div className="mt-4 flex items-center gap-2 border-t border-line bg-surface-2/60 px-5 py-3.5">
              <button
                type="button"
                onClick={close}
                className="text-[13.5px] font-semibold text-ink-muted hover:text-ink"
              >
                Skip
              </button>
              <div className="ml-auto flex gap-2">
                {at > 0 && (
                  <button
                    type="button"
                    onClick={() => setI(at - 1)}
                    className="flex h-10 items-center gap-1.5 rounded-xl border border-line bg-surface px-3.5 text-[13.5px] font-semibold text-ink transition-[border-color,transform] hover:border-line-firm active:scale-[.97]"
                  >
                    <Icon.arrowLeft width={16} height={16} /> Back
                  </button>
                )}
                <button
                  type="button"
                  autoFocus
                  onClick={() => (last ? close() : setI(at + 1))}
                  className="flex h-10 items-center gap-1.5 rounded-xl bg-fill px-4 text-[13.5px] font-bold text-on-fill transition-[background-color,transform] hover:bg-fill-dark active:scale-[.97]"
                >
                  {last ? 'Got it' : 'Next'}
                  {last ? <Icon.check width={16} height={16} strokeWidth={2.2} /> : <Icon.arrowRight width={16} height={16} />}
                </button>
              </div>
            </div>
          </div>
        </div>,
        document.body,
      )}
    </>
  );
}
