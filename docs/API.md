# API Reference

Base URL: `http://localhost:4000`
All endpoints return JSON. All but `/api/health` and the `/api/auth/*` sign-in
routes require `Authorization: Bearer <token>`.

Errors come back as `{ "error": "A sentence the user can read" }` with a status
of 400 (bad input), 401 (not signed in), 403 (wrong role or not yours),
404 (missing) or 409 (conflicts with the current state).

---

## Auth — `/api/auth`

| Method | Path | Who | Purpose |
| --- | --- | --- | --- |
| POST | `/register` | public | Register an individual or company customer |
| POST | `/otp/request` | public | Send a login code to a phone |
| POST | `/otp/verify` | public | Exchange the code for a token |
| POST | `/staff/login` | public | Staff sign-in with password |
| GET | `/me` | any | The signed-in profile |
| POST | `/change-password` | any | Change a staff password |

```http
POST /api/auth/register
{ "accountType": "company", "fullName": "John Okello",
  "phone": "+256770222001", "companyName": "Kampala Construction Ltd",
  "tin": "1000234567" }

→ 201 { "user": { ... }, "token": "ey..." }
```

```http
POST /api/auth/login         { "identifier": "email or phone", "password": "…" }   customers and staff
POST /api/account/delete     { "confirm": "DELETE" }   the signed-in customer, for good

Stock (manager only; the buy price never appears on the public /products):
GET  /api/manager/products                 every product with cost, margin, stock value, state; summary; categories; suppliers
POST /api/manager/products                 { name, code?, category, unit, price, cost, stockAvailable, reorderLevel, reorderQty, supplier, shelf, description }
POST /api/manager/products/:id             the same fields, any of them; { active } retires or restores
POST /api/manager/products/:id/stock       { kind: received|count|damaged|own_use|returned|correction, qty, unitCost?, supplier?, ref?, note }
GET  /api/manager/products/:id/moves       one product's stock book
GET  /api/manager/stock/moves?from&to&kind the whole stock book, with units and value in and out
Sales and cancelled orders are written to the stock book on their own when stock moves.
POST /api/auth/otp/request   { "phone": "+256770111001" }
→ { "sent": true, "devCode": "123456" }     // devCode only when OTP_DEV_MODE=true

POST /api/auth/otp/verify    { "phone": "+256770111001", "code": "123456" }
→ { "user": { ... }, "token": "ey..." }
```

---

## Products — `/api/products`

| Method | Path | Who | Purpose |
| --- | --- | --- | --- |
| GET | `/` | any | Catalogue. Filters: `search`, `category`, `minPrice`, `maxPrice`, `inStock=1` |
| GET | `/categories` | any | Categories with product counts |
| GET | `/:id` | any | One product |
| POST | `/` | manager | Add a product |
| PATCH | `/:id` | manager | Edit; a price change is written to history |
| DELETE | `/:id` | manager | Retire (sets `active = 0`) |
| POST | `/categories` | manager | Add a category |

---

## Orders — `/api/orders`

| Method | Path | Who | Purpose |
| --- | --- | --- | --- |
| POST | `/` | customer | Place an order |
| GET | `/mine` | customer | My orders. `?scope=company` for a company owner |
| GET | `/` | staff | Order register. Filters: `status`, `stage`, `from`, `to`, `q` |
| GET | `/queue/:stage` | staff | One desk's queue (`cashier`, `accounts`, `store`) |
| GET | `/:id` | owner or staff | One order with items, payment and events |
| GET | `/by-no/:orderNo` | owner or staff | Look up by order number |
| GET | `/:id/track` | owner or staff | Order plus the five-step progress list |
| POST | `/:id/cancel` | customer (before payment) or manager | Cancel |

```http
POST /api/orders
{ "items": [ { "productId": 1, "quantity": 40 } ],
  "fulfilment": "delivery", "deliveryAddress": "Site B, Namugongo Road" }

→ 201 { "order": { "order_no": "AH-10427", "status": "pending_payment",
                   "total": 1360000, "items": [...], "events": [...] } }
```

---

## Cashier — `/api/cashier`  *(cashier, manager)*

