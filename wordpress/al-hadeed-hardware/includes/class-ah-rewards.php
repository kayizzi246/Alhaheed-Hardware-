<?php
/**
 * Rewards: a small thank-you for buying.
 *
 * The buyer earns a percent (1% unless the manager changes it) of the real
 * profit on an order: what it sold for less what it cost, both without
 * VAT. It is earned once the order is accepted, kept per customer in
 * shillings, shown as points (UGX 10,000 is 1 point), and used as money off
 * a later order. Walk-ins with no account earn nothing, because there is
 * nowhere to keep it.
 *
 * The percent and the profit are the shop's own business: they are never
 * sent to a customer, who could work out the buying price from them.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Rewards {

	private static function t() {
		return AH_Install::table( 'rewards' );
	}

	private static function err( $code, $msg, $status = 400 ) {
		return new WP_Error( $code, $msg, array( 'status' => $status ) );
	}

	/** What one point is worth, in shillings. */
	const POINT = 10000;

	/** The share of the profit the buyer gets, as a percent. */
	public static function pct() {
		$v = get_option( 'ah_reward_profit_pct', 1 );
		$v = is_numeric( $v ) ? (float) $v : 1;
		return max( 0, min( 100, $v ) );
	}

	/** Shillings as points: 25,000 is 2.5. A tiny amount keeps more figures. */
	public static function points( $amount ) {
		return round( (int) $amount / self::POINT, abs( (int) $amount ) < 100 ? 4 : 2 );
	}

	/** What the app shows: the points and their worth. Never the percent. */
	public static function shape( $customer_id, $with_history = false ) {
		$bal = max( 0, self::balance( $customer_id ) );
		$out = array(
			'balance'    => $bal,
			'points'     => self::points( $bal ),
			'pointWorth' => self::POINT,
		);
		if ( $with_history ) {
			$out['history'] = self::history( $customer_id );
		}
		return $out;
	}

	/**
	 * The levels: the name of each, and how much must be bought in all to
	 * reach it. A level is a thank-you to look at: it changes no price.
	 */
	const LEVELS = array(
		array( 'Starter', 0 ),
		array( 'Builder', 10000000 ),
		array( 'Strong', 50000000 ),
		array( 'Master', 150000000 ),
		array( 'Champion', 500000000 ),
	);

	/** The customer's level now, from every accepted order they made. */
	public static function level( $customer_id ) {
		$bought = self::bought( (int) $customer_id );
		$all    = array();
		$at     = 0;
		foreach ( self::LEVELS as $i => $l ) {
			$all[] = array( 'n' => $i + 1, 'name' => $l[0], 'from' => $l[1] );
			if ( $bought >= $l[1] ) {
				$at = $i;
			}
		}
		return array(
			'n'      => $at + 1,
			'name'   => $all[ $at ]['name'],
			'bought' => $bought,
			'from'   => $all[ $at ]['from'],
			'next'   => isset( $all[ $at + 1 ] ) ? $all[ $at + 1 ]['from'] : null,
			'all'    => $all,
		);
	}

	private static function bought( $customer_id ) {
		global $wpdb;
		if ( ! $customer_id ) {
			return 0;
		}
		$in = array();
		foreach ( array( 'payment_verified', 'packed', 'released' ) as $s ) {
			$in[] = "'" . esc_sql( 'wc-' . preg_replace( '/^wc-/', '', AH_Statuses::to_wc( $s ) ) ) . "'";
		}
		$in   = implode( ',', array_unique( $in ) );
		$hpos = class_exists( '\\Automattic\\WooCommerce\\Utilities\\OrderUtil' ) && \Automattic\WooCommerce\Utilities\OrderUtil::custom_orders_table_usage_is_enabled();
		return max( 0, (int) round( (float) $wpdb->get_var( $wpdb->prepare(
			$hpos
				? "SELECT COALESCE(SUM(total_amount),0) FROM {$wpdb->prefix}wc_orders WHERE type = 'shop_order' AND customer_id = %d AND status IN ({$in})"
				: "SELECT COALESCE(SUM(t.meta_value),0) FROM {$wpdb->posts} p
				     JOIN {$wpdb->postmeta} c ON c.post_id = p.ID AND c.meta_key = '_customer_user' AND c.meta_value = %d
				     JOIN {$wpdb->postmeta} t ON t.post_id = p.ID AND t.meta_key = '_order_total'
				    WHERE p.post_type = 'shop_order' AND p.post_status IN ({$in})",
			$customer_id
		) ) ) );
	}

	/** What the customer has to spend, in whole shillings. */
	public static function balance( $customer_id ) {
		global $wpdb;
		if ( ! $customer_id ) {
			return 0;
		}
		return (int) $wpdb->get_var( $wpdb->prepare(
			'SELECT COALESCE(SUM(amount),0) FROM ' . self::t() . ' WHERE customer_id = %d',
			(int) $customer_id
		) );
	}

	private static function add( $customer_id, $order_id, $kind, $amount, $note ) {
		global $wpdb;
		$wpdb->insert( self::t(), array(
			'customer_id' => (int) $customer_id,
			'order_id'    => (int) $order_id,
			'kind'        => $kind,
			'amount'      => (int) $amount,
			'note'        => $note,
			'created_at'  => current_time( 'mysql' ),
		) );
		return (int) $wpdb->insert_id;
	}

	/** The percent before 1%: orders from then did not write theirs down. */
	const OLD_PCT = 8;

	/** What an order should earn the buyer, as it stands now. */
	private static function due( $order, $pct ) {
		global $wpdb;
		if ( in_array( AH_Statuses::to_api( $order->get_status() ), array( 'cancelled', 'refunded' ), true ) ) {
			return 0;
		}

		// Goods that came back were not sold.
		$back = array();
		foreach ( (array) $wpdb->get_col( $wpdb->prepare(
			'SELECT goods FROM ' . AH_Install::table( 'returns' ) . " WHERE order_id = %d AND status = 'refunded'",
			$order->get_id()
		) ) as $goods ) {
			foreach ( (array) json_decode( (string) $goods, true ) as $item_id => $qty ) {
				$back[ $item_id ] = ( $back[ $item_id ] ?? 0 ) + (float) $qty;
			}
		}

		$sales = 0;
		$cost  = 0;
		foreach ( $order->get_items() as $item_id => $item ) {
			$sold = (float) $item->get_quantity();
			$kept = max( 0, $sold - ( $back[ $item_id ] ?? 0 ) );
			$each = (int) ( $item->get_meta( '_ah_unit_cost' ) ?: AH_Stock::cost_of( $item->get_product_id() ) );
			// No buying price: the profit is not known, so it gives nothing.
			if ( $each <= 0 || $kept <= 0 ) {
				continue;
			}
			$sales += (float) $item->get_total() / $sold * $kept;
			$cost  += $each * $kept;
		}

		// Money off comes out of the profit: a discount or points used on
		// the bill, and a discount given later, off the credit.
		foreach ( $order->get_fees() as $fee ) {
			$sales += min( 0, (float) $fee->get_total() );
		}
		$sales -= (int) $wpdb->get_var( $wpdb->prepare(
			'SELECT COALESCE(SUM(-amount),0) FROM ' . AH_Install::table( 'credit_entries' ) . " WHERE order_id = %d AND kind = 'discount'",
			$order->get_id()
		) );

		return AH_Stock_Math::reward( $sales, $cost, $pct, AH_Ledger::vat_included() );
	}

	/**
	 * Put the buyer's points right for this order. Safe to call again: only
	 * the difference is written. So an order that is cancelled, cut short,
	 * returned or discounted later gives back what it no longer earns.
	 */
	public static function settle( $order ) {
		$cid = $order ? (int) $order->get_customer_id() : 0;
		if ( ! $cid ) {
			return 0;
		}
		$had = (string) $order->get_meta( '_ah_reward_earned' );
		if ( '' === $had ) {
			// Rewarded before points, by the old rule: left as it was.
			if ( '' !== (string) $order->get_meta( '_ah_reward_done' ) ) {
				return 0;
			}
			// Nothing is earned until the order is accepted.
			if ( ! in_array( AH_Statuses::to_api( $order->get_status() ), array( 'payment_verified', 'packed', 'released' ), true ) ) {
				return 0;
			}
		}
		// An order keeps the percent it was first given, so a new percent
		// never takes points back from an old order.
		$pct = $order->get_meta( '_ah_reward_pct' );
		if ( ! is_numeric( $pct ) ) {
			$pct = '' === $had ? self::pct() : self::OLD_PCT;
		}
		$due  = self::due( $order, (float) $pct );
		$diff = $due - (int) $had;
		if ( '' !== $had && 0 === $diff ) {
			return 0;
		}
		$order->update_meta_data( '_ah_reward_earned', $due );
		$order->update_meta_data( '_ah_reward_pct', (string) $pct );
		$order->update_meta_data( '_ah_reward_done', 1 );
		$order->save();
		if ( $diff ) {
			self::add( $cid, $order->get_id(), $diff > 0 ? 'earned' : 'taken', $diff, 'Order ' . AH_Shape::order_no( $order ) . ( $diff < 0 ? ' changed' : '' ) );
		}
		return $diff;
	}

	/** Use some reward as money off an order. Returns the amount used. */
	public static function spend( $customer_id, $order_id, $amount, $note ) {
		$amount = min( (int) $amount, self::balance( $customer_id ) );
		if ( $amount <= 0 ) {
			return 0;
		}
		self::add( $customer_id, $order_id, 'used', -$amount, $note );
		return $amount;
	}

	/** Give reward back (e.g. an order that used it was cancelled). */
	public static function earn_back( $customer_id, $order_id, $amount, $note ) {
		if ( ! $customer_id || (int) $amount <= 0 ) {
			return 0;
		}
		self::add( $customer_id, $order_id, 'back', (int) $amount, $note );
		return (int) $amount;
	}

	/** Recent reward lines, newest first. */
	public static function history( $customer_id, $limit = 30 ) {
		global $wpdb;
		if ( ! $customer_id ) {
			return array();
		}
		$rows = $wpdb->get_results( $wpdb->prepare(
			'SELECT * FROM ' . self::t() . ' WHERE customer_id = %d ORDER BY id DESC LIMIT %d',
			(int) $customer_id, (int) $limit
		), ARRAY_A );
		$out = array();
		foreach ( (array) $rows as $r ) {
			$out[] = array(
				'id'      => (int) $r['id'],
				'kind'    => $r['kind'],
				'amount'  => (int) $r['amount'],
				'points'  => self::points( $r['amount'] ),
				'note'    => $r['note'],
				'date'    => substr( (string) $r['created_at'], 0, 10 ),
			);
		}
		return $out;
	}

	// -----------------------------------------------------------------
	// Wiring
	// -----------------------------------------------------------------

	/** Hooked on ah_order_moved: earned when accepted, taken back on cancel. */
	public static function on_moved( $order, $to ) {
		if ( in_array( $to, array( 'payment_verified', 'released', 'cancelled' ), true ) ) {
			self::settle( $order );
		}
	}

	public static function routes() {
		$ns = AH_Rest::NS;
		register_rest_route( $ns, '/me/rewards', array(
			'methods'             => WP_REST_Server::READABLE,
			'permission_callback' => array( 'AH_Rest', 'signed_in' ),
			'callback'            => array( __CLASS__, 'mine' ),
		) );
		register_rest_route( $ns, '/manager/rewards', array(
			array(
				'methods'             => WP_REST_Server::READABLE,
				'permission_callback' => AH_Rest::desk( array( 'manager' ) ),
				'callback'            => array( __CLASS__, 'all' ),
			),
			array(
				'methods'             => WP_REST_Server::CREATABLE,
				'permission_callback' => AH_Rest::desk( array( 'manager' ) ),
				'callback'            => array( __CLASS__, 'save_pct' ),
			),
		) );
	}

	/** The customer's own points. */
	public static function mine( $req ) {
		return self::shape( AH_Auth::current()->ID, true );
	}

	/** The manager's page: everyone with points, most first. */
	public static function all( $req ) {
		global $wpdb;
		$rows = (array) $wpdb->get_results(
			"SELECT customer_id, SUM(amount) AS balance,
			        SUM(CASE WHEN kind IN ('used','back') THEN -amount ELSE 0 END) AS used,
			        MAX(created_at) AS last_at
			   FROM " . self::t() . ' GROUP BY customer_id ORDER BY balance DESC',
			ARRAY_A
		);
		if ( $rows ) {
			cache_users( array_map( 'intval', array_column( $rows, 'customer_id' ) ) );
		}
		$out  = array();
		$left = 0;
		$used = 0;
		foreach ( $rows as $r ) {
			$user = get_user_by( 'id', (int) $r['customer_id'] );
			if ( ! $user ) {
				continue;
			}
			$left += max( 0, (int) $r['balance'] );
			$used += (int) $r['used'];
			$out[] = array(
				'customerId' => (int) $r['customer_id'],
				'name'       => $user->display_name,
				'phone'      => (string) get_user_meta( $user->ID, 'ah_phone', true ),
				'balance'    => (int) $r['balance'],
				'points'     => self::points( $r['balance'] ),
				'used'       => (int) $r['used'],
				'usedPoints' => self::points( $r['used'] ),
				'lastDay'    => substr( (string) $r['last_at'], 0, 10 ),
			);
		}
		// This month, over every sale in the shop: the profit, and the
		// points given out of it.
		$month  = current_time( 'Y-m' );
		$profit = (int) ( AH_Ledger::known_profit( $month ) );
		$given  = (int) $wpdb->get_var( $wpdb->prepare(
			'SELECT COALESCE(SUM(amount),0) FROM ' . self::t() . " WHERE kind IN ('earned','taken') AND created_at >= %s",
			$month . '-01'
		) );

		// Goods with no buying price give no points: the profit is not known.
		$no_cost = (int) $wpdb->get_var(
			"SELECT COUNT(*) FROM {$wpdb->posts} p
			   LEFT JOIN {$wpdb->postmeta} c ON c.post_id = p.ID AND c.meta_key = '_ah_cost'
			   LEFT JOIN {$wpdb->postmeta} a ON a.post_id = p.ID AND a.meta_key = '_ah_avg_cost'
			  WHERE p.post_type = 'product' AND p.post_status = 'publish'
			    AND COALESCE(c.meta_value,0) + 0 <= 0 AND COALESCE(a.meta_value,0) + 0 <= 0"
		);
		return array(
			'pct'         => self::pct(),
			'pointWorth'  => self::POINT,
			'vatIncluded' => AH_Ledger::vat_included(),
			'customers'   => $out,
			'left'        => $left,
			'leftPoints'  => self::points( $left ),
			'used'        => $used,
			'usedPoints'  => self::points( $used ),
			'noCost'      => $no_cost,
			'monthProfit' => $profit,
			'monthGiven'  => $given,
			'monthPoints' => self::points( $given ),
		);
	}

	/** The manager changes the percent. Points already given stay. */
	public static function save_pct( $req ) {
		$v = $req->get_param( 'pct' );
		if ( ! is_numeric( $v ) || $v < 0 || $v > 100 ) {
			return self::err( 'ah_bad_pct', 'Type a number from 0 to 100.' );
		}
		update_option( 'ah_reward_profit_pct', round( (float) $v, 2 ) );
		return self::all( $req );
	}
}
