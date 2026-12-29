<?php
/**
 * "A new app is ready": the manager types the new version once it is in
 * the Play Store, and phones with an older app are asked to update.
 *
 * Two ways: a note they can close ("Later"), or a screen that stays until
 * they update. The same settings are on the WordPress settings page.
 */

defined( 'ABSPATH' ) || exit;

class AH_App_Update {

	const NONE = '1.0.0'; // every app is let in

	public static function routes() {
		// Anyone may ask: the app checks this before anything else.
		register_rest_route( AH_Rest::NS, '/app/version', array(
			'methods'             => WP_REST_Server::READABLE,
			'permission_callback' => '__return_true',
			'callback'            => array( __CLASS__, 'info' ),
		) );
		register_rest_route( AH_Rest::NS, '/manager/app-update', array(
			array(
				'methods'             => WP_REST_Server::READABLE,
				'permission_callback' => AH_Rest::desk( array( 'manager' ) ),
				'callback'            => array( __CLASS__, 'info' ),
			),
			array(
				'methods'             => WP_REST_Server::CREATABLE,
				'permission_callback' => AH_Rest::desk( array( 'manager' ) ),
				'callback'            => array( __CLASS__, 'save' ),
			),
		) );
	}

	/** What the app reads. `min`: older ones stop. `latest`: older ones get a note. */
	public static function info() {
		return array(
			'min'    => self::clean( AH_Settings::get( 'app_min_version' ) ) ?: self::NONE,
			'latest' => self::clean( AH_Settings::get( 'app_latest_version' ) ),
			'url'    => (string) AH_Settings::get( 'app_update_url' ),
			'news'   => (string) AH_Settings::get( 'app_update_news' ),
		);
	}

	/** "1.2" or "1.2.0"; anything else is ''. */
	public static function clean( $v ) {
		$v = trim( (string) $v );
		return preg_match( '/^\d{1,4}(\.\d{1,4}){0,2}$/', $v ) ? $v : '';
	}

	/** Body: { version, url, news, must } or { off: true }. */
	public static function save( $req ) {
		$all = get_option( AH_Settings::OPTION, array() );
		$all = is_array( $all ) ? $all : array();

		if ( $req->get_param( 'off' ) ) {
			// Nobody is asked any more; the link stays for the next time.
			$all['app_latest_version'] = '';
			$all['app_min_version']    = self::NONE;
			$all['app_update_news']    = '';
			update_option( AH_Settings::OPTION, $all );
			return self::info();
		}

		$version = self::clean( $req->get_param( 'version' ) );
		if ( '' === $version ) {
			return new WP_Error( 'ah_version', 'Type the version like 1.2.0.', array( 'status' => 400 ) );
		}
		$url = esc_url_raw( trim( (string) $req->get_param( 'url' ) ), array( 'https' ) );
		if ( 'play.google.com' !== wp_parse_url( $url, PHP_URL_HOST ) ) {
			return new WP_Error( 'ah_link', 'Paste the Play Store link. It starts with https://play.google.com', array( 'status' => 400 ) );
		}

		$all['app_latest_version'] = $version;
		$all['app_update_url']     = $url;
		$all['app_update_news']    = mb_substr( sanitize_text_field( (string) $req->get_param( 'news' ) ), 0, 120 );
		$min                       = self::info()['min'];
		if ( $req->get_param( 'must' ) ) {
			$all['app_min_version'] = $version;
		} elseif ( version_compare( $min, $version, '>=' ) ) {
			// It was a must for this one, and now it can wait.
			$all['app_min_version'] = self::NONE;
		}
		update_option( AH_Settings::OPTION, $all );
		return self::info();
	}
}