| Method | Path | Purpose |
| --- | --- | --- |
| GET | `/queue` | Orders waiting for payment, plus today's till totals |
| POST | `/orders/:id/payment` | Record a payment and forward to Accounts |
| GET | `/receipts` | Receipts for a date. `?mine=1` for just this cashier |
| GET | `/receipts/:receiptNo` | A printable receipt |
| GET | `/end-of-day` | This cashier's hand-over summary |
| GET | `/check-ref?ref=&order=` | Has this transaction ID already paid for another order? |

```http
POST /api/cashier/orders/12/payment
{ "method": "mobile_money", "amountPaid": 2485000, "transactionRef": "MP2611190934" }

→ { "order": { "status": "paid", "payment": { "receipt_no": "R-00843", "has_proof": false, ... }, ... } }
```

The receipt number is on `order.payment`. There is no top-level
`receipt` — an earlier version of this page said there was, and the
panel read it, so every successful payment showed the cashier an error.

**With the screenshot.** Send the same fields as `multipart/form-data`
with the picture in a part named `proof` (JPEG, PNG or WebP, up to
8 MB, checked by its bytes). It is stored outside the public uploads and
served only through `GET /api/payments/:paymentId/proof` to cashier,
accounts and manager. If the payment is refused, the picture is deleted.

**One transaction, one order.** A transaction ID already used by a
payment Accounts has not rejected is refused with `409 ah_ref_used`.
IDs are compared without spaces and case, so `mp261123 1401` and
`MP2611231401` are the same.

---

## Customers — `/api/customers`  *(cashier, accounts, manager to read; cashier, manager to add)*

| Method | Path | Notes |
|---|---|---|
| GET | `/customers?q=` | The list, searched by name, phone or email |
| POST | `/customers` | Add a walk-in: fullName, phone, optional email, address, notes, welcome. 409 with `data.customer` when the number is already on the list |
| GET | `/customers/walk-ins` | Counter sales to people who gave no name, each with `items` |
| GET | `/customers/{id}` | One customer and everything they have bought: `orders` (each with `items`), `spent` (paid), `unpaid` (waiting for payment), `topItems` |

Each customer in the list also carries `shopOrders`, `shopSpent` (bought in person at the counter) and `lastBought`. The list response has `walkIns` {sales, spent, last} for counter sales with no name.

The Customers screen adds a walk-in and sells to them in one go: it adds the customer, then posts the basket to `POST /cashier/orders` with their `customerId`, then takes the payment as usual.

## Payments — `/api/payments`  *(cashier, accounts, manager)*

| Method | Path | Purpose |
| --- | --- | --- |
| GET | `/:id/proof` | The screenshot attached to a payment (image bytes, never cached) |

The accounts queue carries `payment_id` and `has_proof` on each row.

---

## Accounts — `/api/accounts`  *(accounts, manager)*

| Method | Path | Purpose |
| --- | --- | --- |
| GET | `/queue` | Paid orders awaiting verification, plus today's totals |
| POST | `/orders/:id/verify` | `{ approve: true }` to release, `false` to send back |
| GET | `/cash-book` | A day's entries with a running balance |
| POST | `/cash-book` | Add a manual entry (expense, float) |
| GET | `/reconciliation` | Collected vs verified vs the cash book, by method |

---

## Store — `/api/store`  *(store, manager)*

| Method | Path | Purpose |
| --- | --- | --- |
| GET | `/queue` | Approved orders to pick, pack and release, plus low stock |
| POST | `/orders/:id/release` | Release goods; stock is reduced atomically |
| GET | `/stock` | Stock levels. `?low=1`, `?search=` |
| POST | `/stock/receive` | Goods received from a supplier |
| POST | `/stock/adjust` | Signed adjustment with a reason |
| GET | `/stock/movements` | Movement history. `?productId=`, `?from=`, `?to=` |

---

## Manager — `/api/manager`  *(manager only)*

