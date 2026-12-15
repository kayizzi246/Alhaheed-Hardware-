<?php
/**
 * "I have paid": a customer tells the shop about money sent for their
 * loan, from the app.
 *
 * Mobile Money and bank: they send it to the shop's number or account
 * (from Settings), then tell the shop the amount and the transaction ID.
 * Sending someone: they say who is coming to the counter with the cash.
 *
 * Nothing comes off the loan until a cashier (or the manager) sees the
 * money and confirms it: only then is it a payment, with a receipt, in
 * the loan book and the cash book. A notice that turns out wrong is
 * refused with a reason the customer reads.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_PayNotices {

	private static function t() {
		return AH_Install::table( 'pay_notices' );
	}

	private static function err( $code, $msg, $status = 400 ) {
		return new WP_Error( $code, $msg, array( 'status' => $status ) );
	}

	public static function routes() {
		$ns      = AH_Rest::NS;
		$takers  = AH_Rest::desk( array( 'cashier', 'accounts', 'manager' ) );
		$desks   = AH_Rest::desk( array( 'cashier', 'accounts', 'manager' ) );
		register_rest_route( $ns, '/me/credit/notice', array( 'methods' => WP_REST_Server::CREATABLE, 'permission_callback' => array( 'AH_Rest', 'signed_in' ), 'callback' => array( __CLASS__, 'tell' ) ) );
		register_rest_route( $ns, '/credit/notices', array( 'methods' => WP_REST_Server::READABLE, 'permission_callback' => $desks, 'callback' => array( __CLASS__, 'index' ) ) );
		register_rest_route( $ns, '/credit/notices/(?P<id>\d+)/confirm', array( 'methods' => WP_REST_Server::CREATABLE, 'permission_callback' => $takers, 'callback' => array( __CLASS__, 'confirm' ) ) );
		register_rest_route( $ns, '/credit/notices/(?P<id>\d+)/reject', array( 'methods' => WP_REST_Server::CREATABLE, 'permission_callback' => $takers, 'callback' => array( __CLASS__, 'reject' ) ) );
	}

	/** Where to send the money, from Settings. Empty ways are left out. */
	public static function pay_to() {
		$g = function ( $k ) {
			return trim( (string) AH_Settings::get( $k ) );
		};
		$ways = array();
		if ( $g( 'pay_mtn_number' ) ) {
			$ways[] = array( 'key' => 'mtn', 'label' => 'MTN Mobile Money', 'number' => $g( 'pay_mtn_number' ), 'name' => $g( 'pay_mtn_name' ) ?: AH_Sms::shop_name() );
		}
		if ( $g( 'pay_airtel_number' ) ) {
			$ways[] = array( 'key' => 'airtel', 'label' => 'Airtel Money', 'number' => $g( 'pay_airtel_number' ), 'name' => $g( 'pay_airtel_name' ) ?: AH_Sms::shop_name() );
		}
		return array(
			'mobile' => $ways,
			'bank'   => $g( 'pay_bank_account' ) ? array(
				'bank'    => $g( 'pay_bank_name' ),
				'name'    => $g( 'pay_bank_holder' ) ?: AH_Sms::shop_name(),
				'account' => $g( 'pay_bank_account' ),
				'branch'  => $g( 'pay_bank_branch' ),
			) : null,
		);
	}

	private static function shape( $r ) {
		$u = get_user_by( 'id', (int) $r['customer_id'] );
		return array(
			'id'          => (int) $r['id'],
			// The payment's own number, for the customer and Accounts to quote.
			'number'      => self::number( $r ),
			'customerId'  => (int) $r['customer_id'],
			'customer'    => $u ? $u->display_name : '#' . $r['customer_id'],
			'phone'       => $u ? ( get_user_meta( $u->ID, 'ah_phone', true ) ?: get_user_meta( $u->ID, 'billing_phone', true ) ) : '',
			'amount'      => (int) $r['amount'],
			// What the customer said they paid; 'amount' is what came.
			'told'        => (int) ( $r['told'] ?? 0 ) ?: (int) $r['amount'],
			'how'         => $r['how'],
			'howLabel'    => array( 'mtn' => 'MTN Mobile Money', 'airtel' => 'Airtel Money', 'bank' => 'Bank', 'someone' => 'Someone bringing cash' )[ $r['how'] ] ?? $r['how'],
			'ref'         => (string) $r['ref'],
			'payer'       => (string) $r['payer_name'],
			'payerPhone'  => (string) $r['payer_phone'],
			// The car they come in, so the gate and Accounts know them.
			'payerPlate'  => (string) ( $r['payer_plate'] ?? '' ),
			'note'        => (string) $r['note'],
			'status'      => $r['status'],
			'createdAt'   => $r['created_at'],
			'decidedBy'   => (string) $r['decided_name'],
			'decidedAt'   => $r['decided_at'],
			'reason'      => (string) $r['reason'],
			'receipt'     => (string) $r['receipt_no'],
		);
	}

	/**
	 * PD-00845: the payment's one number. Given when the customer tells
	 * the shop, from the same series as payments at the desk, and it is
	 * the receipt number too once Accounts confirms it. Notices from
	 * before this kept PD and their id.
	 */
	public static function number( $r ) {
		if ( is_array( $r ) && ! empty( $r['number'] ) ) {
			return (string) $r['number'];
		}
		$id = is_array( $r ) ? (int) $r['id'] : (int) $r;
		return 'PD-' . str_pad( (string) $id, 5, '0', STR_PAD_LEFT );
	}

	/**
	 * This customer's checked payments, by receipt number: the PD number,
	 * and what they said they paid. The statement shows both when less
	 * came than they said.
	 */
	public static function by_receipt( $customer_id ) {
		global $wpdb;
		$out = array();
		foreach ( (array) $wpdb->get_results( $wpdb->prepare( 'SELECT * FROM ' . self::t() . " WHERE customer_id = %d AND status = 'confirmed' AND receipt_no IS NOT NULL", $customer_id ), ARRAY_A ) as $r ) {
			$out[ $r['receipt_no'] ] = array( 'number' => self::number( $r ), 'told' => (int) ( $r['told'] ?? 0 ) );
		}
		return $out;
	}

	/**
	 * Once, after the update: payments checked before 'told' was kept get
	 * it back from the history line written when the customer told us
	 * ("PD-00009 · Name says they paid UGX 10,000,000 by ...").
	 */
	public static function fill_told() {
		global $wpdb;
		foreach ( (array) $wpdb->get_results( 'SELECT * FROM ' . self::t() . " WHERE status = 'confirmed' AND told IS NULL", ARRAY_A ) as $r ) {
			$note = (string) $wpdb->get_var( $wpdb->prepare(
				'SELECT notes FROM ' . AH_Install::table( 'events' ) . " WHERE action = 'loan_payment_told' AND handled_by = %d AND notes LIKE %s ORDER BY id DESC LIMIT 1",
				(int) $r['customer_id'],
				$wpdb->esc_like( self::number( $r ) . ' ' ) . '%'
			) );
			if ( preg_match( '/(?:they paid|with) UGX ([\d,]+)/', $note, $m ) ) {
				$wpdb->update( self::t(), array( 'told' => (int) str_replace( ',', '', $m[1] ) ), array( 'id' => (int) $r['id'] ) );
			}
		}
	}

	/** The customer's own notices, newest first. */
	public static function mine( $customer_id, $limit = 10 ) {
		global $wpdb;
		$rows = (array) $wpdb->get_results( $wpdb->prepare( 'SELECT * FROM ' . self::t() . ' WHERE customer_id = %d ORDER BY id DESC LIMIT %d', $customer_id, $limit ), ARRAY_A );
		return array_map( array( __CLASS__, 'shape' ), $rows );
	}

	// -----------------------------------------------------------------

	public static function tell( $req ) {
		global $wpdb;
		$me     = AH_Auth::current( $req );
		$amount = (int) $req->get_param( 'amount' );
		$how    = (string) $req->get_param( 'how' );
		$ref    = trim( sanitize_text_field( (string) $req->get_param( 'ref' ) ) );
		$payer  = trim( sanitize_text_field( (string) $req->get_param( 'payer' ) ) );
		$pphone = trim( sanitize_text_field( (string) $req->get_param( 'payerPhone' ) ) );
		// "UAB 123C": capitals, one space at most between the parts.
		$plate  = strtoupper( preg_replace( '/\s+/', ' ', trim( sanitize_text_field( (string) $req->get_param( 'payerPlate' ) ) ) ) );
		$plate  = mb_substr( $plate, 0, 20 );
		$note   = trim( sanitize_text_field( (string) $req->get_param( 'note' ) ) );
		if ( AH_Roles::desk_of( $me ) ) {
			return self::err( 'ah_customers_only', 'This is for customers paying their loan' );
		}
		if ( ! AH_Credit::account( $me->ID ) && AH_Credit::balance( $me->ID ) <= 0 ) {
			return self::err( 'ah_no_loan', 'You have no loan with the shop.' );
		}
		if ( $amount < 1000 ) {
			return self::err( 'ah_amount', 'Type the amount you paid' );
		}
		if ( ! in_array( $how, array( 'mtn', 'airtel', 'bank', 'someone' ), true ) ) {
			return self::err( 'ah_how', 'Choose how you paid' );
		}
		if ( 'someone' === $how ) {
			if ( mb_strlen( $payer ) < 2 ) {
				return self::err( 'ah_payer', 'Type the name of the person bringing the money' );
			}
		} elseif ( strlen( $ref ) < 4 ) {
			return self::err( 'ah_ref', 'Type the code in the SMS' );
		}
		// The same transaction told twice is one payment.
		if ( '' !== $ref ) {
			$norm = strtoupper( str_replace( ' ', '', $ref ) );
			if ( $wpdb->get_var( $wpdb->prepare( 'SELECT id FROM ' . self::t() . " WHERE REPLACE(UPPER(ref), ' ', '') = %s AND status <> 'rejected' LIMIT 1", $norm ) ) ) {
				return self::err( 'ah_told', 'You already told the shop about this payment. It is waiting to be checked.', 409 );
			}
		}
		$wpdb->insert( self::t(), array(
			'customer_id' => (int) $me->ID,
			'amount'      => $amount,
			'how'         => $how,
			'ref'         => $ref,
			'payer_name'  => $payer,
			'payer_phone' => $pphone,
			'payer_plate' => 'someone' === $how ? $plate : '',
			'note'        => $note,
			'status'      => 'pending',
			'created_at'  => current_time( 'mysql' ),
			'number'      => AH_Flow::next_receipt_no(),
		) );
		$id   = (int) $wpdb->insert_id;
		$what = 'someone' === $how
			? sprintf( '%s is sending %s%s with UGX %s for the loan', $me->display_name, $payer, '' !== $plate ? ' (car ' . $plate . ')' : '', number_format( $amount ) )
			: sprintf( '%s says they paid UGX %s by %s · %s', $me->display_name, number_format( $amount ), 'bank' === $how ? 'bank' : 'mobile money', $ref );
		$what = self::number( self::row( $id ) ?: $id ) . ' · ' . $what;
		AH_Flow::log_event( 0, 'customer', 'loan_payment_told', null, null, $me->ID, $what );
		if ( class_exists( 'AH_Push' ) ) {
			AH_Push::send( array_values( array_unique( array_merge( AH_Push::desk( 'cashier' ), AH_Push::desk( 'accounts' ), AH_Push::desk( 'manager' ) ) ) ), 'Payment to check', $what, array( 'kind' => 'pay_notice', 'id' => $id ) );
		}
		return array( 'notice' => self::shape( $wpdb->get_row( $wpdb->prepare( 'SELECT * FROM ' . self::t() . ' WHERE id = %d', $id ), ARRAY_A ) ) );
	}

	public static function index( $req ) {
		global $wpdb;
		$status = in_array( $req->get_param( 'status' ), array( 'pending', 'confirmed', 'rejected', 'all' ), true ) ? $req->get_param( 'status' ) : 'pending';
		$sql    = 'SELECT * FROM ' . self::t() . ( 'all' === $status ? '' : $wpdb->prepare( ' WHERE status = %s', $status ) );
		$rows   = (array) $wpdb->get_results( $sql . ' ORDER BY id ' . ( 'pending' === $status ? 'ASC' : 'DESC' ) . ' LIMIT 200', ARRAY_A );
		return array(
			'notices' => array_map( array( __CLASS__, 'shape' ), $rows ),
			'pending' => (int) $wpdb->get_var( 'SELECT COUNT(*) FROM ' . self::t() . " WHERE status = 'pending'" ),
		);
	}

	private static function row( $id ) {
		global $wpdb;
		return $wpdb->get_row( $wpdb->prepare( 'SELECT * FROM ' . self::t() . ' WHERE id = %d', (int) $id ), ARRAY_A );
	}

	/** The money is seen: it becomes a real payment, with a receipt. */
	public static function confirm( $req ) {
		global $wpdb;
		$me = AH_Auth::current();
		$r  = self::row( (int) $req['id'] );
		if ( ! $r ) {
			return self::err( 'ah_not_found', 'Not found', 404 );
		}
		if ( 'pending' !== $r['status'] ) {
			return self::err( 'ah_done', 'This has already been dealt with.', 409 );
		}
		// The cashier may correct the amount to what really came in.
		$amount = (int) $req->get_param( 'amount' ) ?: (int) $r['amount'];
		$method = array( 'mtn' => 'mobile_money', 'airtel' => 'mobile_money', 'bank' => 'bank', 'someone' => 'cash' )[ $r['how'] ] ?? 'cash';
		$ref    = trim( sanitize_text_field( (string) $req->get_param( 'ref' ) ) ) ?: (string) $r['ref'];
		// Cash has no SMS code: its PD number is the reference on the receipt.
		$no = self::number( $r );
		if ( '' === $ref ) {
			$ref = $no;
		}
		$note   = 'someone' === $r['how'] ? 'Brought by ' . $r['payer_name'] . ( ! empty( $r['payer_plate'] ) ? ' (car ' . $r['payer_plate'] . ')' : '' ) : 'Told in the app';
		// The receipt keeps the payment's own number: one number all the way.
		$receipt = AH_Credit::take( (int) $r['customer_id'], $amount, $method, $ref, $note, true, 0, (int) $me->ID, $no );
		if ( is_wp_error( $receipt ) ) {
			return $receipt;
		}
		$wpdb->update( self::t(), array(
			'status'       => 'confirmed',
			'amount'       => $amount,
			'told'         => (int) $r['amount'],
			'decided_by'   => (int) $me->ID,
			'decided_name' => $me->display_name,
			'decided_at'   => current_time( 'mysql' ),
			'receipt_no'   => $receipt,
		), array( 'id' => (int) $r['id'] ) );

		// The customer hears what Accounts received: the amount may differ
		// from what they said.
		$left = AH_Credit::balance( (int) $r['customer_id'] );
		$text = sprintf(
			'%s: we received UGX %s%s. Receipt %s. %s',
			AH_Sms::shop_name(),
			number_format( $amount ),
			$amount < (int) $r['amount'] ? ', not UGX ' . number_format( (int) $r['amount'] ) : '',
			$receipt,
			$left > 0 ? 'Left to pay UGX ' . number_format( $left ) . '.' : ( $left < 0 ? 'Paid ahead UGX ' . number_format( -$left ) . '.' : 'Nothing left to pay.' )
		);
		$phone = get_user_meta( (int) $r['customer_id'], 'ah_phone', true ) ?: get_user_meta( (int) $r['customer_id'], 'billing_phone', true );
		if ( $phone ) {
			AH_Sms::send( $phone, $text );
		}
		if ( class_exists( 'AH_Push' ) ) {
			AH_Push::send( array( (int) $r['customer_id'] ), 'Payment received', $text, array( 'kind' => 'pay_notice' ) );
		}
		return array( 'notice' => self::shape( self::row( (int) $r['id'] ) ), 'receiptNo' => $receipt );
	}

	/** It did not come: the customer reads why. */
	public static function reject( $req ) {
		global $wpdb;
		$me  = AH_Auth::current();
		$r   = self::row( (int) $req['id'] );
		$why = trim( sanitize_text_field( (string) $req->get_param( 'note' ) ) );
		if ( ! $r ) {
			return self::err( 'ah_not_found', 'Not found', 404 );
		}
		if ( 'pending' !== $r['status'] ) {
			return self::err( 'ah_done', 'This has already been dealt with.', 409 );
		}
		if ( mb_strlen( $why ) < 3 ) {
			return self::err( 'ah_reason', 'Say why. The customer reads this.' );
		}
		$wpdb->update( self::t(), array(
			'status'       => 'rejected',
			'decided_by'   => (int) $me->ID,
			'decided_name' => $me->display_name,
			'decided_at'   => current_time( 'mysql' ),
			'reason'       => $why,
		), array( 'id' => (int) $r['id'] ) );
		$text = sprintf( '%s: we could not find your payment of UGX %s. %s', AH_Sms::shop_name(), number_format( (int) $r['amount'] ), $why );
		$phone = get_user_meta( (int) $r['customer_id'], 'ah_phone', true ) ?: get_user_meta( (int) $r['customer_id'], 'billing_phone', true );
		if ( $phone ) {
			AH_Sms::send( $phone, $text );
		}
		if ( class_exists( 'AH_Push' ) ) {
			AH_Push::send( array( (int) $r['customer_id'] ), 'Payment not found', $text, array( 'kind' => 'pay_notice' ) );
		}
		AH_Flow::log_event( 0, 'cashier', 'loan_payment_refused', null, null, $me->ID, sprintf( 'UGX %s · %s', number_format( (int) $r['amount'] ), $why ) );
		return array( 'notice' => self::shape( self::row( (int) $r['id'] ) ) );
	}
}
