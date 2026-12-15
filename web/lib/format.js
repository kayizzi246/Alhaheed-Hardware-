/**
 * A list, whatever the server said.
 *
 * Every screen here reads one array out of the response and maps over
 * it. If that key is missing, or null, or an error page that parsed
 * into something odd, `.map` throws during render — and a throw
 * during render is the white "Application error" page, not a message
 * in the corner. A screen that shows "nothing here" when the server
 * misbehaves is a screen somebody can still work on.
 */
export const list = (value) => (Array.isArray(value) ? value : []);

export const money = (n) => `UGX ${Number(n || 0).toLocaleString('en-UG')}`;

export const shortMoney = (n) => {
  const v = Number(n || 0);
  if (v >= 1_000_000) return `UGX ${(v / 1_000_000).toFixed(1)}M`;
  if (v >= 1_000) return `UGX ${(v / 1_000).toFixed(0)}K`;
  return `UGX ${v}`;
};

export const time = (iso) => {
  if (!iso) return '';
  const d = new Date(iso.replace(' ', 'T') + (iso.endsWith('Z') ? '' : 'Z'));
  return d.toLocaleTimeString('en-GB', { hour: '2-digit', minute: '2-digit' });
};

export const dateTime = (iso) => {
  if (!iso) return '';
  const d = new Date(iso.replace(' ', 'T') + (iso.endsWith('Z') ? '' : 'Z'));
  return d.toLocaleString('en-GB', { day: '2-digit', month: 'short', hour: '2-digit', minute: '2-digit' });
};

/** "Just now", "5 min ago", "3 h ago"; from yesterday back, the day and time. */
export const ago = (iso) => {
  if (!iso) return '';
  const d = new Date(iso.replace(' ', 'T') + (iso.endsWith('Z') ? '' : 'Z'));
  const mins = Math.floor((Date.now() - d.getTime()) / 60000);
  if (mins < 1) return 'Just now';
  if (mins < 60) return `${mins} min ago`;
  if (d.toDateString() === new Date().toDateString()) return `${Math.floor(mins / 60)} h ago · ${time(iso)}`;
  return dateTime(iso);
};

export const today = () => new Date().toISOString().slice(0, 10);

export const methodLabel = (m) =>
  ({
    cash: 'Cash',
    mobile_money: 'Mobile Money',
    mtn_momo: 'MTN Mobile Money',
    airtel_money: 'Airtel Money',
    bank: 'Bank transfer',
    cheque: 'Cheque',
    card: 'Card',
    credit: 'On credit',
  })[m] || m || '';

export const statusLabel = (s) =>
  ({
    pending_payment: 'Not paid',
    paid: 'Paid',
    payment_verified: 'At the store',
    released: 'Completed',
    cancelled: 'Cancelled',
    rejected: 'Rejected',
    refunded: 'Money given back',
  })[s] || s;