| Method | Path | Purpose |
| --- | --- | --- |
| GET | `/dashboard` | Sales today, orders by stage, last 7 days, low stock, refunds |
| GET | `/staff` | All staff accounts |
| POST | `/staff` | Create a staff account with a role |
| PATCH | `/staff/:id` | Edit, change role, suspend or reactivate |
| GET | `/customers` | Customers with order counts and lifetime value |
| GET | `/companies` | Company accounts with staff and order counts |
| GET | `/refunds` | All refund requests |
| POST | `/refunds` | Raise a refund request |
| POST | `/refunds/:id/decide` | Approve or decline |
| GET | `/audit` | The audit trail across all orders |

---

Deleting a desk login: `DELETE /manager/staff/{id}` or `POST /manager/staff/{id}/delete`. It ends their sessions, removes the desk, scrambles the password and frees the phone and email. The record stays so receipts, expenses and the audit trail keep the name. Not allowed on yourself or the owner account.

## Stock control — `/api/manager`  *(manager only)*

Book stock is never stored: it is `SUM(qty)` of every line in `wp_ah_stock_moves` for the item (purchases +, sales −, counts and corrections ±), with no row limit. WooCommerce's own count is kept in step and any item where the two differ is reported.

| Method | Path | Notes |
|---|---|---|
| GET | `/manager/stock/control` | Dashboard: stock value, in/out of stock, days of stock, this month's margin against last, the six-month margin alert, reorder list (with suggested qty and cost), slow and dead stock, items below zero, 12 months of sales and purchases |
| GET | `/manager/stock/margins?month=YYYY-MM` | 12 months of sales, cost of sales, profit, margin and zakat (all without VAT), and every line sold below cost in the month, grouped by item |
| GET | `/manager/products/{id}/ledger` | One item: date, in (debit), out (credit), running balance, supplier or customer, cost, price, who; totals and its reorder figures |
| GET | `/manager/stock/overrides` | Rules the manager bent, with the reason |
| POST | `/manager/products/{id}/stock` | A purchase (`kind: received`) needs `date`, `supplier`, `ref` (FDN) and `unitCost`, or it is refused |
| GET | `/manager/stocktakes` | The counts |
| POST | `/manager/stocktakes/start` | {date, note}; one draft at a time |
| GET | `/manager/stocktakes/{id}` | Every item with book stock and what was counted |
| POST | `/manager/stocktakes/{id}/lines` | {lines:[{productId, counted}]}; each saved line keeps the book figure at that moment |
| POST | `/manager/stocktakes/{id}/approve` | Posts each variance as a "stock count" adjustment dated the day of the count |
| POST | `/manager/stocktakes/{id}/delete` | Drafts only |

Sales (`POST /cashier/orders`, and app orders) are refused with `409 ah_sale_blocked` when they would take the book below zero (counting goods sold and paid for but not yet released) or sell below the latest purchase cost. `data.problems` lists why and `data.canOverride` says whether this login may override; a manager resends with `override: "reason"`, which is kept in `wp_ah_overrides`. A line with no item, quantity or price is refused outright. Each sold line is stamped with the latest purchase cost (`_ah_unit_cost`); nobody types it.

Accountability rules: a paid order can only be cancelled by the manager, with a reason. A product with stock in the book cannot be deleted until it is counted or written off to zero. Every price or buy-price change is in the audit trail (`price_changed`). Every product has stock tracking on. The dashboard lists losses (write-offs, use by the shop, count shortages), overrides, and paid orders not released after a day, with a plain-words `todo` list.

Rules: reorder when days of stock < 15 or book < target (`reorder_level`); suggested order = max(0, target − book); average daily sales = units sold in the last 90 days ÷ 90; dead = stock with no sale in 180 days; slow = over 180 days of stock; zakat = 2.5% of the month's gross profit, matched on year and month. The tests are in `wordpress/al-hadeed-hardware/tests/run.php`.

## Purchasing, till and exceptions — `/api/manager`, `/api/cashier`, `/api/store`

