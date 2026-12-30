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
 * Two more ways to get points: a gift for reaching a level (the manager
 * says how many points each level gives), and the manager giving some by
 * hand.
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

	/** This customer's own percent, or null: then the shop's is used. */
	private static function own_pct( $customer_id ) {
		$v = get_user_meta( (int) $customer_id, 'ah_reward_pct', true );
		return is_numeric( $v ) ? max( 0, min( 100, (float) $v ) ) : null;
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
	 * reach it. A level changes no price. It can give points once, when it
	 * is reached: see gifts().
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
		return $customer_id ? ( self::bought_by( $customer_id )[ (int) $customer_id ] ?? 0 ) : 0;
	}

	/** Customer => what they bought in all, in accepted orders. 0 = everyone. */
	private static function bought_by( $customer_id = 0 ) {
		global $wpdb;
		$in = array();
		foreach ( array( 'payment_verified', 'packed', 'released' ) as $s ) {
			$in[] = "'" . esc_sql( 'wc-' . preg_replace( '/^wc-/', '', AH_Statuses::to_wc( $s ) ) ) . "'";
		}
		$in   = implode( ',', array_unique( $in ) );
		$id   = (int) $customer_id;
		$hpos = class_exists( '\\Automattic\\WooCommerce\\Utilities\\OrderUtil' ) && \Automattic\WooCommerce\Utilities\OrderUtil::custom_orders_table_usage_is_enabled();
		$rows = $wpdb->get_results(
			$hpos
				? "SELECT customer_id AS cid, SUM(total_amount) AS total FROM {$wpdb->prefix}wc_orders
				    WHERE type = 'shop_order' AND status IN ({$in}) AND " . ( $id ? "customer_id = {$id}" : 'customer_id > 0' ) . ' GROUP BY customer_id'
				: "SELECT c.meta_value AS cid, SUM(t.meta_value) AS total FROM {$wpdb->posts} p
				     JOIN {$wpdb->postmeta} c ON c.post_id = p.ID AND c.meta_key = '_customer_user' AND " . ( $id ? "c.meta_value = {$id}" : 'c.meta_value > 0' ) . "
				     JOIN {$wpdb->postmeta} t ON t.post_id = p.ID AND t.meta_key = '_order_total'
				    WHERE p.post_type = 'shop_order' AND p.post_status IN ({$in}) GROUP BY c.meta_value",
			ARRAY_A
		);
		$out = array();
		foreach ( (array) $rows as $r ) {
			$out[ (int) $r['cid'] ] = max( 0, (int) round( (float) $r['total'] ) );
		}
		return $out;
	}

	/** The number of the level for this much bought: 1, 2, 3… */
	private static function level_no( $bought ) {
		$n = 1;
		foreach ( self::LEVELS as $i => $l ) {
			if ( $bought >= $l[1] ) {
				$n = $i + 1;
			}
		}
		return $n;
	}

	/** Level number => the shillings it gives once, when it is reached. */
	public static function gifts() {
		$saved = (array) get_option( 'ah_level_gifts', array() );
		$out   = array();
		for ( $n = 2; $n <= count( self::LEVELS ); $n++ ) {
			$out[ $n ] = max( 0, (int) ( $saved[ $n ] ?? 0 ) );
		}
		return $out;
	}

	/** Which levels this customer already had, and what each one gave. */
	private static function got( $customer_id ) {
		$got = get_user_meta( $customer_id, 'ah_level_got', true );
		return is_array( $got ) ? $got : array();
	}

	/**
	 * Give the gift of every level the customer has just reached. Each
	 * level gives once. If the order that got them there is cancelled and
	 * they fall back, the gift goes back too, so nobody can buy, take the
	 * points and cancel.
	 */
	public static function settle_level( $customer_id, $order_id = 0 ) {
		global $wpdb;
		$cid = (int) $customer_id;
		if ( ! $cid ) {
			return;
		}
		// One at a time per customer, or two orders accepted at once would
		// both give the same gift.
		$lock = $wpdb->prefix . 'ah_level_' . $cid;
		if ( ! $wpdb->get_var( $wpdb->prepare( 'SELECT GET_LOCK(%s, 10)', $lock ) ) ) {
			return;
		}
		$up = 0;
		$pts = 0;
		try {
			wp_cache_delete( $cid, 'user_meta' );
			$was   = self::got( $cid );
			$got   = $was;
			$at    = self::level_no( self::bought( $cid ) );
			$lines = array();
			foreach ( self::gifts() as $n => $gift ) {
				if ( $n <= $at && ! isset( $got[ $n ] ) ) {
					$got[ $n ] = $gift;
					$up        = $n;
					$pts      += $gift;
					$lines[]   = array( $n, $gift );
				} elseif ( $n > $at && isset( $got[ $n ] ) ) {
					$lines[] = array( $n, -(int) $got[ $n ] );
					unset( $got[ $n ] );
				}
			}
			if ( $got !== $was ) {
				update_user_meta( $cid, 'ah_level_got', $got );
			}
			foreach ( $lines as $l ) {
				if ( $l[1] ) {
					self::add( $cid, $order_id, 'level', $l[1], 'Level ' . $l[0] . ' gift' );
				}
			}
		} finally {
			$wpdb->query( $wpdb->prepare( 'SELECT RELEASE_LOCK(%s)', $lock ) );
		}
		if ( $pts > 0 && class_exists( 'AH_Push' ) ) {
			AH_Push::send( array( $cid ), 'You are Level ' . $up . '!', 'You got ' . self::points( $pts ) . ' points. Thank you.', array( 'kind' => 'level' ) );
		}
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

	/** Put the buyer's points right after an order changed: its own, and the level's. */
	public static function settle( $order ) {
		$diff = self::settle_order( $order );
		if ( $order && $order->get_customer_id() ) {
			self::settle_level( $order->get_customer_id(), $order->get_id() );
		}
		return $diff;
	}

	/**
	 * Put the buyer's points right for this order. Safe to call again: only
	 * the difference is written. So an order that is cancelled, cut short,
	 * returned or discounted later gives back what it no longer earns.
	 */
	private static function settle_order( $order ) {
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
			$pct = '' === $had ? ( self::own_pct( $cid ) ?? self::pct() ) : self::OLD_PCT;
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
				'callback'            => array( __CLASS__, 'save' ),
			),
		) );
		register_rest_route( $ns, '/manager/rewards/(?P<id>\d+)', array(
			array(
				'methods'             => WP_REST_Server::READABLE,
				'permission_callback' => AH_Rest::desk( array( 'manager' ) ),
				'callback'            => array( __CLASS__, 'one' ),
			),
			array(
				'methods'             => WP_REST_Server::CREATABLE,
				'permission_callback' => AH_Rest::desk( array( 'manager' ) ),
				'callback'            => array( __CLASS__, 'change' ),
			),
		) );
	}

	/** The customer's own points. */
	public static function mine( $req ) {
		return self::shape( AH_Auth::current()->ID, true );
	}

	/** The manager's page: every customer with their level and points, newest first. */
	public static function all( $req ) {
		global $wpdb;
		$sums = array();
		foreach ( (array) $wpdb->get_results(
			"SELECT customer_id, SUM(amount) AS balance,
			        SUM(CASE WHEN kind IN ('used','back') THEN -amount ELSE 0 END) AS used
			   FROM " . self::t() . ' GROUP BY customer_id',
			ARRAY_A
		) as $r ) {
			$sums[ (int) $r['customer_id'] ] = $r;
		}
		$users = get_users( array( 'role' => 'customer', 'number' => -1, 'orderby' => 'ID', 'order' => 'DESC' ) );
		// Somebody with points whose account is of another kind still counts.
		$extra = array_diff( array_keys( $sums ), array_map( 'intval', wp_list_pluck( $users, 'ID' ) ) );
		if ( $extra ) {
			$users = array_merge( $users, get_users( array( 'include' => $extra, 'number' => -1 ) ) );
		}
		$bought = self::bought_by();
		$new    = gmdate( 'Y-m-d H:i:s', time() - WEEK_IN_SECONDS );
		$count  = array();
		$out    = array();
		$left   = 0;
		$used   = 0;
		foreach ( $users as $user ) {
			$bal   = (int) ( $sums[ $user->ID ]['balance'] ?? 0 );
			$gone  = (int) ( $sums[ $user->ID ]['used'] ?? 0 );
			$spent = $bought[ $user->ID ] ?? 0;
			$n     = self::level_no( $spent );
			$left += max( 0, $bal );
			$used += $gone;

			$count[ $n ] = ( $count[ $n ] ?? 0 ) + 1;
			$out[]       = array(
				'customerId' => (int) $user->ID,
				'name'       => $user->display_name,
				'phone'      => (string) get_user_meta( $user->ID, 'ah_phone', true ),
				'level'      => $n,
				'levelName'  => self::LEVELS[ $n - 1 ][0],
				'bought'     => $spent,
				'next'       => self::LEVELS[ $n ][1] ?? null,
				'isNew'      => (string) $user->user_registered >= $new,
				'balance'    => $bal,
				'points'     => self::points( $bal ),
				'used'       => $gone,
				'usedPoints' => self::points( $gone ),
				'pct'        => self::own_pct( $user->ID ),
			);
		}
		$levels = array();
		$gifts  = self::gifts();
		foreach ( self::LEVELS as $i => $l ) {
			$levels[] = array(
				'n'         => $i + 1,
				'name'      => $l[0],
				'from'      => $l[1],
				'points'    => self::points( $gifts[ $i + 1 ] ?? 0 ),
				'customers' => $count[ $i + 1 ] ?? 0,
			);
		}
		// This month, over every sale in the shop: the profit, and the
		// points given out of it.
		$month  = current_time( 'Y-m' );
		$profit = (int) ( AH_Ledger::known_profit( $month ) );
		$given  = (int) $wpdb->get_var( $wpdb->prepare(
			'SELECT COALESCE(SUM(amount),0) FROM ' . self::t() . " WHERE kind IN ('earned','taken','level','gift','removed') AND created_at >= %s",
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
			'levels'      => $levels,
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

	/**
	 * The manager changes the percent, or what each level gives. Points
	 * already given stay.
	 */
	public static function save( $req ) {
		$pct = $req->get_param( 'pct' );
		$to  = $req->get_param( 'levels' );
		if ( null !== $pct && ( ! is_numeric( $pct ) || $pct < 0 || $pct > 100 ) ) {
			return self::err( 'ah_bad_pct', 'Type a number from 0 to 100.' );
		}
		if ( null !== $to ) {
			$gifts = self::gifts();
			foreach ( (array) $to as $n => $points ) {
				if ( ! isset( $gifts[ (int) $n ] ) || ! is_numeric( $points ) || $points < 0 || $points > self::MOST ) {
					return self::err( 'ah_bad_points', 'Type points from 0 to ' . number_format( self::MOST ) . '.' );
				}
				$gifts[ (int) $n ] = (int) round( (float) $points * self::POINT );
			}
			// From now on: a level somebody already has gives nothing more.
			foreach ( self::bought_by() as $cid => $bought ) {
				$got = self::got( $cid );
				$had = $got;
				for ( $n = 2; $n <= self::level_no( $bought ); $n++ ) {
					$got += array( $n => 0 );
				}
				if ( $got !== $had ) {
					update_user_meta( $cid, 'ah_level_got', $got );
				}
			}
			update_option( 'ah_level_gifts', $gifts );
		}
		if ( null !== $pct ) {
			update_option( 'ah_reward_profit_pct', round( (float) $pct, 2 ) );
		}
		return self::all( $req );
	}

	/** The most points in one go: a slip of the finger is not a fortune. */
	const MOST = 1000;

	private static function customer( $id ) {
		$user = get_user_by( 'id', (int) $id );
		return $user && ! AH_Roles::desk_of( $user ) ? $user : null;
	}

	/** One customer for the manager: the level, the points, every change. */
	public static function one( $req ) {
		$user = self::customer( $req['id'] );
		if ( ! $user ) {
			return self::err( 'ah_no_customer', 'That customer is not on the list', 404 );
		}
		$bal = self::balance( $user->ID );
		return array(
			'customerId' => (int) $user->ID,
			'name'       => $user->display_name,
			'phone'      => (string) get_user_meta( $user->ID, 'ah_phone', true ),
			'balance'    => $bal,
			'points'     => self::points( $bal ),
			'pointWorth' => self::POINT,
			'pct'        => self::own_pct( $user->ID ),
			'shopPct'    => self::pct(),
			'level'      => self::level( $user->ID ),
			'history'    => self::history( $user->ID, 100 ),
		);
	}

	/** This customer's own percent, for new orders. Empty: the shop's again. */
	private static function save_own_pct( $user, $v ) {
		$v = is_string( $v ) ? trim( $v ) : $v;
		if ( null === $v || '' === $v ) {
			delete_user_meta( $user->ID, 'ah_reward_pct' );
			$say = 'the same as the shop';
		} elseif ( is_numeric( $v ) && $v >= 0 && $v <= 100 ) {
			$v = round( (float) $v, 2 );
			update_user_meta( $user->ID, 'ah_reward_pct', (string) $v );
			$say = $v . '%';
		} else {
			return self::err( 'ah_bad_pct', 'Type a number from 0 to 100.' );
		}
		$me = AH_Auth::current();
		AH_Flow::log_event( 0, 'manager', 'points_percent', null, null, $me ? $me->ID : null, $user->display_name . ': ' . $say );
		return true;
	}

	/**
	 * The manager gives points (more than 0) or takes some away (less),
	 * or sets this customer's own percent.
	 */
	public static function change( $req ) {
		global $wpdb;
		$user = self::customer( $req['id'] );
		if ( ! $user ) {
			return self::err( 'ah_no_customer', 'That customer is not on the list', 404 );
		}
		if ( $req->has_param( 'pct' ) ) {
			$ok = self::save_own_pct( $user, $req->get_param( 'pct' ) );
			return is_wp_error( $ok ) ? $ok : self::one( $req );
		}
		$points = $req->get_param( 'points' );
		$amount = is_numeric( $points ) ? (int) round( (float) $points * self::POINT ) : 0;
		if ( ! $amount || abs( $amount ) > self::MOST * self::POINT ) {
			return self::err( 'ah_bad_points', 'Type points, up to ' . number_format( self::MOST ) . '.' );
		}
		$why = mb_substr( trim( sanitize_text_field( (string) $req->get_param( 'note' ) ) ), 0, 100 );

		$lock = $wpdb->prefix . 'ah_points_' . $user->ID;
		if ( ! $wpdb->get_var( $wpdb->prepare( 'SELECT GET_LOCK(%s, 10)', $lock ) ) ) {
			return self::err( 'ah_busy', 'Wait a moment and try again.', 409 );
		}
		try {
			$bal = max( 0, self::balance( $user->ID ) );
			if ( $amount < 0 && -$amount > $bal ) {
				return self::err( 'ah_too_many', 'This customer has only ' . self::points( $bal ) . ' points.', 409 );
			}
			self::add( $user->ID, 0, $amount > 0 ? 'gift' : 'removed', $amount, 'From the shop' . ( $why ? ': ' . $why : '' ) );
		} finally {
			$wpdb->query( $wpdb->prepare( 'SELECT RELEASE_LOCK(%s)', $lock ) );
		}

		$me = AH_Auth::current();
		AH_Flow::log_event( 0, 'manager', $amount > 0 ? 'points_given' : 'points_taken', null, null, $me ? $me->ID : null,
			sprintf( '%s: %s points (UGX %s)%s', $user->display_name, self::points( abs( $amount ) ), number_format( abs( $amount ) ), $why ? ' · ' . $why : '' ) );
		return self::one( $req );
	}
}
