<?php
/**
 * One customer, many phones.
 *
 * A customer (say a building company) buys on one account: one limit,
 * one statement, one set of points. Several people may order on it, each
 * from their own phone. A person here is a name and a number, not an
 * account of their own: when they sign in with the code sent to their
 * number, they open the customer's account, and what they order carries
 * their name.
 *
 * The customer adds people in the app; the manager can do it too, from
 * the app or the panel. Stopping or removing somebody closes their
 * session at once, because the token names them and is checked against
 * this table every time (AH_Auth::user_from_token).
 *
 * This is not the older "company staff" (AH_Rest_Company), where every
 * person has their own account and their own credit.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Members {

	/** People on one account, and new people in a day (each one costs an SMS). */
	const MOST    = 20;
	const PER_DAY = 20;

	private static function t() {
		return AH_Install::table( 'members' );
	}

	private static function err( $code, $message, $status = 400 ) {
		return new WP_Error( $code, $message, array( 'status' => $status ) );
	}

	public static function routes() {
		$ns   = AH_Rest::NS;
		$get  = WP_REST_Server::READABLE;
		$post = WP_REST_Server::CREATABLE;
		$mine = array( __CLASS__, 'main_holder' );
		$boss = AH_Rest::desk( array( 'manager' ) );

		register_rest_route( $ns, '/me/people', array(
			array( 'methods' => $get, 'permission_callback' => $mine, 'callback' => array( __CLASS__, 'my_list' ) ),
			array( 'methods' => $post, 'permission_callback' => $mine, 'callback' => array( __CLASS__, 'my_add' ) ),
		) );
		register_rest_route( $ns, '/me/people/(?P<pid>\d+)', array(
			'methods' => $post, 'permission_callback' => $mine, 'callback' => array( __CLASS__, 'my_set' ),
		) );

		register_rest_route( $ns, '/customers/(?P<id>\d+)/people', array(
			array( 'methods' => $get, 'permission_callback' => AH_Rest::desk( array( 'cashier', 'accounts', 'manager' ) ), 'callback' => array( __CLASS__, 'desk_list' ) ),
			array( 'methods' => $post, 'permission_callback' => $boss, 'callback' => array( __CLASS__, 'desk_add' ) ),
		) );
		register_rest_route( $ns, '/customers/(?P<id>\d+)/people/(?P<pid>\d+)', array(
			'methods' => $post, 'permission_callback' => $boss, 'callback' => array( __CLASS__, 'desk_set' ),
		) );
	}

	/** The customer whose account it is: not staff, and not one of their people. */
	public static function main_holder() {
		$user = AH_Auth::current();
		if ( ! $user ) {
			return self::err( 'ah_unauthorised', 'Not signed in', 401 );
		}
		if ( AH_Roles::desk_of( $user ) ) {
			return self::err( 'ah_staff_account', 'This is a staff account.', 403 );
		}
		if ( AH_Auth::member() ) {
			return self::err( 'ah_not_owner', 'Only the main number can do this.', 403 );
		}
		return true;
	}

	// -----------------------------------------------------------------
	// Looking people up
	// -----------------------------------------------------------------

	/** The person with this number: active first, else stopped. Null when none. */
	public static function by_phone( $phone, $active_only = true ) {
		global $wpdb;
		$phone = AH_Sms::normalise_phone( $phone );
		if ( ! $phone ) {
			return null;
		}
		$in  = $active_only ? "'active'" : "'active','stopped'";
		$row = $wpdb->get_row( $wpdb->prepare( 'SELECT * FROM ' . self::t() . " WHERE phone = %s AND status IN ({$in}) ORDER BY status, id LIMIT 1", $phone ), ARRAY_A );
		return $row ?: null;
	}

	/** The person a token names, if they may still use this account. */
	public static function allowed( $member_id, $customer_id ) {
		global $wpdb;
		$row = $wpdb->get_row( $wpdb->prepare( 'SELECT * FROM ' . self::t() . " WHERE id = %d AND customer_id = %d AND status = 'active'", $member_id, $customer_id ), ARRAY_A );
		return $row ?: null;
	}

	public static function signed_in_now( $member ) {
		global $wpdb;
		$wpdb->update( self::t(), array( 'last_login' => current_time( 'mysql' ) ), array( 'id' => (int) $member['id'] ) );
	}

	/** What the app keeps about the person holding the phone. */
	public static function brief( $m ) {
		return $m ? array( 'id' => (int) $m['id'], 'name' => $m['name'], 'phone' => $m['phone'] ) : null;
	}

	/** Everybody on an account who has not been removed. */
	public static function people( $customer_id ) {
		global $wpdb;
		$rows = (array) $wpdb->get_results( $wpdb->prepare( 'SELECT * FROM ' . self::t() . " WHERE customer_id = %d AND status <> 'removed' ORDER BY id", $customer_id ), ARRAY_A );
		return array_map( array( __CLASS__, 'shape' ), $rows );
	}

	/** Names and numbers for many customers at once: [ id => [ {name, phone, status} ] ]. */
	public static function of_many( $ids ) {
		global $wpdb;
		$ids = array_filter( array_map( 'intval', (array) $ids ) );
		$out = array();
		if ( ! $ids ) {
			return $out;
		}
		foreach ( (array) $wpdb->get_results( 'SELECT customer_id, name, phone, status FROM ' . self::t() . " WHERE status <> 'removed' AND customer_id IN (" . implode( ',', $ids ) . ') ORDER BY id', ARRAY_A ) as $r ) {
			$out[ (int) $r['customer_id'] ][] = array( 'name' => $r['name'], 'phone' => $r['phone'], 'status' => $r['status'] );
		}
		return $out;
	}

	/** Customers who have somebody with this name or number, for the search box. */
	public static function search( $q ) {
		global $wpdb;
		$q = trim( (string) $q );
		if ( mb_strlen( $q ) < 2 ) {
			return array();
		}
		$digits = preg_replace( '/\D/', '', $q );
		$like   = '%' . $wpdb->esc_like( $q ) . '%';
		$tail   = strlen( $digits ) >= 6 ? '%' . $wpdb->esc_like( substr( $digits, -9 ) ) . '%' : $like;
		return array_map( 'intval', (array) $wpdb->get_col( $wpdb->prepare( 'SELECT DISTINCT customer_id FROM ' . self::t() . " WHERE status <> 'removed' AND ( name LIKE %s OR phone LIKE %s ) LIMIT 50", $like, $tail ) ) );
	}

	private static function shape( $m ) {
		return array(
			'id'        => (int) $m['id'],
			'name'      => $m['name'],
			'phone'     => $m['phone'],
			'status'    => $m['status'],
			'addedBy'   => $m['added_name'],
			'addedAt'   => $m['created_at'],
			'lastLogin' => $m['last_login'] ?: null,
		);
	}

	// -----------------------------------------------------------------
	// Orders
	// -----------------------------------------------------------------

	/** Write on the order who made it. Only when one of the people did. */
	public static function stamp( $order ) {
		// Signed in, or an order sent with only their number.
		$m = AH_Auth::member() ?: self::by_phone( $order->get_billing_phone() );
		if ( $m && (int) $m['customer_id'] === (int) $order->get_customer_id() ) {
			$order->update_meta_data( '_ah_placed_by', self::brief( $m ) );
		}
	}

	/** { id, name, phone } of the person who ordered, or null for the customer. */
	public static function placed_by( $order ) {
		$m = $order ? $order->get_meta( '_ah_placed_by' ) : null;
		return is_array( $m ) && ! empty( $m['name'] ) ? $m : null;
	}

	/** "Moses · 0772123456", or nothing when the customer ordered. */
	public static function line( $order ) {
		$m = self::placed_by( $order );
		return $m ? $m['name'] . ' · ' . self::local( $m['phone'] ) : '';
	}

	/** +256772123456 the way people here write it. */
	public static function local( $phone ) {
		return 0 === strpos( (string) $phone, '+256' ) ? '0' . substr( $phone, 4 ) : (string) $phone;
	}

	// -----------------------------------------------------------------
	// Adding, stopping, removing
	// -----------------------------------------------------------------

	private static function customer( $id ) {
		$user = get_user_by( 'id', (int) $id );
		if ( ! $user || AH_Roles::desk_of( $user ) || ! in_array( 'customer', (array) $user->roles, true ) ) {
			return self::err( 'ah_no_customer', 'That customer is not on the list', 404 );
		}
		return $user;
	}

	/** Does this account hold anything that would be lost behind another one? */
	private static function in_use( $user ) {
		global $wpdb;
		if ( 'individual' !== ( get_user_meta( $user->ID, 'ah_account_type', true ) ?: 'individual' ) ) {
			return true;
		}
		if ( self::people( $user->ID ) || AH_Rewards::balance( $user->ID ) > 0 ) {
			return true;
		}
		foreach ( array( 'credit_accounts', 'credit_entries' ) as $t ) {
			if ( $wpdb->get_var( $wpdb->prepare( 'SELECT 1 FROM ' . AH_Install::table( $t ) . ' WHERE customer_id = %d LIMIT 1', $user->ID ) ) ) {
				return true;
			}
		}
		$statuses = array_merge( array_keys( wc_get_order_statuses() ), array_keys( AH_Statuses::custom() ) );
		return (bool) wc_get_orders( array( 'customer_id' => $user->ID, 'limit' => 1, 'return' => 'ids', 'status' => $statuses ) );
	}

	private static function add( $customer, $req, $by_desk ) {
		global $wpdb;
		$name  = trim( sanitize_text_field( (string) $req->get_param( 'name' ) ) );
		$phone = AH_Sms::normalise_phone( (string) $req->get_param( 'phone' ) );
		if ( mb_strlen( $name ) < 2 ) {
			return self::err( 'ah_bad_name', 'Type their name.' );
		}
		$name = mb_substr( $name, 0, 80 );
		if ( ! preg_match( '/^\+256\d{9}$/', (string) $phone ) || AH_Auth::is_review( $phone ) ) {
			return self::err( 'ah_bad_phone', 'Check the phone number. It should be like 0772 123 456.' );
		}

		$on = self::by_phone( $phone, false );
		if ( $on && (int) $on['customer_id'] === (int) $customer->ID ) {
			return self::err( 'ah_on_list', $on['name'] . ( 'stopped' === $on['status'] ? ' has this number and is stopped. Turn them on again.' : ' already has this number.' ), 409 );
		}
		if ( $on ) {
			$whose = $by_desk ? get_user_by( 'id', (int) $on['customer_id'] ) : null;
			return self::err( 'ah_phone_taken', 'That number already orders for ' . ( $whose ? $whose->display_name : 'another customer' ) . '.', 409 );
		}
		foreach ( AH_Auth::users_by_phone( $phone ) as $u ) {
			if ( (int) $u->ID === (int) $customer->ID ) {
				return self::err( 'ah_own_number', 'That is already the main number of this account.', 409 );
			}
			if ( AH_Roles::desk_of( $u ) || self::in_use( $u ) ) {
				return self::err( 'ah_phone_taken', 'That number already has its own account. Use another number.', 409 );
			}
		}

		if ( count( self::people( $customer->ID ) ) >= self::MOST ) {
			return self::err( 'ah_too_many', sprintf( 'You can add up to %d people. Remove one first.', self::MOST ), 409 );
		}
		$today = (int) $wpdb->get_var( $wpdb->prepare( 'SELECT COUNT(*) FROM ' . self::t() . ' WHERE customer_id = %d AND created_at >= %s', $customer->ID, current_time( 'Y-m-d' ) . ' 00:00:00' ) );
		if ( $today >= self::PER_DAY ) {
			return self::err( 'ah_too_many', 'Too many people added today. Try again tomorrow.', 429 );
		}

		$me = AH_Auth::current();
		$ok = $wpdb->insert( self::t(), array(
			'customer_id' => (int) $customer->ID,
			'name'        => $name,
			'phone'       => $phone,
			'status'      => 'active',
			'added_by'    => $me ? (int) $me->ID : 0,
			'added_name'  => $me ? $me->display_name : '',
			'created_at'  => current_time( 'mysql' ),
		) );
		if ( ! $ok ) {
			return self::err( 'ah_not_saved', 'Could not save. Please try again.', 500 );
		}
		$id  = (int) $wpdb->insert_id;
		$sms = AH_Sms::send(
			$phone,
			sprintf( '%s: hello %s. You can now order for %s. Open the Al Hadeed app and sign in with this number. We send you a code.', AH_Sms::shop_name(), strtok( $name, ' ' ), $customer->display_name ),
			'login'
		);
		self::note( $by_desk, 'person_added', $customer, $name, $phone );
		return array( 'people' => self::people( $customer->ID ), 'id' => $id, 'smsSent' => (bool) $sms['ok'] );
	}

	private static function set( $customer, $req, $by_desk ) {
		global $wpdb;
		$row = $wpdb->get_row( $wpdb->prepare( 'SELECT * FROM ' . self::t() . " WHERE id = %d AND customer_id = %d AND status <> 'removed'", (int) $req['pid'], $customer->ID ), ARRAY_A );
		if ( ! $row ) {
			return self::err( 'ah_no_person', 'That person is not on the list.', 404 );
		}
		$to = sanitize_key( (string) $req->get_param( 'status' ) );
		if ( ! in_array( $to, array( 'active', 'stopped', 'removed' ), true ) ) {
			return self::err( 'ah_bad_status', 'Choose stop, allow or remove.' );
		}
		if ( $to !== $row['status'] ) {
			// The row stays when somebody is removed: their old orders name
			// them, and it says who was allowed and when.
			$wpdb->update( self::t(), array( 'status' => $to ), array( 'id' => (int) $row['id'] ) );
			if ( 'active' !== $to ) {
				AH_Auth::burn_otps( $row['phone'] );
			}
			$done = array( 'active' => 'person_allowed', 'stopped' => 'person_stopped', 'removed' => 'person_removed' );
			self::note( $by_desk, $done[ $to ], $customer, $row['name'], $row['phone'] );
		}
		return array( 'people' => self::people( $customer->ID ) );
	}

	private static function note( $by_desk, $action, $customer, $name, $phone ) {
		$me = AH_Auth::current();
		AH_Flow::log_event( 0, $by_desk ? 'manager' : 'customer', $action, null, null, $me ? $me->ID : null, sprintf( '%s · %s · for %s', $name, self::local( $phone ), $customer->display_name ) );
	}

	/** A customer who is gone has nobody ordering for them. */
	public static function forget( $customer_id ) {
		global $wpdb;
		$wpdb->delete( self::t(), array( 'customer_id' => (int) $customer_id ) );
	}

	// -----------------------------------------------------------------
	// Endpoints
	// -----------------------------------------------------------------

	public static function my_list() {
		return array( 'people' => self::people( AH_Auth::current()->ID ), 'most' => self::MOST );
	}

	public static function my_add( $req ) {
		return self::add( AH_Auth::current(), $req, false );
	}

	public static function my_set( $req ) {
		return self::set( AH_Auth::current(), $req, false );
	}

	public static function desk_list( $req ) {
		$c = self::customer( $req['id'] );
		return is_wp_error( $c ) ? $c : array( 'people' => self::people( $c->ID ), 'most' => self::MOST );
	}

	public static function desk_add( $req ) {
		$c = self::customer( $req['id'] );
		return is_wp_error( $c ) ? $c : self::add( $c, $req, true );
	}

	public static function desk_set( $req ) {
		$c = self::customer( $req['id'] );
		return is_wp_error( $c ) ? $c : self::set( $c, $req, true );
	}
}