| Method | Path | Who | Notes |
|---|---|---|---|
| GET | `/manager/purchasing` | manager | Purchase orders, bills, balances per supplier, returns, deliveries received without a PO in 30 days |
| POST | `/manager/purchase-orders` | manager | {supplier, expectedOn, note, lines:[{productId, qty, unitCost}]} |
| GET | `/manager/purchase-orders/{id}` | manager | Lines (ordered, received, outstanding), deliveries, bills, three-way `match` |
| POST | `/manager/purchase-orders/{id}/receive` | manager | {fdn, date, lines:[{lineId, qty}]}; only what is outstanding; part deliveries leave it open |
| POST | `/manager/purchase-orders/{id}/close` | manager | Nothing more coming |
| POST | `/manager/supplier-bills` | manager | {poId?, supplier, invoiceNo, billDate, dueDate, amount}; the same invoice number from a supplier is refused twice |
| POST | `/manager/supplier-bills/{id}/pay` | manager | {amount ≤ owed, method, ref (not for cash), date} |
| POST | `/manager/supplier-returns` | manager | {productId, qty, supplier, ref, reason, date}: out of the book (`supplier_return`) and a credit note |
| GET/POST | `/cashier/close` | cashier | Blind till count: the expected figure is only shown once the count is entered; a difference needs a note; a close cannot be redone |
| GET | `/manager/tills` | manager | Closings with over/short, and days cash was taken with no count |
| GET | `/manager/exceptions` | manager | Per person: cancellations, payments rejected, overrides, write-offs and value, price changes, deletions, till short and over |
| GET | `/store/lookup?no=AH-123` | store, manager | The order with sold, released and `qty_to_deliver` per line, `canRelease` and plain `advice` |
| POST | `/store/orders/{id}/release` | store, manager | `lines: {itemId: qty}` for a part delivery; omitted means everything left |

Stock value and cost of sales use the weighted average cost (`_ah_avg_cost`), blended at each delivery; the below-cost floor stays the latest buy price (`_ah_cost`). A partly delivered order cannot be cancelled. Receipts and the customer's app carry a QR of the order number for the store to scan.

## Workers and salaries — `/api/manager`  *(manager only)*

Everyone the shop pays, with or without a desk login. Approved salaries
and advances are expenses (`kind` `salary` / `advance`), so they reach
the cash book and the monthly report.

| Method | Path | Body / query | Notes |
|---|---|---|---|
| GET | `/manager/workers` | | `{workers, summary{active,left,wageBill,advancesOwed}, desks, basis, methods}` |
| POST | `/manager/workers` | `fullName, job, phone, idNumber, startedOn, address, payBasis (monthly\|daily), basePay, allowance, payMethod, payNumber, bankName, kinName, kinPhone, notes, userId` | Add a worker |
| GET | `/manager/workers/:id` | | `{worker, payslips, payments}` |
| POST | `/manager/workers/:id` | same as add, plus `status (active\|left), leftOn` | Change a worker |
| POST | `/manager/workers/delete` | `{ids}` | Paid slips and advances stay in the books |
| POST | `/manager/workers/:id/advance` | `amount, details, method, payRef, settle (paid\|approve)` | Recovered from later payslips |
| GET | `/manager/payroll` | `?period=YYYY-MM` | `{slips, missing, totals, months}` |
| POST | `/manager/payroll/start` | `{period}` | Drafts a slip for each active worker without one |
| POST | `/manager/payroll/slips/:id` | `daysWorked, rate, basePay, allowance, overtime, bonus, deductions, deductionNote, advanceRecovered, note` | Drafts only |
| POST | `/manager/payroll/slips/:id/delete` | | Drafts only |
| POST | `/manager/payroll/approve` | `{period, ids?, settle (approve\|cash)}` | Each slip becomes a Salary expense; paying it marks the slip paid |

## Company — `/api/company`  *(customer accounts)*

| Method | Path | Who | Purpose |
| --- | --- | --- | --- |
| GET | `/` | any company user | The company profile |
| GET | `/staff` | owner | Staff, with order counts and spend |
| POST | `/staff` | owner | Add a staff member and set a spending limit |
| PATCH | `/staff/:id` | owner | Change role, limit, or suspend |
| DELETE | `/staff/:id` | owner | Stop them ordering (suspends; history is kept) |
| GET | `/orders` | owner | Every company order, with who ordered and when |

---

## Reports — `/api/reports`  *(manager, accounts)*

