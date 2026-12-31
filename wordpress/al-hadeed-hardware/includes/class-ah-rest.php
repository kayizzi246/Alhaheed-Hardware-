<?php
/**
 * The API the apps talk to.
 *
 * Same paths and same JSON as the Node API they were built against, so
 * the Next.js panel and the FlutterFlow app each needed one line
 * changed — their base URL — and nothing else.
 *
 * Reachable two ways:
 *   https://shop.example/wp-json/alhadeed/v1/products
 *   https://shop.example/api/products          (the rewrite below)
 *
 * The second exists so a client that has `/api/...` baked into every
 * call keeps working. It is the same code either way.
 *
 * Errors come back as `{"error": "in plain words"}`, because that is
 * what both clients already show the user, and because "Only 8 length
 * of Iron Bar Y12 left in stock" is worth more at a counter than a
 * status code.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Rest {

	const NS = 'alhadeed/v1';

	public static function init() {
		add_action( 'rest_api_init', array( __CLASS__, 'routes' ) );
		add_action( 'init', array( __CLASS__, 'rewrite_rules' ) );
		add_filter( 'query_vars', array( __CLASS__, 'query_vars' ) );

		// Clients are on other domains (Vercel, a phone), so they are
		// cross-origin by definition.
		add_action( 'rest_api_init', array( __CLASS__, 'cors' ), 15 );
		add_filter( 'rest_post_dispatch', array( __CLASS__, 'cache_public' ), 20, 3 );

		// A product added, edited or sold out: the counts start again.
		foreach ( array( 'woocommerce_update_product', 'woocommerce_new_product', 'woocommerce_product_set_stock_status', 'woocommerce_variation_set_stock_status', 'trashed_post' ) as $hook ) {
			add_action( $hook, function () { delete_transient( 'ah_shelf_counts' ); } );
		}
	}

	/** Puts the API on /api/... as well as /wp-json/alhadeed/v1/... */
	public static function rewrite_rules() {
		add_rewrite_rule(
			'^api/(.*)$',
			'index.php?rest_route=/' . self::NS . '/$matches[1]',
			'top'
		);
	}

	public static function query_vars( $vars ) {
		$vars[] = 'rest_route';
		return $vars;
	}

	public static function cors() {
		remove_filter( 'rest_pre_serve_request', 'rest_send_cors_headers' );
		add_filter(
			'rest_pre_serve_request',
			function ( $served ) {
				AH_Fast::cors_headers();
				return $served;
			}
		);
	}

	/**
	 * How many products, and how many in stock — for the sign-in page.
	 *
	 * The sign-in page used to download the whole product list to count
	 * it: every name, price and picture, to draw two numbers. With a real
	 * catalogue that is the slowest thing on a page whose only job is to
	 * let somebody type a password. Two counts, kept for five minutes.
	 */
	public static function shelf_counts() {
		$cached = get_transient( 'ah_shelf_counts' );
		if ( is_array( $cached ) ) {
			return $cached;
		}
		global $wpdb;
		$counts = array(
			'products' => (int) $wpdb->get_var(
				"SELECT COUNT(*) FROM {$wpdb->posts} WHERE post_type = 'product' AND post_status = 'publish'"
			),
			'inStock'  => (int) $wpdb->get_var(
				"SELECT COUNT(*) FROM {$wpdb->posts} p
				   JOIN {$wpdb->postmeta} m ON m.post_id = p.ID AND m.meta_key = '_stock_status'
				  WHERE p.post_type = 'product' AND p.post_status = 'publish' AND m.meta_value = 'instock'"
			),
		);
		set_transient( 'ah_shelf_counts', $counts, 5 * MINUTE_IN_SECONDS );
		return $counts;
	}

	/**
	 * Let browsers keep the public lists for a minute.
	 *
	 * Every request to this server costs most of a second before it
	 * answers — WordPress and WooCommerce loading on shared hosting —
	 * however small the reply. The product list and the categories are
	 * the same for everybody and change a few times a day, so a phone
	 * or a browser that fetched them a minute ago can use that copy, and
	 * for ten minutes after can show it while quietly fetching a new
	 * one. Nothing signed-in or personal is ever marked this way.
	 */
	public static function cache_public( $response, $server, $request ) {
		if ( 'GET' !== $request->get_method() || ! ( $response instanceof WP_HTTP_Response ) || $response->is_error() ) {
			return $response;
		}
		$route = $request->get_route();
		$public = array( '/' . self::NS . '/health', '/' . self::NS . '/products', '/' . self::NS . '/products/categories' );
		if ( in_array( $route, $public, true ) ) {
			// Short: the stock on the phone must not be minutes old.
			$response->header( 'Cache-Control', 'public, max-age=15, stale-while-revalidate=30' );
		}
		return $response;
	}

	// -----------------------------------------------------------------
	// Guards
	// -----------------------------------------------------------------

	public static function open() {
		return true;
	}

	/** Anybody with a valid token. */
	public static function signed_in() {
		return (bool) AH_Auth::current();
	}

	/** One of the named desks. */
	public static function desk( $desks ) {
		return function () use ( $desks ) {
			$user = AH_Auth::current();
			if ( ! $user ) {
				return new WP_Error( 'ah_unauthorised', 'Not signed in', array( 'status' => 401 ) );
			}
			foreach ( (array) $desks as $d ) {
				if ( user_can( $user, 'ah_desk_' . $d ) ) {
					return true;
				}
			}
			return new WP_Error( 'ah_forbidden', 'You do not have access to this', array( 'status' => 403 ) );
		};
	}

	private static function err( $code, $message, $status = 400 ) {
		return new WP_Error( $code, $message, array( 'status' => $status ) );
	}

	// -----------------------------------------------------------------
	// Routes
	// -----------------------------------------------------------------

	public static function routes() {
		$ns = self::NS;

		$get  = WP_REST_Server::READABLE;
		$post = WP_REST_Server::CREATABLE;

		// ── Health ────────────────────────────────────────────────────
		register_rest_route(
			$ns, '/health',
			array(
				'methods'             => $get,
				'permission_callback' => array( __CLASS__, 'open' ),
				'callback'            => function () {
					return array_merge(
						array(
							'ok'       => true,
							'shop'     => AH_Sms::shop_name(),
							'currency' => AH_Sms::option( 'currency', 'UGX' ),
							'time'     => gmdate( 'c' ),
						),
						self::shelf_counts()
					);
				},
			)
		);

		// ── Auth ──────────────────────────────────────────────────────
		register_rest_route(
			$ns, '/auth/staff/login',
			array(
				'methods'             => $post,
				'permission_callback' => array( __CLASS__, 'open' ),
				'callback'            => array( __CLASS__, 'staff_login' ),
			)
		);
		// The phone app's password sign-in: customers and staff both, one
		// form, the app opening whichever side the account belongs to.
		register_rest_route(
			$ns, '/auth/login',
			array(
				'methods'             => $post,
				'permission_callback' => array( __CLASS__, 'open' ),
				'callback'            => array( __CLASS__, 'password_login' ),
			)
		);
		register_rest_route(
			$ns, '/auth/otp/request',
			array(
				'methods'             => $post,
				'permission_callback' => array( __CLASS__, 'open' ),
				'callback'            => array( __CLASS__, 'otp_request' ),
			)
		);
		register_rest_route(
			$ns, '/auth/otp/verify',
			array(
				'methods'             => $post,
				'permission_callback' => array( __CLASS__, 'open' ),
				'callback'            => array( __CLASS__, 'otp_verify' ),
			)
		);
		register_rest_route(
			$ns, '/auth/me',
			array(
				'methods'             => $get,
				'permission_callback' => array( __CLASS__, 'signed_in' ),
				'callback'            => function () {
					return array( 'user' => AH_Shape::user( AH_Auth::current() ) + array( 'member' => AH_Members::brief( AH_Auth::member() ) ) );
				},
			)
		);

		// ── Catalogue (public: a shelf needs no password) ─────────────
		register_rest_route(
			$ns, '/products',
			array(
				'methods'             => $get,
				'permission_callback' => array( __CLASS__, 'open' ),
				'callback'            => array( __CLASS__, 'products' ),
			)
		);
		register_rest_route(
			$ns, '/products/categories',
			array(
				'methods'             => $get,
				'permission_callback' => array( __CLASS__, 'open' ),
				'callback'            => array( __CLASS__, 'categories' ),
			)
		);

		// ── Ordering ──────────────────────────────────────────────────
		// A customer the shop already knows. The phone app posts here
		// whenever it holds a session, and posted into a 404 until this
		// existed — so a returning customer, who is the shop's best
		// kind, could not buy anything.
		register_rest_route(
			$ns, '/orders',
			array(
				'methods'             => $post,
				'permission_callback' => array( __CLASS__, 'signed_in' ),
				'callback'            => array( __CLASS__, 'place_order' ),
			)
		);
		register_rest_route(
			$ns, '/orders/guest',
			array(
				'methods'             => $post,
				'permission_callback' => array( __CLASS__, 'open' ),
				'callback'            => array( __CLASS__, 'guest_order' ),
			)
		);
		register_rest_route(
			$ns, '/orders/mine',
			array(
				'methods'             => $get,
				'permission_callback' => array( __CLASS__, 'signed_in' ),
				'callback'            => array( __CLASS__, 'my_orders' ),
			)
		);
		register_rest_route(
			$ns, '/orders/(?P<id>\d+)/track',
			array(
				'methods'             => $get,
				'permission_callback' => array( __CLASS__, 'signed_in' ),
				'callback'            => array( __CLASS__, 'track' ),
			)
		);
		register_rest_route(
			$ns, '/orders/(?P<id>\d+)',
			array(
				'methods'             => $get,
				'permission_callback' => array( __CLASS__, 'signed_in' ),
				'callback'            => array( __CLASS__, 'one_order' ),
			)
		);
		register_rest_route(
			$ns, '/orders/(?P<id>\d+)/cancel',
			array(
				'methods'             => $post,
				'permission_callback' => array( __CLASS__, 'signed_in' ),
				'callback'            => array( __CLASS__, 'cancel' ),
			)
		);

		// ── Cashier ───────────────────────────────────────────────────
		// A sale at the counter: the cashier builds the basket for
		// somebody standing there, then takes payment the usual way.
		register_rest_route(
			$ns, '/cashier/orders',
			array(
				'methods'             => $post,
				'permission_callback' => self::desk( array( 'cashier', 'manager' ) ),
				'callback'            => array( __CLASS__, 'counter_sale' ),
			)
		);
		register_rest_route(
			$ns, '/cashier/queue',
			array(
				'methods'             => $get,
				'permission_callback' => self::desk( array( 'cashier', 'manager' ) ),
				'callback'            => array( __CLASS__, 'cashier_queue' ),
			)
		);
		register_rest_route(
			$ns, '/cashier/orders/(?P<id>\d+)/payment',
			array(
				'methods'             => $post,
				'permission_callback' => self::desk( array( 'cashier', 'manager' ) ),
				'callback'            => array( __CLASS__, 'take_payment' ),
			)
		);
		// Not enough stock: Accounts changes how many before taking money.
		register_rest_route(
			$ns, '/cashier/orders/(?P<id>\d+)/quantities',
			array(
				'methods'             => $post,
				'permission_callback' => self::desk( array( 'cashier', 'accounts', 'manager' ) ),
				'callback'            => array( __CLASS__, 'change_quantities' ),
			)
		);

		// The ECN from Venus was typed wrong: put the right one.
		register_rest_route(
			$ns, '/cashier/orders/(?P<id>\d+)/ecn',
			array(
				'methods'             => $post,
				'permission_callback' => self::desk( array( 'cashier', 'accounts', 'manager' ) ),
				'callback'            => array( __CLASS__, 'correct_ecn' ),
			)
		);

		// ── Accounts ──────────────────────────────────────────────────
		register_rest_route(
			$ns, '/accounts/queue',
			array(
				'methods'             => $get,
				'permission_callback' => self::desk( array( 'accounts', 'manager' ) ),
				'callback'            => array( __CLASS__, 'accounts_queue' ),
			)
		);
		register_rest_route(
			$ns, '/accounts/orders/(?P<id>\d+)/verify',
			array(
				'methods'             => $post,
				'permission_callback' => self::desk( array( 'accounts', 'manager' ) ),
				'callback'            => array( __CLASS__, 'verify' ),
			)
		);
		register_rest_route(
			$ns, '/accounts/cash-book',
			array(
				'methods'             => array( $get, $post ),
				'permission_callback' => self::desk( array( 'accounts', 'cashier', 'manager' ) ),
				'callback'            => array( __CLASS__, 'cash_book' ),
			)
		);

		// ── Store ─────────────────────────────────────────────────────
		register_rest_route(
			$ns, '/store/queue',
			array(
				'methods'             => $get,
				'permission_callback' => self::desk( array( 'store', 'manager' ) ),
				'callback'            => function () {
					return array( 'orders' => AH_Flow::queue_for( 'store' ) );
				},
			)
		);
		// The store types or scans an order number and gets the order,
		// with what was sold, what has gone and what is still to deliver.
		register_rest_route(
			$ns, '/store/lookup',
			array(
				'methods'             => $get,
				'permission_callback' => self::desk( array( 'store', 'manager' ) ),
				'callback'            => array( __CLASS__, 'store_lookup' ),
			)
		);
		register_rest_route(
			$ns, '/store/orders/(?P<id>\d+)/received',
			array(
				'methods'             => $post,
				'permission_callback' => self::desk( array( 'store', 'manager' ) ),
				'callback'            => array( __CLASS__, 'store_received' ),
			)
		);
		register_rest_route(
			$ns, '/orders/(?P<id>\d+)/release-photo',
			array(
				'methods'             => WP_REST_Server::READABLE,
				'permission_callback' => self::desk( array( 'store', 'accounts', 'manager' ) ),
				'callback'            => array( __CLASS__, 'release_photo' ),
			)
		);
		register_rest_route(
			$ns, '/store/orders/(?P<id>\d+)/release',
			array(
				'methods'             => $post,
				'permission_callback' => self::desk( array( 'store', 'manager' ) ),
				'callback'            => array( __CLASS__, 'release' ),
			)
		);

		// The store does not have it all: how many it can give (0 = none).
		register_rest_route(
			$ns, '/store/orders/(?P<id>\d+)/short',
			array(
				'methods'             => $post,
				'permission_callback' => self::desk( array( 'store', 'manager' ) ),
				'callback'            => function ( $req ) {
					$have = $req->get_param( 'have' );
					if ( is_string( $have ) ) {
						$have = json_decode( $have, true );
					}
					return self::wrap( AH_Flow::store_short( (int) $req['id'], is_array( $have ) ? $have : array(), (string) $req->get_param( 'reason' ), AH_Auth::current()->ID ), 'order' );
				},
			)
		);

		// ── Manager ───────────────────────────────────────────────────
		// The rest of the desks' API lives in its own class.
		AH_Rest_Desks::routes();

		// Company accounts: the contractor who buys on account and the
		// people they let order on it. Only the phone app uses these.
		AH_Rest_Company::routes();

		// Pictures, spreadsheet import and export, from the web panel.
		AH_Catalogue::routes();

		// Hiring onto a desk, from the panel.
		AH_Staff::routes();

		// Internal spending: raised at a desk, approved by the manager,
		// paid by the cashier. No customer ever sees any of it.
		AH_Expenses::routes();

		// The whole month on one page: sales, spending, the book.
		AH_Monthly::routes();
		AH_Export::routes();
		AH_Account::routes();
		AH_Stock::routes();
		AH_Stock_In::routes();
		AH_Workers::routes();
		AH_Ledger::routes();
		AH_Stocktake::routes();
		AH_Purchasing::routes();
		AH_Till::routes();
		AH_Payments::routes();

		// The screenshot behind a mobile money reference, and the check
		// that a reference has not already paid for another order.
		AH_Proofs::routes();

		// Customers who walk in, added at the counter.
		AH_Customers::routes();
		// People who order on a customer's account from their own phone.
		AH_Members::routes();
		AH_Order_Delete::routes();
		AH_Bulk_Delete::routes();
		AH_Returns::routes();
		AH_Rewards::routes();
		AH_Data::routes();
		AH_Tracker::routes();
		AH_Push::routes();
		AH_Credit::routes();
		AH_Books::routes();
		AH_Approvals::routes();
		AH_Docs::routes();
		AH_PayNotices::routes();
		AH_Discounts::routes();
		AH_Banners::routes();
		AH_App_Update::routes();
		// The day's orders with their Venus ECN numbers, for the manager.
		register_rest_route( self::NS, '/manager/ecn-report', array(
			'methods'             => WP_REST_Server::READABLE,
			'permission_callback' => self::desk( array( 'manager' ) ),
			'callback'            => array( __CLASS__, 'ecn_report' ),
		) );

		// Writing to suppliers from inside the shop, instead of the
		// cashier opening a mail app and typing it out again.
		AH_Suppliers::routes();

		register_rest_route(
			$ns, '/manager/dashboard',
			array(
				'methods'             => $get,
				'permission_callback' => self::desk( array( 'manager' ) ),
				'callback'            => array( __CLASS__, 'dashboard' ),
			)
		);
	}

	// -----------------------------------------------------------------
	// Auth handlers
	// -----------------------------------------------------------------

	public static function staff_login( $req ) {
		return self::sign_in_with_password( $req, true );
	}

	public static function password_login( $req ) {
		return self::sign_in_with_password( $req, false );
	}

	private static function sign_in_with_password( $req, $staff_only ) {
		$identifier = trim( (string) $req->get_param( 'identifier' ) );
		$password   = (string) $req->get_param( 'password' );

		if ( ! $identifier || ! $password ) {
			return self::err( 'ah_bad_login', 'Enter your phone number and password', 400 );
		}

		// One spelling per account, so "0772..." and "+256772..." share a
		// count and cannot be alternated to get twice the tries.
		$who = is_email( $identifier ) ? strtolower( $identifier ) : ( AH_Sms::normalise_phone( $identifier ) ?: strtolower( $identifier ) );
		$ip  = AH_Limits::ip();
		foreach ( array( array( 'login_account', $who ), array( 'login_ip', $ip ) ) as $limit ) {
			$ok = AH_Limits::check( $limit[0], $limit[1] );
			if ( is_wp_error( $ok ) ) {
				return $ok;
			}
		}

		// The Google Play reviewer: their number with 123456 opens the
		// review account on the Password tab too, as the code does. Never
		// a staff account.
		if ( ! $staff_only && AH_Auth::is_review( $identifier ) && AH_Auth::REVIEW_CODE === trim( $password ) ) {
			$user = AH_Auth::user_by_phone( AH_Auth::REVIEW_PHONE );
			if ( ! $user ) {
				$user = self::new_customer( AH_Auth::REVIEW_PHONE, AH_Auth::REVIEW_NAME );
				if ( is_wp_error( $user ) ) {
					return $user;
				}
			}
			if ( ! AH_Roles::desk_of( $user ) ) {
				AH_Limits::clear( 'login_account', $who );
				return array(
					'user'  => AH_Shape::user( $user ),
					'token' => AH_Auth::issue( $user->ID ),
				);
			}
		}

		// Everyone it could be: by email, by every spelling of the phone,
		// or by login name. The one whose password matches signs in.
		$maybe = is_email( $identifier )
			? array_filter( array( get_user_by( 'email', $identifier ) ) )
			: AH_Auth::users_by_phone( $identifier );
		$named = get_user_by( 'login', $identifier );
		if ( $named ) {
			$maybe[] = $named;
		}
		$user = null;
		foreach ( $maybe as $u ) {
			if ( ( ! $staff_only || AH_Roles::desk_of( $u ) ) && wp_check_password( $password, $u->user_pass, $u->ID ) ) {
				$user = $u;
				break;
			}
		}
		// The same answer whether the account does not exist or the
		// password is wrong, so the form cannot be used to discover who
		// works here.
		if ( ! $user ) {
			return self::wrong_login( $who, $ip );
		}
		if ( 'suspended' === get_user_meta( $user->ID, 'ah_status', true ) ) {
			return self::err( 'ah_suspended', 'This account is stopped. Ask the manager.', 403 );
		}

		AH_Limits::clear( 'login_account', $who );

		return array(
			'user'  => AH_Shape::user( $user ),
			'token' => AH_Auth::issue( $user->ID ),
		);
	}

	/**
	 * A wrong password: counted, and the person told how many tries are
	 * left once they are running low, rather than finding out by being
	 * locked out.
	 *
	 * The same words whether the account exists or not, so the form
	 * cannot be used to find out who works here.
	 */
	private static function wrong_login( $who, $ip ) {
		AH_Limits::hit( 'login_account', $who );
		AH_Limits::hit( 'login_ip', $ip );

		$left    = AH_Limits::left( 'login_account', $who );
		$message = 'That phone number and password do not match.';
		if ( 0 === $left ) {
			$message .= ' That was the last try. Wait 15 minutes, or sign in with an SMS code.';
		} elseif ( $left <= 2 ) {
			$message .= sprintf( ' %d %s left before a 15-minute wait.', $left, 1 === $left ? 'try' : 'tries' );
		}
		return self::err( 'ah_bad_login', $message, 401 );
	}

	public static function otp_request( $req ) {
		$phone = AH_Sms::normalise_phone( $req->get_param( 'phone' ) );
		if ( ! $phone ) {
			return self::err( 'ah_bad_phone', 'Enter a phone number', 400 );
		}

		$ip = AH_Limits::ip();
		foreach ( array( array( 'otp_send', $phone ), array( 'otp_send_ip', $ip ) ) as $limit ) {
			$ok = AH_Limits::check( $limit[0], $limit[1] );
			if ( is_wp_error( $ok ) ) {
				return $ok;
			}
		}
		// Counted before it is known whether the number is registered,
		// so trying numbers to see which are customers costs the same.
		AH_Limits::hit( 'otp_send_ip', $ip );

		$person = AH_Members::by_phone( $phone, false );
		if ( $person && 'stopped' === $person['status'] ) {
			return self::err( 'ah_stopped', 'This number is stopped. Ask the person who added you.', 403 );
		}

		$user = AH_Auth::user_by_phone( $phone );
		$new_name = trim( sanitize_text_field( (string) $req->get_param( 'fullName' ) ) );
		// The Play reviewer's number: a customer account, code 123456,
		// no SMS. Never a desk.
		$review = AH_Auth::is_review( $phone );
		if ( $review ) {
			if ( $user && AH_Roles::desk_of( $user ) ) {
				return self::err( 'ah_use_password', 'Sign in with your password.', 403 );
			}
			if ( $user && 'suspended' === get_user_meta( $user->ID, 'ah_status', true ) ) {
				return self::err( 'ah_suspended', 'This account is stopped. Ask the manager.', 403 );
			}
			AH_Limits::hit( 'otp_send', $phone );
			AH_Limits::clear( 'otp_guess', $phone );
			AH_Auth::issue_otp( $phone );
			return array(
				'sent'    => true,
				'phone'   => $phone,
				'message' => "A 6-digit code was sent to {$phone}",
				'role'    => 'customer',
				'isNew'   => false,
			);
		}
		if ( ! $user && mb_strlen( $new_name ) < 2 ) {
			return self::err( 'ah_unknown_phone', 'That number is new here. Add your name to create an account.', 400 );
		}
		if ( ! $user && ! preg_match( '/^\+\d{10,15}$/', $phone ) ) {
			return self::err( 'ah_bad_phone', 'Enter a full phone number, like 0772 123 456', 400 );
		}
		// In test mode every code is 123456. That must never open a desk
		// on a real site: it would be a till with a published key.
		if ( $user && AH_Roles::desk_of( $user ) && AH_Auth::dev_mode() && ! AH_Auth::is_local() ) {
			return self::err( 'ah_use_password', 'SMS codes are not switched on for staff yet. Sign in with your password.', 403 );
		}
		if ( $user && 'suspended' === get_user_meta( $user->ID, 'ah_status', true ) ) {
			return self::err( 'ah_suspended', 'This account is stopped. Ask the manager.', 403 );
		}

		AH_Limits::hit( 'otp_send', $phone );
		// A new code means a fresh set of guesses for it.
		AH_Limits::clear( 'otp_guess', $phone );

		// "log" sends nothing and reports success, so a customer would wait
		// for a code that was never going to come.
		if ( ! AH_Auth::dev_mode() && 'log' === AH_Sms::option( 'sms_provider', 'log' ) ) {
			return self::err( 'ah_sms_off', 'SMS is not set up yet. Sign in with your password.', 503 );
		}

		$code = AH_Auth::issue_otp( $phone );
		$sent = AH_Sms::send( $phone, AH_Sms::otp_message( $code ), 'login' );

		if ( ! $sent['ok'] && ! AH_Auth::dev_mode() ) {
			return self::err( 'ah_sms_failed', 'We could not send the code just now. Try again in a moment.', 400 );
		}

		$out = array(
			'sent'    => true,
			'phone'   => $phone,
			'message' => "A 6-digit code was sent to {$phone}",
			// Which desk this number belongs to, so the app opens the
			// right side once the code is checked.
			'role'    => ( $user ? AH_Roles::desk_of( $user ) : null ) ?: 'customer',
			'isNew'   => ! $user,
		);
		if ( AH_Auth::dev_mode() ) {
			$out['devCode'] = $code;
		}
		return $out;
	}

	public static function otp_verify( $req ) {
		$phone = AH_Sms::normalise_phone( $req->get_param( 'phone' ) );
		$code  = trim( (string) $req->get_param( 'code' ) );

		$ok = AH_Limits::check( 'otp_guess', $phone );
		if ( is_wp_error( $ok ) ) {
			return $ok;
		}

		if ( ! AH_Auth::check_otp( $phone, $code ) ) {
			// Five wrong guesses and the code is dead: a six-digit code
			// that accepts unlimited guesses for five minutes is not a
			// lock, it is a delay.
			if ( AH_Limits::hit( 'otp_guess', $phone ) >= 5 ) {
				AH_Auth::burn_otps( $phone );
				return AH_Limits::check( 'otp_guess', $phone );
			}
			$left = AH_Limits::left( 'otp_guess', $phone );
			return self::err(
				'ah_bad_code',
				'That code is wrong or has expired.' . ( $left <= 2 ? sprintf( ' %d %s left.', $left, 1 === $left ? 'try' : 'tries' ) : '' ),
				401
			);
		}
		AH_Limits::clear( 'otp_guess', $phone );
		$person = AH_Members::by_phone( $phone, false );
		if ( $person && 'stopped' === $person['status'] ) {
			return self::err( 'ah_stopped', 'This number is stopped. Ask the person who added you.', 403 );
		}
		$user = AH_Auth::user_by_phone( $phone );
		// The code proved the number is theirs, so this is the moment an
		// account may be made for it — not when the code was asked for.
		if ( ! $user ) {
			$name = trim( sanitize_text_field( (string) $req->get_param( 'fullName' ) ) );
			if ( mb_strlen( $name ) < 2 && AH_Auth::is_review( $phone ) ) {
				$name = AH_Auth::REVIEW_NAME;
			}
			if ( mb_strlen( $name ) < 2 ) {
				return self::err( 'ah_no_account', 'Account not found', 401 );
			}
			$user = self::new_customer( $phone, $name );
			if ( is_wp_error( $user ) ) {
				return $user;
			}
		}
		if ( AH_Roles::desk_of( $user ) && AH_Auth::dev_mode() && ! AH_Auth::is_local() ) {
			return self::err( 'ah_use_password', 'SMS codes are not switched on for staff yet. Sign in with your password.', 403 );
		}
		if ( AH_Auth::is_review( $phone ) && AH_Roles::desk_of( $user ) ) {
			return self::err( 'ah_use_password', 'Sign in with your password.', 403 );
		}
		if ( 'suspended' === get_user_meta( $user->ID, 'ah_status', true ) ) {
			return self::err( 'ah_suspended', 'This account is stopped. Ask the manager.', 403 );
		}
		// Their own number, the customer's account.
		if ( $person ) {
			AH_Members::signed_in_now( $person );
		}

		return array(
			'user'  => AH_Shape::user( $user ) + array( 'member' => AH_Members::brief( $person ) ),
			'token' => AH_Auth::issue( $user->ID, $person ? (int) $person['id'] : 0 ),
		);
	}

	// -----------------------------------------------------------------
	// The desk queues
	//
	// Each returns `orders` and a `summary`: the four numbers across the
	// top of the screen. They are part of the response rather than a
	// second request because a desk opening its queue always wants both,
	// and two round trips on a counter's connection is one too many.
	// -----------------------------------------------------------------

	public static function cashier_queue() {
		global $wpdb;
		$pay   = AH_Install::table( 'payments' );
		$today = current_time( 'Y-m-d' );

		$taken = function ( $method ) use ( $wpdb, $pay, $today ) {
			return (int) $wpdb->get_var(
				$wpdb->prepare(
					"SELECT COALESCE(SUM(LEAST(amount_paid, amount_due)),0) FROM {$pay}
					  WHERE method = %s AND DATE(created_at) = %s",
					$method,
					$today
				)
			);
		};

		$orders = AH_Flow::queue_for( 'cashier' );

		return array(
			'orders'  => $orders,
			'summary' => array(
				'waiting'    => count( $orders ),
				'paid_today' => (int) $wpdb->get_var(
					$wpdb->prepare( "SELECT COUNT(*) FROM {$pay} WHERE DATE(created_at) = %s", $today )
				),
				'cash_today' => $taken( 'cash' ),
				'momo_today' => $taken( 'mobile_money' ),
			),
		);
	}

	public static function accounts_queue() {
		global $wpdb;
		$pay   = AH_Install::table( 'payments' );
		$book  = AH_Install::table( 'cash_book' );
		$today = current_time( 'Y-m-d' );

		$orders = AH_Flow::queue_for( 'accounts' );

		// Accounts is checking a payment, so the row has to carry the
		// payment: the receipt number, what was taken, how, and the
		// reference to look up on the statement. Without these the desk
		// showed a customer name and "UGX 0" and could verify nothing.
		foreach ( $orders as $i => $order ) {
			$payment = AH_Flow::payment_for( $order['id'] );
			if ( ! $payment ) {
				continue;
			}
			$cashier = $payment['cashier_id'] ? get_user_by( 'id', $payment['cashier_id'] ) : null;

			$orders[ $i ]['receipt_no']      = $payment['receipt_no'];
			$orders[ $i ]['method']          = $payment['method'];
			$orders[ $i ]['transaction_ref'] = $payment['transaction_ref'];
			$orders[ $i ]['amount_paid']     = (int) $payment['amount_paid'];
			$orders[ $i ]['cashier_name']    = $cashier ? $cashier->display_name : null;
			$orders[ $i ]['paid_at']         = $payment['created_at'];
			$orders[ $i ]['payment_id']      = (int) $payment['id'];
			$orders[ $i ]['has_proof']       = ! empty( $payment['proof_file'] );
		}

		return array(
			'orders'  => $orders,
			'summary' => array(
				'awaiting'       => count( $orders ),
				'verified_today' => (int) $wpdb->get_var(
					$wpdb->prepare(
						"SELECT COUNT(*) FROM {$pay} WHERE verified = 1 AND DATE(verified_at) = %s",
						$today
					)
				),
				'cash_in'        => (int) $wpdb->get_var(
					$wpdb->prepare( "SELECT COALESCE(SUM(cash_in),0) FROM {$book} WHERE entry_date = %s", $today )
				),
				'cash_out'       => (int) $wpdb->get_var(
					$wpdb->prepare( "SELECT COALESCE(SUM(cash_out),0) FROM {$book} WHERE entry_date = %s", $today )
				),
			),
		);
	}

	// -----------------------------------------------------------------
	// Catalogue
	// -----------------------------------------------------------------

	public static function products( $req ) {
		$args = array(
			'status' => 'publish',
			'limit'  => -1,
			'return' => 'objects',
		);
		if ( $req->get_param( 'search' ) ) {
			$args['s'] = sanitize_text_field( $req->get_param( 'search' ) );
		}
		if ( $req->get_param( 'category' ) && 'all' !== $req->get_param( 'category' ) ) {
			$args['category'] = array( sanitize_text_field( $req->get_param( 'category' ) ) );
		}

		$products = wc_get_products( $args );
		$out      = array();
		// The customer sees what is free to sell: on the shelf, less what
		// Accounts approved and the store has not given out yet, and less
		// what other customers ordered this week that waits at Accounts.
		// So a finished item reads "Sold out". Ordering checks the same.
		$held = class_exists( 'AH_Ledger' ) ? AH_Ledger::reserved( null, true ) : array();
		foreach ( $products as $p ) {
			// Every product shows. One with no price yet reads "Ask for the
			// price" in the app and cannot go in the cart; ordering refuses
			// it as well (ah_no_price).
			$row = AH_Shape::product( $p );
			if ( $row ) {
				$row['stock_available'] = max( 0, round( (float) $row['stock_available'] - (float) ( $held[ $p->get_id() ] ?? 0 ), 2 ) );
				// The shop's own business stays in the shop.
				$row['supplier']      = null;
				$row['reorder_level'] = 0;
				$row['has_price']     = $row['price'] > 0;
				$id                   = $p->get_id();
				$img                  = $p->get_image_id();
				$small                = $img ? wp_get_attachment_image_src( $img, 'woocommerce_thumbnail' ) : null;
				$row['picture_small'] = $small ? $small[0] : $row['picture'];
				$row['size']          = array_filter( array(
					'width_ft'     => (float) get_post_meta( $id, '_ah_width_ft', true ),
					'length_ft'    => (float) get_post_meta( $id, '_ah_length_ft', true ),
					'thickness_mm' => (float) get_post_meta( $id, '_ah_thickness_mm', true ),
					'weight_kg'    => (float) get_post_meta( $id, '_ah_weight_kg', true ),
				) ) ?: null;
				$out[] = $row;
			}
		}
		return array( 'products' => $out );
	}

	public static function categories() {
		$terms = get_terms(
			array(
				'taxonomy'   => 'product_cat',
				'hide_empty' => false,
			)
		);
		$out = array();
		foreach ( (array) $terms as $t ) {
			if ( is_wp_error( $t ) ) {
				continue;
			}
			// Decoded, like every other name this API sends. A filter
			// chip reading "Iron &amp; Steel" is the same bug as the
			// products list had, in the one place it was missed.
			$img   = (int) get_term_meta( $t->term_id, 'thumbnail_id', true );
			$src   = $img ? wp_get_attachment_image_src( $img, 'woocommerce_thumbnail' ) : null;
			$out[] = array(
				'id'            => $t->term_id,
				'name'          => AH_Shape::text( $t->name ),
				'parent'        => (int) $t->parent,
				'picture'       => $src ? $src[0] : null,
				'product_count' => (int) $t->count,
			);
		}

		// A main category counts the products in its sub-categories too.
		$total = array();
		foreach ( $out as $c ) {
			$total[ $c['id'] ] = $c['product_count'];
		}
		foreach ( $out as $c ) {
			if ( $c['parent'] && isset( $total[ $c['parent'] ] ) ) {
				$total[ $c['parent'] ] += $c['product_count'];
			}
		}
		foreach ( $out as &$c ) {
			$c['product_count'] = $total[ $c['id'] ];
		}
		unset( $c );

		// An empty category is a filter that leads nowhere. WordPress
		// always has "Uncategorized" whether anything is in it or not,
		// and it was the only chip on the shelf of a new shop.
		$out = array_values( array_filter( $out, function ( $c ) {
			return $c['product_count'] > 0;
		} ) );

		return array( 'categories' => $out );
	}

	// -----------------------------------------------------------------
	// Ordering
	// -----------------------------------------------------------------

	/**
	 * An order from the app, by somebody who has not signed in.
	 *
	 * The phone number is the account: a number that has ordered before
	 * is recognised, a new one gets a customer created for it. The
	 * device is handed a token so the order appears in its history
	 * straight away.
	 */
	public static function guest_order( $req ) {
		$phone = AH_Sms::normalise_phone( $req->get_param( 'phone' ) );
		$name  = trim( (string) $req->get_param( 'fullName' ) );
		$items = (array) $req->get_param( 'items' );
		$how   = (string) $req->get_param( 'delivery' );
		$where = trim( (string) $req->get_param( 'location' ) );

		if ( ! $phone ) {
			return self::err( 'ah_bad_phone', 'The shop needs a number to reach you on', 400 );
		}
		if ( strlen( $name ) < 2 ) {
			return self::err( 'ah_bad_name', 'Enter your name', 400 );
		}
		if ( ! $items ) {
			return self::err( 'ah_empty', 'Your order is empty', 400 );
		}
		$user = AH_Auth::user_by_phone( $phone );
		if ( $user && AH_Roles::desk_of( $user ) ) {
			return self::err( 'ah_staff_number', 'That number belongs to a staff account. Use a customer number to order.', 400 );
		}

		$known = (bool) $user;
		if ( ! $user ) {
			$user = self::new_customer( $phone, $name );
			if ( is_wp_error( $user ) ) {
				return $user;
			}
		}

		// One of a customer's people: the order is in the customer's name.
		if ( AH_Members::by_phone( $phone ) ) {
			$name = $user->display_name;
		}

		$order = self::build_order( $user, $items, $phone, $name, $how, $where );
		if ( is_wp_error( $order ) ) {
			return $order;
		}

		$sms = AH_Sms::send( $phone, AH_Sms::order_placed_message( $order ) );

		return array(
			'order'    => AH_Shape::order( $order, true ),
			// Only for an account made just now. This used to hand out a
			// session for ANY number typed in — so ordering with somebody
			// else's number signed you in as them, with no code at all.
			'token'    => $known ? null : AH_Auth::issue( $user->ID ),
			'user'     => $known ? null : AH_Shape::user( $user ),
			'smsSent'  => (bool) $sms['ok'],
		);
	}

	/** A customer account for a phone number. @return WP_User|WP_Error */
	private static function new_customer( $phone, $name ) {
		$login = 'ah' . preg_replace( '/\D/', '', $phone );
		if ( username_exists( $login ) ) {
			$login .= wp_rand( 10, 99 );
		}
		$id = wp_insert_user(
			array(
				'user_login'   => $login,
				'user_pass'    => wp_generate_password( 24 ),
				'display_name' => $name,
				'first_name'   => $name,
				'role'         => 'customer',
			)
		);
		if ( is_wp_error( $id ) ) {
			return self::err( 'ah_user_failed', 'Could not create your account: ' . $id->get_error_message(), 400 );
		}
		update_user_meta( $id, 'ah_phone', $phone );
		update_user_meta( $id, 'billing_phone', $phone );
		update_user_meta( $id, 'ah_account_type', 'individual' );
		return get_user_by( 'id', $id );
	}

	/**
	 * Place an order for a customer the shop already knows.
	 *
	 * Everything below the account is the same work as a guest order,
	 * which is why both go through build_order(). What differs is only
	 * where the name and number come from: here they are on the
	 * account rather than typed into the checkout each time.
	 */
	public static function place_order( $req ) {
		$user = AH_Auth::current();

		// Staff order as customers from their own phones often enough,
		// but an order filed against a desk account confuses every
		// report that counts customers, so it is refused plainly.
		if ( AH_Roles::desk_of( $user ) ) {
			return self::err(
				'ah_staff_account',
				'This is a staff account. Orders are placed from a customer account.',
				403
			);
		}

		// The app may send the same order twice when its connection drops
		// on the way back — it tries again rather than nag the customer.
		// A one-time key (clientRef) lets us answer the retry with the
		// order we already made, instead of making a second one.
		$cref = sanitize_text_field( (string) $req->get_param( 'clientRef' ) );
		$cref_key = '' === $cref
			? ''
			: 'ah_cref_' . md5( ( $user ? $user->ID : 0 ) . '|' . $cref );
		if ( '' !== $cref_key ) {
			$seen = get_transient( $cref_key );
			if ( $seen ) {
				$prev = wc_get_order( (int) $seen );
				if ( $prev && (int) $prev->get_customer_id() === (int) ( $user ? $user->ID : 0 ) ) {
					return array(
						'order'     => AH_Shape::order( $prev, true ),
						'smsSent'   => true,
						'duplicate' => true,
					);
				}
			}
		}

		$items = (array) $req->get_param( 'items' );
		if ( ! $items ) {
			return self::err( 'ah_empty', 'Your order is empty', 400 );
		}

		// The app sends 'fulfilment' here and 'delivery' on the guest
		// route. Both are accepted rather than made to match, because
		// an app already in somebody's hand cannot be changed today.
		$how = (string) ( $req->get_param( 'fulfilment' ) ?: $req->get_param( 'delivery' ) );
		// The shop no longer delivers app orders: the customer's own person
		// collects. An old app that still offers "We bring it" is told so,
		// rather than the order going in as a delivery nobody will make.
		if ( in_array( $how, array( 'delivery', 'shop_delivery' ), true ) ) {
			return self::err( 'ah_no_delivery', 'We do not deliver now. Choose who picks it up. Please update the app.', 400 );
		}
		if ( ! in_array( $how, array( 'pickup', 'own_transport' ), true ) ) {
			$how = 'pickup';
		}

		$where = trim(
			(string) ( $req->get_param( 'deliveryAddress' ) ?: $req->get_param( 'location' ) )
		);
		if ( '' === $where ) {
			$where = (string) get_user_meta( $user->ID, 'ah_location', true );
		}

		if ( 'shop_delivery' === $how && '' === $where ) {
			return self::err( 'ah_no_address', 'Tell us where to deliver, so the driver can find you', 400 );
		}

		// Somebody who signed in by email may have no number on the
		// account, so the one typed in the cart is the order's contact. It
		// goes on the order only: saved on the account unchecked, it would
		// let anyone claim a number that is not theirs.
		$phone = (string) get_user_meta( $user->ID, 'ah_phone', true );
		if ( '' === $phone ) {
			$phone = AH_Sms::normalise_phone( (string) $req->get_param( 'phone' ) );
		}
		// One of the customer's people: the shop calls and texts the phone
		// that ordered.
		$member = AH_Auth::member();
		if ( $member ) {
			$phone = $member['phone'];
		}
		if ( ! $phone ) {
			return self::err( 'ah_bad_phone', 'The shop needs a number to reach you on', 400 );
		}
		$name  = $user->display_name ? $user->display_name : trim( (string) $req->get_param( 'fullName' ) );

		$want_reward = filter_var( $req->get_param( 'useReward' ), FILTER_VALIDATE_BOOLEAN );
		$order = self::build_order( $user, $items, $phone, $name, $how, $where, 'app', '', $want_reward );
		if ( is_wp_error( $order ) ) {
			return $order;
		}

		// Remember the key at once, so a retry that arrives while this one
		// is still finishing is answered with this order, not a new one.
		if ( '' !== $cref_key ) {
			set_transient( $cref_key, $order->get_id(), 20 * MINUTE_IN_SECONDS );
		}

		// A company's buyer: over their limit the order is refused, under
		// it the order is filed in the company's name for the owner to see.
		$limit = get_user_meta( $user->ID, 'ah_spending_limit', true );
		if ( '' !== $limit && (int) $limit > 0 && AH_Shape::money( $order->get_total() ) > (int) $limit ) {
			self::refuse_order( $order );
			return self::err( 'ah_over_limit', sprintf( 'This is over your spending limit of UGX %s per order.', number_format( (int) $limit ) ), 403 );
		}
		// Asked to buy on credit: checked now, so the customer knows before
		// walking to the shop. The cashier puts it on the account.
		// The customer's own delivery man: who will come for the goods, so
		// the store can check him before anything leaves.
		$who_comes = (array) $req->get_param( 'collector' );
		if ( 'own_transport' === $how ) {
			$c = array(
				'name'    => trim( sanitize_text_field( (string) ( $who_comes['name'] ?? '' ) ) ),
				'phone'   => AH_Sms::normalise_phone( (string) ( $who_comes['phone'] ?? '' ) ) ?: trim( sanitize_text_field( (string) ( $who_comes['phone'] ?? '' ) ) ),
				'vehicle' => trim( sanitize_text_field( (string) ( $who_comes['vehicle'] ?? '' ) ) ),
				'plate'   => strtoupper( trim( sanitize_text_field( (string) ( $who_comes['plate'] ?? '' ) ) ) ),
			);
			if ( '' !== $c['name'] || '' !== $c['plate'] ) {
				$order->update_meta_data( '_ah_collector', $c );
				$order->add_order_note( sprintf( 'Collected by %s, %s, %s %s', $c['name'], $c['phone'], $c['vehicle'], $c['plate'] ) );
				$order->save();
			}
		}

		// The customer's own number for this order (their PD or LPO number):
		// it shows on their statement.
		$their = trim( sanitize_text_field( (string) $req->get_param( 'theirRef' ) ) );
		if ( '' !== $their ) {
			$order->update_meta_data( '_ah_their_ref', mb_substr( $their, 0, 40 ) );
			$order->save();
		}

		// Late or over the limit: taken, with a warning; Accounts can
		// finish it. Stopped or no credit: refused.
		if ( filter_var( $req->get_param( 'onCredit' ), FILTER_VALIDATE_BOOLEAN ) ) {
			if ( null === AH_Credit::late_first( $user->ID ) ) {
				$refused = AH_Credit::check( $order, AH_Shape::money( $order->get_total() ) );
				self::refuse_order( $order );
				return $refused ?: self::err( 'ah_credit_refused', 'A loan cannot be used for this order.', 409 );
			}
			$order->update_meta_data( '_ah_wants_credit', 'yes' );
			$order->save();
		}

		$company = (int) get_user_meta( $user->ID, 'ah_company_id', true );
		if ( $company ) {
			$order->update_meta_data( '_ah_company_id', $company );
			$order->update_meta_data( '_ah_company_name', (string) get_user_meta( $user->ID, 'ah_company_name', true ) );
			$order->save();
		}

		// Asked for a discount: the manager is told and decides.
		$want = (array) $req->get_param( 'discount' );
		if ( ! empty( $want['amount'] ) ) {
			$asked = AH_Discounts::ask( $order, (int) $want['amount'], (string) ( $want['note'] ?? '' ), $user, (int) ( $want['productId'] ?? 0 ) );
			if ( is_wp_error( $asked ) ) {
				self::refuse_order( $order );
				return $asked;
			}
		}

		$note = trim( (string) $req->get_param( 'notes' ) );
		if ( '' !== $note ) {
			$order->set_customer_note( $order->get_customer_note() . "\n" . sanitize_textarea_field( $note ) );
			$order->save();
		}

		if ( 'yes' === $order->get_meta( '_ah_wants_credit' ) ) {
			AH_Credit::warn_limit( $order );
		}

		// A customer with no number on the account is not an error —
		// they are standing in the shop with the app open — but there
		// is nowhere to send the confirmation.
		$sms = $phone ? AH_Sms::send( $phone, AH_Sms::order_placed_message( $order ) ) : array( 'ok' => false );

		return array(
			'order'   => AH_Shape::order( $order, true ),
			'smsSent' => (bool) $sms['ok'],
		);
	}

	/**
	 * A sale for somebody standing at the counter.
	 *
	 * Becomes an ordinary order waiting for payment, so everything after
	 * it — the receipt, Accounts checking it, the store releasing the
	 * goods, the reports — is exactly what an order from the app gets.
	 * Nothing about a counter sale is a separate system.
	 *
	 * Who it is for, in order of preference:
	 *   customerId     somebody already on the list
	 *   phone (+name)  found by number, or added there and then
	 *   neither        an anonymous walk-in — not everyone wants to give
	 *                  a name to buy a box of nails
	 */
	/**
	 * An order the shop would not take (over the limit, discount too big,
	 * over a company buyer's ceiling). It is removed, and so is its "New
	 * order" line, so History never shows an order that does not exist.
	 * One line says what was tried instead.
	 */
	private static function refuse_order( $order ) {
		global $wpdb;
		$id   = $order->get_id();
		$who  = trim( preg_replace( '/\s+/', ' ', $order->get_formatted_billing_full_name() ) ) ?: 'A customer';
		$sum  = AH_Shape::money( $order->get_total() );
		$user = $order->get_customer_id();
		$order->delete( true );
		$wpdb->delete( AH_Install::table( 'events' ), array( 'order_id' => $id ) );
		AH_Flow::log_event( 0, 'customer', 'order_refused', null, null, $user ?: null, sprintf( '%s tried to order UGX %s. Not taken.', $who, number_format( $sum ) ) );
	}

	/**
	 * Every order approved on one day, with its ECN number from Venus,
	 * what it came to, how it was paid and who approved it. Orders with
	 * no ECN (from before the rule) are counted on their own.
	 */
	public static function ecn_report( $req ) {
		global $wpdb;
		$day = (string) $req->get_param( 'date' );
		if ( ! preg_match( '/^\d{4}-\d{2}-\d{2}$/', $day ) ) {
			$day = current_time( 'Y-m-d' );
		}
		$rows = (array) $wpdb->get_results( $wpdb->prepare(
			'SELECT * FROM ' . AH_Install::table( 'payments' ) . ' WHERE DATE(created_at) = %s ORDER BY created_at, id',
			$day
		), ARRAY_A );
		$lines = array();
		$total = 0;
		$by    = array();
		$no    = 0;
		foreach ( $rows as $r ) {
			$order = wc_get_order( (int) $r['order_id'] );
			$sale  = min( (int) $r['amount_paid'], (int) $r['amount_due'] );
			$back  = -1 === (int) $r['verified'];
			if ( ! $back ) {
				$total += $sale;
				$by[ $r['method'] ] = ( $by[ $r['method'] ] ?? 0 ) + $sale;
			}
			if ( '' === (string) $r['ecn'] ) {
				$no++;
			}
			$lines[] = array(
				'time'     => gmdate( 'H:i', strtotime( $r['created_at'] ) + AH_Docs::ahead() ),
				'orderId'  => (int) $r['order_id'],
				'orderNo'  => $order ? AH_Shape::order_no( $order ) : '#' . $r['order_id'],
				'customer' => $order ? ( trim( $order->get_formatted_billing_full_name() ) ?: 'Walk-in customer' ) : '',
				'ecn'      => (string) $r['ecn'],
				'receipt'  => $r['receipt_no'],
				'amount'   => $sale,
				'method'   => $r['method'],
				'by'       => $r['cashier_name'],
				'sentBack' => $back,
			);
		}
		return array(
			'date'      => $day,
			'orders'    => count( $lines ),
			'total'     => $total,
			'byMethod'  => $by,
			'withoutEcn' => $no,
			'lines'     => $lines,
		);
	}

	public static function counter_sale( $req ) {
		$items = (array) $req->get_param( 'items' );
		if ( ! $items ) {
			return self::err( 'ah_empty', 'Add at least one item to the sale', 400 );
		}

		$customer = null;
		$id       = (int) $req->get_param( 'customerId' );
		$phone    = trim( (string) $req->get_param( 'phone' ) );
		$name     = trim( sanitize_text_field( (string) $req->get_param( 'name' ) ) );

		if ( $id ) {
			$customer = get_user_by( 'id', $id );
			if ( ! $customer || AH_Roles::desk_of( $customer ) ) {
				return self::err( 'ah_no_customer', 'That customer is not on the list', 404 );
			}
		} elseif ( '' !== $phone ) {
			$customer = AH_Auth::user_by_phone( $phone );
			if ( $customer && AH_Roles::desk_of( $customer ) ) {
				return self::err( 'ah_staff_number', 'That number belongs to a member of staff', 400 );
			}
			if ( ! $customer ) {
				if ( mb_strlen( $name ) < 2 ) {
					return self::err( 'ah_need_name', 'That number is new. Add their name too, or leave the number blank for a walk-in.', 400 );
				}
				// The same checks and the same record as adding a customer
				// from the Customers screen — one way to make a customer.
				$add = new WP_REST_Request( 'POST', '/' . self::NS . '/customers' );
				$add->set_param( 'fullName', $name );
				$add->set_param( 'phone', $phone );
				$add->set_param( 'welcome', (bool) $req->get_param( 'welcome' ) );
				$made = AH_Customers::create( $add );
				if ( is_wp_error( $made ) ) {
					return $made;
				}
				$customer = get_user_by( 'id', (int) $made['customer']['id'] );
			}
		}

		$how   = 'delivery' === $req->get_param( 'fulfilment' ) ? 'shop_delivery' : 'pickup';
		$where = trim( (string) $req->get_param( 'address' ) );
		if ( 'shop_delivery' === $how && '' === $where ) {
			return self::err( 'ah_no_address', 'Say where to deliver it', 400 );
		}

		$bill_name  = $customer ? $customer->display_name : 'Walk-in customer';
		$bill_phone = $customer ? (string) get_user_meta( $customer->ID, 'ah_phone', true ) : '';

		$order = self::build_order( $customer, $items, $bill_phone, $bill_name, $how, $where, 'counter', trim( sanitize_textarea_field( (string) $req->get_param( 'override' ) ) ) );
		if ( is_wp_error( $order ) ) {
			return $order;
		}

		$staff = AH_Auth::current();
		$order->update_meta_data( '_ah_taken_by', $staff->ID );
		$note = trim( sanitize_textarea_field( (string) $req->get_param( 'notes' ) ) );
		// Kept beside the delivery note, which the driver needs.
		$order->set_customer_note( 'Sold at the counter by ' . $staff->display_name . ' · ' . $order->get_customer_note() . ( $note ? "\n" . $note : '' ) );
		$order->save();

		AH_Flow::log_event( $order->get_id(), 'cashier', 'counter_sale', null, 'pending_payment', $staff->ID, $order->get_item_count() . ' item(s)' );

		return array( 'order' => AH_Shape::order( $order, true ) );
	}

	/**
	 * Turn a basket into a saved WooCommerce order.
	 *
	 * Built through WooCommerce rather than by hand so that stock,
	 * taxes and every other plugin on the site see an ordinary order.
	 * A half-built order is deleted rather than left behind: an order
	 * that failed on its third line must not sit in the cashier's
	 * queue holding two.
	 *
	 * @return WC_Order|WP_Error
	 */
	private static function build_order( $user, $items, $phone, $name, $how, $where, $source = 'app', $override = '', $use_reward = false ) {
		$checked = self::check_sale( $items, $source, $override );
		if ( is_wp_error( $checked ) ) {
			return $checked;
		}

		// No account at all is allowed: a walk-in who would rather not
		// give a name or number. WooCommerce calls that a guest order.
		$order = wc_create_order( array( 'customer_id' => $user ? $user->ID : 0 ) );

		foreach ( $checked['lines'] as $line ) {
			$item_id = $order->add_product( $line['product'], $line['qty'] );
			// The latest purchase cost, stamped on the line as it is sold.
			// Nobody types it, so margins cannot be made up afterwards.
			if ( $item_id ) {
				wc_update_order_item_meta( $item_id, '_ah_unit_cost', $line['cost'] );
			}
		}

		if ( $phone ) {
			$order->set_billing_phone( $phone );
		}
		if ( $name ) {
			$order->set_billing_first_name( $name );
		}
		if ( 'app' === $source ) {
			AH_Members::stamp( $order );
		}
		if ( 'shop_delivery' === $how && $where ) {
			$order->set_shipping_address_1( $where );
		}

		$order->update_meta_data( '_ah_fulfilment', 'shop_delivery' === $how ? 'delivery' : 'pickup' );
		$order->update_meta_data( '_ah_source', $source );
		$order->update_meta_data( '_ah_delivery_choice', $how );
		if ( $where ) {
			$order->update_meta_data( '_ah_location', $where );
		}

		$order->set_customer_note( self::delivery_note( $how, $where ) );

		// Reward used as money off, if the customer asked and has some saved.
		// Added as a negative line, so the total drops by it.
		$reward_spent = 0;
		if ( $user && $use_reward && class_exists( 'AH_Rewards' ) ) {
			$sub = 0;
			foreach ( $order->get_items() as $it ) {
				$sub += (float) $it->get_total();
			}
			$want = min( AH_Rewards::balance( $user->ID ), (int) round( $sub ) );
			if ( $want > 0 ) {
				$fee = new WC_Order_Item_Fee();
				$fee->set_name( 'Reward used' );
				$fee->set_total( -$want );
				$order->add_item( $fee );
				$reward_spent = $want;
			}
		}

		$order->calculate_totals();
		$order->set_status( 'pending' );
		$order->save();

		if ( $reward_spent > 0 ) {
			AH_Rewards::spend( (int) $user->ID, $order->get_id(), $reward_spent, 'Money off ' . AH_Shape::order_no( $order ) );
			$order->update_meta_data( '_ah_reward_used', $reward_spent );
			$order->save();
		}

		// The manager's reasons, now there is an order to pin them to.
		foreach ( $checked['overrides'] as $o ) {
			AH_Ledger::override( $o['rule'], $checked['reason'], array(
				'product_id' => $o['productId'],
				'order_id'   => $order->get_id(),
				'detail'     => AH_Shape::order_no( $order ) . ' · ' . $o['detail'],
			) );
		}

		AH_Flow::on_new_order( $order, false );

		return $order;
	}

	/**
	 * The rules a sale has to pass before it becomes an order.
	 *
	 * Refused outright: a line with no item, no quantity or no price.
	 * Refused unless the manager overrides it with a reason: selling
	 * more than the book holds (less what is sold and waiting to be
	 * released), and selling below the latest purchase cost. A customer
	 * on the app is simply told; only a manager at a desk can override.
	 *
	 * @return array|WP_Error [ 'lines', 'overrides', 'reason' ]
	 */
	public static function check_sale( $items, $source = 'app', $override = '' ) {
		if ( ! is_array( $items ) || ! $items ) {
			return self::err( 'ah_empty', 'Add at least one item to the sale', 400 );
		}

		// The same item on two lines counts as one, against the book.
		$want = array();
		foreach ( $items as $i => $line ) {
			$product_id = isset( $line['productId'] ) ? (int) $line['productId'] : 0;
			$qty        = isset( $line['quantity'] ) ? (float) $line['quantity'] : 0;
			$product    = $product_id ? wc_get_product( $product_id ) : null;
			if ( ! $product || 'trash' === $product->get_status() ) {
				return self::err( 'ah_bad_product', 'Line ' . ( $i + 1 ) . ' has no item, or the item is no longer sold', 400 );
			}
			if ( $qty <= 0 ) {
				return self::err( 'ah_bad_qty', sprintf( 'Enter how many %s', $product->get_name() ), 400 );
			}
			if ( (int) round( (float) $product->get_price() ) <= 0 ) {
				return self::err( 'ah_no_price', sprintf( '%s has no selling price yet. The manager sets it on Products.', $product->get_name() ), 400 );
			}
			if ( ! isset( $want[ $product_id ] ) ) {
				$want[ $product_id ] = array( 'product' => $product, 'qty' => 0 );
			}
			$want[ $product_id ]['qty'] += $qty;
		}

		$problems = array();
		$lines    = array();
		foreach ( $want as $id => $w ) {
			$product  = $w['product'];
			$unit     = get_post_meta( $id, '_ah_unit', true ) ?: 'pc';
			$book     = AH_Ledger::book( $id );
			// A customer also counts orders still waiting at Accounts (the shop
			// shows the same, so an item everyone ordered reads "Sold out").
			$reserved = AH_Ledger::reserved( $id, 'app' === $source );
			$reserved = isset( $reserved[ $id ] ) ? $reserved[ $id ] : 0;
			$price    = (int) round( (float) $product->get_price() );
			$cost     = (int) get_post_meta( $id, '_ah_cost', true );

			foreach ( AH_Stock_Math::sale_problems( $book, $reserved, $w['qty'], $price, $cost ) as $rule ) {
				$free       = max( 0, $book - $reserved );
				$problems[] = array(
					'rule'      => $rule,
					'productId' => $id,
					'name'      => $product->get_name(),
					'detail'    => 'negative_stock' === $rule
						? sprintf( '%s %s wanted, %s in stock%s', AH_Stock::qty_text( $w['qty'] ), $unit, AH_Stock::qty_text( $free ), $reserved ? ' (' . AH_Stock::qty_text( $reserved ) . ' more sold, waiting to be released)' : '' )
						: sprintf( 'Price UGX %s is below the buy price UGX %s', number_format( $price ), number_format( $cost ) ),
				);
			}
			// The line carries the average cost: what the goods cost the
			// shop. The floor checked above is the latest buy price.
			$lines[] = array( 'product' => $product, 'qty' => $w['qty'], 'cost' => AH_Stock::cost_of( $id ) );
		}

		if ( ! $problems ) {
			return array( 'lines' => $lines, 'overrides' => array(), 'reason' => '' );
		}

		$is_manager = 'manager' === AH_Roles::desk_of( AH_Auth::current() );
		if ( 'app' === $source || ! $is_manager || mb_strlen( $override ) < 5 ) {
			$first = $problems[0];
			if ( 'app' === $source && 'negative_stock' === $first['rule'] ) {
				// The customer: plain words, the same number the shop shows.
				$id   = (int) $first['productId'];
				$free = max( 0, AH_Ledger::book( $id ) - (float) ( AH_Ledger::reserved( $id, true )[ $id ] ?? 0 ) );
				$unit = get_post_meta( $id, '_ah_unit', true ) ?: 'pc';
				return new WP_Error( 'ah_sale_blocked', $free > 0
					? sprintf( 'Only %s %s of %s left. Make it %s or less.', AH_Stock::qty_text( $free ), $unit, $first['name'], AH_Stock::qty_text( $free ) )
					: sprintf( '%s is finished. Take it out of your cart.', $first['name'] ), array( 'status' => 409, 'problems' => array(), 'canOverride' => false ) );
			}
			$say   = 'negative_stock' === $first['rule']
				? sprintf( 'Not enough %s in stock: %s.', $first['name'], $first['detail'] )
				: sprintf( '%s would be sold below cost: %s.', $first['name'], $first['detail'] );
			if ( 'app' !== $source ) {
				$say .= $is_manager
					? ' To sell anyway, give a reason for overriding.'
					: ' Only the manager can override this.';
			}
			return new WP_Error( 'ah_sale_blocked', $say, array(
				'status'      => 409,
				'problems'    => 'app' === $source ? array() : $problems,
				'canOverride' => $is_manager && 'app' !== $source,
			) );
		}

		return array( 'lines' => $lines, 'overrides' => $problems, 'reason' => $override );
	}

	private static function delivery_note( $how, $where ) {
		switch ( $how ) {
			case 'own_transport':
				return "Collected from the shop by the customer's own delivery man"
					. ( $where ? ", going to {$where}" : '' );
			case 'pickup':
				return 'Customer is collecting from the shop';
			default:
				return 'Shop delivery, free';
		}
	}

	public static function my_orders( $req ) {
		$user   = AH_Auth::current();
		$orders = wc_get_orders(
			array(
				'customer_id' => $user->ID,
				'limit'       => 100,
				'orderby'     => 'date',
				'order'       => 'DESC',
			)
		);
		return array(
			'orders' => array_map(
				function ( $o ) {
					return AH_Shape::order( $o );
				},
				$orders
			),
		);
	}

	/** Can this person see this order at all? */
	private static function can_view( $user, $order ) {
		if ( AH_Roles::desk_of( $user ) ) {
			return true; // any desk sees any order
		}
		return (int) $order->get_customer_id() === (int) $user->ID;
	}

	public static function one_order( $req ) {
		$order = wc_get_order( (int) $req['id'] );
		if ( ! $order ) {
			return self::err( 'ah_not_found', 'Order not found', 404 );
		}
		if ( ! self::can_view( AH_Auth::current(), $order ) ) {
			return self::err( 'ah_forbidden', 'You do not have access to this', 403 );
		}
		return array( 'order' => AH_Shape::order( $order, true ) );
	}

	/** The five-step progress list the tracking screen draws. */
	public static function track( $req ) {
		$order = wc_get_order( (int) $req['id'] );
		if ( ! $order ) {
			return self::err( 'ah_not_found', 'Order not found', 404 );
		}
		if ( ! self::can_view( AH_Auth::current(), $order ) ) {
			return self::err( 'ah_forbidden', 'You do not have access to this', 403 );
		}

		$shaped = AH_Shape::order( $order, true );
		$status = $shaped['status'];
		$events = $shaped['events'];

		$at = function ( $action ) use ( $events ) {
			foreach ( $events as $e ) {
				if ( $e['action'] === $action ) {
					return $e['created_at'];
				}
			}
			return null;
		};

		// One Accounts desk takes the money and approves; then the store.
		$approved = in_array( $status, array( 'paid', 'payment_verified', 'released' ), true );
		$got      = $order->get_meta( '_ah_store_received' );
		$reached  = array(
			'placed'   => true,
			'accounts' => $approved,
			'store'    => ! empty( $got ) || 'released' === $status,
			'released' => 'released' === $status,
		);

		$steps = array(
			array( 'key' => 'placed',   'label' => 'Order placed', 'at' => $at( 'placed' ) ),
			array( 'key' => 'accounts', 'label' => $approved ? 'Approved by Accounts' : 'Waiting for Accounts', 'at' => $at( 'verified' ) ?: $at( 'payment_received' ) ),
			array( 'key' => 'store',    'label' => 'Received at the store', 'at' => is_array( $got ) ? ( $got['at'] ?? null ) : null ),
			array( 'key' => 'released', 'label' => 'Released', 'at' => $at( 'released' ) ),
		);
		foreach ( $steps as $i => $s ) {
			$steps[ $i ]['done'] = ! empty( $reached[ $s['key'] ] );
		}

		return array( 'order' => $shaped, 'progress' => $steps );
	}

	public static function cancel( $req ) {
		$order = wc_get_order( (int) $req['id'] );
		$user  = AH_Auth::current();
		if ( ! $order ) {
			return self::err( 'ah_not_found', 'Order not found', 404 );
		}
		if ( ! self::can_view( $user, $order ) ) {
			return self::err( 'ah_forbidden', 'You do not have access to this', 403 );
		}
		return self::wrap( AH_Flow::cancel_order( $order->get_id(), $req->get_param( 'reason' ), $user->ID ), 'order' );
	}

	// -----------------------------------------------------------------
	// Desk handlers
	// -----------------------------------------------------------------

	/**
	 * Accounts changes how many of an item the order takes, before the
	 * money is taken: less when the shelf has not enough, more when the
	 * customer wants more. Only while the order is not paid. 0 takes the
	 * item off. The price per item stays. Never more than is in stock.
	 * Body: { lines: [ { id: <order item id>, quantity: <new> } ] }
	 */
	public static function change_quantities( $req ) {
		$user  = AH_Auth::current();
		$order = wc_get_order( (int) $req['id'] );
		if ( ! $order ) {
			return self::err( 'ah_not_found', 'Order not found', 404 );
		}
		if ( ! in_array( AH_Statuses::to_api( $order->get_status() ), array( 'pending_payment', 'rejected' ), true ) ) {
			return self::err( 'ah_paid', 'This order is already paid. Only an unpaid order can change.', 409 );
		}
		$items = $order->get_items();
		$said  = array();
		foreach ( (array) $req->get_param( 'lines' ) as $l ) {
			$id = (int) ( $l['id'] ?? 0 );
			if ( isset( $items[ $id ] ) ) {
				$said[ $id ] = max( 0, round( (float) ( $l['quantity'] ?? 0 ), 2 ) );
			}
		}
		if ( ! $said ) {
			return self::err( 'ah_nothing', 'Nothing to change.' );
		}
		$left = 0;
		foreach ( $items as $id => $it ) {
			$left += isset( $said[ $id ] ) ? ( $said[ $id ] > 0 ? 1 : 0 ) : 1;
		}
		if ( 0 === $left ) {
			return self::err( 'ah_empty', 'At least one item must stay. To stop the whole order, cancel it.' );
		}
		// Going up: only as far as the free stock. The same item can be on
		// two lines, so all lines of a product are counted together.
		foreach ( $said as $id => $qty ) {
			$pid = (int) $items[ $id ]->get_product_id();
			if ( ! $pid || $qty <= (float) $items[ $id ]->get_quantity() + 0.001 ) {
				continue;
			}
			$want = 0;
			foreach ( $items as $other => $it ) {
				if ( (int) $it->get_product_id() === $pid ) {
					$want += isset( $said[ $other ] ) ? $said[ $other ] : (float) $it->get_quantity();
				}
			}
			$free = AH_Flow::free_stock( $pid );
			if ( $want > $free + 0.001 ) {
				return self::err( 'ah_no_stock', sprintf( '%s: only %s in stock.', $items[ $id ]->get_name(), AH_Stock::qty_text( $free ) ), 409 );
			}
		}

		$changes = array();
		$short   = false; // something is given less than before
		foreach ( $said as $id => $qty ) {
			$it  = $items[ $id ];
			$was = (float) $it->get_quantity();
			if ( abs( $qty - $was ) < 0.001 ) {
				continue;
			}
			list( $asked, $asked_sum ) = AH_Shape::asked( $it );
			// The price of one. An item taken off (0) still knows it from
			// what was ordered, so it can come back at the same price.
			$each = $was > 0 ? (float) $it->get_total() / $was : ( $asked > 0 ? $asked_sum / $asked : 0 );
			// Less than the customer first ordered: the gap is "not given".
			// More: the customer now orders that many, so the lines on the
			// invoice still add up to the total. The first order is kept, so
			// 2 raised to 11 by mistake and put to 3 is 3, not 8 missing.
			$first = $it->get_meta( '_ah_qty_first' );
			if ( '' === (string) $first ) {
				$first = $asked;
				$it->update_meta_data( '_ah_qty_first', $first );
			}
			$asked     = max( (float) $first, $qty );
			$asked_sum = round( $each * $asked );
			$it->update_meta_data( '_ah_qty_ordered', $asked );
			$it->update_meta_data( '_ah_total_ordered', $asked_sum );
			$it->update_meta_data( '_ah_qty_not_given', round( $asked - $qty, 2 ) );
			$short = $short || $qty < $was;
			if ( $qty <= 0 ) {
				// The whole item is taken off: say it plainly, "cancelled".
				$changes[] = sprintf( '%s cancelled (ordered %s)', $it->get_name(), AH_Stock::qty_text( $was ) );
			} else {
				$changes[] = sprintf( '%s %s → %s', $it->get_name(), AH_Stock::qty_text( $was ), AH_Stock::qty_text( $qty ) );
			}
			$it->set_quantity( $qty );
			$it->set_subtotal( round( $each * $qty ) );
			$it->set_total( round( $each * $qty ) );
			$it->save();
		}
		if ( ! $changes ) {
			return self::err( 'ah_nothing', 'Nothing changed.' );
		}
		$order->calculate_totals( false );
		// Kept on the order: the statement shows it as "Not given", so the
		// order still reads as the customer made it.
		// Counted again from the items each time: an item cut and then
		// given back leaves nothing behind.
		$cut  = 0;
		$cuts = array();
		foreach ( $items as $it ) {
			$gap = (float) $it->get_meta( '_ah_qty_not_given' );
			if ( $gap > 0 ) {
				list( , $asked_sum ) = AH_Shape::asked( $it );
				$cut   += (int) round( $asked_sum - (float) $it->get_total() );
				$cuts[] = AH_Stock::qty_text( $gap ) . ' ' . $it->get_name();
			}
		}
		$order->update_meta_data( '_ah_desk_cut', $cut );
		$order->update_meta_data( '_ah_desk_cut_what', implode( '; ', $cuts ) );
		// This Accounts credit note takes its number from the same running
		// sequence as the Store's, so the two can never share a number.
		if ( $cut > 0 && '' === (string) $order->get_meta( '_ah_desk_cut_cn' ) && class_exists( 'AH_Credit' ) ) {
			$order->update_meta_data( '_ah_desk_cut_cn', AH_Credit::next_cn() );
		}
		// "Not enough stock" only when something is given less; going up is
		// just a change.
		$note  = 'Changed by ' . $user->display_name . ( $short ? ' (not enough stock): ' : ': ' ) . implode( '; ', $changes );
		$order->add_order_note( $note );
		$order->save();
		AH_Flow::log_event( $order->get_id(), 'cashier', 'quantity_changed', null, null, $user->ID, implode( '; ', $changes ) );

		// The customer hears what changed and the new price.
		$text  = sprintf( '%s: order %s changed%s. %s. You now pay UGX %s.', AH_Sms::shop_name(), AH_Shape::order_no( $order ), $short ? ', not enough stock' : '', implode( '; ', $changes ), number_format( AH_Shape::money( $order->get_total() ) ) );
		$phone = $order->get_billing_phone();
		if ( $phone ) {
			AH_Sms::send( $phone, $text );
		}
		if ( class_exists( 'AH_Push' ) && $order->get_customer_id() ) {
			AH_Push::send( array( (int) $order->get_customer_id() ), 'Order changed', $text, array( 'kind' => 'order', 'orderId' => $order->get_id() ) );
		}
		return array( 'order' => AH_Shape::order( $order, true ), 'changes' => $changes );
	}

	/** Body: { ecn: <the right number> } */
	public static function correct_ecn( $req ) {
		return self::wrap( AH_Flow::correct_ecn( (int) $req['id'], (string) $req->get_param( 'ecn' ), AH_Auth::current()->ID ), 'order' );
	}

	public static function take_payment( $req ) {
		$user = AH_Auth::current();

		// The screenshot arrives in the same request as the payment, so
		// there is never a picture with no payment or a payment that lost
		// its picture on the way.
		$proof = '';
		$files = $req->get_file_params();
		if ( ! empty( $files['proof'] ) && UPLOAD_ERR_NO_FILE !== (int) $files['proof']['error'] ) {
			$proof = AH_Proofs::store( $files['proof'] );
			if ( is_wp_error( $proof ) ) {
				return $proof;
			}
		}

		$result = AH_Flow::receive_payment(
			(int) $req['id'],
			array(
				'method'          => $req->get_param( 'method' ),
				'amount_paid'     => $req->get_param( 'amountPaid' ),
				'transaction_ref' => $req->get_param( 'transactionRef' ),
				'proof_file'      => $proof,
				'override'        => (string) $req->get_param( 'creditOverride' ),
				'paid_now'        => (int) $req->get_param( 'paidNow' ),
				'paid_method'     => (string) $req->get_param( 'paidMethod' ),
				'paid_ref'        => (string) $req->get_param( 'paidRef' ),
				'ecn'             => (string) $req->get_param( 'ecn' ),
			),
			$user->ID
		);

		// Refused — a duplicate reference, a short payment — so the
		// picture belongs to nothing and is not kept.
		if ( is_wp_error( $result ) && $proof ) {
			AH_Proofs::discard( $proof );
		}

		return self::wrap( $result, 'order' );
	}

	public static function verify( $req ) {
		$user    = AH_Auth::current();
		$approve = filter_var( $req->get_param( 'approve' ), FILTER_VALIDATE_BOOLEAN );
		return self::wrap(
			AH_Flow::verify_payment( (int) $req['id'], $approve, $req->get_param( 'remarks' ), $user->ID ),
			'order'
		);
	}

	public static function store_lookup( $req ) {
		$raw = strtoupper( trim( (string) $req->get_param( 'no' ) ) );
		$id  = (int) preg_replace( '/\D/', '', $raw );
		$order = $id ? wc_get_order( $id ) : null;
		if ( ! $order || ! in_array( $order->get_type(), array( 'shop_order' ), true ) ) {
			return self::err( 'ah_not_found', 'No order with that number. Check it against the receipt.', 404 );
		}
		$row    = AH_Shape::order( $order, true );
		$status = $row['status'];
		$say    = array(
			'pending_payment'  => 'Not paid yet. Send the customer to Accounts.',
			'paid'             => 'Accounts has not finished this order yet. Do not release.',
			'rejected'         => 'The payment was sent back. Do not release.',
			'payment_verified' => 'Paid and checked. Ready to deliver.',
			'released'         => 'Everything on this order has already been delivered.',
			'cancelled'        => 'This order was cancelled. Do not release.',
			'refunded'         => 'The money for this order was given back. Do not release.',
		);
		$row['canRelease'] = 'payment_verified' === $status;
		$row['advice']     = $say[ $status ] ?? '';
		foreach ( $row['items'] as &$it ) {
			$it['qty_to_deliver'] = max( 0, (float) $it['quantity'] - (float) $it['qty_released'] );
		}
		unset( $it );
		AH_Flow::log_event( $order->get_id(), 'store', 'looked_up', null, null, AH_Auth::current()->ID, 'Order opened at the store' );
		return array( 'order' => $row );
	}

	/**
	 * The store gives out goods: a photo of them loaded on the truck is
	 * required, and a comment is optional ("2 damaged", "1 out of stock").
	 */
	public static function release( $req ) {
		$user  = AH_Auth::current();
		$files = $req->get_file_params();
		if ( empty( $files['photo'] ) || UPLOAD_ERR_NO_FILE === (int) $files['photo']['error'] ) {
			return self::err( 'ah_photo_needed', 'Take a photo of the goods on the truck first.', 400 );
		}
		$photo = AH_Proofs::store( $files['photo'] );
		if ( is_wp_error( $photo ) ) {
			return $photo;
		}
		// Sent as a form with the photo, so the lines may come as text.
		$lines = $req->get_param( 'lines' );
		if ( is_string( $lines ) ) {
			$lines = json_decode( $lines, true );
		}
		$result = AH_Flow::release_order(
			(int) $req['id'],
			array(
				'collected_by'    => $req->get_param( 'collectedBy' ),
				'delivery_status' => $req->get_param( 'deliveryStatus' ),
				// { itemId: qty } for a part delivery; absent means all of it.
				'lines'           => is_array( $lines ) && $lines ? $lines : null,
				'comment'         => (string) $req->get_param( 'comment' ),
				'photo'           => $photo,
			),
			$user->ID
		);
		if ( is_wp_error( $result ) ) {
			AH_Proofs::discard( $photo );
		}
		return self::wrap( $result, 'order' );
	}

	/** The store says it has the order and is getting it ready. */
	public static function store_received( $req ) {
		$user  = AH_Auth::current();
		$order = wc_get_order( (int) $req['id'] );
		if ( ! $order ) {
			return self::err( 'ah_not_found', 'Order not found', 404 );
		}
		if ( 'payment_verified' !== AH_Statuses::to_api( $order->get_status() ) ) {
			return self::err( 'ah_wrong_stage', 'This order is not waiting at the store.', 409 );
		}
		if ( ! $order->get_meta( '_ah_store_received' ) ) {
			$order->update_meta_data( '_ah_store_received', array( 'at' => current_time( 'mysql' ), 'by' => $user->display_name ) );
			$order->save();
			AH_Flow::log_event( $order->get_id(), 'store', 'store_received', null, null, $user->ID, 'Received at the store' );
		}
		return array( 'order' => AH_Shape::order( $order, true ) );
	}

	/** One release's photo of the goods on the truck (?n=0 is the first). */
	public static function release_photo( $req ) {
		$order = wc_get_order( (int) $req['id'] );
		$list  = $order ? (array) $order->get_meta( '_ah_releases' ) : array();
		$n     = max( 0, (int) $req->get_param( 'n' ) );
		$name  = $list[ $n ]['photo'] ?? '';
		return AH_Proofs::serve_file( (string) $name );
	}

	public static function cash_book( $req ) {
		global $wpdb;
		$table = AH_Install::table( 'cash_book' );
		$date  = $req->get_param( 'date' ) ? sanitize_text_field( $req->get_param( 'date' ) ) : current_time( 'Y-m-d' );

		if ( 'POST' === $req->get_method() ) {
			$user = AH_Auth::current();
			// A line written by hand moves the drawer's figure. Only the
			// manager may, only for today, and never a minus amount:
			// money out for the shop goes through Expenses, which the
			// manager approves.
			if ( ! $user || 'manager' !== AH_Roles::desk_of( $user ) ) {
				return self::err( 'ah_manager_only', 'Only the manager can add a line here. For money out, use Expenses.', 403 );
			}
			$in  = (int) $req->get_param( 'cashIn' );
			$out = (int) $req->get_param( 'cashOut' );
			if ( $in < 0 || $out < 0 || ( $in > 0 ) === ( $out > 0 ) ) {
				return self::err( 'ah_bad_amount', 'Type money in or money out, more than 0.', 400 );
			}
			$date = current_time( 'Y-m-d' );
			$wpdb->insert(
				$table,
				array(
					'entry_date'  => $date,
					'details'     => sanitize_text_field( $req->get_param( 'details' ) ),
					'cash_in'     => $in,
					'cash_out'    => $out,
					'method'      => sanitize_text_field( (string) $req->get_param( 'method' ) ) ?: null,
					'recorded_by' => $user->ID,
					'created_at'  => current_time( 'mysql' ),
				)
			);
		}

		$rows = $wpdb->get_results(
			$wpdb->prepare( "SELECT * FROM {$table} WHERE entry_date = %s ORDER BY id ASC", $date ),
			ARRAY_A
		);

		$opening = (int) $wpdb->get_var(
			$wpdb->prepare( "SELECT COALESCE(SUM(cash_in - cash_out), 0) FROM {$table} WHERE entry_date < %s", $date )
		);

		$balance = $opening;
		foreach ( $rows as $i => $row ) {
			$balance                  += (int) $row['cash_in'] - (int) $row['cash_out'];
			$rows[ $i ]['cash_in']     = (int) $row['cash_in'];
			$rows[ $i ]['cash_out']    = (int) $row['cash_out'];
			$rows[ $i ]['balance']     = $balance;
		}

		return array(
			'date'    => $date,
			'opening' => $opening,
			'closing' => $balance,
			'entries' => $rows,
		);
	}

	public static function dashboard() {
		global $wpdb;
		$today = current_time( 'Y-m-d' );
		$pay   = AH_Install::table( 'payments' );

		$sales_today = (int) $wpdb->get_var(
			// What was sold, not the note handed over (change went back),
			// and never a payment Accounts sent back as wrong.
			$wpdb->prepare( "SELECT COALESCE(SUM(LEAST(amount_paid, amount_due)),0) FROM {$pay} WHERE verified <> -1 AND DATE(created_at) = %s", $today )
		);
		$orders_today = count(
			wc_get_orders(
				array(
					'limit'        => -1,
					'date_created' => '>=' . $today,
					'return'       => 'ids',
				)
			)
		);

		$by_method = array();
		foreach ( array( 'cash', 'mobile_money', 'bank', 'card' ) as $m ) {
			$by_method[ $m ] = (int) $wpdb->get_var(
				$wpdb->prepare(
					"SELECT COALESCE(SUM(LEAST(amount_paid, amount_due)),0) FROM {$pay} WHERE method = %s AND verified <> -1 AND DATE(created_at) = %s",
					$m,
					$today
				)
			);
		}

		// Counted, not loaded.
		//
		// This used to call queue_for() for each stage, which fetches up
		// to 500 orders AND shapes every one of them — several meta
		// reads apiece — so four integers cost up to two thousand
		// orders' worth of work. On a shop with a year of trading behind
		// it that is the dashboard timing out.
		$by_stage = array();
		foreach ( AH_Flow::stages() as $stage => $statuses ) {
			$total = 0;
			foreach ( $statuses as $status ) {
				$total += (int) wc_orders_count( substr( $status, 3 ) );
			}
			$by_stage[ $stage ] = $total;
		}

		$rows = $wpdb->get_results(
			"SELECT DATE(created_at) AS day,
			        COALESCE(SUM(LEAST(amount_paid, amount_due)),0) AS total,
			        COUNT(*) AS receipts
			   FROM {$pay}
			  WHERE created_at >= DATE_SUB(CURDATE(), INTERVAL 6 DAY) AND verified = 1
			  GROUP BY day ORDER BY day",
			ARRAY_A
		);

		// Days with no sales are still days. A chart of seven bars with
		// three of them missing reads as a quiet week rather than a
		// week with three quiet days, and the gaps shift the ones that
		// are there into the wrong place.
		$by_day = array();
		foreach ( $rows as $r ) {
			$by_day[ $r['day'] ] = array(
				'day'      => $r['day'],
				'total'    => (int) $r['total'],
				'receipts' => (int) $r['receipts'],
			);
		}

		$last7 = array();
		for ( $i = 6; $i >= 0; $i-- ) {
			$day     = gmdate( 'Y-m-d', strtotime( current_time( 'Y-m-d' ) . " -{$i} days" ) );
			$last7[] = isset( $by_day[ $day ] )
				? $by_day[ $day ]
				: array( 'day' => $day, 'total' => 0, 'receipts' => 0 );
		}

		// The same rule as Stock control's reorder list, so the dashboard
		// and that page never give two different numbers.
		$low = array();
		foreach ( AH_Ledger::items() as $i ) {
			if ( $i['reorder'] ) {
				$row = AH_Shape::product( $i['id'] );
				if ( $row ) {
					$low[] = $row;
				}
			}
		}

		return array(
			'salesToday'     => $sales_today,
			'ordersToday'    => $orders_today,
			'byMethod'       => $by_method,
			'byStage'        => $by_stage,
			'last7Days'      => $last7,
			'lowStock'       => $low,
			'pendingRefunds' => array(),
		);
	}

	/** Turn a WP_Error from the flow into the `{error: "..."}` clients expect. */
	private static function wrap( $result, $key ) {
		if ( is_wp_error( $result ) ) {
			return $result;
		}
		return array( $key => $result );
	}
}

/**
 * WordPress answers a WP_Error as {code, message, data}. Both clients
 * read `error`, so one is added alongside — nothing is taken away, so
 * anything else reading this API is unaffected.
 */
add_filter(
	'rest_post_dispatch',
	function ( $response, $server, $request ) {
		if ( 0 !== strpos( $request->get_route(), '/' . AH_Rest::NS ) ) {
			return $response;
		}
		$data = $response->get_data();
		if ( is_array( $data ) && isset( $data['message'] ) && isset( $data['code'] ) && ! isset( $data['error'] ) ) {
			$data['error'] = $data['message'];
			$response->set_data( $data );
		}
		return $response;
	},
	10,
	3
);
