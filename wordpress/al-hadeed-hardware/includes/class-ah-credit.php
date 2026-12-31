<?php
/**
 * Selling on credit ("on account"), and getting the money in.
 *
 * How it works, the way hardware shops do it:
 *
 *   - Only the manager opens credit for a customer, and sets how much
 *     they may owe (the limit) and how many days they have to pay (the
 *     terms). He can stop it (hold) or close it at any time.
 *   - A sale on credit goes through the counter like any sale, but the
 *     cashier puts it "on account" instead of taking money. It adds to
 *     what the customer owes. No money goes in the cash book.
 *   - It is refused when the new total would pass the limit, when a bill
 *     is past its days, or when the account is on hold. The customer can
 *     pay something off first, or pay cash. Only the manager can let it
 *     through anyway, with a reason that is written down.
 *   - An order placed in the app is taken even when a bill is late
 *     or the limit is passed: the customer is only warned, and Accounts can
 *     finish it. The rule above holds for sales made at the counter.
 *   - A payment on account takes off what is owed, oldest bill first,
 *     and goes in the cash book as money in, with a receipt.
 *   - Every line is kept: date, bill, what was added, what was paid, and
 *     the balance after, like the shop's own notebook.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Credit {

	const KINDS = array(
		'sale'       => 'Goods taken on credit',
		'payment'    => 'Payment',
		'opening'    => 'Old credit from before',
		'adjustment' => 'Correction',
		'writeoff'   => 'Written off',
		'reversal'   => 'Sale cancelled',
		'return'     => 'Goods returned',
		'discount'   => 'Discount',
	);

	private static function t( $name ) {
		return AH_Install::table( $name );
	}

	private static function err( $code, $message, $status = 400 ) {
		return new WP_Error( $code, $message, array( 'status' => $status ) );
	}

	public static function init() {
		// A paid credit order that is cancelled comes off what is owed.
		add_action( 'ah_order_moved', array( __CLASS__, 'on_move' ), 10, 2 );
	}

	public static function routes() {
		$ns      = AH_Rest::NS;
		$get     = WP_REST_Server::READABLE;
		$post    = WP_REST_Server::CREATABLE;
		$manager = AH_Rest::desk( array( 'manager' ) );
		$desks   = AH_Rest::desk( array( 'cashier', 'accounts', 'manager' ) );

		// The manager's overview, and the day's cash and credit sales.
		register_rest_route( $ns, '/manager/credit', array( 'methods' => $get, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'overview' ) ) );
		register_rest_route( $ns, '/manager/credit/days', array( 'methods' => $get, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'days' ) ) );
		register_rest_route( $ns, '/manager/credit/sales-report', array( 'methods' => $get, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'sales_report' ) ) );
		// Take loan accounts away, with everything on them.
		register_rest_route( $ns, '/manager/credit/delete', array( 'methods' => $post, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'delete_accounts' ) ) );
		// Open or change an account; correct a balance.
		register_rest_route( $ns, '/manager/credit/(?P<id>\d+)', array( 'methods' => $post, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'save_account' ) ) );
		register_rest_route( $ns, '/manager/credit/(?P<id>\d+)/adjust', array( 'methods' => $post, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'adjust' ) ) );
		// The same list for the cashier and accounts, who take payments.
		register_rest_route( $ns, '/credit', array( 'methods' => $get, 'permission_callback' => $desks, 'callback' => array( __CLASS__, 'overview' ) ) );
		// One customer's account and statement; taking a payment on it.
		register_rest_route( $ns, '/credit/(?P<id>\d+)', array( 'methods' => $get, 'permission_callback' => $desks, 'callback' => array( __CLASS__, 'one' ) ) );
		register_rest_route( $ns, '/credit/(?P<id>\d+)/payment', array( 'methods' => $post, 'permission_callback' => AH_Rest::desk( array( 'cashier', 'manager' ) ), 'callback' => array( __CLASS__, 'pay' ) ) );
		// The customer's own account, in the app.
		register_rest_route( $ns, '/me/credit', array( 'methods' => $get, 'permission_callback' => array( 'AH_Rest', 'signed_in' ), 'callback' => array( __CLASS__, 'mine' ) ) );
	}

	// -----------------------------------------------------------------
	// Reading
	// -----------------------------------------------------------------

	public static function account( $customer_id ) {
		global $wpdb;
		$row = $wpdb->get_row( $wpdb->prepare( 'SELECT * FROM ' . self::t( 'credit_accounts' ) . ' WHERE customer_id = %d', $customer_id ), ARRAY_A );
		return $row ?: null;
	}

	public static function balance( $customer_id ) {
		global $wpdb;
		return (int) $wpdb->get_var( $wpdb->prepare( 'SELECT COALESCE(SUM(amount),0) FROM ' . self::t( 'credit_entries' ) . ' WHERE customer_id = %d', $customer_id ) );
	}

	/**
	 * The credit's reference number, the one the customer sees: CR and
	 * the order's number (AH-333 → CR-333), so it is the same from the
	 * day it is asked for to the day it is paid. A credit with no order
	 * (an old one from the notebook, a correction) gets CR-E and its line.
	 */
	public static function ref( $order_id, $entry_id = 0 ) {
		$o = $order_id ? wc_get_order( (int) $order_id ) : null;
		if ( $o ) {
			// The order's own number (AH-123): the same everywhere.
			return AH_Shape::order_no( $o );
		}
		return $entry_id ? 'CR-E' . (int) $entry_id : '';
	}

	/**
	 * What is still unpaid, bill by bill, after payments are taken off
	 * the oldest bills first. Each: amount left, date, due date.
	 */
	public static function open_bills( $customer_id ) {
		return array_values( array_filter( self::bills( $customer_id ), function ( $b ) {
			return $b['left'] > 0;
		} ) );
	}

	/**
	 * The bills paid to the last shilling, the last one cleared first, each
	 * with the day it was cleared. Cancelled sales are not in here.
	 */
	public static function paid_bills( $customer_id, $limit = 50 ) {
		$list = array_values( array_filter( self::bills( $customer_id ), function ( $b ) {
			return $b['left'] <= 0;
		} ) );
		usort( $list, function ( $a, $b ) {
			return strcmp( $b['paidOn'], $a['paidOn'] ) ?: $b['id'] - $a['id'];
		} );
		$list = array_slice( $list, 0, $limit );
		foreach ( $list as &$b ) {
			$b['details'] = $b['orderId'] ? self::item_lines( wc_get_order( $b['orderId'] ), true ) : array();
		}
		unset( $b );
		return $list;
	}

	/** Every bill, paid or not, oldest first, with what is left on it. */
	private static function bills( $customer_id ) {
		global $wpdb;
		$rows = $wpdb->get_results( $wpdb->prepare(
			'SELECT id, kind, amount, order_id, receipt_no, entry_date, due_on FROM ' . self::t( 'credit_entries' ) . ' WHERE customer_id = %d ORDER BY entry_date, id',
			$customer_id
		), ARRAY_A );
		// A cancelled sale takes off its own bill, not the oldest one.
		$undone = array();
		foreach ( (array) $rows as $r ) {
			if ( 'reversal' === $r['kind'] && (int) $r['order_id'] ) {
				$undone[ (int) $r['order_id'] ] = ( $undone[ (int) $r['order_id'] ] ?? 0 ) - (int) $r['amount'];
			}
		}
		$bills = array();
		$paid  = 0;
		$when  = array(); // Each time money came off: the day, and all so far.
		foreach ( (array) $rows as $r ) {
			$a = (int) $r['amount'];
			if ( 'reversal' === $r['kind'] && (int) $r['order_id'] ) {
				continue;
			}
			if ( 'sale' === $r['kind'] && ! empty( $undone[ (int) $r['order_id'] ] ) ) {
				$take                            = min( $a, $undone[ (int) $r['order_id'] ] );
				$a                              -= $take;
				$undone[ (int) $r['order_id'] ] -= $take;
				if ( $a <= 0 ) {
					continue;
				}
			}
			if ( $a > 0 ) {
				$o_bill  = $r['order_id'] ? wc_get_order( (int) $r['order_id'] ) : null;
				$bills[] = array(
					'id'      => (int) $r['id'],
					'left'    => $a,
					'amount'  => $a,
					'date'    => $r['entry_date'],
					'due'     => $r['due_on'] ?: $r['entry_date'],
					'ref'     => $r['receipt_no'],
					'creditRef' => self::ref( (int) $r['order_id'], (int) $r['id'] ),
					'orderId' => (int) $r['order_id'],
					'orderNo' => $o_bill ? AH_Shape::order_no( $o_bill ) : null,
					'orderedBy' => $o_bill ? AH_Members::line( $o_bill ) : '',
					// The Venus invoice number (ECN), if the cashier typed one.
					'venus'   => $o_bill ? trim( (string) $o_bill->get_meta( '_ah_ecn' ) ) : '',
				);
			} else {
				$paid  += -$a;
				$when[] = array( $r['entry_date'], $paid );
			}
		}
		// Oldest first.
		$sum = 0;
		foreach ( $bills as &$b ) {
			$take        = min( $paid, $b['left'] );
			$b['left']  -= $take;
			$paid       -= $take;
			$sum        += $b['amount'];
			$b['paidOn'] = '';
			if ( $b['left'] <= 0 ) {
				// The day enough had come in. Paid ahead: the day it was taken.
				$b['paidOn'] = $b['date'];
				foreach ( $when as $w ) {
					if ( $w[1] >= $sum ) {
						$b['paidOn'] = max( $w[0], $b['date'] );
						break;
					}
				}
			}
		}
		unset( $b );
		return $bills;
	}

	/** Days since a date. */
	private static function days_since( $date ) {
		return (int) floor( ( current_time( 'timestamp' ) - strtotime( $date . ' 00:00:00' ) ) / DAY_IN_SECONDS );
	}

	/** Everything the screens show about one account. */
	public static function summary( $customer_id, $account = null ) {
		$account = $account ?: self::account( $customer_id );
		$owed    = self::balance( $customer_id );
		$bills   = self::open_bills( $customer_id );
		$today   = current_time( 'Y-m-d' );
		$age     = array( 'current' => 0, 'd30' => 0, 'd60' => 0, 'd90' => 0, 'over90' => 0 );
		$overdue = 0;
		$oldest  = null;
		$next    = null;
		foreach ( $bills as $b ) {
			$days = self::days_since( $b['date'] );
			if ( $days <= 7 ) {
				$age['current'] += $b['left'];
			} elseif ( $days <= 30 ) {
				$age['d30'] += $b['left'];
			} elseif ( $days <= 60 ) {
				$age['d60'] += $b['left'];
			} elseif ( $days <= 90 ) {
				$age['d90'] += $b['left'];
			} else {
				$age['over90'] += $b['left'];
			}
			if ( $b['due'] < $today ) {
				$overdue += $b['left'];
			} elseif ( null === $next || $b['due'] < $next ) {
				$next = $b['due'];
			}
			if ( null === $oldest ) {
				$oldest = $b['date'];
			}
		}
		$limit  = $account ? (int) $account['credit_limit'] : 0;
		$status = $account ? $account['status'] : 'none';

		global $wpdb;
		$last_pay = $wpdb->get_row( $wpdb->prepare(
			"SELECT -amount AS amount, entry_date FROM " . self::t( 'credit_entries' ) . " WHERE customer_id = %d AND kind = 'payment' ORDER BY id DESC LIMIT 1",
			$customer_id
		), ARRAY_A );

		// All the money that came for this credit, and how many times.
		$paid = $wpdb->get_row( $wpdb->prepare(
			"SELECT COALESCE(SUM(-amount),0) AS total, COUNT(*) AS n FROM " . self::t( 'credit_entries' ) . " WHERE customer_id = %d AND kind = 'payment'",
			$customer_id
		), ARRAY_A );

		$user = get_user_by( 'id', $customer_id );
		return array(
			'customerId'  => (int) $customer_id,
			'name'        => $user ? $user->display_name : 'Customer #' . $customer_id,
			'phone'       => $user ? ( get_user_meta( $customer_id, 'ah_phone', true ) ?: get_user_meta( $customer_id, 'billing_phone', true ) ) : '',
			'status'      => $status,
			'limit'       => $limit,
			'termsDays'   => $account ? (int) $account['terms_days'] : 0,
			'note'        => $account ? (string) $account['note'] : '',
			'owed'        => $owed,
			'paid'        => $paid ? (int) $paid['total'] : 0,
			'payments'    => $paid ? (int) $paid['n'] : 0,
			// Money paid in advance and not yet used.
			'advance'     => max( 0, -$owed ),
			'available'   => max( 0, $limit - $owed ),
			'used'        => $limit > 0 ? round( $owed / $limit * 100, 1 ) : null,
			'overdue'     => $overdue,
			'oldestBill'  => $oldest,
			'oldestDays'  => $oldest ? self::days_since( $oldest ) : 0,
			'nextDue'     => $next,
			'aging'       => $age,
			'lastPayment' => $last_pay ? array( 'amount' => (int) $last_pay['amount'], 'date' => $last_pay['entry_date'] ) : null,
			'openedAt'    => $account ? substr( $account['opened_at'], 0, 10 ) : null,
			'canBuy'      => self::reason_not( $account, $owed, $overdue, 0 ) === null,
			'blocked'     => self::reason_not( $account, $owed, $overdue, 0 ),
		);
	}

	/** From this part of the limit on, the customer is warned. */
	const NEAR_LIMIT = 0.8;

	/** What is past its day to pay. */
	private static function late( $customer_id ) {
		$today = current_time( 'Y-m-d' );
		$late  = 0;
		foreach ( self::open_bills( $customer_id ) as $b ) {
			if ( $b['due'] < $today ) {
				$late += $b['left'];
			}
		}
		return $late;
	}

	/**
	 * What is late, for the warning in the app. Neither this nor the
	 * limit stops an order there: it is taken, and Accounts finishes it.
	 * Null when credit cannot be
	 * used at all (stopped or closed).
	 */
	public static function late_first( $customer_id ) {
		$acc = self::ensure_account( $customer_id );
		return $acc && 'active' === $acc['status'] ? self::late( $customer_id ) : null;
	}

	/** How far over the limit $more takes this customer. 0 when it fits. */
	public static function over_limit( $customer_id, $more, $except_order = 0 ) {
		$acc = self::account( $customer_id );
		if ( ! $acc ) {
			return 0;
		}
		$owed = self::balance( $customer_id ) + self::waiting_orders( $customer_id, $except_order );
		return max( 0, $owed + (int) $more - (int) $acc['credit_limit'] );
	}

	/**
	 * An order was just taken on credit. Tell the customer when it is the
	 * one that brings them near the limit, or over it: once each, not on
	 * every order after. The app shows it all the time.
	 */
	public static function warn_limit( $order ) {
		$customer = (int) $order->get_customer_id();
		$acc      = self::account( $customer );
		if ( ! $acc ) {
			return;
		}
		$limit  = (int) $acc['credit_limit'];
		$before = self::balance( $customer ) + self::waiting_orders( $customer, $order->get_id() );
		$after  = $before + AH_Shape::money( $order->get_total() );
		if ( $after > $limit ) {
			if ( $before <= $limit ) {
				self::tell( $customer, 'You are over your limit', sprintf( '%s: your credit is now UGX %s. That is UGX %s over your limit of UGX %s. You can still order. Please make a payment.', self::shop(), number_format( $after ), number_format( $after - $limit ), number_format( $limit ) ) );
			}
			return;
		}
		$near = $limit * self::NEAR_LIMIT;
		if ( $after >= $near && $before < $near ) {
			self::tell( $customer, 'You are near your limit', sprintf( '%s: your credit is now UGX %s. You have UGX %s left of your limit of UGX %s.', self::shop(), number_format( $after ), number_format( $limit - $after ), number_format( $limit ) ) );
		}
	}

	/**
	 * How much must be paid off before $more can go on credit: enough to
	 * clear what is late, and enough to bring the new total under the
	 * limit. 0 when it fits now. Null when credit cannot be used at all
	 * (no account, stopped or closed): then paying does not help.
	 */
	public static function to_pay_first( $customer_id, $more, $except_order = 0 ) {
		$acc = self::ensure_account( $customer_id );
		if ( ! $acc || 'active' !== $acc['status'] ) {
			return null;
		}
		// Orders taken in the app count from the moment they are placed,
		// not only once the cashier books them.
		$owed = self::balance( $customer_id ) + self::waiting_orders( $customer_id, $except_order );
		$late = self::late( $customer_id );
		$over = $owed + (int) $more - (int) $acc['credit_limit'];
		if ( $over <= 0 ) {
			return $late > 0 ? $late : 0;
		}
		// At the limit: pay back at least the part the manager set, and
		// enough to fit this order.
		$pct = max( 0, min( 100, (int) AH_Settings::get( 'credit_payback_pct' ) ) );
		return max( $late, $over, (int) ceil( max( 0, $owed ) * $pct / 100 ) );
	}

	/**
	 * Every customer may buy on account: the account opens by itself the
	 * first time it is needed, with the limit and days from Settings.
	 * Staff never get one. A closed or stopped account stays as it is.
	 */
	public static function ensure_account( $customer_id ) {
		global $wpdb;
		$acc = self::account( $customer_id );
		if ( $acc ) {
			return $acc;
		}
		$user = get_user_by( 'id', (int) $customer_id );
		if ( ! $user || AH_Roles::desk_of( $user ) ) {
			return null;
		}
		$now = current_time( 'mysql' );
		$wpdb->insert( self::t( 'credit_accounts' ), array(
			'customer_id'  => (int) $customer_id,
			'credit_limit' => max( 0, (int) AH_Settings::get( 'credit_default_limit' ) ),
			'terms_days'   => max( 1, (int) AH_Settings::get( 'credit_default_days' ) ?: 30 ),
			'status'       => 'active',
			'note'         => 'Opened by itself',
			'opened_by'    => 0,
			'opened_at'    => $now,
			'updated_at'   => $now,
		) );
		AH_Flow::log_event( 0, 'customer', 'credit_opened', null, null, (int) $customer_id, sprintf( '%s · opened by itself · limit UGX %s', $user->display_name, number_format( (int) AH_Settings::get( 'credit_default_limit' ) ) ) );
		return self::account( $customer_id );
	}

	/**
	 * Orders the customer placed on account that the cashier has not
	 * booked yet: they already count against the limit.
	 */
	public static function waiting_orders( $customer_id, $except_order = 0 ) {
		if ( ! function_exists( 'wc_get_orders' ) ) {
			return 0;
		}
		$ids = wc_get_orders( array(
			'customer_id' => (int) $customer_id,
			'status'      => array( 'pending', 'on-hold', 'ah-rejected' ),
			'limit'       => 100,
			'return'      => 'ids',
		) );
		$sum = 0;
		foreach ( $ids as $id ) {
			if ( (int) $id === (int) $except_order ) {
				continue;
			}
			$o = wc_get_order( $id );
			if ( $o && 'yes' === $o->get_meta( '_ah_wants_credit' ) && 'yes' !== $o->get_meta( '_ah_on_credit' ) ) {
				$sum += AH_Shape::money( $o->get_total() );
			}
		}
		return $sum;
	}

	/** Why more cannot go on this account now, in plain words, or null. */
	private static function reason_not( $account, $owed, $overdue, $more ) {
		if ( ! $account ) {
			return 'This customer has no loan.';
		}
		if ( 'hold' === $account['status'] ) {
			return 'Loans are stopped for this customer.';
		}
		if ( 'closed' === $account['status'] ) {
			return 'This loan is closed.';
		}
		if ( $overdue > 0 ) {
			return sprintf( 'UGX %s is late. It was due within %d days. Pay that first.', number_format( $overdue ), (int) $account['terms_days'] );
		}
		$limit = (int) $account['credit_limit'];
		if ( $owed + $more > $limit ) {
			return $more > 0
				? sprintf( 'Then the loan would be UGX %s. The loan limit is UGX %s. Only UGX %s is left.', number_format( $owed + $more ), number_format( $limit ), number_format( max( 0, $limit - $owed ) ) )
				: sprintf( 'Loan not paid: UGX %s. The loan limit is UGX %s.', number_format( $owed ), number_format( $limit ) );
		}
		return null;
	}

	/** The statement: every line with the balance after it. */
	/** A reference for a line saved without one: CN-12 for goods returned, RC-12 for a payment. */
	/** The next credit-note number in one running sequence: CN-1, CN-2, … */
	public static function next_cn() {
		$n = (int) get_option( 'ah_cn_seq', 0 ) + 1;
		update_option( 'ah_cn_seq', $n, false );
		return 'CN-' . $n;
	}

	/**
	 * One-time, on upgrade: give every credit note already in the books a
	 * number from the one sequence, oldest first — the store's reversals
	 * and returns, and the Accounts desk's cuts — so none is left showing
	 * the order number (CN-247) and no two ever share a number.
	 */
	public static function renumber_notes() {
		global $wpdb;
		if ( ! function_exists( 'wc_get_order' ) ) {
			return;
		}
		$t     = self::t( 'credit_entries' );
		$items = array();
		// Only notes with no number yet: a number, once given, never changes.
		foreach ( (array) $wpdb->get_results( "SELECT id, created_at FROM {$t} WHERE kind IN ('reversal','return','discount') AND ( ref IS NULL OR ref = '' )", ARRAY_A ) as $e ) {
			$items[] = array( 'date' => (string) $e['created_at'], 'entry' => (int) $e['id'] );
		}
		// The Accounts desk's cuts are an order meta. Read the ids straight
		// from whichever table this site keeps order meta in (the new
		// orders table, or the old post meta), so none is missed.
		$hpos = $wpdb->prefix . 'wc_orders_meta';
		$ids  = ( $wpdb->get_var( $wpdb->prepare( 'SHOW TABLES LIKE %s', $hpos ) ) === $hpos )
			? $wpdb->get_col( "SELECT DISTINCT order_id FROM {$hpos} WHERE meta_key = '_ah_desk_cut'" )
			: array();
		if ( ! $ids ) {
			$ids = $wpdb->get_col( "SELECT DISTINCT post_id FROM {$wpdb->postmeta} WHERE meta_key = '_ah_desk_cut'" );
		}
		foreach ( (array) $ids as $oid ) {
			$o = wc_get_order( (int) $oid );
			if ( ! $o || (int) $o->get_meta( '_ah_desk_cut' ) <= 0 || '' !== (string) $o->get_meta( '_ah_desk_cut_cn' ) ) {
				continue;
			}
			$d       = $o->get_date_created();
			$items[] = array( 'date' => $d ? $d->date( 'Y-m-d H:i:s' ) : '', 'order' => (int) $oid );
		}
		// Oldest first. The running counter is never reset, so numbers that
		// were already given keep exactly the number they had.
		usort( $items, function ( $a, $b ) {
			return strcmp( $a['date'], $b['date'] ) ?: ( ( $a['entry'] ?? 0 ) <=> ( $b['entry'] ?? 0 ) );
		} );
		foreach ( $items as $it ) {
			$cn = self::next_cn();
			if ( isset( $it['entry'] ) ) {
				$wpdb->update( $t, array( 'ref' => $cn ), array( 'id' => (int) $it['entry'] ) );
			} else {
				$o = wc_get_order( (int) $it['order'] );
				if ( $o ) {
					$o->update_meta_data( '_ah_desk_cut_cn', $cn );
					$o->save_meta_data();
				}
			}
		}
	}

	/**
	 * Runs the one-time renumber once, on `init`, where WooCommerce's order
	 * functions are ready (they are not yet on `plugins_loaded`, where the
	 * upgrade itself runs). Gated by an option so it happens only once.
	 */
	public static function maybe_renumber() {
		if ( ! get_option( 'ah_cn_renumber' ) || ! function_exists( 'wc_get_order' ) ) {
			return;
		}
		delete_option( 'ah_cn_renumber' );
		self::renumber_notes();
	}

	/**
	 * The next invoice number for a payment, from its own running sequence:
	 * INV-00001, INV-00002 … Separate from the PD receipt the payment also
	 * gets, and from the order's Venus invoice. One atomic step, so two
	 * payments at the same instant never share a number.
	 */
	public static function next_inv() {
		global $wpdb;
		$wpdb->query( $wpdb->prepare(
			"INSERT INTO {$wpdb->options} (option_name, option_value, autoload)
			 VALUES (%s, %d, 'no')
			 ON DUPLICATE KEY UPDATE option_value = option_value + 1",
			'ah_inv_seq',
			1
		) );
		wp_cache_delete( 'ah_inv_seq', 'options' );
		$n = (int) get_option( 'ah_inv_seq', 1 );
		return 'INV-' . str_pad( $n, 5, '0', STR_PAD_LEFT );
	}

	/**
	 * One-time, on upgrade: give every payment already in the books an
	 * invoice number, oldest first, so none is left without one. A number,
	 * once given, never changes.
	 */
	public static function fill_invoices() {
		global $wpdb;
		$t   = self::t( 'credit_entries' );
		$ids = (array) $wpdb->get_col( "SELECT id FROM {$t} WHERE kind = 'payment' AND ( inv_no IS NULL OR inv_no = '' ) ORDER BY id ASC" );
		foreach ( $ids as $id ) {
			$wpdb->update( $t, array( 'inv_no' => self::next_inv() ), array( 'id' => (int) $id ) );
		}
	}

	/** Runs the one-time invoice backfill once, gated by an option. */
	public static function maybe_fill_invoices() {
		if ( ! get_option( 'ah_inv_fill' ) ) {
			return;
		}
		delete_option( 'ah_inv_fill' );
		self::fill_invoices();
	}

	public static function line_ref( $kind, $entry_id, $order_id = 0 ) {
		switch ( $kind ) {
			case 'payment':
				return 'RC-' . $entry_id;
			case 'reversal':
			case 'return':
				return 'CN-' . $entry_id;
			case 'discount':
				return 'DN-' . $entry_id;
			case 'writeoff':
				return 'WO-' . $entry_id;
			case 'adjustment':
				return 'JV-' . $entry_id;
			default:
				return self::ref( $order_id, $entry_id );
		}
	}

	/** "Customer said 10,000,000. We received 9,000,000." */
	public static function short_note( $e, $short ) {
		$got = -(int) $e['amount'];
		return sprintf( 'Customer said %s. We received %s.', number_format( $got + $short ), number_format( $got ) );
	}

	/**
	 * A payment line's own number, and how much less came than the
	 * customer said. $told comes from AH_PayNotices::by_receipt().
	 */
	public static function pay_line( $e, $told ) {
		$n    = $told[ (string) $e['receipt_no'] ] ?? null;
		$got  = -(int) $e['amount'];
		$said = $n ? (int) $n['told'] : 0;
		return array(
			'no'    => $n ? $n['number'] : (string) ( $e['receipt_no'] ?: ( $e['ref'] ?: self::line_ref( 'payment', (int) $e['id'] ) ) ),
			'short' => $got > 0 && $said > $got ? $said - $got : 0,
		);
	}

	/**
	 * Every product on an order, one short line each: "Name - qty @ price".
	 * The statement uses this to show the full details of a line, not just
	 * its total. Quantities are the amount ordered, or with $given what was
	 * given and paid for.
	 */
	public static function item_lines( $order, $given = false ) {
		if ( ! $order instanceof WC_Order ) {
			return array();
		}
		$out = array();
		foreach ( AH_Shape::items( $order ) as $it ) {
			$qty  = $given ? $it['quantity'] : ( $it['qty_ordered'] ?: $it['quantity'] );
			if ( $given && $qty <= 0 ) {
				continue;
			}
			$qty  = rtrim( rtrim( number_format( (float) $qty, 2, '.', '' ), '0' ), '.' );
			$out[] = sprintf( '%s - %s @ %s', $it['product_name'], $qty, number_format( (int) $it['unit_price'] ) );
		}
		return $out;
	}

	public static function statement( $customer_id, $limit = 500 ) {
		global $wpdb;
		$rows = $wpdb->get_results( $wpdb->prepare(
			'SELECT * FROM ' . self::t( 'credit_entries' ) . ' WHERE customer_id = %d ORDER BY entry_date, id',
			$customer_id
		), ARRAY_A );
		$bal  = 0;
		$out  = array();
		$told = AH_PayNotices::by_receipt( (int) $customer_id );
		foreach ( (array) $rows as $r ) {
			$co  = null;
			$a   = (int) $r['amount'];
			$pay = 'payment' === $r['kind'] ? self::pay_line( $r, $told ) : null;
			// Less came than they said: the line shows what they said, and
			// the next line puts back what did not come.
			$a   -= $pay ? $pay['short'] : 0;
			// Goods on credit that Accounts gave less of (not enough stock):
			// the line shows the order as made, the next takes off the gap.
			$cut = 0;
			if ( 'sale' === $r['kind'] && $r['order_id'] && ( $co = wc_get_order( (int) $r['order_id'] ) ) ) {
				$cut = (int) $co->get_meta( '_ah_desk_cut' );
				$a  += $cut;
			}
			$bal += $a;
			$out[] = array(
				'id'      => (int) $r['id'],
				'date'    => $r['entry_date'],
				'kind'    => $r['kind'],
				// The store or Accounts did not have it: say so, not "cancelled".
				'what'    => 'reversal' === $r['kind'] && 0 === stripos( (string) $r['note'], 'Not given' ) ? 'Not given' : ( self::KINDS[ $r['kind'] ] ?? $r['kind'] ),
				'debit'   => $a > 0 ? $a : 0,
				'credit'  => $a < 0 ? -$a : 0,
				'balance' => $bal,
				// Every line has a number. Goods on credit: the order number
				// (AH-123). A payment: its receipt (PD-00845) -- the same PD
				// the customer saw while it waited at Accounts, never an INV.
				'ref'     => $pay ? $pay['no'] : ( 'sale' === $r['kind'] && $r['order_id'] ? ( $co && '' !== trim( (string) $co->get_meta( '_ah_ecn' ) ) ? trim( (string) $co->get_meta( '_ah_ecn' ) ) : self::ref( (int) $r['order_id'], (int) $r['id'] ) ) : ( $r['receipt_no'] ?: ( $r['ref'] ?: self::line_ref( $r['kind'], (int) $r['id'], (int) $r['order_id'] ) ) ) ),
				// A recorded payment has a receipt to download; its number is
				// what /docs/link?type=receipt wants. Empty when there is none.
				'receipt' => $pay ? (string) $r['receipt_no'] : '',
				// The Venus invoice number (ECN) the cashier typed, if any, so
				// the app can show it on a goods-on-credit line. Empty when none.
				'venus'   => ( 'sale' === $r['kind'] && $co ) ? trim( (string) $co->get_meta( '_ah_ecn' ) ) : '',
				// The money that really came, for adding up.
				'received' => $pay ? -(int) $r['amount'] : 0,
				'creditRef' => in_array( $r['kind'], array( 'payment', 'reversal' ), true ) ? '' : self::ref( (int) $r['order_id'], (int) $r['id'] ),
				'orderNo' => $r['order_id'] ? ( ( $o = wc_get_order( (int) $r['order_id'] ) ) ? AH_Shape::order_no( $o ) : '#' . $r['order_id'] ) : null,
				// The customer's own number (PD / LPO), else the order number.
				'theirRef' => $r['order_id'] && ( $o = wc_get_order( (int) $r['order_id'] ) ) ? ( trim( (string) $o->get_meta( '_ah_their_ref' ) ) ?: AH_Shape::order_no( $o ) ) : ( $pay ? $pay['no'] : '' ),
				'method'  => $r['method'],
				'note'    => $r['note'],
				// Goods on credit, or a discount on an order: every product on
				// the order, so the statement shows the full details, not just
				// the total.
				'details' => ( $r['order_id'] && in_array( $r['kind'], array( 'sale', 'discount' ), true ) )
					? self::item_lines( $co ?: wc_get_order( (int) $r['order_id'] ) )
					: null,
				'due'     => $r['due_on'],
				'by'      => $r['user_name'],
				// Who ordered, when it was one of the customer's people.
				'orderedBy' => $r['order_id'] ? AH_Members::line( $co ?: wc_get_order( (int) $r['order_id'] ) ) : '',
			);
			if ( $cut > 0 ) {
				$bal  -= $cut;
				$out[] = array_merge( $out[ count( $out ) - 1 ], array(
					'id'       => 2000000000 + (int) $r['id'],
					'kind'     => 'not_given',
					'what'     => 'Not given',
					'debit'    => 0,
					'credit'   => $cut,
					'balance'  => $bal,
					'received' => 0,
					'note'     => 'Not given: ' . ( (string) $co->get_meta( '_ah_desk_cut_what' ) ?: 'not enough stock' ),
				) );
			}
			if ( $pay && $pay['short'] > 0 ) {
				$bal  += $pay['short'];
				$out[] = array_merge( $out[ count( $out ) - 1 ], array(
					'id'       => 1000000000 + (int) $r['id'],
					'kind'     => 'short',
					'what'     => 'Not received',
					'debit'    => $pay['short'],
					'credit'   => 0,
					'balance'  => $bal,
					'received' => 0,
					'note'     => self::short_note( $r, $pay['short'] ),
				) );
			}
		}
		// Orders cancelled or sent back that never touched the loan: a line
		// with no money, so the customer sees what happened to them.
		$touched = array_flip( array_map( 'intval', wp_list_pluck( (array) $rows, 'order_id' ) ) );
		// Match the customer's cancelled orders by account AND by phone: an
		// order placed before the account was linked (or as a guest) carries
		// the phone but not the customer id, and would otherwise go missing.
		$cancelled = array();
		$seen_oid  = array();
		$collect   = static function ( $list ) use ( &$cancelled, &$seen_oid ) {
			foreach ( (array) $list as $o ) {
				if ( ! isset( $seen_oid[ $o->get_id() ] ) ) {
					$seen_oid[ $o->get_id() ] = true;
					$cancelled[] = $o;
				}
			}
		};
		$collect( wc_get_orders( array( 'customer_id' => (int) $customer_id, 'status' => array( 'cancelled', 'ah-rejected' ), 'limit' => 100 ) ) );
		$cust_phone = get_user_meta( (int) $customer_id, 'ah_phone', true ) ?: get_user_meta( (int) $customer_id, 'billing_phone', true );
		if ( $cust_phone ) {
			$collect( wc_get_orders( array( 'billing_phone' => $cust_phone, 'status' => array( 'cancelled', 'ah-rejected' ), 'limit' => 100 ) ) );
		}
		foreach ( $cancelled as $o ) {
			if ( isset( $touched[ $o->get_id() ] ) ) {
				continue;
			}
			$when = $o->get_date_modified() ? $o->get_date_modified()->date( 'Y-m-d' ) : '';
			$word = 'cancelled' === $o->get_status() ? 'Cancelled' : 'Rejected';
			$at   = count( $out );
			while ( $at > 0 && $out[ $at - 1 ]['date'] > $when ) {
				$at--;
			}
			// The order was placed, then stopped. Like the paper statement,
			// it shows per product as an invoice (the price owed) and a
			// cancel (the same price off), which net to zero — so the price
			// and its minus both show and the balance does not move.
			$prev  = $at > 0 ? $out[ $at - 1 ]['balance'] : 0;
			$ono   = AH_Shape::order_no( $o );
			$inv   = trim( (string) $o->get_meta( '_ah_ecn' ) ) ?: $ono;
			$their = trim( (string) $o->get_meta( '_ah_their_ref' ) ) ?: $ono;
			$why   = trim( (string) ( $o->get_meta( '_ah_cancel_reason' ) ?: '' ) );
			$pairs = array();
			foreach ( AH_Shape::items( $o ) as $it ) {
				$q    = $it['qty_ordered'] ?: $it['quantity'];
				$each = (int) $it['unit_price'];
				$line = (int) round( $each * (float) $q );
				$qtxt = rtrim( rtrim( number_format( (float) $q, 2, '.', '' ), '0' ), '.' );
				$pairs[] = array( $it['product_name'] . ' - ' . $qtxt . ' @ ' . number_format( $each ), $line );
			}
			if ( ! $pairs ) {
				$pairs[] = array( $ono, (int) AH_Credit::asked_total( $o ) );
			}
			$ins = array();
			$k   = 0;
			foreach ( $pairs as $pr ) {
				$ins[] = array(
					'id'        => -( $o->get_id() * 100 + $k++ ),
					'date'      => $when,
					'kind'      => 'sale',
					'what'      => 'Invoice',
					'debit'     => $pr[1],
					'credit'    => 0,
					'balance'   => $prev,
					'ref'       => $inv,
					'venus'     => trim( (string) $o->get_meta( '_ah_ecn' ) ),
					'creditRef' => '',
					'orderNo'   => $ono,
					'theirRef'  => $their,
					'method'    => null,
					'note'      => $pr[0],
					'details'   => null,
					'due'       => null,
					'by'        => '',
					'orderedBy' => AH_Members::line( $o ),
				);
				$ins[] = array(
					'id'        => -( $o->get_id() * 100 + $k++ ),
					'date'      => $when,
					'kind'      => 'cancelled',
					'what'      => $word,
					'debit'     => 0,
					'credit'    => $pr[1],
					'balance'   => $prev,
					'ref'       => $ono,
					'creditRef' => '',
					'orderNo'   => $ono,
					'theirRef'  => $their,
					'method'    => null,
					'note'      => 'Cancelled: ' . $pr[0] . ( '' !== $why ? ' - ' . $why : '' ),
					'details'   => null,
					'due'       => null,
					'by'        => '',
					'orderedBy' => AH_Members::line( $o ),
				);
			}
			array_splice( $out, $at, 0, $ins );
		}
		return array_slice( array_reverse( $out ), 0, $limit );
	}

	public static function overview() {
		global $wpdb;
		$accounts = (array) $wpdb->get_results( 'SELECT * FROM ' . self::t( 'credit_accounts' ) . " WHERE status <> 'closed' ORDER BY customer_id", ARRAY_A );
		// Anyone who still owes, even with a closed account.
		$owing = (array) $wpdb->get_col( 'SELECT customer_id FROM ' . self::t( 'credit_entries' ) . ' GROUP BY customer_id HAVING SUM(amount) <> 0' );
		$ids   = array_unique( array_merge( array_map( 'intval', wp_list_pluck( $accounts, 'customer_id' ) ), array_map( 'intval', $owing ) ) );

		$list = array();
		foreach ( $ids as $id ) {
			$list[] = self::summary( $id );
		}
		usort( $list, function ( $a, $b ) {
			return $b['owed'] <=> $a['owed'];
		} );

		$today = current_time( 'Y-m-d' );
		$month = current_time( 'Y-m' ) . '-01';
		$t     = self::t( 'credit_entries' );
		$sum   = function ( $kind, $from ) use ( $wpdb, $t ) {
			return (int) $wpdb->get_var( $wpdb->prepare( "SELECT COALESCE(SUM(ABS(amount)),0) FROM {$t} WHERE kind = %s AND entry_date >= %s", $kind, $from ) );
		};
		$aging = array( 'current' => 0, 'd30' => 0, 'd60' => 0, 'd90' => 0, 'over90' => 0 );
		foreach ( $list as $a ) {
			foreach ( $aging as $k => $v ) {
				$aging[ $k ] += $a['aging'][ $k ];
			}
		}

		return array(
			'summary'  => array(
				// Only what customers still owe. Money paid ahead is kept apart,
				// or one big prepayment makes the shop look owed a minus.
				'owed'          => array_sum( array_filter( wp_list_pluck( $list, 'owed' ), function ( $v ) { return $v > 0; } ) ),
				'paidAhead'     => -array_sum( array_filter( wp_list_pluck( $list, 'owed' ), function ( $v ) { return $v < 0; } ) ),
				'overdue'       => array_sum( wp_list_pluck( $list, 'overdue' ) ),
				// All the money these customers have paid so far.
				'paid'          => array_sum( wp_list_pluck( $list, 'paid' ) ),
				'limits'        => array_sum( wp_list_pluck( $list, 'limit' ) ),
				'customers'     => count( array_filter( $list, function ( $a ) { return 'none' !== $a['status'] && 'closed' !== $a['status']; } ) ),
				'owing'         => count( array_filter( $list, function ( $a ) { return $a['owed'] > 0; } ) ),
				'overdueCount'  => count( array_filter( $list, function ( $a ) { return $a['overdue'] > 0; } ) ),
				'nearLimit'     => count( array_filter( $list, function ( $a ) { return null !== $a['used'] && $a['used'] >= 80; } ) ),
				'onHold'        => count( array_filter( $list, function ( $a ) { return 'hold' === $a['status']; } ) ),
				'soldToday'     => $sum( 'sale', $today ),
				'paidToday'     => $sum( 'payment', $today ),
				'soldMonth'     => $sum( 'sale', $month ),
				'paidMonth'     => $sum( 'payment', $month ),
				'aging'         => $aging,
			),
			'accounts' => $list,
		);
	}

	/**
	 * Day by day, as the shop wrote it in the notebook: cash sales,
	 * credit sales, payments on credit, and what is owed at the end.
	 */
	public static function days( $req ) {
		global $wpdb;
		$to   = self::day( $req->get_param( 'to' ), current_time( 'Y-m-d' ) );
		$from = self::day( $req->get_param( 'from' ), gmdate( 'Y-m-d', strtotime( $to ) - 13 * DAY_IN_SECONDS ) );
		$pay  = self::t( 'payments' );
		$ce   = self::t( 'credit_entries' );
		$out  = array();
		$owed = (int) $wpdb->get_var( $wpdb->prepare( "SELECT COALESCE(SUM(amount),0) FROM {$ce} WHERE entry_date < %s", $from ) );
		for ( $d = $from; $d <= $to; $d = gmdate( 'Y-m-d', strtotime( $d ) + DAY_IN_SECONDS ) ) {
			$cash   = (int) $wpdb->get_var( $wpdb->prepare( "SELECT COALESCE(SUM(LEAST(amount_paid, amount_due)),0) FROM {$pay} WHERE DATE(created_at) = %s AND method <> 'credit' AND verified = 1", $d ) );
			$credit = (int) $wpdb->get_var( $wpdb->prepare( "SELECT COALESCE(SUM(amount),0) FROM {$ce} WHERE entry_date = %s AND kind = 'sale'", $d ) );
			$paid   = (int) $wpdb->get_var( $wpdb->prepare( "SELECT COALESCE(SUM(-amount),0) FROM {$ce} WHERE entry_date = %s AND kind = 'payment'", $d ) );
			$moved  = (int) $wpdb->get_var( $wpdb->prepare( "SELECT COALESCE(SUM(amount),0) FROM {$ce} WHERE entry_date = %s", $d ) );
			$opening = $owed;
			$owed   += $moved;
			$out[]   = array(
				'day'        => $d,
				'cashSales'  => $cash,
				'creditSales'=> $credit,
				'totalSales' => $cash + $credit,
				'paidIn'     => $paid,
				'opening'    => $opening,
				'closing'    => $owed,
			);
		}
		return array( 'from' => $from, 'to' => $to, 'days' => array_reverse( $out ) );
	}

	/**
	 * The "Cash and Credit Sales Detailed Report": every line sold in the
	 * period, cash sales and credit sales apart, with their totals.
	 */
	public static function sales_report( $req ) {
		global $wpdb;
		$to   = self::day( $req->get_param( 'to' ), current_time( 'Y-m-d' ) );
		$from = self::day( $req->get_param( 'from' ), $to );
		$pay  = self::t( 'payments' );
		$rows = (array) $wpdb->get_results( $wpdb->prepare(
			"SELECT order_id, receipt_no, method, created_at FROM {$pay} WHERE DATE(created_at) BETWEEN %s AND %s AND verified <> -1 ORDER BY created_at, id",
			$from, $to
		), ARRAY_A );
		$cash   = array();
		$credit = array();
		foreach ( $rows as $p ) {
			$o = wc_get_order( (int) $p['order_id'] );
			if ( ! $o || in_array( AH_Statuses::to_api( $o->get_status() ), array( 'cancelled', 'refunded' ), true ) ) {
				continue;
			}
			$who = trim( $o->get_formatted_billing_full_name() ) ?: 'Cash Sale';
			foreach ( $o->get_items() as $item ) {
				$qty  = (float) $item->get_quantity();
				$line = array(
					'date'      => substr( $p['created_at'], 0, 10 ),
					'reference' => $p['receipt_no'] . ' · ' . AH_Shape::order_no( $o ),
					'customer'  => 'credit' === $p['method'] ? $who : 'Cash Sale',
					'item'      => $item->get_name(),
					'qty'       => $qty,
					'unitPrice' => $qty ? (int) round( (float) $item->get_total() / $qty ) : 0,
					'amount'    => (int) round( (float) $item->get_total() ),
					'method'    => $p['method'],
				);
				if ( 'credit' === $p['method'] ) {
					$credit[] = $line;
				} else {
					$cash[] = $line;
				}
			}
		}
		$user = AH_Auth::current();
		AH_Flow::log_event( 0, 'manager', 'data_exported', null, null, $user ? $user->ID : null, sprintf( 'Cash and loan sales report, %s to %s', $from, $to ) );
		return array(
			'shop'   => get_bloginfo( 'name' ) ?: 'Al Hadeed Hardware',
			'from'   => $from,
			'to'     => $to,
			'cash'   => $cash,
			'credit' => $credit,
		);
	}

	public static function one( $req ) {
		$id = (int) $req['id'];
		if ( ! get_user_by( 'id', $id ) ) {
			return self::err( 'ah_not_found', 'Customer not found', 404 );
		}
		// Picked for a sale at the counter: they get an account the same
		// way as a customer who opens the app.
		if ( $req->get_param( 'forSale' ) ) {
			self::ensure_account( $id );
		}
		return array(
			'account'   => self::summary( $id ),
			'bills'     => self::open_bills( $id ),
			'statement' => self::statement( $id ),
			'reward'    => AH_Rewards::shape( $id ),
		);
	}

	/** The customer's own credit, for the app. */
	public static function mine( $req ) {
		$user = AH_Auth::current( $req );
		$acc  = self::ensure_account( $user->ID );
		$reward = AH_Rewards::shape( $user->ID, true );
		if ( ! $acc && 0 === self::balance( $user->ID ) ) {
			return array( 'account' => null, 'reward' => $reward );
		}
		$waiting = self::waiting_orders( $user->ID );
		$owed    = self::balance( $user->ID );
		$late = 0;
		foreach ( self::open_bills( $user->ID ) as $b ) {
			if ( $b['due'] < current_time( 'Y-m-d' ) ) {
				$late += $b['left'];
			}
		}
		$limit = $acc ? (int) $acc['credit_limit'] : 0;
		return array(
			// What is late. The app warns with it; it stops nothing.
			'payFirst'  => (int) self::late_first( $user->ID ),
			// Orders taken but not yet booked by the cashier: already owed.
			'waiting'   => $waiting,
			'payTo'     => class_exists( 'AH_PayNotices' ) ? AH_PayNotices::pay_to() : null,
			'notices'   => class_exists( 'AH_PayNotices' ) ? AH_PayNotices::mine( $user->ID ) : array(),
			'paybackPct' => (int) AH_Settings::get( 'credit_payback_pct' ),
			'account'   => array_merge( self::summary( $user->ID, $acc ), array(
				'waiting'   => $waiting,
				'available' => max( 0, $limit - $owed - $waiting ),
			) ),
			'bills'     => self::open_bills( $user->ID ),
			// The ones paid in full, for the Paid list.
			'paidBills' => self::paid_bills( $user->ID ),
			// Loan orders taken but not yet booked at Accounts.
			'waitingOrders' => self::waiting_list( $user->ID ),
			'statement' => self::statement( $user->ID, 100 ),
			// The buyer's reward: the points they have saved.
			'reward'    => $reward,
			// Level 1 to 5, from all they have bought.
			'level'     => AH_Rewards::level( $user->ID ),
		);
	}

	/** The loan orders waiting at Accounts, one line each, newest first. */
	public static function waiting_list( $customer_id ) {
		if ( ! function_exists( 'wc_get_orders' ) ) {
			return array();
		}
		$out = array();
		foreach ( wc_get_orders( array(
			'customer_id' => (int) $customer_id,
			'status'      => array( 'pending', 'on-hold', 'ah-rejected' ),
			'limit'       => 100,
		) ) as $o ) {
			if ( 'yes' === $o->get_meta( '_ah_wants_credit' ) && 'yes' !== $o->get_meta( '_ah_on_credit' ) ) {
				$made  = $o->get_date_created();
				$ask   = (array) $o->get_meta( '_ah_credit_approval' );
				$out[] = array(
					'orderId'   => (int) $o->get_id(),
					'orderNo'   => AH_Shape::order_no( $o ),
					'creditRef' => self::ref( $o->get_id() ),
					'amount'    => AH_Shape::money( $o->get_total() ),
					'date'      => $made ? $made->date( 'Y-m-d' ) : '',
					// Not approved yet: waiting, or the owner said no.
					'approval'  => 'rejected' === ( $ask['status'] ?? '' ) ? 'refused' : 'waiting',
					'note'      => 'rejected' === ( $ask['status'] ?? '' ) ? (string) ( $ask['note'] ?? '' ) : '',
				);
			}
		}
		return $out;
	}

	// -----------------------------------------------------------------
	// Writing
	// -----------------------------------------------------------------

	private static function entry( $customer_id, $kind, $amount, $args = array() ) {
		global $wpdb;
		$user = ! empty( $args['by'] ) ? get_user_by( 'id', (int) $args['by'] ) : AH_Auth::current();
		// Every credit note takes the next number in one running sequence —
		// CN-1, CN-2, CN-3 … — so the Accounts desk's and the Store's never
		// share a number.
		if ( empty( $args['ref'] ) && in_array( $kind, array( 'reversal', 'return', 'discount' ), true ) ) {
			$args['ref'] = self::next_cn();
		}
		// Every payment gets its own invoice number (INV-00001 …), its own
		// running sequence, so the statement can show one for each.
		if ( empty( $args['inv_no'] ) && 'payment' === $kind ) {
			$args['inv_no'] = self::next_inv();
		}
		$wpdb->insert( self::t( 'credit_entries' ), array(
			'customer_id' => (int) $customer_id,
			'kind'        => $kind,
			'amount'      => (int) $amount,
			'order_id'    => (int) ( $args['order_id'] ?? 0 ),
			'method'      => $args['method'] ?? null,
			'ref'         => $args['ref'] ?? null,
			'receipt_no'  => $args['receipt_no'] ?? null,
			'inv_no'      => $args['inv_no'] ?? null,
			'note'        => $args['note'] ?? null,
			'due_on'      => $args['due_on'] ?? null,
			'user_id'     => $user ? (int) $user->ID : 0,
			'user_name'   => $user ? $user->display_name : 'The shop',
			'entry_date'  => $args['date'] ?? current_time( 'Y-m-d' ),
			'created_at'  => current_time( 'mysql' ),
		) );
		return (int) $wpdb->insert_id;
	}

	/**
	 * Money back to a customer, off the loan: for returned goods or a
	 * discount given after the order was booked. Never cash out of the
	 * till; what is more than they owe is kept for their next order.
	 */
	public static function refund( $customer_id, $amount, $order_id, $note, $kind = 'return', $ref = '' ) {
		$amount = abs( (int) $amount );
		if ( ! $amount ) {
			return 0;
		}
		$id = self::entry( $customer_id, in_array( $kind, array( 'return', 'discount' ), true ) ? $kind : 'return', -$amount, array(
			'order_id' => (int) $order_id,
			'note'     => $note,
			// A given ref keeps the credit-note number: a discount shares the
			// order's existing number instead of taking a new one.
			'ref'      => $ref ?: null,
		) );
		if ( class_exists( 'AH_Books' ) ) {
			AH_Books::sync();
		}
		return $id;
	}

	public static function save_account( $req ) {
		global $wpdb;
		$id   = (int) $req['id'];
		$user = get_user_by( 'id', $id );
		if ( ! $user || AH_Roles::desk_of( $user ) ) {
			return self::err( 'ah_not_customer', 'Loans are for customers only', 400 );
		}
		$acc    = self::account( $id );
		$limit  = null !== $req->get_param( 'limit' ) ? max( 0, (int) $req->get_param( 'limit' ) ) : ( $acc ? (int) $acc['credit_limit'] : 0 );
		$terms  = null !== $req->get_param( 'termsDays' ) ? max( 1, min( 365, (int) $req->get_param( 'termsDays' ) ) ) : ( $acc ? (int) $acc['terms_days'] : 30 );
		$status = (string) ( $req->get_param( 'status' ) ?: ( $acc ? $acc['status'] : 'active' ) );
		if ( ! in_array( $status, array( 'active', 'hold', 'closed' ), true ) ) {
			return self::err( 'ah_bad_status', 'Choose active, stopped or closed' );
		}
		if ( ! $acc && $limit <= 0 ) {
			return self::err( 'ah_need_limit', 'Set a loan limit for this customer' );
		}
		$note = null !== $req->get_param( 'note' ) ? sanitize_textarea_field( (string) $req->get_param( 'note' ) ) : ( $acc ? $acc['note'] : '' );
		$now  = current_time( 'mysql' );
		$me   = AH_Auth::current();
		if ( $acc ) {
			$wpdb->update( self::t( 'credit_accounts' ), array( 'credit_limit' => $limit, 'terms_days' => $terms, 'status' => $status, 'note' => $note, 'updated_at' => $now ), array( 'customer_id' => $id ) );
		} else {
			$wpdb->insert( self::t( 'credit_accounts' ), array( 'customer_id' => $id, 'credit_limit' => $limit, 'terms_days' => $terms, 'status' => $status, 'note' => $note, 'opened_by' => $me ? $me->ID : 0, 'opened_at' => $now, 'updated_at' => $now ) );
		}
		$what = ! $acc ? 'credit_opened' : ( $acc['status'] !== $status ? 'credit_' . $status : 'credit_changed' );
		AH_Flow::log_event( 0, 'manager', $what, null, null, $me ? $me->ID : null, sprintf( '%s · limit UGX %s · %d days', $user->display_name, number_format( $limit ), $terms ) );

		// An opening balance, when the account is first set up.
		$opening = (int) $req->get_param( 'openingBalance' );
		if ( ! $acc && $opening > 0 ) {
			self::entry( $id, 'opening', $opening, array( 'note' => 'Old loan from before', 'due_on' => gmdate( 'Y-m-d', current_time( 'timestamp' ) + max( 0, (int) $terms ) * DAY_IN_SECONDS ) ) );
		}
		return array( 'account' => self::summary( $id ) );
	}

	/**
	 * Delete loan accounts: the account and every line on it. The books
	 * do not forget: each line's journal entry is turned around, and
	 * History keeps who deleted what and how much was owed.
	 */
	public static function delete_accounts( $req ) {
		global $wpdb;
		$me  = AH_Auth::current();
		$ids = array_values( array_unique( array_filter( array_map( 'intval', (array) $req->get_param( 'ids' ) ) ) ) );
		if ( ! $ids ) {
			return self::err( 'ah_nothing', 'Choose the loan accounts to delete' );
		}
		$done = array();
		$kept = 0;
		foreach ( $ids as $id ) {
			$acc   = self::account( $id );
			$lines = (int) $wpdb->get_var( $wpdb->prepare( 'SELECT COUNT(*) FROM ' . self::t( 'credit_entries' ) . ' WHERE customer_id = %d', $id ) );
			if ( ! $acc && ! $lines ) {
				continue;
			}
			$owed = self::balance( $id );
			// Anything with money on it stays: owed, paid ahead, or paid
			// back. Deleting paid-back lines would take that cash out of
			// the books. Only an account never used can go.
			if ( 0 !== (int) round( $owed ) || $lines > 0 ) {
				++$kept;
				continue;
			}
			$user = get_user_by( 'id', $id );
			$wpdb->delete( self::t( 'credit_entries' ), array( 'customer_id' => $id ) );
			$wpdb->delete( self::t( 'credit_accounts' ), array( 'customer_id' => $id ) );
			AH_Flow::log_event( 0, 'manager', 'credit_deleted', null, null, $me ? $me->ID : null, sprintf( '%s · not paid UGX %s · %d lines', $user ? $user->display_name : '#' . $id, number_format( $owed ), $lines ) );
			$done[] = $id;
		}
		if ( class_exists( 'AH_Books' ) ) {
			AH_Books::sync();
		}
		return array( 'deleted' => count( $done ), 'ids' => $done, 'kept' => $kept, 'why' => $kept ? $kept . ' kept: they have loans or payments on them' : '' );
	}

	public static function adjust( $req ) {
		$id     = (int) $req['id'];
		$amount = (int) $req->get_param( 'amount' );
		$kind   = (string) $req->get_param( 'kind' );
		$reason = trim( sanitize_text_field( (string) $req->get_param( 'reason' ) ) );
		if ( ! get_user_by( 'id', $id ) ) {
			return self::err( 'ah_not_found', 'Customer not found', 404 );
		}
		if ( 0 === $amount ) {
			return self::err( 'ah_no_amount', 'Type the amount' );
		}
		if ( mb_strlen( $reason ) < 3 ) {
			return self::err( 'ah_need_reason', 'Say why' );
		}
		if ( ! in_array( $kind, array( 'opening', 'adjustment', 'writeoff' ), true ) ) {
			$kind = 'adjustment';
		}
		// A write-off always takes off.
		if ( 'writeoff' === $kind ) {
			$amount = -abs( $amount );
		}
		// Owed from now: it has the usual days to pay, like a sale.
		$acc_now = self::account( $id );
		$days    = $acc_now ? (int) $acc_now['terms_days'] : 30;
		self::entry( $id, $kind, $amount, array( 'note' => $reason, 'due_on' => $amount > 0 ? gmdate( 'Y-m-d', current_time( 'timestamp' ) + $days * DAY_IN_SECONDS ) : null ) );
		$me = AH_Auth::current();
		AH_Flow::log_event( 0, 'manager', 'credit_' . $kind, null, null, $me ? $me->ID : null, sprintf( '%s · UGX %s · %s', get_user_by( 'id', $id )->display_name, number_format( $amount ), $reason ) );
		return self::one( $req );
	}

	/** Money in against what is owed. */
	public static function pay( $req ) {
		global $wpdb;
		$id     = (int) $req['id'];
		$user   = get_user_by( 'id', $id );
		$amount = (int) $req->get_param( 'amount' );
		$method = (string) $req->get_param( 'method' );
		$ref    = trim( sanitize_text_field( (string) $req->get_param( 'ref' ) ) );
		if ( ! $user ) {
			return self::err( 'ah_not_found', 'Customer not found', 404 );
		}
		if ( $amount <= 0 ) {
			return self::err( 'ah_no_amount', 'Type the amount paid' );
		}
		$receipt = self::take( $id, $amount, $method, $ref, sanitize_text_field( (string) $req->get_param( 'note' ) ), (bool) $req->get_param( 'again' ) );
		if ( is_wp_error( $receipt ) ) {
			return $receipt;
		}
		return array_merge( self::one( $req ), array( 'receiptNo' => $receipt ) );
	}

	/**
	 * Money in against what a customer owes: the loan book, the cash book
	 * and a receipt, all saved together or not at all. Returns the
	 * receipt number, or why not.
	 *
	 * The same transaction ID never pays twice, and the same amount from
	 * the same customer twice inside two minutes is stopped as a double
	 * tap unless $again says it really is a second payment.
	 */
	public static function take( $id, $amount, $method, $ref, $note = '', $again = false, $order_id = 0, $by = 0, $number = '' ) {
		global $wpdb;
		$user = get_user_by( 'id', (int) $id );
		$ref  = trim( (string) $ref );
		if ( ! $user ) {
			return self::err( 'ah_not_found', 'Customer not found', 404 );
		}
		if ( $amount <= 0 ) {
			return self::err( 'ah_no_amount', 'Type the amount paid' );
		}
		if ( ! in_array( $method, array( 'cash', 'mobile_money', 'bank', 'card', 'cheque' ), true ) ) {
			return self::err( 'ah_bad_method', 'Choose how it was paid' );
		}
		if ( 'cash' !== $method && strlen( $ref ) < 3 ) {
			return self::err( 'ah_ref_required', 'Type the code in the SMS, or the cheque number' );
		}
		if ( '' !== $ref ) {
			$norm = AH_Proofs::normalise_ref( $ref );
			$used = $wpdb->get_var( $wpdb->prepare( 'SELECT receipt_no FROM ' . self::t( 'credit_entries' ) . " WHERE kind = 'payment' AND REPLACE(UPPER(ref), ' ', '') = %s LIMIT 1", $norm ) );
			$paid = $used ? null : AH_Proofs::already_used( $norm, 0 );
			if ( $used || $paid ) {
				return self::err( 'ah_ref_used', sprintf( 'Code %s is already used (receipt %s). A payment is never entered twice.', $ref, $used ?: $paid['receipt_no'] ), 409 );
			}
		}
		if ( ! $again ) {
			$twice = $wpdb->get_var( $wpdb->prepare(
				'SELECT receipt_no FROM ' . self::t( 'credit_entries' ) . " WHERE kind = 'payment' AND customer_id = %d AND amount = %d AND created_at >= %s LIMIT 1",
				$id, -$amount, gmdate( 'Y-m-d H:i:s', current_time( 'timestamp' ) - 120 )
			) );
			if ( $twice ) {
				return new WP_Error( 'ah_paid_twice', sprintf( 'UGX %s from %s was just recorded (receipt %s). If this is a second payment, tick "It is a second payment".', number_format( $amount ), $user->display_name, $twice ), array( 'status' => 409, 'canRepeat' => true ) );
			}
		}
		// Paying more than is owed is allowed: the extra is held for the
		// customer and used by their next credit order (a deposit).
		$me      = $by ? get_user_by( 'id', (int) $by ) : AH_Auth::current();
		$receipt = AH_Books::atomic( function () use ( $wpdb, $id, $amount, $method, $ref, $note, $user, $me, $order_id, $number ) {
			// A payment told in the app keeps the PD number it was given.
			$receipt = '' !== (string) $number ? (string) $number : AH_Flow::next_receipt_no();
			if ( ! self::entry( $id, 'payment', -$amount, array( 'method' => $method, 'ref' => $ref ?: null, 'receipt_no' => $receipt, 'note' => $note ?: null, 'order_id' => $order_id, 'by' => $me ? $me->ID : 0 ) ) ) {
				return self::err( 'ah_failed', 'The payment did not save. Try again.', 500 );
			}
			// Real money in, so it goes in the cash book with a receipt.
			$ok = $wpdb->insert( AH_Install::table( 'cash_book' ), array(
				'entry_date'  => current_time( 'Y-m-d' ),
				'details'     => sprintf( '%s · Credit payment · %s', $receipt, $user->display_name ),
				'cash_in'     => $amount,
				'cash_out'    => 0,
				'method'      => $method,
				'order_id'    => $order_id ?: null,
				'payment_id'  => null,
				'recorded_by' => $me ? $me->ID : 0,
				'created_at'  => current_time( 'mysql' ),
			) );
			if ( ! $ok ) {
				return self::err( 'ah_failed', 'The payment did not save. Try again.', 500 );
			}
			return $receipt;
		} );
		if ( is_wp_error( $receipt ) ) {
			return $receipt;
		}
		AH_Flow::log_event( (int) $order_id, 'cashier', 'credit_payment', null, null, $me ? $me->ID : null, sprintf( '%s · %s · UGX %s · %s%s', $receipt, $user->display_name, number_format( $amount ), $method, $ref ? ' · ' . $ref : '' ) );

		$left = self::balance( $id );
		self::tell( $id, 'Payment received', $left < 0
			? sprintf( '%s: we received UGX %s. All paid. You have UGX %s with us for your next order. Receipt %s.', self::shop(), number_format( $amount ), number_format( -$left ), $receipt )
			: sprintf( '%s: we received UGX %s. Left to pay now: UGX %s. Receipt %s.', self::shop(), number_format( $amount ), number_format( $left ), $receipt ) );
		if ( class_exists( 'AH_Push' ) ) {
			AH_Push::send( AH_Push::desk( 'manager' ), 'Loan paid UGX ' . number_format( $amount ), sprintf( '%s · left to pay UGX %s', $user->display_name, number_format( max( 0, $left ) ) ), array( 'kind' => 'credit_payment' ) );
		}
		return $receipt;
	}

	// -----------------------------------------------------------------
	// Selling on credit (called from the cashier's payment)
	// -----------------------------------------------------------------

	/**
	 * May this order go on the customer's account? Null if yes, or the
	 * refusal. The manager can let it through with a reason.
	 */
	public static function check( $order, $due, $override = '', $by = 0 ) {
		$customer = (int) $order->get_customer_id();
		if ( ! $customer ) {
			return self::err( 'ah_no_customer', 'This sale has no customer. A loan needs a named customer who has a loan.' );
		}
		$acc    = self::account( $customer );
		$owed   = self::balance( $customer );
		$bills  = self::open_bills( $customer );
		$today  = current_time( 'Y-m-d' );
		$late   = 0;
		foreach ( $bills as $b ) {
			if ( $b['due'] < $today ) {
				$late += $b['left'];
			}
		}
		$why = self::reason_not( $acc, $owed, $late, $due );
		if ( null === $why ) {
			return null;
		}
		// Accounts may finish it late or over the limit, from the app or at
		// the counter (the gate in AH_Approvals ran first). It is written down, and the
		// manager is told. Stopped or closed credit is still refused.
		if ( $acc && 'active' === $acc['status'] ) {
			$note = trim( sanitize_text_field( (string) $override ) );
			AH_Flow::log_event( $order->get_id(), 'cashier', 'credit_override', null, null, (int) $by, AH_Shape::order_no( $order ) . ' · ' . $why . ( '' !== $note ? ' · Allowed: ' . $note : ' · Finished at Accounts.' ) );
			return null;
		}
		// No account at all cannot be overridden: the manager opens one.
		$who = get_user_by( 'id', (int) $by );
		if ( $acc && $who && 'manager' === AH_Roles::desk_of( $who ) && mb_strlen( trim( (string) $override ) ) >= 5 ) {
			AH_Flow::log_event( $order->get_id(), 'manager', 'credit_override', null, null, $who->ID, $why . ' · Allowed: ' . sanitize_text_field( $override ) );
			return null;
		}
		if ( class_exists( 'AH_Push' ) ) {
			AH_Push::send( AH_Push::desk( 'manager' ), 'Credit refused ' . AH_Shape::order_no( $order ), get_user_by( 'id', $customer )->display_name . ': ' . $why, array( 'kind' => 'credit_refused' ) );
		}
		return new WP_Error( 'ah_credit_refused', $why, array( 'status' => 409, 'canOverride' => (bool) $acc ) );
	}

	/** The sale goes on the account. */
	public static function charge( $order, $amount, $receipt, $by = 0 ) {
		$customer = (int) $order->get_customer_id();
		$acc      = self::account( $customer );
		$days     = $acc ? (int) $acc['terms_days'] : 30;
		self::entry( $customer, 'sale', $amount, array(
			'order_id'   => $order->get_id(),
			'receipt_no' => $receipt,
			'note'       => AH_Shape::order_no( $order ),
			'due_on'     => gmdate( 'Y-m-d', current_time( 'timestamp' ) + $days * DAY_IN_SECONDS ),
			'by'         => $by,
		) );
		$owed = self::balance( $customer );
		$name = get_user_by( 'id', $customer )->display_name;
		self::tell( $customer, 'Taken on loan', sprintf( '%s: order %s, UGX %s on loan. Left to pay now: UGX %s. Pay within %d days.', self::shop(), AH_Shape::order_no( $order ), number_format( $amount ), number_format( $owed ), $days ) );
		if ( class_exists( 'AH_Push' ) ) {
			AH_Push::send( AH_Push::desk( 'manager' ), 'Loan sale UGX ' . number_format( $amount ), sprintf( '%s · %s · left to pay UGX %s', AH_Shape::order_no( $order ), $name, number_format( $owed ) ), array( 'kind' => 'credit_sale' ) );
		}
	}

	/** Tell the customer how much to pay before the goods go on credit. */
	public static function ask_to_pay_first( $order, $amount ) {
		self::tell(
			(int) $order->get_customer_id(),
			'Pay UGX ' . number_format( $amount ) . ' first',
			sprintf( '%s: order %s waits for you. Pay UGX %s off your loan at the shop. Then you can collect it, or we deliver.', self::shop(), AH_Shape::order_no( $order ), number_format( $amount ) )
		);
	}

	/** Take an order's credit back off, when it is cancelled or sent back. */
	public static function reverse_order( $order, $why ) {
		global $wpdb;
		$net = (int) $wpdb->get_var( $wpdb->prepare( 'SELECT COALESCE(SUM(amount),0) FROM ' . self::t( 'credit_entries' ) . " WHERE order_id = %d AND kind IN ('sale','reversal','discount','return')", $order->get_id() ) );
		// What the order still adds to the loan, after any discount or
		// goods back: only that comes off. Taking the full sale off would
		// leave the discount as free money on the account.
		if ( $net <= 0 ) {
			return;
		}
		self::entry( (int) $order->get_customer_id(), 'reversal', -$net, array( 'order_id' => $order->get_id(), 'note' => $why ) );
	}

	/**
	 * The store did not have some of a loan order: that much comes off the
	 * loan, as a credit note "Not given". Only what the order still adds.
	 */
	/**
	 * What the order came to when it was asked. The store cutting items it
	 * did not have brings the total down (to 0 when nothing was there):
	 * a cancelled line should still show what was ordered.
	 */
	public static function asked_total( $order ) {
		$total = (float) $order->get_total();
		foreach ( $order->get_items() as $item ) {
			$total += AH_Shape::asked( $item )[1] - (float) $item->get_total();
		}
		return AH_Shape::money( $total );
	}

	public static function not_given( $order, $amount, $what ) {
		global $wpdb;
		$net = (int) $wpdb->get_var( $wpdb->prepare( 'SELECT COALESCE(SUM(amount),0) FROM ' . self::t( 'credit_entries' ) . " WHERE order_id = %d AND kind IN ('sale','reversal','discount','return')", $order->get_id() ) );
		$amount = min( (int) $amount, $net );
		if ( $amount <= 0 ) {
			return 0;
		}
		self::entry( (int) $order->get_customer_id(), 'reversal', -$amount, array( 'order_id' => $order->get_id(), 'note' => 'Not given: ' . $what ) );
		return $amount;
	}

	public static function on_move( $order, $to ) {
		if ( 'cancelled' === $to || 'refunded' === $to ) {
			self::reverse_order( $order, AH_Shape::order_no( $order ) . ' cancelled' );
		}
	}

	// -----------------------------------------------------------------

	private static function shop() {
		return get_bloginfo( 'name' ) ?: 'Al Hadeed';
	}

	/** SMS and push to the customer. */
	private static function tell( $customer_id, $title, $text ) {
		$phone = get_user_meta( $customer_id, 'ah_phone', true ) ?: get_user_meta( $customer_id, 'billing_phone', true );
		if ( $phone ) {
			AH_Sms::send( $phone, $text );
		}
		if ( class_exists( 'AH_Push' ) ) {
			AH_Push::send( array( $customer_id ), $title, $text, array( 'kind' => 'credit' ) );
		}
	}

	private static function day( $v, $fallback ) {
		$v = (string) $v;
		return preg_match( '/^\d{4}-\d{2}-\d{2}$/', $v ) ? $v : $fallback;
	}
}