All take `?period=daily|weekly|monthly` or explicit `?from=&to=`.

| Method | Path | Purpose |
| --- | --- | --- |
| GET | `/sales` | Totals, by day and by payment method |
| GET | `/best-sellers` | Quantity sold and revenue per product |
| GET | `/orders-by-stage` | Count and value per status |
| GET | `/stock-movement` | Received, released and adjusted per product |
| GET | `/staff-activity` | Actions per staff member |
| POST | `/api/manager/export` | **Manager only.** `{ "report": "business" | "monthly" | "products" }` plus `month`, `period` or `from`/`to`. Written to the audit trail. The panel turns it into Excel |

---

## Notifications — `/api/notifications`

| Method | Path | Purpose |
| --- | --- | --- |
| GET | `/` | Own notifications plus the desk's broadcasts, with an unread count |
| POST | `/:id/read` | Mark one read |
| POST | `/read-all` | Mark all read |

---

## Real-time (Socket.IO)

Connect to the same origin with the JWT:

```js
io('http://localhost:4000', { auth: { token } });
```

| Event | Payload | Sent to |
| --- | --- | --- |
| `order:new` | the order | All desks |
| `order:updated` | the order | All desks, the customer, the company owner |
| `notification` | `{ id, title, body, orderId }` | The person or the desk |

## Credit (buy now, pay later) — plugin 1.21.0

| Route | Who | What |
| --- | --- | --- |
| `GET /credit` | cashier, accounts, manager | Every credit customer: owed, limit, left, late, ageing; totals. |
| `GET /credit/{customerId}` | cashier, accounts, manager | One account, open bills (oldest first) and the full statement. |
| `POST /credit/{customerId}/payment` | cashier, manager | `{ amount, method: cash\|mobile_money\|bank\|cheque\|card, ref, note }`. Receipt and cash book. |
| `POST /manager/credit/{customerId}` | manager | Open or change: `{ limit, termsDays, status: active\|hold\|closed, note, openingBalance }`. |
| `POST /manager/credit/{customerId}/adjust` | manager | `{ kind: adjustment\|opening\|writeoff, amount (+/-), reason }`. |
| `GET /manager/credit/days?from&to` | manager | Per day: cash sales, credit sales, paid in, owed at the end. |
| `GET /manager/credit/sales-report?from&to` | manager | Every line sold, cash and credit apart (the Cash and Credit Sales Detailed Report). |
| `GET /me/credit` | the customer | Their own account, open bills and statement. |

Correcting a wrong Venus number: `POST /cashier/orders/{id}/ecn` with `{ ecn }` (cashier, accounts, manager), on an approved order. Money and stock do not change. A number already on another order is refused with `409 ah_ecn_used`. History keeps the old and new number as `ecn_changed`.

Correcting the Venus invoice on new stock: `POST /accounts/stock-in/{id}/invoice` with `{ invoice }` (accounts, cashier, manager), after it is approved. The stock and prices do not change. A number on another list is refused with `409 ah_invoice_used`. History: `stock_in_invoice`. `GET /accounts/stock-in` also gives `done`, the last 30 approved lists.

`GET /cashier/queue` gives every order waiting at Accounts, without a limit: pending, on hold and sent back, also those late or over the credit limit.

Order rows carry `item_names`, one line of what is in the order.

Selling on credit: `POST /cashier/orders/{id}/payment` with `method: "credit"` (and `creditOverride` for the manager).
Refused with `ah_credit_refused` when the credit is stopped or closed. App orders may send `onCredit: true`. When placed, they are refused only when the credit is stopped or closed. Late (`credit_pay_first` is what is late) or over the limit, the order is taken, the customer is warned at 80% and over 100%, and the order carries `credit_over`. Accounts can put it on credit without the owner, and a sale at the counter to a named customer works the same; it is written in History as `credit_override` and the manager is told. The owner is still asked for an order they already refused, and for stopped credit. A person whose "May sell on loan" is off cannot put a counter sale, or a late or over-limit order, on credit. `GET /credit/{id}?forSale=1` opens the account with the default limit when the customer has none.
