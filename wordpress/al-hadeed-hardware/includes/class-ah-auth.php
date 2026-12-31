<?php
/**
 * Who is calling the API.
 *
 * The phone app and the Next.js panel hold a bearer token, exactly as
 * they did against the Node API, so neither client had to change how it
 * signs in. The token is issued and checked here.
 *
 * It is a signed statement, not a stored session: `payload.signature`,
 * where the signature is HMAC-SHA256 over the payload using this
 * WordPress installation's own auth salt. Nothing is kept in the
 * database, so there is no session table to grow and no extra query on
 * every request — and changing the salts in wp-config.php signs
 * everybody out, which is the emergency lever worth having.
 *
 * Two ways in, as before:
 *   staff     phone or email + password  (a real WordPress password)
 *   customer  phone + a 6-digit code sent by SMS
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Auth {

	const TTL = 12 * HOUR_IN_SECONDS; // staff: one working day

	// Customers stay signed in on their phone, like any shop app. Before
	// this they were thrown out every 12 hours and their Orders screen
	// said "Sorry, you are not allowed to do that".
	const CUSTOMER_TTL = 90 * DAY_IN_SECONDS;

	private static function secret() {
		// Distinct from WordPress's own cookies, so a token from here is
		// useless as a login cookie and vice versa.
		return wp_salt( 'auth' ) . '|al-hadeed-api';
	}

	private static function b64( $raw ) {
		return rtrim( strtr( base64_encode( $raw ), '+/', '-_' ), '=' );
	}

	private static function unb64( $raw ) {
		return base64_decode( strtr( $raw, '-_', '+/' ) );
	}

	/** The person using a customer's account from their own phone, or null. */
	private static $member = null;

	/**
	 * Null for the customer themselves and for staff. A row of ah_members
	 * when the caller signed in with a number the customer added.
	 */
	public static function member() {
		self::current();
		return self::$member;
	}

	/**
	 * Issue a token for a user. `$member_id` names the person, when it is
	 * somebody the customer added and not the customer.
	 */
	public static function issue( $user_id, $member_id = 0 ) {
		$payload = wp_json_encode(
			array(
				'uid' => (int) $user_id,
				'mid' => (int) $member_id,
				'iat' => time(),
				'exp' => time() + ( AH_Roles::desk_of( get_user_by( 'id', (int) $user_id ) ) ? self::TTL : self::CUSTOMER_TTL ),
			)
		);
		$body = self::b64( $payload );
		$sig  = self::b64( hash_hmac( 'sha256', $body, self::secret(), true ) );
		return $body . '.' . $sig;
	}

	/**
	 * The user behind a token, or null.
	 *
	 * The signature is compared in constant time: a plain `===` on a
	 * signature leaks how much of it was right through how long the
	 * comparison took.
	 */
	public static function user_from_token( $token ) {
		if ( ! $token || false === strpos( $token, '.' ) ) {
			return null;
		}
		list( $body, $sig ) = explode( '.', $token, 2 );

		$expected = self::b64( hash_hmac( 'sha256', $body, self::secret(), true ) );
		if ( ! hash_equals( $expected, $sig ) ) {
			return null;
		}

		$payload = json_decode( self::unb64( $body ), true );
		if ( ! is_array( $payload ) || empty( $payload['uid'] ) ) {
			return null;
		}
		if ( empty( $payload['exp'] ) || $payload['exp'] < time() ) {
			return null;
		}

		$user = get_user_by( 'id', (int) $payload['uid'] );
		if ( ! $user ) {
			return null;
		}
		if ( 'suspended' === get_user_meta( $user->ID, 'ah_status', true ) ) {
			return null;
		}
		// A password reset ends every session opened before it. Otherwise
		// a cashier whose password was changed because they left would
		// stay signed in until the end of the day.
		$after = (int) get_user_meta( $user->ID, 'ah_tokens_after', true );
		if ( $after && ( empty( $payload['iat'] ) || (int) $payload['iat'] < $after ) ) {
			return null;
		}
		// One of the customer's people: only while they are still allowed.
		$member = null;
		if ( ! empty( $payload['mid'] ) ) {
			$member = AH_Members::allowed( (int) $payload['mid'], $user->ID );
			if ( ! $member || AH_Roles::desk_of( $user ) ) {
				return null;
			}
		}
		self::$member = $member;
		return $user;
	}

	/** Sign somebody out everywhere: every token issued before now stops working. */
	public static function end_sessions( $user_id ) {
		// Compared with < , so a sign-in in the same second as the reset
		// — the person trying their new password straight away — works.
		update_user_meta( $user_id, 'ah_tokens_after', time() );
		if ( class_exists( 'WP_Session_Tokens' ) ) {
			WP_Session_Tokens::get_instance( $user_id )->destroy_all();
		}
	}

	/** The caller of the current REST request, or null. */
	public static function current( $request = null ) {
		static $cache = null;
		if ( null !== $cache ) {
			return $cache ?: null;
		}

		$header = '';
		if ( $request && method_exists( $request, 'get_header' ) ) {
			$header = $request->get_header( 'authorization' );
		}
		if ( ! $header && isset( $_SERVER['HTTP_AUTHORIZATION'] ) ) {
			$header = $_SERVER['HTTP_AUTHORIZATION'];
		}
		// Apache with CGI hides the header unless it is passed through,
		// and plenty of shared hosts are exactly that. The .htaccess
		// shipped with this plugin restores it; this is the fallback.
		if ( ! $header && isset( $_SERVER['REDIRECT_HTTP_AUTHORIZATION'] ) ) {
			$header = $_SERVER['REDIRECT_HTTP_AUTHORIZATION'];
		}

		$user = null;
		if ( $header && preg_match( '/Bearer\s+(.+)/i', $header, $m ) ) {
			$user = self::user_from_token( trim( $m[1] ) );

			// Tell WordPress too. Without this, a request signed with a
			// token was anonymous to everything that asks WordPress who
			// is there: get_current_user_id() returned 0, so the audit
			// trail never recorded who hired or suspended anyone, and the
			// guard that stops a manager suspending themselves compared
			// against 0 and never fired.
			if ( $user && get_current_user_id() !== (int) $user->ID ) {
				wp_set_current_user( $user->ID );
			}
		}

		// Somebody already signed into wp-admin counts too, which is
		// what makes the desk screens work without a second login.
		if ( ! $user && is_user_logged_in() ) {
			$user = wp_get_current_user();
		}

		$cache = $user ? $user : false;

		// When somebody was last on, for the manager's staff screen. The
		// screen has always shown it and nothing ever wrote it. Written
		// at most every five minutes, so it is not a write per click.
		if ( $user ) {
			$seen = get_user_meta( $user->ID, 'ah_last_seen', true );
			if ( ! $seen || strtotime( $seen ) < current_time( 'timestamp' ) - 300 ) {
				update_user_meta( $user->ID, 'ah_last_seen', current_time( 'mysql' ) );
			}
		}

		return $user;
	}

	/**
	 * Every account with this phone, however it was written (+256…, 256…,
	 * 0…), in the app's field or the WooCommerce billing field. Two
	 * accounts can share a number (added at the counter, then signed up in
	 * the app): the password decides which one is meant.
	 */
	public static function users_by_phone( $phone ) {
		$phone = AH_Sms::normalise_phone( $phone );
		if ( ! $phone || 0 !== strpos( $phone, '+' ) ) {
			return array();
		}
		$local    = 0 === strpos( $phone, '+256' ) ? '0' . substr( $phone, 4 ) : '';
		$spelling = array_values( array_filter( array_unique( array( $phone, substr( $phone, 1 ), $local ) ) ) );
		$found    = array();
		foreach ( array( 'ah_phone', 'billing_phone' ) as $key ) {
			foreach ( get_users( array( 'meta_key' => $key, 'meta_value' => $spelling, 'meta_compare' => 'IN', 'number' => 20, 'fields' => 'all' ) ) as $u ) {
				$found[ $u->ID ] = $u;
			}
		}
		return array_values( $found );
	}

	/** Find a customer by phone, however either side wrote the number. */
	public static function user_by_phone( $phone ) {
		$phone = AH_Sms::normalise_phone( $phone );
		if ( ! $phone ) {
			return null;
		}

		// Somebody a customer added orders on that customer's account.
		$person = AH_Members::by_phone( $phone );
		$whose  = $person ? get_user_by( 'id', (int) $person['customer_id'] ) : null;
		if ( $whose ) {
			return $whose;
		}

		$users = get_users(
			array(
				'meta_key'   => 'ah_phone',
				'meta_value' => $phone,
				'number'     => 1,
				'fields'     => 'all',
			)
		);
		if ( $users ) {
			return $users[0];
		}

		// Orders placed through the website checkout only ever set the
		// WooCommerce billing field, so it is the fallback.
		$users = get_users(
			array(
				'meta_key'   => 'billing_phone',
				'meta_value' => $phone,
				'number'     => 1,
				'fields'     => 'all',
			)
		);
		return $users ? $users[0] : null;
	}

	// -----------------------------------------------------------------
	// One-time codes
	// -----------------------------------------------------------------

	/**
	 * The Google Play reviewer's number. It always takes the code
	 * 123456 and no SMS goes out. It only ever opens a customer
	 * account: if this number belongs to staff, the code is refused.
	 */
	const REVIEW_PHONE = '+256123456789';
	const REVIEW_CODE  = '123456';
	const REVIEW_NAME  = 'Google Review';

	public static function is_review( $phone ) {
		return self::REVIEW_PHONE === AH_Sms::normalise_phone( $phone );
	}

	/** True while the shop is being set up and every code is 123456. */
	public static function dev_mode() {
		return 'yes' === AH_Sms::option( 'otp_dev_mode', 'yes' );
	}

	/** A copy on somebody's own computer, not a site on the internet. */
	public static function is_local() {
		$host = (string) wp_parse_url( home_url(), PHP_URL_HOST );
		return in_array( $host, array( 'localhost', '127.0.0.1', '10.0.2.2' ), true );
	}

	public static function issue_otp( $phone ) {
		global $wpdb;
		$table = AH_Install::table( 'otp' );
		$phone = AH_Sms::normalise_phone( $phone );

		$code = self::dev_mode() || self::is_review( $phone ) ? '123456' : (string) wp_rand( 100000, 999999 );

		// Any code already out for this number stops working, so an old
		// SMS cannot be used after a new one is asked for.
		$wpdb->query( $wpdb->prepare( "UPDATE {$table} SET consumed = 1 WHERE phone = %s AND consumed = 0", $phone ) );

		$wpdb->insert(
			$table,
			array(
				'phone'      => $phone,
				'code'       => $code,
				'expires_at' => gmdate( 'Y-m-d H:i:s', time() + 5 * MINUTE_IN_SECONDS ),
				'consumed'   => 0,
				'created_at' => current_time( 'mysql' ),
			)
		);

		return $code;
	}

	/** Every code out for this number stops working. */
	public static function burn_otps( $phone ) {
		global $wpdb;
		$wpdb->query(
			$wpdb->prepare(
				'UPDATE ' . AH_Install::table( 'otp' ) . ' SET consumed = 1 WHERE phone = %s AND consumed = 0',
				AH_Sms::normalise_phone( $phone )
			)
		);
	}

	/**
	 * Consumes the code when it is right. A wrong guess is counted by
	 * AH_Limits, which kills the code after five — this used to accept
	 * any number of wrong guesses for the code's five minutes.
	 */
	public static function check_otp( $phone, $code ) {
		global $wpdb;
		$table = AH_Install::table( 'otp' );
		$phone = AH_Sms::normalise_phone( $phone );

		$row = $wpdb->get_row(
			$wpdb->prepare(
				"SELECT * FROM {$table}
				  WHERE phone = %s AND code = %s AND consumed = 0 AND expires_at > %s
				  ORDER BY id DESC LIMIT 1",
				$phone,
				(string) $code,
				gmdate( 'Y-m-d H:i:s' )
			)
		);

		if ( ! $row ) {
			return false;
		}
		$wpdb->update( $table, array( 'consumed' => 1 ), array( 'id' => $row->id ) );
		return true;
	}
}
