<?php
/**
 * The three tables WooCommerce does not already keep for us.
 *
 * WooCommerce holds the catalogue, the customers and the orders, so
 * none of that is duplicated here. What it has no concept of is the
 * shop's own paperwork:
 *
 *   payments  one receipt per payment taken at the counter, and whether
 *             Accounts has checked it against the till yet
 *   cash_book cash in and cash out with a running balance, which is the
 *             thing the shop actually reconciles at the end of the day
 *   events    who moved an order, from which status to which, and when
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Install {

	/** Bumped when the tables change, so an upgrade re-runs dbDelta. */
	const DB_VERSION = '1.27.0';

	public static function activate() {
		self::tables();
		AH_Roles::add();

		// The /api/... alias only exists once the rules are rebuilt.
		AH_Rest::rewrite_rules();
		flush_rewrite_rules();

		add_option( 'ah_db_version', self::DB_VERSION );
	}

	public static function deactivate() {
		// Roles and tables are left alone: deactivating a plugin should
		// not throw away the shop's receipts, and a staff member should
		// not lose their account because somebody was testing.
		flush_rewrite_rules();
	}

	/** Runs on activation, and again after an update changes DB_VERSION. */
	public static function tables() {
		global $wpdb;
		require_once ABSPATH . 'wp-admin/includes/upgrade.php';

		$charset = $wpdb->get_charset_collate();
		$p       = $wpdb->prefix;

		// Money is stored in whole shillings as BIGINT. UGX has no
		// sub-unit worth tracking, and integers cannot drift the way a
		// DECIMAL rounded in PHP eventually does.
		$sql = array();

		$sql[] = "CREATE TABLE {$p}ah_payments (
			id              BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			order_id        BIGINT UNSIGNED NOT NULL,
			receipt_no      VARCHAR(32)     NOT NULL,
			amount_due      BIGINT          NOT NULL DEFAULT 0,
			amount_paid     BIGINT          NOT NULL DEFAULT 0,
			method          VARCHAR(32)     NOT NULL,
			transaction_ref VARCHAR(191)    NULL,
			ecn             VARCHAR(64)     NULL,
			proof_file      VARCHAR(191)    NULL,
			cashier_id      BIGINT UNSIGNED NOT NULL,
			cashier_name    VARCHAR(191)    NOT NULL,
			verified        TINYINT         NOT NULL DEFAULT 0,
			verified_by     BIGINT UNSIGNED NULL,
			verifier_name   VARCHAR(191)    NULL,
			verified_at     DATETIME        NULL,
			verify_remarks  TEXT            NULL,
			created_at      DATETIME        NOT NULL,
			PRIMARY KEY (id),
			UNIQUE KEY receipt_no (receipt_no),
			KEY order_id (order_id),
			KEY verified (verified),
			KEY transaction_ref (transaction_ref),
			KEY ecn (ecn)
		) {$charset};";

		$sql[] = "CREATE TABLE {$p}ah_cash_book (
			id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			entry_date  DATE            NOT NULL,
			details     TEXT            NOT NULL,
			cash_in     BIGINT          NOT NULL DEFAULT 0,
			cash_out    BIGINT          NOT NULL DEFAULT 0,
			method      VARCHAR(32)     NULL,
			order_id    BIGINT UNSIGNED NULL,
			payment_id  BIGINT UNSIGNED NULL,
			recorded_by BIGINT UNSIGNED NOT NULL,
			created_at  DATETIME        NOT NULL,
			PRIMARY KEY (id),
			KEY entry_date (entry_date)
		) {$charset};";


		// Money going OUT of the shop that is not a customer refund:
		// transport, fuel, a part for the grinder, lunch for the crew.
		//
		// It is not the cash book. The cash book is a record of what
		// happened; this is a request that has not happened yet and may
		// never. Only when the manager approves it and the cashier pays
		// does a cash_book row appear — so the book keeps meaning
		// "money that actually moved".
		$sql[] = "CREATE TABLE {$p}ah_expenses (
			id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			ref          VARCHAR(20)     NOT NULL,
			kind         VARCHAR(32)     NOT NULL DEFAULT 'expense',
			details      TEXT            NOT NULL,
			amount       BIGINT          NOT NULL DEFAULT 0,
			method       VARCHAR(32)     NULL,
			payee        VARCHAR(191)    NULL,
			pay_number   VARCHAR(64)     NULL,
			pay_ref      VARCHAR(64)     NULL,
			status       VARCHAR(24)     NOT NULL DEFAULT 'raised',
			raised_by    BIGINT UNSIGNED NOT NULL,
			raised_desk  VARCHAR(16)     NOT NULL,
			decided_by   BIGINT UNSIGNED NULL,
			decided_at   DATETIME        NULL,
			decision_note TEXT           NULL,
			paid_by      BIGINT UNSIGNED NULL,
			paid_at      DATETIME        NULL,
			cash_book_id BIGINT UNSIGNED NULL,
			worker_id    BIGINT UNSIGNED NULL,
			payslip_id   BIGINT UNSIGNED NULL,
			created_at   DATETIME        NOT NULL,
			PRIMARY KEY (id),
			UNIQUE KEY ref (ref),
			KEY worker_id (worker_id),
			KEY status (status),
			KEY created_at (created_at)
		) {$charset};";

		// Who the shop buys from, and every message sent to them.
		//
		// The address lives here rather than on the product because a
		// supplier sells more than one thing, and because an address
		// typed into twenty products is an address corrected in
		// nineteen of them.
		$sql[] = "CREATE TABLE {$p}ah_suppliers (
			id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			name         VARCHAR(191)    NOT NULL,
			contact_name VARCHAR(191)    NULL,
			email        VARCHAR(191)    NOT NULL,
			phone        VARCHAR(32)     NULL,
			supplies     VARCHAR(191)    NULL,
			notes        TEXT            NULL,
			active       TINYINT         NOT NULL DEFAULT 1,
			last_mail_at DATETIME        NULL,
			created_by   BIGINT UNSIGNED NOT NULL,
			created_at   DATETIME        NOT NULL,
			PRIMARY KEY (id),
			UNIQUE KEY email (email),
			KEY active (active)
		) {$charset};";

		// The record of what was actually sent, kept whether it
		// succeeded or not. A failed send that leaves no trace is how a
		// shop waits three weeks for cement that was never ordered.
		$sql[] = "CREATE TABLE {$p}ah_supplier_mail (
			id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			supplier_id BIGINT UNSIGNED NOT NULL,
			to_email    VARCHAR(191)    NOT NULL,
			subject     VARCHAR(255)    NOT NULL,
			body        LONGTEXT        NOT NULL,
			item_count  INT             NOT NULL DEFAULT 0,
			sent_by     BIGINT UNSIGNED NOT NULL,
			sent_name   VARCHAR(191)    NOT NULL,
			status      VARCHAR(16)     NOT NULL DEFAULT 'sent',
			error       TEXT            NULL,
			created_at  DATETIME        NOT NULL,
			PRIMARY KEY (id),
			KEY supplier_id (supplier_id),
			KEY created_at (created_at)
		) {$charset};";

		$sql[] = "CREATE TABLE {$p}ah_events (
			id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			order_id     BIGINT UNSIGNED NOT NULL,
			stage        VARCHAR(32)     NOT NULL,
			action       VARCHAR(64)     NOT NULL,
			from_status  VARCHAR(64)     NULL,
			to_status    VARCHAR(64)     NULL,
			handled_by   BIGINT UNSIGNED NULL,
			handler_name VARCHAR(191)    NULL,
			notes        TEXT            NULL,
			created_at   DATETIME        NOT NULL,
			PRIMARY KEY (id),
			KEY order_id (order_id),
			KEY created_at (created_at)
		) {$charset};";

		// The stock book: every change to a product's count, and why.
		$sql[] = "CREATE TABLE {$p}ah_stock_moves (
			id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			product_id   BIGINT UNSIGNED NOT NULL,
			kind         VARCHAR(20)     NOT NULL,
			qty          DECIMAL(14,2)   NOT NULL DEFAULT 0,
			stock_before DECIMAL(14,2)   NOT NULL DEFAULT 0,
			stock_after  DECIMAL(14,2)   NOT NULL DEFAULT 0,
			unit_cost    BIGINT          NOT NULL DEFAULT 0,
			unit_price   BIGINT          NOT NULL DEFAULT 0,
			order_id     BIGINT UNSIGNED NOT NULL DEFAULT 0,
			supplier     VARCHAR(191)    NULL,
			ref          VARCHAR(64)     NULL,
			note         TEXT            NULL,
			user_id      BIGINT UNSIGNED NOT NULL DEFAULT 0,
			user_name    VARCHAR(191)    NULL,
			moved_on     DATE            NULL,
			count_id     BIGINT UNSIGNED NOT NULL DEFAULT 0,
			po_id        BIGINT UNSIGNED NOT NULL DEFAULT 0,
			created_at   DATETIME        NOT NULL,
			PRIMARY KEY (id),
			KEY product_id (product_id),
			KEY moved_on (moved_on),
			KEY kind (kind),
			KEY created_at (created_at)
		) {$charset};";

		// Everyone who works at the shop, whether or not they have a desk
		// login: the loaders, the driver and the guard are paid too.
		$sql[] = "CREATE TABLE {$p}ah_workers (
			id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			full_name    VARCHAR(191)    NOT NULL,
			phone        VARCHAR(32)     NULL,
			job          VARCHAR(120)    NULL,
			id_number    VARCHAR(64)     NULL,
			started_on   DATE            NULL,
			pay_basis    VARCHAR(16)     NOT NULL DEFAULT 'monthly',
			base_pay     BIGINT          NOT NULL DEFAULT 0,
			allowance    BIGINT          NOT NULL DEFAULT 0,
			pay_method   VARCHAR(32)     NULL,
			pay_number   VARCHAR(64)     NULL,
			bank_name    VARCHAR(120)    NULL,
			kin_name     VARCHAR(191)    NULL,
			kin_phone    VARCHAR(32)     NULL,
			address      VARCHAR(255)    NULL,
			notes        TEXT            NULL,
			status       VARCHAR(16)     NOT NULL DEFAULT 'active',
			left_on      DATE            NULL,
			user_id      BIGINT UNSIGNED NULL,
			created_at   DATETIME        NOT NULL,
			updated_at   DATETIME        NULL,
			PRIMARY KEY (id),
			KEY status (status)
		) {$charset};";

		// One payslip per worker per month. The name and job are copied
		// in, so a slip still reads right after the worker is deleted.
		$sql[] = "CREATE TABLE {$p}ah_payslips (
			id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			period       CHAR(7)         NOT NULL,
			worker_id    BIGINT UNSIGNED NOT NULL,
			worker_name  VARCHAR(191)    NOT NULL,
			job          VARCHAR(120)    NULL,
			pay_basis    VARCHAR(16)     NOT NULL DEFAULT 'monthly',
			rate         BIGINT          NOT NULL DEFAULT 0,
			days_worked  INT             NOT NULL DEFAULT 0,
			base_pay     BIGINT          NOT NULL DEFAULT 0,
			allowance    BIGINT          NOT NULL DEFAULT 0,
			overtime     BIGINT          NOT NULL DEFAULT 0,
			bonus        BIGINT          NOT NULL DEFAULT 0,
			deductions   BIGINT          NOT NULL DEFAULT 0,
			deduction_note VARCHAR(255)  NULL,
			advance_recovered BIGINT     NOT NULL DEFAULT 0,
			gross        BIGINT          NOT NULL DEFAULT 0,
			net          BIGINT          NOT NULL DEFAULT 0,
			status       VARCHAR(16)     NOT NULL DEFAULT 'draft',
			expense_id   BIGINT UNSIGNED NULL,
			note         TEXT            NULL,
			created_by   BIGINT UNSIGNED NOT NULL DEFAULT 0,
			created_at   DATETIME        NOT NULL,
			approved_at  DATETIME        NULL,
			paid_at      DATETIME        NULL,
			PRIMARY KEY (id),
			UNIQUE KEY period_worker (period, worker_id),
			KEY worker_id (worker_id)
		) {$charset};";

		// A stock-take: the manager counts the shelf on a date. Each line
		// keeps the book figure as it stood at that moment, so the
		// variance means the same thing after later sales.
		$sql[] = "CREATE TABLE {$p}ah_stock_counts (
			id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			count_date   DATE            NOT NULL,
			status       VARCHAR(16)     NOT NULL DEFAULT 'draft',
			note         TEXT            NULL,
			created_by   BIGINT UNSIGNED NOT NULL DEFAULT 0,
			created_name VARCHAR(191)    NULL,
			approved_by  BIGINT UNSIGNED NOT NULL DEFAULT 0,
			approved_name VARCHAR(191)   NULL,
			approved_at  DATETIME        NULL,
			created_at   DATETIME        NOT NULL,
			PRIMARY KEY (id),
			KEY status (status)
		) {$charset};";

		$sql[] = "CREATE TABLE {$p}ah_stock_count_lines (
			id             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			count_id       BIGINT UNSIGNED NOT NULL,
			product_id     BIGINT UNSIGNED NOT NULL,
			product_name   VARCHAR(191)    NOT NULL,
			book_qty       DECIMAL(14,2)   NOT NULL DEFAULT 0,
			counted_qty    DECIMAL(14,2)   NOT NULL DEFAULT 0,
			variance       DECIMAL(14,2)   NOT NULL DEFAULT 0,
			unit_cost      BIGINT          NOT NULL DEFAULT 0,
			variance_value BIGINT          NOT NULL DEFAULT 0,
			counted_by     BIGINT UNSIGNED NOT NULL DEFAULT 0,
			counted_at     DATETIME        NOT NULL,
			PRIMARY KEY (id),
			UNIQUE KEY count_product (count_id, product_id)
		) {$charset};";

		// A rule bent by the manager: a sale below cost, stock taken
		// below zero. Who did it, why, and on what.
		$sql[] = "CREATE TABLE {$p}ah_overrides (
			id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			rule         VARCHAR(32)     NOT NULL,
			product_id   BIGINT UNSIGNED NOT NULL DEFAULT 0,
			order_id     BIGINT UNSIGNED NOT NULL DEFAULT 0,
			detail       VARCHAR(255)    NULL,
			reason       TEXT            NOT NULL,
			user_id      BIGINT UNSIGNED NOT NULL DEFAULT 0,
			user_name    VARCHAR(191)    NULL,
			created_at   DATETIME        NOT NULL,
			PRIMARY KEY (id),
			KEY rule (rule),
			KEY order_id (order_id)
		) {$charset};";

		// The till at closing: what the book says should be in the drawer,
		// what the cashier counted, and the difference.
		$sql[] = "CREATE TABLE {$p}ah_till_closes (
			id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			close_date   DATE            NOT NULL,
			cashier_id   BIGINT UNSIGNED NOT NULL,
			cashier_name VARCHAR(191)    NULL,
			expected     BIGINT          NOT NULL DEFAULT 0,
			counted      BIGINT          NOT NULL DEFAULT 0,
			over_short   BIGINT          NOT NULL DEFAULT 0,
			note         TEXT            NULL,
			created_at   DATETIME        NOT NULL,
			PRIMARY KEY (id),
			UNIQUE KEY day_cashier (close_date, cashier_id)
		) {$charset};";

		// Buying: what was ordered from a supplier, what arrived against it,
		// what the supplier billed, and what has been paid.
		$sql[] = "CREATE TABLE {$p}ah_purchase_orders (
			id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			po_no         VARCHAR(32)     NOT NULL,
			supplier      VARCHAR(191)    NOT NULL,
			status        VARCHAR(16)     NOT NULL DEFAULT 'open',
			expected_on   DATE            NULL,
			note          TEXT            NULL,
			created_by    BIGINT UNSIGNED NOT NULL DEFAULT 0,
			created_name  VARCHAR(191)    NULL,
			created_at    DATETIME        NOT NULL,
			closed_at     DATETIME        NULL,
			PRIMARY KEY (id),
			UNIQUE KEY po_no (po_no),
			KEY status (status)
		) {$charset};";

		$sql[] = "CREATE TABLE {$p}ah_po_lines (
			id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			po_id         BIGINT UNSIGNED NOT NULL,
			product_id    BIGINT UNSIGNED NOT NULL,
			product_name  VARCHAR(191)    NOT NULL,
			qty_ordered   DECIMAL(14,2)   NOT NULL DEFAULT 0,
			qty_received  DECIMAL(14,2)   NOT NULL DEFAULT 0,
			unit_cost     BIGINT          NOT NULL DEFAULT 0,
			PRIMARY KEY (id),
			KEY po_id (po_id)
		) {$charset};";

		// A supplier's invoice (positive) or credit note (negative, for
		// goods sent back), and what has been paid against it.
		$sql[] = "CREATE TABLE {$p}ah_supplier_bills (
			id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			kind          VARCHAR(12)     NOT NULL DEFAULT 'bill',
			supplier      VARCHAR(191)    NOT NULL,
			po_id         BIGINT UNSIGNED NOT NULL DEFAULT 0,
			invoice_no    VARCHAR(64)     NULL,
			bill_date     DATE            NOT NULL,
			due_date      DATE            NULL,
			amount        BIGINT          NOT NULL DEFAULT 0,
			paid          BIGINT          NOT NULL DEFAULT 0,
			status        VARCHAR(12)     NOT NULL DEFAULT 'unpaid',
			note          TEXT            NULL,
			created_by    BIGINT UNSIGNED NOT NULL DEFAULT 0,
			created_name  VARCHAR(191)    NULL,
			created_at    DATETIME        NOT NULL,
			PRIMARY KEY (id),
			KEY supplier (supplier),
			KEY po_id (po_id)
		) {$charset};";

		$sql[] = "CREATE TABLE {$p}ah_bill_payments (
			id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			bill_id       BIGINT UNSIGNED NOT NULL,
			amount        BIGINT          NOT NULL DEFAULT 0,
			method        VARCHAR(32)     NULL,
			ref           VARCHAR(64)     NULL,
			paid_on       DATE            NOT NULL,
			user_id       BIGINT UNSIGNED NOT NULL DEFAULT 0,
			user_name     VARCHAR(191)    NULL,
			created_at    DATETIME        NOT NULL,
			PRIMARY KEY (id),
			KEY bill_id (bill_id)
		) {$charset};";

		// Customers who may buy on credit: how much, for how long, and
		// whether they may buy more right now.
		$sql[] = "CREATE TABLE {$p}ah_credit_accounts (
			customer_id   BIGINT UNSIGNED NOT NULL,
			credit_limit  BIGINT          NOT NULL DEFAULT 0,
			terms_days    INT             NOT NULL DEFAULT 30,
			status        VARCHAR(16)     NOT NULL DEFAULT 'active',
			note          TEXT            NULL,
			opened_by     BIGINT UNSIGNED NOT NULL DEFAULT 0,
			opened_at     DATETIME        NOT NULL,
			updated_at    DATETIME        NOT NULL,
			PRIMARY KEY (customer_id),
			KEY status (status)
		) {$charset};";

		// The credit book. A sale on credit adds (debit, plus); a payment
		// takes off (credit, minus). What a customer owes is the sum.
		$sql[] = "CREATE TABLE {$p}ah_credit_entries (
			id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			customer_id   BIGINT UNSIGNED NOT NULL,
			kind          VARCHAR(16)     NOT NULL,
			amount        BIGINT          NOT NULL DEFAULT 0,
			order_id      BIGINT UNSIGNED NOT NULL DEFAULT 0,
			method        VARCHAR(32)     NULL,
			ref           VARCHAR(64)     NULL,
			receipt_no    VARCHAR(32)     NULL,
			inv_no        VARCHAR(32)     NULL,
			note          TEXT            NULL,
			due_on        DATE            NULL,
			user_id       BIGINT UNSIGNED NOT NULL DEFAULT 0,
			user_name     VARCHAR(191)    NULL,
			entry_date    DATE            NOT NULL,
			created_at    DATETIME        NOT NULL,
			PRIMARY KEY (id),
			KEY customer_id (customer_id),
			KEY order_id (order_id),
			KEY entry_date (entry_date)
		) {$charset};";

		// Rewards: the buyer earns a percent of the profit, in shillings, kept
		// here and used as money off a later order. Positive = earned,
		// negative = used.
		$sql[] = "CREATE TABLE {$p}ah_rewards (
			id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			customer_id   BIGINT UNSIGNED NOT NULL,
			order_id      BIGINT UNSIGNED NOT NULL DEFAULT 0,
			kind          VARCHAR(16)     NOT NULL,
			amount        BIGINT          NOT NULL DEFAULT 0,
			note          VARCHAR(191)    NULL,
			created_at    DATETIME        NOT NULL,
			PRIMARY KEY (id),
			KEY customer_id (customer_id),
			KEY order_id (order_id)
		) {$charset};";

		// The books in double entry. Every money or stock line the shop
		// keeps (cash book, loan book, supplier bills and payments, stock
		// book) becomes one balanced journal entry here, once. An entry is
		// never changed: a source line that goes away is undone by a
		// second entry that turns it around.
		$sql[] = "CREATE TABLE {$p}ah_gl_accounts (
			code          VARCHAR(8)      NOT NULL,
			name          VARCHAR(120)    NOT NULL,
			type          VARCHAR(12)     NOT NULL,
			PRIMARY KEY (code)
		) {$charset};";

		$sql[] = "CREATE TABLE {$p}ah_journal (
			id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			entry_date    DATE            NOT NULL,
			source        VARCHAR(12)     NOT NULL,
			source_id     BIGINT UNSIGNED NOT NULL,
			memo          VARCHAR(255)    NOT NULL,
			amount        BIGINT          NOT NULL DEFAULT 0,
			user_name     VARCHAR(191)    NULL,
			voided        TINYINT         NOT NULL DEFAULT 0,
			created_at    DATETIME        NOT NULL,
			PRIMARY KEY (id),
			UNIQUE KEY source (source, source_id),
			KEY entry_date (entry_date)
		) {$charset};";

		$sql[] = "CREATE TABLE {$p}ah_journal_lines (
			id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			journal_id    BIGINT UNSIGNED NOT NULL,
			account       VARCHAR(8)      NOT NULL,
			debit         BIGINT          NOT NULL DEFAULT 0,
			credit        BIGINT          NOT NULL DEFAULT 0,
			PRIMARY KEY (id),
			KEY journal_id (journal_id),
			KEY account (account)
		) {$charset};";

		// Requests that wait for the owner: a loan sale made by a cashier,
		// a supplier payment above the limit. Who asked, who decided, when.
		$sql[] = "CREATE TABLE {$p}ah_approvals (
			id             BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			kind           VARCHAR(20)     NOT NULL,
			status         VARCHAR(12)     NOT NULL DEFAULT 'pending',
			ref_id         BIGINT UNSIGNED NOT NULL DEFAULT 0,
			party_id       BIGINT UNSIGNED NOT NULL DEFAULT 0,
			party_name     VARCHAR(191)    NULL,
			amount         BIGINT          NOT NULL DEFAULT 0,
			payload        TEXT            NULL,
			snapshot       TEXT            NULL,
			requested_by   BIGINT UNSIGNED NOT NULL DEFAULT 0,
			requested_name VARCHAR(191)    NULL,
			requested_at   DATETIME        NOT NULL,
			decided_by     BIGINT UNSIGNED NULL,
			decided_name   VARCHAR(191)    NULL,
			decided_at     DATETIME        NULL,
			note           TEXT            NULL,
			done_ref       VARCHAR(64)     NULL,
			PRIMARY KEY (id),
			KEY status (status),
			KEY ref (kind, ref_id)
		) {$charset};";

		// "I have paid": a customer tells the shop about money sent for
		// their loan. Nothing comes off until a cashier confirms it.
		$sql[] = "CREATE TABLE {$p}ah_pay_notices (
			id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			customer_id  BIGINT UNSIGNED NOT NULL,
			amount       BIGINT          NOT NULL DEFAULT 0,
			how          VARCHAR(12)     NOT NULL,
			ref          VARCHAR(64)     NULL,
			payer_name   VARCHAR(191)    NULL,
			payer_phone  VARCHAR(32)     NULL,
			payer_plate  VARCHAR(20)     NULL,
			note         TEXT            NULL,
			status       VARCHAR(12)     NOT NULL DEFAULT 'pending',
			created_at   DATETIME        NOT NULL,
			decided_by   BIGINT UNSIGNED NULL,
			decided_name VARCHAR(191)    NULL,
			decided_at   DATETIME        NULL,
			reason       TEXT            NULL,
			receipt_no   VARCHAR(40)     NULL,
			number       VARCHAR(20)     NULL,
			told         BIGINT          NULL,
			PRIMARY KEY (id),
			KEY status (status),
			KEY customer (customer_id)
		) {$charset};";

		// Stock in: the manager lists it, the store counts it, Accounts
		// types the Venus invoice, then the stock goes up.
		$sql[] = "CREATE TABLE {$p}ah_stock_in (
			id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			status        VARCHAR(12)     NOT NULL DEFAULT 'store',
			items         LONGTEXT        NULL,
			note          TEXT            NULL,
			created_by    BIGINT UNSIGNED NOT NULL DEFAULT 0,
			created_name  VARCHAR(191)    NOT NULL DEFAULT '',
			created_at    DATETIME        NOT NULL,
			store_by      BIGINT UNSIGNED NULL,
			store_name    VARCHAR(191)    NULL,
			store_at      DATETIME        NULL,
			store_note    TEXT            NULL,
			accounts_by   BIGINT UNSIGNED NULL,
			accounts_name VARCHAR(191)    NULL,
			accounts_at   DATETIME        NULL,
			invoice       VARCHAR(64)     NULL,
			efris         VARCHAR(64)     NULL,
			accounts_note TEXT            NULL,
			PRIMARY KEY (id),
			KEY status (status)
		) {$charset};";

		// A customer asks for a discount at checkout; only the manager answers.
		$sql[] = "CREATE TABLE {$p}ah_discounts (
			id           BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			order_id     BIGINT UNSIGNED NOT NULL,
			customer_id  BIGINT UNSIGNED NOT NULL DEFAULT 0,
			asked        BIGINT          NOT NULL DEFAULT 0,
			given        BIGINT          NOT NULL DEFAULT 0,
			total        BIGINT          NOT NULL DEFAULT 0,
			item_id      BIGINT UNSIGNED NOT NULL DEFAULT 0,
			item_name    VARCHAR(191)    NOT NULL DEFAULT '',
			note         TEXT            NULL,
			reply        TEXT            NULL,
			status       VARCHAR(12)     NOT NULL DEFAULT 'pending',
			created_at   DATETIME        NOT NULL,
			decided_by   BIGINT UNSIGNED NULL,
			decided_name VARCHAR(191)    NULL,
			decided_at   DATETIME        NULL,
			PRIMARY KEY (id),
			KEY status (status),
			KEY order_id (order_id)
		) {$charset};";

		// Goods a customer brings back: asked in the app, received at the
		// store with a photo, approved by Accounts (off the loan, back
		// into stock).
		$sql[] = "CREATE TABLE {$p}ah_returns (
			id            BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			order_id      BIGINT UNSIGNED NOT NULL,
			customer_id   BIGINT UNSIGNED NOT NULL DEFAULT 0,
			goods         TEXT            NOT NULL,
			amount        BIGINT          NOT NULL DEFAULT 0,
			reason        TEXT            NULL,
			status        VARCHAR(12)     NOT NULL DEFAULT 'asked',
			photo         VARCHAR(191)    NOT NULL DEFAULT '',
			store_note    TEXT            NULL,
			received_by   BIGINT UNSIGNED NULL,
			received_name VARCHAR(191)    NULL,
			received_at   DATETIME        NULL,
			decided_by    BIGINT UNSIGNED NULL,
			decided_name  VARCHAR(191)    NULL,
			decided_at    DATETIME        NULL,
			reply         TEXT            NULL,
			created_at    DATETIME        NOT NULL,
			PRIMARY KEY (id),
			KEY status (status),
			KEY order_id (order_id),
			KEY customer_id (customer_id)
		) {$charset};";

		// People who order on a customer's account from their own phone.
		$sql[] = "CREATE TABLE {$p}ah_members (
			id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			customer_id BIGINT UNSIGNED NOT NULL,
			name        VARCHAR(191)    NOT NULL,
			phone       VARCHAR(32)     NOT NULL,
			status      VARCHAR(12)     NOT NULL DEFAULT 'active',
			added_by    BIGINT UNSIGNED NOT NULL DEFAULT 0,
			added_name  VARCHAR(191)    NOT NULL DEFAULT '',
			last_login  DATETIME        NULL,
			created_at  DATETIME        NOT NULL,
			PRIMARY KEY (id),
			KEY phone (phone),
			KEY customer (customer_id)
		) {$charset};";

		// One-time codes for phone login, for customers who order on the
		// app rather than through the website checkout.
		$sql[] = "CREATE TABLE {$p}ah_otp (
			id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
			phone      VARCHAR(32)     NOT NULL,
			code       VARCHAR(8)      NOT NULL,
			expires_at DATETIME        NOT NULL,
			consumed   TINYINT         NOT NULL DEFAULT 0,
			created_at DATETIME        NOT NULL,
			PRIMARY KEY (id),
			KEY phone (phone)
		) {$charset};";

		foreach ( $sql as $statement ) {
			dbDelta( $statement );
		}
	}

	/** Called on every load; cheap, and catches an upgrade by FTP. */
	public static function maybe_upgrade() {
		if ( get_option( 'ah_db_version' ) === self::DB_VERSION ) {
			return;
		}
		self::tables();
		AH_Roles::add();
		self::open_the_books();
		self::track_everything();
		self::one_figure();
		if ( class_exists( 'AH_PayNotices' ) ) {
			AH_PayNotices::fill_told();
		}
		if ( class_exists( 'AH_Books' ) ) {
			AH_Books::seed_accounts();
		}
		// Give every credit note already in the books a number from the one
		// sequence, so none still shows the order number. WooCommerce's order
		// functions are not ready this early, so it runs on the next `init`.
		update_option( 'ah_cn_renumber', 1, false );
		// Give every payment already in the books an invoice number
		// (INV-00001, INV-00002 …) from its own running sequence, in the
		// order they happened. Runs on the next `init`, same as the notes.
		update_option( 'ah_inv_fill', 1, false );
		// Orders half-saved by the old build_order fault kept their items but
		// a zero total (the fatal struck before calculate_totals ran). Add
		// their totals back from the lines, once, on the next `init`.
		update_option( 'ah_fix_totals', 1, false );
		// Cashier and Accounts are one desk now: every cashier becomes Accounts.
		foreach ( get_users( array( 'role' => 'ah_cashier' ) ) as $u ) {
			$u->set_role( 'ah_accounts' );
			if ( class_exists( 'AH_Flow' ) ) {
				AH_Flow::log_event( 0, 'manager', 'staff_moved', null, null, null, $u->display_name . ' · Cashier is now Accounts' );
			}
		}
		update_option( 'ah_db_version', self::DB_VERSION );
	}

	/**
	 * Give back a total to any order that has priced items but a stored
	 * total of zero — the mark of an order half-saved before the
	 * build_order fault was fixed. The lines still carry their prices, so
	 * calculate_totals() simply adds them up again. An order that is truly
	 * zero (no priced lines) is left alone. One-time, gated by an option,
	 * run on `init` where WooCommerce's order functions are ready.
	 */
	public static function maybe_fix_totals() {
		if ( ! get_option( 'ah_fix_totals' ) || ! function_exists( 'wc_get_orders' ) ) {
			return;
		}
		delete_option( 'ah_fix_totals' );

		$ids = (array) wc_get_orders( array(
			'limit'  => -1,
			'return' => 'ids',
			'status' => array_keys( wc_get_order_statuses() ),
		) );
		foreach ( $ids as $id ) {
			$order = wc_get_order( $id );
			if ( ! $order || (float) $order->get_total() > 0 ) {
				continue;
			}
			$sum = 0;
			foreach ( $order->get_items() as $it ) {
				$sum += (float) $it->get_total();
			}
			// Only touch an order that really has money on its lines.
			if ( $sum <= 0 ) {
				continue;
			}
			$order->calculate_totals( false );
			$order->save();
		}
	}

	/**
	 * Start the stock book where the shelf stands.
	 *
	 * Stock is now the sum of the book's lines. A product whose count was
	 * set before the book existed, or by hand in the shop's back office,
	 * would sum to the wrong figure, so each one gets a single opening
	 * line for the difference. Nothing already written is changed.
	 */
	/**
	 * Every product counted. One left "not counted" can be sold without
	 * the shop ever knowing how many it had, so each is switched on with
	 * the stock book's own figure.
	 */
	/**
	 * One stock figure. Where WooCommerce's own count had drifted from the
	 * stock book (a count added on top of an old figure), it is set to the
	 * book, which is what every stock-take and ledger shows.
	 */
	public static function one_figure() {
		if ( ! class_exists( 'AH_Ledger' ) ) {
			return;
		}
		$book = AH_Ledger::book();
		$ids  = get_posts( array( 'post_type' => 'product', 'post_status' => 'any', 'numberposts' => -1, 'fields' => 'ids' ) );
		foreach ( $ids as $id ) {
			$want = isset( $book[ $id ] ) ? $book[ $id ] : 0;
			if ( abs( (float) get_post_meta( $id, '_stock', true ) - $want ) > 0.005 ) {
				update_post_meta( $id, '_manage_stock', 'yes' );
				update_post_meta( $id, '_stock', $want );
				update_post_meta( $id, '_stock_status', $want > 0 ? 'instock' : 'outofstock' );
				wc_delete_product_transients( $id );
			}
		}
	}

	public static function track_everything() {
		$ids = get_posts( array( 'post_type' => 'product', 'post_status' => 'any', 'numberposts' => -1, 'fields' => 'ids' ) );
		foreach ( $ids as $id ) {
			if ( 'yes' === get_post_meta( $id, '_manage_stock', true ) ) {
				continue;
			}
			update_post_meta( $id, '_manage_stock', 'yes' );
			$book = class_exists( 'AH_Ledger' ) ? AH_Ledger::book( $id ) : 0;
			update_post_meta( $id, '_stock', $book );
			update_post_meta( $id, '_stock_status', $book > 0 ? 'instock' : 'outofstock' );
			wc_delete_product_transients( $id );
		}
	}

	public static function open_the_books() {
		global $wpdb;
		if ( get_option( 'ah_books_opened' ) ) {
			return;
		}
		$moves = self::table( 'stock_moves' );
		$sums  = array();
		foreach ( (array) $wpdb->get_results( "SELECT product_id, COALESCE(SUM(qty),0) AS q FROM {$moves} GROUP BY product_id", ARRAY_A ) as $r ) {
			$sums[ (int) $r['product_id'] ] = (int) $r['q'];
		}
		$ids = get_posts( array( 'post_type' => 'product', 'post_status' => 'any', 'numberposts' => -1, 'fields' => 'ids' ) );
		foreach ( $ids as $id ) {
			if ( 'yes' !== get_post_meta( $id, '_manage_stock', true ) ) {
				continue;
			}
			$shelf = (int) get_post_meta( $id, '_stock', true );
			$book  = isset( $sums[ $id ] ) ? $sums[ $id ] : 0;
			if ( $shelf === $book ) {
				continue;
			}
			$wpdb->insert( $moves, array(
				'product_id'   => (int) $id,
				'kind'         => 'opening',
				'qty'          => $shelf - $book,
				'stock_before' => $book,
				'stock_after'  => $shelf,
				'unit_cost'    => (int) get_post_meta( $id, '_ah_cost', true ),
				'note'         => 'Opening balance: the stock book starts at the shelf count',
				'user_name'    => 'The shop',
				'moved_on'     => current_time( 'Y-m-d' ),
				'created_at'   => current_time( 'mysql' ),
			) );
		}
		update_option( 'ah_books_opened', current_time( 'mysql' ) );
	}

	public static function table( $name ) {
		global $wpdb;
		return $wpdb->prefix . 'ah_' . $name;
	}
}

add_action( 'plugins_loaded', array( 'AH_Install', 'maybe_upgrade' ), 20 );
// The credit-note renumber waits for WooCommerce to be ready.
add_action( 'init', array( 'AH_Credit', 'maybe_renumber' ), 20 );
// The one-time invoice-number backfill for payments already in the books.
add_action( 'init', array( 'AH_Credit', 'maybe_fill_invoices' ), 20 );
// The one-time repair of zero-total orders left by the old build_order fault.
add_action( 'init', array( 'AH_Install', 'maybe_fix_totals' ), 20 );
