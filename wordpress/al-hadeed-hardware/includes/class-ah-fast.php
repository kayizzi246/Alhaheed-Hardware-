<?php
/**
 * Two questions answered before the rest of the website loads.
 *
 * 1. "May I ask?" The panel is on another address than this site, so the
 *    browser sends a small OPTIONS question before every request. It used
 *    to load all of WordPress and WooCommerce to answer yes: one to three
 *    seconds, before the real request had even started.
 * 2. "Did anything happen?" (/pulse) Every open screen asks this every
 *    four seconds. It is one number from one table.
 *
 * This runs when the plugin file is read, before WooCommerce, so both are
 * answered at once and the server has that much less to do for everyone.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Fast {

	/** Who may call the API from another address. Also used by AH_Rest. */
	public static function cors_headers() {
		$allowed = array_filter( array_map( 'trim', explode( ',', (string) AH_Sms::option( 'cors_origins', '*' ) ) ) );
		$origin  = isset( $_SERVER['HTTP_ORIGIN'] ) ? esc_url_raw( $_SERVER['HTTP_ORIGIN'] ) : '';

		if ( in_array( '*', $allowed, true ) ) {
			header( 'Access-Control-Allow-Origin: ' . ( $origin ? $origin : '*' ) );
		} elseif ( $origin && in_array( $origin, $allowed, true ) ) {
			header( 'Access-Control-Allow-Origin: ' . $origin );
		}
		header( 'Access-Control-Allow-Methods: GET, POST, PATCH, DELETE, OPTIONS' );
		header( 'Access-Control-Allow-Headers: Authorization, Content-Type' );
		// The browser remembers the yes for two hours.
		header( 'Access-Control-Max-Age: 7200' );
		header( 'Vary: Origin' );
	}

	public static function run() {
		if ( 'cli' === PHP_SAPI || empty( $_SERVER['REQUEST_URI'] ) || empty( $_SERVER['REQUEST_METHOD'] ) ) {
			return;
		}
		// Our own addresses only. Anything written another way takes the
		// ordinary road and gets the same answer.
		$path = (string) strtok( $_SERVER['REQUEST_URI'], '?' );
		if ( ! preg_match( '#^/(?:api|wp-json/alhadeed/v1)/(.+?)/?$#', $path, $m ) ) {
			return;
		}

		if ( 'OPTIONS' === $_SERVER['REQUEST_METHOD'] && ! empty( $_SERVER['HTTP_ACCESS_CONTROL_REQUEST_METHOD'] ) ) {
			self::cors_headers();
			http_response_code( 204 );
			exit;
		}

		if ( 'GET' === $_SERVER['REQUEST_METHOD'] && 'pulse' === $m[1] ) {
			global $wpdb;
			$quiet = $wpdb->suppress_errors( true );
			$at    = $wpdb->get_var( 'SELECT COALESCE(MAX(id),0) FROM ' . AH_Install::table( 'events' ) );
			$wpdb->suppress_errors( $quiet );
			if ( null === $at ) {
				return; // no table yet: let the ordinary road say what is wrong
			}
			self::cors_headers();
			header( 'Content-Type: application/json; charset=UTF-8' );
			header( 'Cache-Control: no-store' );
			echo '{"at":' . (int) $at . '}';
			exit;
		}
	}
}
