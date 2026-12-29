/**
 * Navigation and landing page for each desk on the web panel.
 *
 * Cashier, Accounts and the Manager work here as well as on the app.
 * Customers and the Store Manager are app-only: a customer never sees
 * this panel, and the store's work happens walking the aisles with a
 * phone, not sitting at a counter.
 *
 * Each entry carries the icon it shows and, where a desk has more than
 * a handful of screens, the group it belongs under. The manager has
 * nine; without grouping that is a list nobody reads to the bottom of.
 */
export const NAV = {
  // Accounts: the few things done every day, in plain words. The rest
  // waits under More, closed, so the menu is short to read.
  accounts: [
    { href: '/accounts/today', label: 'Today', icon: 'home' },
    { href: '/accounts/orders', label: 'Orders', icon: 'queue' },
    { href: '/accounts/sale', label: 'New sale', icon: 'box' },
    { href: '/accounts/payments', label: 'Payments', icon: 'receipt' },
    { href: '/accounts/credit', label: 'Credit', icon: 'cash' },
    { href: '/accounts/cash-book', label: 'Cash book', icon: 'receipt' },
    { href: '/accounts/end-of-day', label: 'Close the day', icon: 'clock' },
    { href: '/accounts/returns', label: 'Returns', icon: 'box' },

    { href: '/accounts/receipts', label: 'Receipts', icon: 'receipt', more: true },
    { href: '/accounts/customers', label: 'Customers', icon: 'people', more: true },
    { href: '/accounts/expenses', label: 'Expenses', icon: 'cash', more: true },
    { href: '/accounts/reconciliation', label: 'Check the money', icon: 'scales', more: true },
    { href: '/accounts/reports', label: 'Reports', icon: 'chart', more: true },
    { href: '/accounts', label: 'Older payments', icon: 'check', more: true },
  ],
  // The manager: today, orders, what needs a yes, stock, loans, staff,
  // reports. Everything else is one tap away under More.
  manager: [
    { href: '/manager', label: 'Today', icon: 'home' },
    { href: '/manager/orders', label: 'Orders', icon: 'queue' },
    { href: '/manager/customers', label: 'Customers', icon: 'people' },
    { href: '/manager/products', label: 'Products', icon: 'box' },
    { href: '/manager/stock', label: 'Add stock', icon: 'scales' },
    { href: '/manager/approvals', label: 'Approve', icon: 'check' },
    { href: '/manager/payments', label: 'Payments', icon: 'receipt' },
    { href: '/manager/credit', label: 'Credit', icon: 'cash' },
    { href: '/manager/staff', label: 'Staff', icon: 'user' },
    { href: '/manager/reports', label: 'Reports', icon: 'chart' },

    { href: '/manager/offers', label: 'Offers in the app', icon: 'tag', more: true },
    { href: '/manager/app-update', label: 'App update', icon: 'phone', more: true },
    { href: '/manager/rewards', label: 'Rewards', icon: 'tag', more: true },
    { href: '/manager/returns', label: 'Returns', icon: 'box', more: true },
    { href: '/manager/purchasing', label: 'Buying stock', icon: 'mail', more: true },
    { href: '/manager/expenses', label: 'Expenses', icon: 'cash', more: true },
    { href: '/manager/workers', label: 'Workers and pay', icon: 'people', more: true },
    { href: '/manager/suppliers', label: 'Suppliers', icon: 'mail', more: true },
    { href: '/manager/books', label: 'Debts and books', icon: 'scales', more: true },
    { href: '/manager/margins', label: 'Profit and zakat', icon: 'chart', more: true },
    { href: '/manager/monthly', label: 'Month report', icon: 'receipt', more: true },
    { href: '/manager/ecn', label: 'Invoice report', icon: 'receipt', more: true },
    { href: '/manager/exceptions', label: 'Staff checks', icon: 'scales', more: true },
    { href: '/manager/audit', label: 'History', icon: 'clock', more: true },
    { href: '/manager/backup', label: 'Backup', icon: 'receipt', more: true },
  ],
};

/** Where each desk lands after signing in. Also the list of who may sign in. */
export const HOME = {
  cashier: '/accounts/orders', // an old cashier login: treated as Accounts
  accounts: '/accounts/orders',
  manager: '/manager',
};

export const DESK_LABEL = {
  cashier: 'Accounts Desk',
  accounts: 'Accounts Desk',
  manager: 'Manager',
};

/** Every role that may open the web panel. */
export const WEB_ROLES = Object.keys(HOME);

// Cashier and Accounts are one desk: a cashier login (until the website
// moves it to Accounts) gets exactly the Accounts menu.
NAV.cashier = NAV.accounts;
