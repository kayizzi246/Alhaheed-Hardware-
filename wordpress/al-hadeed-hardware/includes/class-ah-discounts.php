<?php
/**
 * A customer asks for a discount at checkout.
 *
 * The customer types how much they would like off. The order is placed
 * as usual, and the manager is told: "Musa bought 5 items, UGX 1,200,000,
 * and asks for UGX 100,000 off". Only the manager answers. Yes: the
 * discount goes on the order as a line, so the cashier takes the lower
 * amount. No: the order stays at its price. Either way the customer gets
 * a notification and an SMS.
 *
 * While the manager has not answered, the cashier cannot take payment
 * for that order, so nobody pays the full price by mistake.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Discounts {

	private static function t() {
		return AH_Install::table( 'discounts' );
	}

	private static function err( $code, $msg, $status = 400 ) {
		return new WP_Error( $code, $msg, array( 'status' => $status ) );
	}

	public static function routes() {
		$ns      = AH_Rest::NS;
		$manager = AH_Rest::desk( array( 'manager' ) );
		register_rest_route( $ns, '/manager/discounts', array( 'methods' => WP_REST_Server::READABLE, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'index' ) ) );
		register_rest_route( $ns, '/manager/discounts/(?P<id>\d+)/approve', array( 'methods' => WP_REST_Server::CREATABLE, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'approve' ) ) );
		register_rest_route( $ns, '/manager/discounts/(?P<id>\d+)/reject', array( 'methods' => WP_REST_Server::CREATABLE, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'reject' ) ) );
		// The manager gives one himself, on any order from today.
		register_rest_route( $ns, '/manager/orders/(?P<id>\d+)/discount', array( 'methods' => WP_REST_Server::CREATABLE, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'give' ) ) );
	}

	/**
	 * A discount the manager gives on his own, any time on the day of
	 * the order. Not paid yet: the order's total comes down. Already
	 * paid or on the loan: it comes off the customer's loan, the same
	 * as a refund. One discount per order.
	 */
	public static function give( $req ) {
		global $wpdb;
		$order = wc_get_order( (int) $req['id'] );
		if ( ! $order ) {
			return self::err( 'ah_not_found', 'Order not found', 404 );
		}
		$made = $order->get_date_created();
		if ( ! $made || $made->date_i18n( 'Y-m-d' ) !== current_time( 'Y-m-d' ) ) {
			return self::err( 'ah_not_today', 'A discount can only be given on the same day as the order.' );
		}
		$had = (array) $order->get_meta( '_ah_discount' );
		if ( 'approved' === ( $had['status'] ?? '' ) ) {
			return self::err( 'ah_has_discount', 'This order already has a discount.', 409 );
		}
		$status = AH_Statuses::to_api( $order->get_status() );
		if ( in_array( $status, array( 'cancelled', 'refunded' ), true ) ) {
			return self::err( 'ah_closed', 'This order is cancelled.', 409 );
		}
		$total = AH_Shape::money( $order->get_total() );
		$give  = (int) $req->get_param( 'amount' );
		if ( $give < 1 || $give >= $total ) {
			return self::err( 'ah_discount_amount', sprintf( 'Type a discount between 1 and UGX %s.', number_format( $total - 1 ) ) );
		}
		$cid    = (int) $order->get_customer_id();
		$unpaid = in_array( $status, array( 'pending_payment', 'rejected' ), true );
		if ( ! $unpaid && ! $cid ) {
			return self::err( 'ah_no_customer', 'This sale is paid and has no customer account, so there is no loan to take it off.' );
		}
		$me   = AH_Auth::current();
		$note = sanitize_text_field( (string) $req->get_param( 'note' ) );

		if ( $unpaid ) {
			$fee = new WC_Order_Item_Fee();
			$fee->set_name( 'Discount' );
			$fee->set_tax_status( 'none' );
			$fee->set_amount( -$give );
			$fee->set_total( -$give );
			$order->add_item( $fee );
			$order->calculate_totals( false );
		} else {
			AH_Credit::ensure_account( $cid );
			// The discount belongs to this order. If the order already has a
			// credit-note number (goods not given), the discount shares it:
			// one order, one credit-note number, not two.
			$cn = (string) $order->get_meta( '_ah_desk_cut_cn' );
			if ( '' === $cn ) {
				$cn = AH_Credit::next_cn();
				$order->update_meta_data( '_ah_desk_cut_cn', $cn );
			}
			AH_Credit::refund( $cid, $give, $order->get_id(), 'Discount on ' . AH_Shape::order_no( $order ), 'discount', $cn );
		}

		$wpdb->insert( self::t(), array(
			'order_id'     => $order->get_id(),
			'customer_id'  => $cid,
			'asked'        => (int) ( $had['asked'] ?? 0 ),
			'given'        => $give,
			'total'        => $total,
			'note'         => (string) ( $had['note'] ?? '' ),
			'reply'        => $note,
			'status'       => 'approved',
			'created_at'   => current_time( 'mysql' ),
			'decided_by'   => (int) $me->ID,
			'decided_name' => $me->display_name,
			'decided_at'   => current_time( 'mysql' ),
		) );
		// A request the customer made is answered by this one.
		if ( ! empty( $had['id'] ) ) {
			$wpdb->update( self::t(), array( 'status' => 'approved', 'given' => $give, 'decided_by' => (int) $me->ID, 'decided_name' => $me->display_name, 'decided_at' => current_time( 'mysql' ) ), array( 'id' => (int) $had['id'], 'status' => 'pending' ) );
		}
		$order->update_meta_data( '_ah_discount', array( 'id' => (int) $wpdb->insert_id, 'status' => 'approved', 'asked' => (int) ( $had['asked'] ?? 0 ), 'given' => $give, 'note' => (string) ( $had['note'] ?? '' ), 'reply' => $note ) );
		$order->add_order_note( sprintf( 'Discount of UGX %s given by %s', number_format( $give ), $me->display_name ) );
		$order->save();

		AH_Rewards::settle( $order );
		AH_Flow::log_event( $order->get_id(), 'manager', 'discount_given', null, null, $me->ID, sprintf( 'UGX %s off%s', number_format( $give ), $unpaid ? '' : ', taken off the loan' ) );
		self::tell( $order, $cid, 'Discount given', $unpaid
			? sprintf( '%s: you get UGX %s off order %s. You now pay UGX %s.', AH_Sms::shop_name(), number_format( $give ), AH_Shape::order_no( $order ), number_format( AH_Shape::money( $order->get_total() ) ) )
			: sprintf( '%s: you get UGX %s off order %s. It is taken off your loan.', AH_Sms::shop_name(), number_format( $give ), AH_Shape::order_no( $order ) ) );
		return array( 'order' => AH_Shape::order( $order, true ), 'given' => $give, 'offLoan' => ! $unpaid );
	}

	/** True while the manager has not answered for this order. */
	public static function waiting( $order ) {
		$d = $order->get_meta( '_ah_discount' );
		return is_array( $d ) && 'pending' === ( $d['status'] ?? '' );
	}

	/** What the order shape shows, or null. */
	public static function for_order( $order ) {
		$d = $order->get_meta( '_ah_discount' );
		return is_array( $d ) ? $d : null;
	}

	/**
	 * Called when the order is placed with a discount asked. Returns the
	 * request, or a WP_Error (then the order is not placed).
	 */
	public static function ask( $order, $amount, $note, $user, $product_id = 0 ) {
		global $wpdb;
		$amount = (int) $amount;
		$total  = AH_Shape::money( $order->get_total() );
		// On one item, or (product 0) on the whole order.
		$item_name = '';
		$item_cost = 0;
		if ( $product_id ) {
			foreach ( $order->get_items() as $it ) {
				if ( (int) $it->get_product_id() === (int) $product_id || (int) $it->get_variation_id() === (int) $product_id ) {
					$item_name = $it->get_name();
					$item_cost = AH_Shape::money( $it->get_total() );
					break;
				}
			}
			if ( '' === $item_name ) {
				return self::err( 'ah_discount_item', 'That item is not in this order.' );
			}
		}
		if ( $amount < 500 ) {
			return self::err( 'ah_discount_small', 'Type how much discount you want' );
		}
		if ( $item_name && $amount >= $item_cost ) {
			return self::err( 'ah_discount_big', sprintf( 'The discount must be less than %s, UGX %s.', $item_name, number_format( $item_cost ) ) );
		}
		if ( $amount >= $total ) {
			return self::err( 'ah_discount_big', sprintf( 'The discount must be less than the order, UGX %s.', number_format( $total ) ) );
		}
		$note = mb_substr( sanitize_text_field( (string) $note ), 0, 200 );
		$now  = current_time( 'mysql' );
		$wpdb->insert( self::t(), array(
			'order_id'    => $order->get_id(),
			'customer_id' => (int) $user->ID,
			'asked'       => $amount,
			'total'       => $total,
			'item_id'     => (int) $product_id,
			'item_name'   => mb_substr( $item_name, 0, 191 ),
			'note'        => $note,
			'status'      => 'pending',
			'created_at'  => $now,
		) );
		$id = (int) $wpdb->insert_id;
		$order->update_meta_data( '_ah_discount', array( 'id' => $id, 'status' => 'pending', 'asked' => $amount, 'given' => 0, 'note' => $note, 'reply' => '', 'item' => $item_name, 'itemId' => (int) $product_id ) );
		$order->add_order_note( sprintf( 'Customer asks for a discount of UGX %s%s%s', number_format( $amount ), $item_name ? ' on ' . $item_name : '', $note ? ': ' . $note : '' ) );
		$order->save();

		$items = (int) $order->get_item_count();
		$body  = $item_name
			? sprintf(
				'%s asks for UGX %s off %s (UGX %s). Order %s, UGX %s.',
				$user->display_name,
				number_format( $amount ),
				$item_name,
				number_format( $item_cost ),
				AH_Shape::order_no( $order ),
				number_format( $total )
			)
			: sprintf(
				'%s bought %d %s (UGX %s) and asks for UGX %s off. Order %s.',
				$user->display_name,
				$items,
				1 === $items ? 'item' : 'items',
				number_format( $total ),
				number_format( $amount ),
				AH_Shape::order_no( $order )
			);
		AH_Flow::log_event( $order->get_id(), 'customer', 'discount_asked', null, null, $user->ID, sprintf( 'UGX %s%s', number_format( $amount ), $note ? ' · ' . $note : '' ) );
		if ( class_exists( 'AH_Push' ) ) {
			AH_Push::send( AH_Push::desk( 'manager' ), 'Discount asked', $body, array( 'kind' => 'discount', 'id' => $id, 'orderId' => $order->get_id() ) );
		}
		return array( 'id' => $id );
	}

	/** "Discount on MS Plate 4ft x 8ft x 2mm", or "Discount" on the whole order. */
	private static function label( $r ) {
		$item = (string) ( $r['item_name'] ?? '' );
		return '' !== $item ? 'Discount on ' . $item : 'Discount';
	}

	private static function row( $id ) {
		global $wpdb;
		return $wpdb->get_row( $wpdb->prepare( 'SELECT * FROM ' . self::t() . ' WHERE id = %d', (int) $id ), ARRAY_A );
	}

	private static function shape( $r ) {
		$order = wc_get_order( (int) $r['order_id'] );
		$u     = get_user_by( 'id', (int) $r['customer_id'] );
		$items = array();
		if ( $order ) {
			foreach ( $order->get_items() as $it ) {
				$q       = (float) $it->get_quantity();
				$items[] = array(
					'productId' => (int) $it->get_product_id(),
					'name'      => $it->get_name(),
					'qty'       => $q,
					'unit'      => (string) ( get_post_meta( (int) $it->get_product_id(), '_ah_unit', true ) ?: 'pc' ),
					'price'     => $q > 0 ? (int) round( AH_Shape::money( $it->get_total() ) / $q ) : 0,
					'total'     => AH_Shape::money( $it->get_total() ),
				);
			}
		}
		return array(
			'id'          => (int) $r['id'],
			'orderId'     => (int) $r['order_id'],
			'orderNo'     => $order ? AH_Shape::order_no( $order ) : '#' . $r['order_id'],
			'orderStatus' => $order ? AH_Statuses::to_api( $order->get_status() ) : 'gone',
			'customer'    => $u ? $u->display_name : ( $order ? $order->get_formatted_billing_full_name() : '' ),
			'phone'       => $order ? $order->get_billing_phone() : '',
			'items'       => $items,
			'total'       => (int) $r['total'],
			'asked'       => (int) $r['asked'],
			// Asked on one item: its name. Empty: the whole order.
			'item'        => (string) ( $r['item_name'] ?? '' ),
			'itemId'      => (int) ( $r['item_id'] ?? 0 ),
			'given'       => (int) $r['given'],
			'note'        => (string) $r['note'],
			'reply'       => (string) $r['reply'],
			'status'      => $r['status'],
			'createdAt'   => $r['created_at'],
			'decidedBy'   => (string) $r['decided_name'],
			'decidedAt'   => $r['decided_at'],
		);
	}

	public static function index( $req ) {
		global $wpdb;
		$status = in_array( $req->get_param( 'status' ), array( 'pending', 'approved', 'rejected', 'all' ), true ) ? $req->get_param( 'status' ) : 'pending';
		$sql    = 'SELECT * FROM ' . self::t() . ( 'all' === $status ? '' : $wpdb->prepare( ' WHERE status = %s', $status ) );
		$rows   = (array) $wpdb->get_results( $sql . ' ORDER BY id ' . ( 'pending' === $status ? 'ASC' : 'DESC' ) . ' LIMIT 100', ARRAY_A );
		return array(
			'discounts' => array_map( array( __CLASS__, 'shape' ), $rows ),
			'pending'   => (int) $wpdb->get_var( 'SELECT COUNT(*) FROM ' . self::t() . " WHERE status = 'pending'" ),
		);
	}

	/** Shared checks before the manager answers. */
	private static function open( $id ) {
		$r = self::row( $id );
		if ( ! $r ) {
			return self::err( 'ah_not_found', 'Not found', 404 );
		}
		if ( 'pending' !== $r['status'] ) {
			return self::err( 'ah_done', 'This has already been answered.', 409 );
		}
		$order = wc_get_order( (int) $r['order_id'] );
		if ( ! $order ) {
			return self::err( 'ah_not_found', 'The order is gone.', 404 );
		}
		return array( $r, $order );
	}

	private static function tell( $order, $customer_id, $title, $text ) {
		$phone = $order->get_billing_phone() ?: get_user_meta( (int) $customer_id, 'ah_phone', true );
		if ( $phone ) {
			AH_Sms::send( $phone, $text, 'discount' );
		}
		if ( class_exists( 'AH_Push' ) && $customer_id ) {
			AH_Push::send( array( (int) $customer_id ), $title, $text, array( 'kind' => 'discount', 'orderId' => $order->get_id() ) );
		}
	}

	public static function approve( $req ) {
		global $wpdb;
		$open = self::open( (int) $req['id'] );
		if ( is_wp_error( $open ) ) {
			return $open;
		}
		list( $r, $order ) = $open;
		$status = AH_Statuses::to_api( $order->get_status() );
		if ( in_array( $status, array( 'cancelled', 'refunded' ), true ) ) {
			return self::err( 'ah_closed', 'This order is cancelled.', 409 );
		}
		// The order went through while the manager was deciding: the
		// discount comes off the customer's credit instead of the bill.
		$unpaid = in_array( $status, array( 'pending_payment', 'rejected' ), true );
		$cid    = (int) $r['customer_id'] ?: (int) $order->get_customer_id();
		if ( ! $unpaid && ! $cid ) {
			return self::err( 'ah_no_customer', 'This order is paid and has no customer account to take the discount off.', 409 );
		}
		$me    = AH_Auth::current();
		$total = AH_Shape::money( $order->get_total() );
		// The manager may give less than was asked.
		$give = null !== $req->get_param( 'amount' ) ? (int) $req->get_param( 'amount' ) : (int) $r['asked'];
		if ( $give < 1 || $give >= $total ) {
			return self::err( 'ah_discount_amount', sprintf( 'The discount must be between 1 and UGX %s.', number_format( $total - 1 ) ) );
		}
		$reply = sanitize_text_field( (string) $req->get_param( 'note' ) );
		$what  = self::label( $r );

		if ( $unpaid ) {
			$fee = new WC_Order_Item_Fee();
			$fee->set_name( $what );
			$fee->set_tax_status( 'none' );
			$fee->set_amount( -$give );
			$fee->set_total( -$give );
			$order->add_item( $fee );
			$order->calculate_totals( false );
		} else {
			AH_Credit::ensure_account( $cid );
			AH_Credit::refund( $cid, $give, $order->get_id(), $what . ' · ' . AH_Shape::order_no( $order ), 'discount' );
		}
		$order->update_meta_data( '_ah_discount', array( 'id' => (int) $r['id'], 'status' => 'approved', 'asked' => (int) $r['asked'], 'given' => $give, 'note' => (string) $r['note'], 'reply' => $reply, 'item' => (string) ( $r['item_name'] ?? '' ), 'itemId' => (int) ( $r['item_id'] ?? 0 ) ) );
		$order->add_order_note( sprintf( 'Discount of UGX %s given by %s', number_format( $give ), $me->display_name ) );
		$order->save();

		$wpdb->update( self::t(), array(
			'status'       => 'approved',
			'given'        => $give,
			'reply'        => $reply,
			'decided_by'   => (int) $me->ID,
			'decided_name' => $me->display_name,
			'decided_at'   => current_time( 'mysql' ),
		), array( 'id' => (int) $r['id'] ) );

		$now  = AH_Shape::money( $order->get_total() );
		$item = (string) ( $r['item_name'] ?? '' );
		$on   = '' !== $item ? $item . ' in order ' : 'order ';
		AH_Rewards::settle( $order );
		AH_Flow::log_event( $order->get_id(), 'manager', 'discount_approved', null, null, $me->ID, $unpaid ? sprintf( 'UGX %s off · now UGX %s', number_format( $give ), number_format( $now ) ) : sprintf( 'UGX %s off, taken off the credit', number_format( $give ) ) );
		self::tell( $order, (int) $r['customer_id'], 'Discount given', $unpaid
			? sprintf( '%s: good news. You get UGX %s off %s%s. You now pay UGX %s.%s', AH_Sms::shop_name(), number_format( $give ), $on, AH_Shape::order_no( $order ), number_format( $now ), $reply ? ' ' . $reply : '' )
			: sprintf( '%s: good news. You get UGX %s off %s%s. It is taken off your credit.%s', AH_Sms::shop_name(), number_format( $give ), $on, AH_Shape::order_no( $order ), $reply ? ' ' . $reply : '' ) );
		return array( 'discount' => self::shape( self::row( (int) $r['id'] ) ) );
	}

	public static function reject( $req ) {
		global $wpdb;
		$open = self::open( (int) $req['id'] );
		if ( is_wp_error( $open ) ) {
			return $open;
		}
		list( $r, $order ) = $open;
		$me    = AH_Auth::current();
		$reply = sanitize_text_field( (string) $req->get_param( 'note' ) );
		$order->update_meta_data( '_ah_discount', array( 'id' => (int) $r['id'], 'status' => 'rejected', 'asked' => (int) $r['asked'], 'given' => 0, 'note' => (string) $r['note'], 'reply' => $reply ) );
		$order->add_order_note( sprintf( 'Discount refused by %s%s', $me->display_name, $reply ? ': ' . $reply : '' ) );
		$order->save();
		$wpdb->update( self::t(), array(
			'status'       => 'rejected',
			'reply'        => $reply,
			'decided_by'   => (int) $me->ID,
			'decided_name' => $me->display_name,
			'decided_at'   => current_time( 'mysql' ),
		), array( 'id' => (int) $r['id'] ) );
		AH_Flow::log_event( $order->get_id(), 'manager', 'discount_rejected', null, null, $me->ID, $reply ?: null );
		self::tell( $order, (int) $r['customer_id'], 'No discount this time',
			sprintf( '%s: sorry, no discount on order %s. You pay UGX %s.%s', AH_Sms::shop_name(), AH_Shape::order_no( $order ), number_format( AH_Shape::money( $order->get_total() ) ), $reply ? ' ' . $reply : '' ) );
		return array( 'discount' => self::shape( self::row( (int) $r['id'] ) ) );
	}
}
