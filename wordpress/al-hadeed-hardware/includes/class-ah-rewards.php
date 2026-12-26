<?php
/**
 * Rewards: a small thank-you for buying.
 *
 * The buyer earns a set percent (ah_reward_pct, 1% by default) of what an
 * order comes to, once the order is accepted. The reward is kept per
 * customer and can be used as money off a later order. Walk-ins with no
 * account earn nothing, because there is nowhere to keep it.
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

	/** The reward percent the shop gives. A whole number, e.g. 1 for 1%. */
	public static function pct() {
		$v = get_option( 'ah_reward_pct', 1 );
		$v = is_numeric( $v ) ? (float) $v : 1;
		return max( 0, min( 100, $v ) );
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

	/** Earn the reward for an order, once. Returns the amount earned. */
	public static function earn_for_order( $order ) {
		$cid = (int) $order->get_customer_id();
		if ( ! $cid ) {
			return 0;
		}
		if ( '' !== (string) $order->get_meta( '_ah_reward_done' ) ) {
			return 0;
		}
		$pct = self::pct();
		if ( $pct <= 0 ) {
			return 0;
		}
		$earned = (int) round( AH_Shape::money( $order->get_total() ) * $pct / 100 );
		$order->update_meta_data( '_ah_reward_done', 1 );
		$order->save();
		if ( $earned <= 0 ) {
			return 0;
		}
		self::add( $cid, $order->get_id(), 'earned', $earned, sprintf( '%s%% of %s', rtrim( rtrim( number_format( $pct, 2, '.', '' ), '0' ), '.' ), AH_Shape::order_no( $order ) ) );
		return $earned;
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
		self::add( $customer_id, $order_id, 'earned', (int) $amount, $note );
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
				'note'    => $r['note'],
				'date'    => substr( (string) $r['created_at'], 0, 10 ),
			);
		}
		return $out;
	}

	// -----------------------------------------------------------------
	// Wiring
	// -----------------------------------------------------------------

	/** Hooked on ah_order_moved: earn the reward when an order is accepted. */
	public static function on_moved( $order, $to ) {
		if ( in_array( $to, array( 'payment_verified', 'released' ), true ) ) {
			self::earn_for_order( $order );
		}
	}

	public static function routes() {
		$ns = AH_Rest::NS;
		register_rest_route( $ns, '/me/rewards', array(
			'methods'             => WP_REST_Server::READABLE,
			'permission_callback' => array( 'AH_Rest', 'signed_in' ),
			'callback'            => array( __CLASS__, 'mine' ),
		) );
	}

	public static function mine( $req ) {
		$me = AH_Auth::current();
		return array(
			'balance' => self::balance( $me->ID ),
			'pct'     => self::pct(),
			'history' => self::history( $me->ID ),
		);
	}
}
