<?php
/**
 * The SMS gateway.
 *
 * One `send()` for the whole plugin, with the provider chosen in
 * Settings so nothing else knows or cares which company carries the
 * message.
 *
 *   log            writes to the WordPress debug log and sends nothing.
 *                  The default: no account, no credit, no cost, and the
 *                  login codes are readable while you are setting up.
 *   egosms         EgoSMS / Pahappa Comms, the shop's gateway
 *   africastalking another one used in Uganda
 *   generic        any gateway that takes a JSON POST
 *
 * A failure never stops the shop. The cashier still takes the money if
 * the gateway is down; the failure is logged and the caller is told.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Sms {

	/** 0772 123 456 and 772123456 both mean +256772123456. */
	public static function normalise_phone( $raw ) {
		$digits = preg_replace( '/[^\d+]/', '', (string) $raw );
		if ( '' === $digits ) {
			return '';
		}
		if ( '+' === $digits[0] ) {
			return $digits;
		}
		if ( 0 === strpos( $digits, '256' ) ) {
			return '+' . $digits;
		}
		if ( '0' === $digits[0] ) {
			return '+256' . substr( $digits, 1 );
		}
		if ( 9 === strlen( $digits ) ) {
			return '+256' . $digits;
		}
		return $digits;
	}

	public static function option( $key, $default = '' ) {
		$opts = get_option( 'ah_settings', array() );
		return isset( $opts[ $key ] ) && '' !== $opts[ $key ] ? $opts[ $key ] : $default;
	}

	public static function shop_name() {
		return self::option( 'shop_name', get_bloginfo( 'name' ) );
	}

	/**
	 * Send one message.
	 *
	 * @return array{ok:bool,provider:string,to:string,error?:string}
	 */
	/**
	 * The only texts the shop pays for: signing in (codes, and how a new
	 * person signs in), discounts, and the test button in Settings.
	 * Everything else reaches people in the app instead.
	 */
	const SENDS = array( 'login', 'discount', 'test' );

	public static function send( $phone, $message, $kind = 'update' ) {
		$to       = self::normalise_phone( $phone );
		$provider = self::option( 'sms_provider', 'log' );

		if ( ! in_array( $kind, self::SENDS, true ) ) {
			return array( 'ok' => false, 'skipped' => true, 'provider' => $provider, 'to' => (string) $to, 'error' => 'not sent: only sign-in and discount texts go out' );
		}

		if ( ! $to ) {
			return array( 'ok' => false, 'provider' => $provider, 'to' => '', 'error' => 'no phone number' );
		}

		if ( 'log' === $provider ) {
			// Deliberately loud: a silent no-op gateway is the kind of
			// thing nobody notices until it is in production.
			error_log( "[Al Hadeed SMS not sent, provider is \"log\"] to {$to}: {$message}" );
			return array( 'ok' => true, 'provider' => $provider, 'to' => $to );
		}

		if ( 'egosms' === $provider ) {
			return self::via_egosms( $to, $message );
		}
		if ( 'africastalking' === $provider ) {
			return self::via_africastalking( $to, $message );
		}
		if ( 'generic' === $provider ) {
			return self::via_generic( $to, $message );
		}

		return array( 'ok' => false, 'provider' => $provider, 'to' => $to, 'error' => 'unknown provider' );
	}

	/**
	 * EgoSMS (Pahappa Comms).
	 *
	 * https://developers.pahappa.com/docs/sending-sms/api-specs-and-usage/
	 * It answers HTTP 200 even when it refuses the message, so `Status` in
	 * the body is what must be read.
	 */
	/** The EgoSMS credit left, or null if it cannot be read. */
	public static function egosms_balance( $user = null, $pass = null ) {
		$user = null === $user ? trim( self::option( 'sms_username' ) ) : $user;
		$pass = null === $pass ? self::option( 'sms_api_key' ) : $pass;
		if ( '' === $user || '' === $pass ) {
			return null;
		}
		$url = (string) get_option( 'ah_egosms_url_ok' ) ?: 'https://comms.egosms.co/api/v1/json/';
		$res = wp_remote_post( $url, array(
			'timeout' => 15,
			'headers' => array( 'Content-Type' => 'application/json', 'Accept' => 'application/json' ),
			'body'    => wp_json_encode( array(
				'method'   => 'Balance',
				'userdata' => array( 'username' => $user, 'password' => $pass ),
			) ),
		) );
		if ( is_wp_error( $res ) ) {
			return null;
		}
		$json = json_decode( wp_remote_retrieve_body( $res ), true );
		if ( ! is_array( $json ) || 'OK' !== strtoupper( (string) ( $json['Status'] ?? '' ) ) ) {
			return null;
		}
		foreach ( array( 'Balance', 'balance', 'Credit' ) as $k ) {
			if ( isset( $json[ $k ] ) && is_numeric( $json[ $k ] ) ) {
				return (string) $json[ $k ];
			}
		}
		return null;
	}

	private static function via_egosms( $to, $message ) {
		$user = trim( self::option( 'sms_username' ) );
		$pass = self::option( 'sms_api_key' );
		if ( '' === $user || '' === $pass ) {
			return self::fail( 'egosms', $to, 'API username or API password is not set' );
		}

		// Always a sender name: the older www.egosms.co system refuses a
		// message without one ("Message Values Empty"). 11 characters at
		// most; EgoSMS's own name when the shop has not set one.
		$from = substr( trim( self::option( 'sms_sender_id' ) ), 0, 11 );
		$one  = array(
			// International, without the plus.
			'number'   => ltrim( $to, '+' ),
			'message'  => trim( (string) $message ),
			'senderid' => '' !== $from ? $from : 'EgoSMS',
			'priority' => '0',
		);
		if ( '' === $one['message'] ) {
			return self::fail( 'egosms', $to, 'The message was empty' );
		}

		// EgoSMS has two systems: the newer comms.egosms.co and the older
		// www.egosms.co, and an account lives on one of them. Try the one
		// that worked last time first; if it does not know the login, try
		// the other, and remember whichever one accepted it.
		$urls = array_values( array_unique( array_filter( array(
			(string) get_option( 'ah_egosms_url_ok' ),
			apply_filters( 'ah_egosms_url', 'https://comms.egosms.co/api/v1/json/' ),
			'https://www.egosms.co/api/v1/json/',
		) ) ) );
		$body = wp_json_encode(
			array(
				'method'   => 'SendSms',
				'userdata' => array( 'username' => $user, 'password' => $pass ),
				'msgdata'  => array( $one ),
			)
		);
		$json = null;
		foreach ( $urls as $url ) {
			$res = wp_remote_post( $url, array(
				'timeout' => 20,
				'headers' => array( 'Content-Type' => 'application/json', 'Accept' => 'application/json' ),
				'body'    => $body,
			) );
			if ( is_wp_error( $res ) ) {
				$json = array( 'Status' => 'Failed', 'Message' => $res->get_error_message() );
				continue;
			}
			$json = json_decode( wp_remote_retrieve_body( $res ), true );
			if ( ! is_array( $json ) || ! isset( $json['Status'] ) ) {
				$json = array( 'Status' => 'Failed', 'Message' => 'HTTP ' . wp_remote_retrieve_response_code( $res ) . ', no status in the answer' );
				continue;
			}
			$wrong_login = false !== stripos( (string) ( $json['Message'] ?? '' ), 'username or password' );
			if ( ! $wrong_login ) {
				// This system knows the account: use it from now on.
				update_option( 'ah_egosms_url_ok', $url, false );
				break;
			}
		}

		if ( 'OK' !== strtoupper( (string) $json['Status'] ) ) {
			$why = isset( $json['Message'] ) ? (string) $json['Message'] : 'refused';
			// "Cannot be billed" is nearly always no credit left: say how
			// much there is, so the fix (top up) is obvious.
			$left = self::egosms_balance( $user, $pass );
			if ( null !== $left ) {
				$why .= '. Account balance: UGX ' . $left . ( (float) $left < 50 ? '. Top up EgoSMS.' : '.' );
			}
			if ( 'EgoSMS' !== $one['senderid'] && false !== stripos( $why, 'empty' ) ) {
				$why .= ' If the balance is fine, the Sender ID "' . $one['senderid'] . '" may not be approved on EgoSMS: clear the Sender ID box to send as EgoSMS.';
			}
			return self::fail( 'egosms', $to, $why );
		}
		// EgoSMS's code finds this message again in its delivery reports.
		update_option( 'ah_sms_last', array( 'ok' => true, 'at' => current_time( 'mysql' ), 'to' => $to, 'why' => '' ), false );
		return array( 'ok' => true, 'provider' => 'egosms', 'to' => $to, 'code' => (string) ( $json['MsgFollowUpUniqueCode'] ?? '' ), 'cost' => $json['Cost'] ?? null );
	}

	private static function via_africastalking( $to, $message ) {
		$key  = self::option( 'sms_api_key' );
		$user = self::option( 'sms_username' );
		if ( ! $key || ! $user ) {
			return self::fail( 'africastalking', $to, 'API key or username is not set' );
		}

		$body = array(
			'username' => $user,
			'to'       => $to,
			'message'  => $message,
		);
		$from = self::option( 'sms_sender_id' );
		if ( $from ) {
			$body['from'] = $from;
		}

		$res = wp_remote_post(
			'https://api.africastalking.com/version1/messaging',
			array(
				'timeout' => 20,
				'headers' => array(
					'apiKey'       => $key,
					'Content-Type' => 'application/x-www-form-urlencoded',
					'Accept'       => 'application/json',
				),
				'body'    => $body,
			)
		);

		if ( is_wp_error( $res ) ) {
			return self::fail( 'africastalking', $to, $res->get_error_message() );
		}

		$code = wp_remote_retrieve_response_code( $res );
		$text = wp_remote_retrieve_body( $res );
		if ( $code < 200 || $code >= 300 ) {
			return self::fail( 'africastalking', $to, "HTTP {$code}: " . substr( $text, 0, 200 ) );
		}

		// The gateway answers 201 even when it refused the individual
		// number, so the per-recipient status is what must be read.
		$json  = json_decode( $text, true );
		$first = isset( $json['SMSMessageData']['Recipients'][0] )
			? $json['SMSMessageData']['Recipients'][0]
			: null;

		if ( ! $first ) {
			$msg = isset( $json['SMSMessageData']['Message'] ) ? $json['SMSMessageData']['Message'] : 'no recipients accepted';
			return self::fail( 'africastalking', $to, $msg );
		}
		if ( ! preg_match( '/success/i', $first['status'] ) ) {
			return self::fail( 'africastalking', $to, $first['status'] );
		}

		return array( 'ok' => true, 'provider' => 'africastalking', 'to' => $to );
	}

	private static function via_generic( $to, $message ) {
		$url = self::option( 'sms_url' );
		if ( ! $url ) {
			return self::fail( 'generic', $to, 'SMS URL is not set' );
		}

		$headers = array( 'Content-Type' => 'application/json', 'Accept' => 'application/json' );
		$key     = self::option( 'sms_api_key' );
		if ( $key ) {
			$headers['Authorization'] = 'Bearer ' . $key;
		}

		$res = wp_remote_post(
			$url,
			array(
				'timeout' => 20,
				'headers' => $headers,
				'body'    => wp_json_encode(
					array(
						'to'      => $to,
						'message' => $message,
						'from'    => self::option( 'sms_sender_id' ),
					)
				),
			)
		);

		if ( is_wp_error( $res ) ) {
			return self::fail( 'generic', $to, $res->get_error_message() );
		}
		$code = wp_remote_retrieve_response_code( $res );
		if ( $code < 200 || $code >= 300 ) {
			return self::fail( 'generic', $to, "HTTP {$code}" );
		}
		return array( 'ok' => true, 'provider' => 'generic', 'to' => $to );
	}

	private static function fail( $provider, $to, $error ) {
		error_log( "[Al Hadeed SMS] to {$to} failed: {$error}" );
		// Shown on the Settings page, so a failure is never a mystery.
		update_option( 'ah_sms_last', array( 'ok' => false, 'at' => current_time( 'mysql' ), 'to' => $to, 'why' => $error ), false );
		return array( 'ok' => false, 'provider' => $provider, 'to' => $to, 'error' => $error );
	}

	// -----------------------------------------------------------------
	// The messages themselves, worded once and used everywhere
	// -----------------------------------------------------------------

	public static function otp_message( $code ) {
		return sprintf(
			'%s is your %s code. It expires in 5 minutes. Do not share it with anyone.',
			$code,
			self::shop_name()
		);
	}

	public static function order_placed_message( $order ) {
		$total = self::option( 'currency', 'UGX' ) . ' ' . number_format( AH_Shape::money( $order->get_total() ) );
		$no    = AH_Shape::order_no( $order );
		$how   = $order->has_shipping_address()
			? 'We will deliver once payment is confirmed.'
			: 'Collect at the shop once payment is confirmed.';

		return sprintf(
			'%s: order %s received, %s. Pay at Accounts and quote %s. %s',
			self::shop_name(), $no, $total, $no, $how
		);
	}

	/** What the customer is told as the order moves between desks. */
	public static function status_message( $order, $api_status ) {
		$no   = AH_Shape::order_no( $order );
		$shop = self::shop_name();

		switch ( $api_status ) {
			case 'paid':
				if ( 'yes' === $order->get_meta( '_ah_on_credit' ) ) {
					return "{$shop}: order {$no} is on your credit account. Accounts are checking it now.";
				}
				return "{$shop}: payment received for order {$no}. Accounts are checking it now.";
			case 'payment_verified':
				return "{$shop}: payment confirmed for order {$no}. The store is preparing your goods.";
			case 'released':
				return "{$shop}: order {$no} is ready. Thank you.";
			case 'rejected':
				return "{$shop}: we could not match the payment for order {$no}. Please come to Accounts with your receipt.";
			case 'cancelled':
				return "{$shop}: order {$no} has been cancelled.";
			case 'refunded':
				return "{$shop}: a refund has been approved for order {$no}.";
			default:
				return null;
		}
	}
}
