<?php
/**
 * Customer returns.
 *
 *   1. The customer asks in the app: which items, how many, why. Only
 *      goods already given out, within RETURN_DAYS of the order.
 *   2. The store manager gets the goods back and takes a photo of them.
 *   3. Accounts approves: the money comes off the customer's loan (or is
 *      kept for their next order), and the goods go back into stock.
 *
 * Anyone at those desks may refuse, with a reason the customer reads.
 * The manager is told of every step.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Returns {

	const RETURN_DAYS = 7;

	private static function t() {
		return AH_Install::table( 'returns' );
	}

	private static function err( $code, $msg, $status = 400 ) {
		return new WP_Error( $code, $msg, array( 'status' => $status ) );
	}

	public static function routes() {
		$ns   = AH_Rest::NS;
		$get  = WP_REST_Server::READABLE;
		$post = WP_REST_Server::CREATABLE;
		register_rest_route( $ns, '/me/returns', array(
			array( 'methods' => $get, 'permission_callback' => array( 'AH_Rest', 'signed_in' ), 'callback' => array( __CLASS__, 'mine' ) ),
			array( 'methods' => $post, 'permission_callback' => array( 'AH_Rest', 'signed_in' ), 'callback' => array( __CLASS__, 'ask' ) ),
		) );
		register_rest_route( $ns, '/returns', array(
			'methods'             => $get,
			'permission_callback' => AH_Rest::desk( array( 'store', 'cashier', 'accounts', 'manager' ) ),
			'callback'            => array( __CLASS__, 'index' ),
		) );
		register_rest_route( $ns, '/returns/(?P<id>\d+)/receive', array(
			'methods'             => $post,
			'permission_callback' => AH_Rest::desk( array( 'store', 'manager' ) ),
			'callback'            => array( __CLASS__, 'receive' ),
		) );
		register_rest_route( $ns, '/returns/(?P<id>\d+)/approve', array(
			'methods'             => $post,
			'permission_callback' => AH_Rest::desk( array( 'cashier', 'accounts', 'manager' ) ),
			'callback'            => array( __CLASS__, 'approve' ),
		) );
		register_rest_route( $ns, '/returns/(?P<id>\d+)/refuse', array(
			'methods'             => $post,
			'permission_callback' => AH_Rest::desk( array( 'store', 'cashier', 'accounts', 'manager' ) ),
			'callback'            => array( __CLASS__, 'refuse' ),
		) );
		// A desk starts a return in person: a walk-in (no app account) brings
		// goods back, or a customer returns at the counter. Goods in hand, so
		// it is done in one step -- goods to stock, money back.
		register_rest_route( $ns, '/orders/(?P<id>\d+)/return', array(
			'methods'             => $post,
			'permission_callback' => AH_Rest::desk( array( 'accounts', 'manager', 'store' ) ),
			'callback'            => array( __CLASS__, 'desk_return' ),
		) );
		register_rest_route( $ns, '/returns/(?P<id>\d+)/photo', array(
			'methods'             => $get,
			'permission_callback' => AH_Rest::desk( array( 'store', 'cashier', 'accounts', 'manager' ) ),
			'callback'            => array( __CLASS__, 'photo' ),
		) );
	}

	// -----------------------------------------------------------------
	// Shapes
	// -----------------------------------------------------------------

	const LABELS = array(
		'asked'    => 'Waiting for the store',
		'received' => 'Waiting for Accounts',
		'refunded' => 'Done: taken off the loan',
		'refused'  => 'Refused',
	);

	private static function row( $id ) {
		global $wpdb;
		return $wpdb->get_row( $wpdb->prepare( 'SELECT * FROM ' . self::t() . ' WHERE id = %d', $id ), ARRAY_A );
	}

	/** One return, for the screen. The store never sees money. */
	private static function shape( $r, $money = true ) {
		$order = wc_get_order( (int) $r['order_id'] );
		$lines = json_decode( (string) $r['goods'], true ) ?: array();
		$items = array();
		if ( $order ) {
			foreach ( $order->get_items() as $item_id => $item ) {
				if ( empty( $lines[ $item_id ] ) ) {
					continue;
				}
				$one = array(
					'id'   => (int) $item_id,
					'name' => $item->get_name(),
					'qty'  => (float) $lines[ $item_id ],
					'unit' => $item->get_product() ? ( $item->get_product()->get_attribute( 'unit' ) ?: 'pc' ) : 'pc',
				);
				if ( $money ) {
					$one['unitPrice'] = self::unit_price( $item );
				}
				$items[] = $one;
			}
		}
		$out = array(
			'id'          => (int) $r['id'],
			'orderId'     => (int) $r['order_id'],
			'orderNo'     => $order ? AH_Shape::order_no( $order ) : '',
			'customer'    => $order ? ( trim( $order->get_formatted_billing_full_name() ) ?: 'Customer' ) : '',
			'phone'       => $order ? $order->get_billing_phone() : '',
			'items'       => $items,
			'reason'      => (string) $r['reason'],
			'status'      => $r['status'],
			'statusLabel' => self::LABELS[ $r['status'] ] ?? $r['status'],
			'askedAt'     => $r['created_at'],
			'storeNote'   => (string) $r['store_note'],
			'receivedBy'  => (string) $r['received_name'],
			'receivedAt'  => $r['received_at'],
			'hasPhoto'    => '' !== (string) $r['photo'],
			'decidedBy'   => (string) $r['decided_name'],
			'decidedAt'   => $r['decided_at'],
			'reply'       => (string) $r['reply'],
		);
		if ( $money ) {
			$out['amount'] = (int) $r['amount'];
		}
		return $out;
	}

	/**
	 * What one of the item really cost the customer: its price less its
	 * share of any discount on the order. Giving back the full price
	 * after a discount would pay the customer money they never paid.
	 */
	private static function unit_price( $item ) {
		$q = (float) $item->get_quantity();
		if ( $q <= 0 ) {
			return 0;
		}
		return (int) floor( AH_Shape::money( $item->get_total() ) * self::share( (int) $item->get_order_id() ) / $q );
	}

	/** The part of the price that was paid: 1 with no discount. */
	private static function share( $order_id ) {
		static $memo = array();
		if ( isset( $memo[ $order_id ] ) ) {
			return $memo[ $order_id ];
		}
		$order = wc_get_order( $order_id );
		$items = 0;
		if ( $order ) {
			foreach ( $order->get_items() as $it ) {
				$items += AH_Shape::money( $it->get_total() );
			}
		}
		global $wpdb;
		$off = (int) $wpdb->get_var( $wpdb->prepare(
			'SELECT COALESCE(SUM(given),0) FROM ' . AH_Install::table( 'discounts' ) . " WHERE order_id = %d AND status = 'approved'",
			$order_id
		) );
		return $memo[ $order_id ] = $items > 0 ? max( 0, $items - $off ) / $items : 1;
	}

	/** How many of each item are already back or on their way back. */
	private static function already( $order_id, $except = 0 ) {
		global $wpdb;
		$rows = $wpdb->get_results( $wpdb->prepare(
			'SELECT goods FROM ' . self::t() . " WHERE order_id = %d AND status IN ('asked','received','refunded') AND id <> %d",
			$order_id,
			$except
		), ARRAY_A );
		$out = array();
		foreach ( (array) $rows as $r ) {
			foreach ( (array) json_decode( (string) $r['goods'], true ) as $item_id => $q ) {
				$out[ (int) $item_id ] = ( $out[ (int) $item_id ] ?? 0 ) + (float) $q;
			}
		}
		return $out;
	}

	private static function tell_customer( $r, $order, $text ) {
		$cid   = (int) $r['customer_id'];
		$phone = $order->get_billing_phone() ?: (string) get_user_meta( $cid, 'ah_phone', true );
		if ( $phone ) {
			AH_Sms::send( $phone, $text );
		}
		if ( class_exists( 'AH_Push' ) && $cid ) {
			AH_Push::send( array( $cid ), 'Your return', $text, array( 'kind' => 'return', 'orderId' => $order->get_id() ) );
		}
	}

	/** "AH-12 · John · 5 pc Cement": enough to act on without opening it. */
	private static function line( $order, $lines ) {
		return implode( ' · ', array_filter( array(
			AH_Shape::order_no( $order ),
			trim( $order->get_formatted_billing_full_name() ),
			AH_Alerts::goods_line( $order, $lines ),
		) ) );
	}

	private static function tell_desk( $desk, $title, $text, $order ) {
		if ( class_exists( 'AH_Push' ) ) {
			// The manager hears about every step as well.
			$to = array_merge( AH_Push::desk( $desk ), AH_Push::desk( 'manager' ) );
			AH_Push::send( $to, $title, $text, array( 'kind' => 'return', 'orderId' => $order->get_id() ) );
		}
	}

	// -----------------------------------------------------------------
	// The customer
	// -----------------------------------------------------------------

	public static function mine( $req ) {
		global $wpdb;
		$me   = AH_Auth::current();
		$rows = $wpdb->get_results( $wpdb->prepare( 'SELECT * FROM ' . self::t() . ' WHERE customer_id = %d ORDER BY id DESC LIMIT 50', $me->ID ), ARRAY_A );
		return array(
			'returns' => array_map( function ( $r ) { return self::shape( $r ); }, (array) $rows ),
			'days'    => self::RETURN_DAYS,
		);
	}

	public static function ask( $req ) {
		global $wpdb;
		$me    = AH_Auth::current();
		$order = wc_get_order( (int) $req->get_param( 'orderId' ) );
		if ( ! $order || (int) $order->get_customer_id() !== (int) $me->ID ) {
			return self::err( 'ah_not_found', 'Order not found', 404 );
		}
		$created = $order->get_date_created();
		if ( $created && ( time() - $created->getTimestamp() ) > self::RETURN_DAYS * DAY_IN_SECONDS ) {
			return self::err( 'ah_too_late', sprintf( 'Goods can be returned within %d days. This order is older.', self::RETURN_DAYS ) );
		}
		$reason = trim( sanitize_text_field( (string) $req->get_param( 'reason' ) ) );
		if ( mb_strlen( $reason ) < 3 ) {
			return self::err( 'ah_need_reason', 'Say why you are returning them' );
		}

		$want    = (array) $req->get_param( 'lines' );
		$already = self::already( $order->get_id() );
		$lines   = array();
		$amount  = 0;
		foreach ( $order->get_items() as $item_id => $item ) {
			$q = isset( $want[ $item_id ] ) ? round( (float) $want[ $item_id ], 2 ) : 0;
			if ( $q <= 0 ) {
				continue;
			}
			$out = (float) $item->get_meta( '_ah_qty_released' ) - ( $already[ $item_id ] ?? 0 );
			if ( $q > $out + 0.001 ) {
				return self::err( 'ah_too_many', sprintf( 'You can return at most %s of %s.', AH_Stock::qty_text( max( 0, $out ) ), $item->get_name() ) );
			}
			$lines[ $item_id ] = $q;
			$amount           += (int) round( self::unit_price( $item ) * $q );
		}
		if ( ! $lines ) {
			return self::err( 'ah_nothing', 'Choose what you are returning. Only goods you have received can be returned.' );
		}

		$wpdb->insert( self::t(), array(
			'order_id'    => $order->get_id(),
			'customer_id' => (int) $me->ID,
			'goods'       => wp_json_encode( $lines ),
			'amount'      => $amount,
			'reason'      => $reason,
			'status'      => 'asked',
			'created_at'  => current_time( 'mysql' ),
		) );
		$id = (int) $wpdb->insert_id;
		AH_Flow::log_event( $order->get_id(), 'store', 'return_asked', null, null, $me->ID, 'Return asked: ' . $reason );
		self::tell_desk( 'store', 'Goods coming back', self::line( $order, $lines ) . '. Why: ' . $reason . '. Receive them and take a photo.', $order );
		return array( 'return' => self::shape( self::row( $id ) ) );
	}

	// -----------------------------------------------------------------
	// The desks
	// -----------------------------------------------------------------

	public static function index( $req ) {
		global $wpdb;
		$me     = AH_Auth::current();
		$desk   = AH_Roles::desk_of( $me );
		$status = sanitize_key( (string) $req->get_param( 'status' ) );
		// Each desk starts on its own step.
		if ( ! $status ) {
			$status = 'store' === $desk ? 'asked' : ( in_array( $desk, array( 'cashier', 'accounts' ), true ) ? 'received' : 'open' );
		}
		$where = 'all' === $status ? '1=1'
			: ( 'open' === $status ? "status IN ('asked','received')" : $wpdb->prepare( 'status = %s', $status ) );
		$rows  = $wpdb->get_results( 'SELECT * FROM ' . self::t() . " WHERE {$where} ORDER BY id DESC LIMIT 200", ARRAY_A );
		$money = 'store' !== $desk;
		return array(
			'returns' => array_map( function ( $r ) use ( $money ) { return self::shape( $r, $money ); }, (array) $rows ),
			'counts'  => array(
				'asked'    => (int) $wpdb->get_var( 'SELECT COUNT(*) FROM ' . self::t() . " WHERE status = 'asked'" ),
				'received' => (int) $wpdb->get_var( 'SELECT COUNT(*) FROM ' . self::t() . " WHERE status = 'received'" ),
			),
		);
	}

	public static function receive( $req ) {
		global $wpdb;
		$r = self::row( (int) $req['id'] );
		if ( ! $r || 'asked' !== $r['status'] ) {
			return self::err( 'ah_done', 'This return is not waiting for the store.', 409 );
		}
		$files = $req->get_file_params();
		if ( empty( $files['photo'] ) ) {
			return self::err( 'ah_need_photo', 'Take a photo of the goods you received.' );
		}
		$photo = AH_Proofs::store( $files['photo'] );
		if ( is_wp_error( $photo ) ) {
			return $photo;
		}
		$me    = AH_Auth::current();
		$order = wc_get_order( (int) $r['order_id'] );

		// How many really came back, item by item. Fewer than asked: the
		// return (and the money off) is only for what came.
		$note  = sanitize_text_field( (string) $req->get_param( 'note' ) );
		$got   = $req->get_param( 'got' );
		if ( is_string( $got ) ) {
			$got = json_decode( $got, true );
		}
		$goods  = json_decode( (string) $r['goods'], true ) ?: array();
		$amount = (int) $r['amount'];
		if ( is_array( $got ) && $got && $order ) {
			$less   = array();
			$new    = array();
			$sum    = 0;
			foreach ( $order->get_items() as $item_id => $item ) {
				if ( empty( $goods[ $item_id ] ) ) {
					continue;
				}
				$asked = (float) $goods[ $item_id ];
				$came  = array_key_exists( $item_id, $got ) || array_key_exists( (string) $item_id, $got )
					? max( 0, min( $asked, round( (float) ( $got[ $item_id ] ?? $got[ (string) $item_id ] ), 2 ) ) )
					: $asked;
				if ( $came < $asked ) {
					$less[] = sprintf( '%s %s (asked %s)', AH_Stock::qty_text( $came ), $item->get_name(), AH_Stock::qty_text( $asked ) );
				}
				if ( $came > 0 ) {
					$new[ $item_id ] = $came;
					$sum            += (int) round( self::unit_price( $item ) * $came );
				}
			}
			if ( ! $new ) {
				AH_Proofs::discard( $photo );
				return self::err( 'ah_nothing_came', 'Nothing came back? Then press Refuse.' );
			}
			if ( $less ) {
				// Only when less came: else the amount asked stays as it was.
				$goods  = $new;
				$amount = min( $amount, $sum );
				$note  = trim( 'Came: ' . implode( '; ', $less ) . ( '' !== $note ? ' · ' . $note : '' ) );
			}
		}

		$wpdb->update( self::t(), array(
			'status'        => 'received',
			'photo'         => $photo,
			'goods'         => wp_json_encode( $goods ),
			'amount'        => $amount,
			'store_note'    => $note,
			'received_by'   => $me->ID,
			'received_name' => $me->display_name,
			'received_at'   => current_time( 'mysql' ),
		), array( 'id' => (int) $r['id'], 'status' => 'asked' ) );
		if ( $order ) {
			AH_Flow::log_event( $order->get_id(), 'store', 'return_received', null, null, $me->ID, 'Returned goods received at the store' );
			self::tell_desk( 'cashier', 'Return to approve', self::line( $order, $goods ) . ' · UGX ' . number_format( $amount ) . '. The store has the goods. Approve the return.', $order );
		}
		return array( 'return' => self::shape( self::row( (int) $r['id'] ), false ) );
	}

	public static function approve( $req ) {
		global $wpdb;
		$r = self::row( (int) $req['id'] );
		if ( ! $r || 'received' !== $r['status'] ) {
			return self::err( 'ah_done', 'This return is not waiting for Accounts. The store must receive the goods first.', 409 );
		}
		$order = wc_get_order( (int) $r['order_id'] );
		if ( ! $order ) {
			return self::err( 'ah_not_found', 'The order is gone.', 404 );
		}
		$me     = AH_Auth::current();
		$amount = (int) $r['amount'];
		$lines  = json_decode( (string) $r['goods'], true ) ?: array();
		$cid    = (int) $r['customer_id'];

		// Claim it first: a second click (or two people at once) finds
		// it already done and changes nothing.
		$took = $wpdb->query( $wpdb->prepare(
			'UPDATE ' . self::t() . " SET status = 'refunded', decided_by = %d, decided_name = %s, decided_at = %s WHERE id = %d AND status = 'received'",
			$me->ID, $me->display_name, current_time( 'mysql' ), (int) $r['id']
		) );
		if ( ! $took ) {
			return self::err( 'ah_done', 'This return is already done.', 409 );
		}

		// The money: off the loan, or kept for the next order.
		AH_Credit::ensure_account( $cid );
		AH_Credit::refund( $cid, $amount, $order->get_id(), 'Goods returned, ' . AH_Shape::order_no( $order ) );

		// The goods: back into stock.
		foreach ( $order->get_items() as $item_id => $item ) {
			if ( empty( $lines[ $item_id ] ) || ! $item->get_product() ) {
				continue;
			}
			AH_Stock::adjust( $item->get_product(), (float) $lines[ $item_id ], 'returned', array(
				'order_id'   => $order->get_id(),
				'unit_price' => self::unit_price( $item ),
				'note'       => 'Returned by the customer',
			) );
		}

		AH_Rewards::settle( $order );
		AH_Flow::log_event( $order->get_id(), 'accounts', 'return_refunded', null, null, $me->ID, 'Return approved: off the loan, goods back in stock' );
		self::tell_customer( $r, $order, sprintf( '%s: your return is approved. UGX %s is off your loan.', AH_Sms::shop_name(), number_format( $amount ) ) );
		self::tell_desk( 'store', 'Return approved', AH_Shape::order_no( $order ) . ': return approved. Goods back in stock.', $order );
		return array( 'return' => self::shape( self::row( (int) $r['id'] ) ) );
	}

	/**
	 * A desk starts and finishes a return in one step, with the goods in
	 * hand: a walk-in brings a pipe back, or a customer returns at the
	 * counter. Goods go back to stock; the money goes off the loan for a
	 * credit account, or is paid out in cash for a cash sale / walk-in.
	 */
	public static function desk_return( $req ) {
		global $wpdb;
		$me    = AH_Auth::current();
		$order = wc_get_order( (int) $req['id'] );
		if ( ! $order ) {
			return self::err( 'ah_not_found', 'Order not found', 404 );
		}
		// Only an order that has been paid and given out can come back.
		$stage = class_exists( 'AH_Statuses' ) ? AH_Statuses::to_api( $order->get_status() ) : $order->get_status();
		if ( ! in_array( $stage, array( 'released', 'payment_verified', 'paid' ), true ) ) {
			return self::err( 'ah_not_out', 'Only an order that has been paid and given out can be returned.' );
		}
		$reason = trim( sanitize_text_field( (string) $req->get_param( 'reason' ) ) );
		if ( mb_strlen( $reason ) < 3 ) {
			return self::err( 'ah_need_reason', 'Say why the goods are coming back.' );
		}

		$want    = (array) $req->get_param( 'lines' );
		$already = self::already( $order->get_id() );
		$lines   = array();
		$amount  = 0;
		foreach ( $order->get_items() as $item_id => $item ) {
			$q = isset( $want[ $item_id ] ) ? round( (float) $want[ $item_id ], 2 ) : 0;
			if ( $q <= 0 ) {
				continue;
			}
			// What was given out, less what already came back. An older cash
			// sale may have nothing recorded as released: then allow up to what
			// was sold.
			$out = (float) $item->get_meta( '_ah_qty_released' ) - ( $already[ $item_id ] ?? 0 );
			if ( $out <= 0 ) {
				$out = (float) $item->get_quantity() - ( $already[ $item_id ] ?? 0 );
			}
			if ( $q > $out + 0.001 ) {
				return self::err( 'ah_too_many', sprintf( 'You can return at most %s of %s.', AH_Stock::qty_text( max( 0, $out ) ), $item->get_name() ) );
			}
			$lines[ $item_id ] = $q;
			$amount           += (int) round( self::unit_price( $item ) * $q );
		}
		if ( ! $lines ) {
			return self::err( 'ah_nothing', 'Choose what is coming back.' );
		}

		$cid = (int) $order->get_customer_id();
		$wpdb->insert( self::t(), array(
			'order_id'     => $order->get_id(),
			'customer_id'  => $cid,
			'goods'        => wp_json_encode( $lines ),
			'amount'       => $amount,
			'reason'       => $reason,
			'status'       => 'refunded',
			'created_at'   => current_time( 'mysql' ),
			'decided_by'   => (int) $me->ID,
			'decided_name' => $me->display_name,
			'decided_at'   => current_time( 'mysql' ),
		) );
		$rid = (int) $wpdb->insert_id;

		// The goods: back into stock.
		foreach ( $order->get_items() as $item_id => $item ) {
			if ( empty( $lines[ $item_id ] ) || ! $item->get_product() ) {
				continue;
			}
			AH_Stock::adjust( $item->get_product(), (float) $lines[ $item_id ], 'returned', array(
				'order_id'   => $order->get_id(),
				'unit_price' => self::unit_price( $item ),
				'note'       => 'Returned at the desk',
			) );
		}

		// The money: off the loan for a credit account, else cash out of the
		// drawer for a cash sale or a walk-in with no account.
		$on_credit = 'yes' === $order->get_meta( '_ah_on_credit' );
		if ( $cid && $on_credit ) {
			AH_Credit::ensure_account( $cid );
			AH_Credit::refund( $cid, $amount, $order->get_id(), 'Goods returned, ' . AH_Shape::order_no( $order ) );
			$how = 'off the loan';
		} else {
			$wpdb->insert( AH_Install::table( 'cash_book' ), array(
				'entry_date'  => current_time( 'Y-m-d' ),
				'details'     => sprintf( 'Return · Order %s · money back', AH_Shape::order_no( $order ) ),
				'cash_in'     => 0,
				'cash_out'    => $amount,
				'method'      => 'cash',
				'order_id'    => $order->get_id(),
				'recorded_by' => (int) $me->ID,
				'created_at'  => current_time( 'mysql' ),
			) );
			if ( class_exists( 'AH_Books' ) ) {
				AH_Books::sync();
			}
			$how = 'paid back in cash';
		}

		AH_Rewards::settle( $order );
		$desk = class_exists( 'AH_Roles' ) ? AH_Roles::desk_of( $me ) : 'accounts';
		AH_Flow::log_event( $order->get_id(), $desk, 'return_refunded', null, null, $me->ID, 'Desk return (' . $how . '): ' . $reason );
		$r = self::row( $rid );
		if ( $cid ) {
			self::tell_customer( $r, $order, sprintf( '%s: your return is done. UGX %s %s.', AH_Sms::shop_name(), number_format( $amount ), $how ) );
		}
		self::tell_desk( 'store', 'Return done', AH_Shape::order_no( $order ) . ': goods back in stock.', $order );
		return array( 'return' => self::shape( $r ) );
	}

	public static function refuse( $req ) {
		global $wpdb;
		$r = self::row( (int) $req['id'] );
		if ( ! $r || ! in_array( $r['status'], array( 'asked', 'received' ), true ) ) {
			return self::err( 'ah_done', 'This return is already finished.', 409 );
		}
		$why = trim( sanitize_text_field( (string) $req->get_param( 'reason' ) ) );
		if ( mb_strlen( $why ) < 3 ) {
			return self::err( 'ah_need_reason', 'Say why. The customer reads this.' );
		}
		$me    = AH_Auth::current();
		$order = wc_get_order( (int) $r['order_id'] );
		$wpdb->update( self::t(), array(
			'status'       => 'refused',
			'reply'        => $why,
			'decided_by'   => $me->ID,
			'decided_name' => $me->display_name,
			'decided_at'   => current_time( 'mysql' ),
		), array( 'id' => (int) $r['id'], 'status' => $r['status'] ) );
		if ( $order ) {
			AH_Flow::log_event( $order->get_id(), 'store', 'return_refused', null, null, $me->ID, 'Return refused: ' . $why );
			self::tell_customer( $r, $order, sprintf( '%s: your return for %s was refused: %s', AH_Sms::shop_name(), AH_Shape::order_no( $order ), $why ) );
			self::tell_desk( 'store', 'Return refused', AH_Shape::order_no( $order ) . ': return refused: ' . $why, $order );
		}
		return array( 'return' => self::shape( self::row( (int) $r['id'] ) ) );
	}

	public static function photo( $req ) {
		$r = self::row( (int) $req['id'] );
		return AH_Proofs::serve_file( $r ? (string) $r['photo'] : '' );
	}
}
