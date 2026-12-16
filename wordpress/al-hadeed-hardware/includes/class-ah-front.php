<?php
/**
 * Hides the website.
 *
 * This WordPress is only the engine behind the app and the panel. Nobody
 * should find a blog or a shop page by opening its address, so every
 * public page answers "404" with nothing in it, and the browser shows its
 * own "page can't be found".
 *
 * What still works, because the app, the panel and the owner need it:
 *   /api/... and /wp-json/alhadeed/v1/...   the app and the panel
 *   /wp-content/uploads/...                 product pictures
 *   /wp-login.php and /wp-admin             signing in to WordPress
 *
 * Al Hadeed settings → Security → "Hide the website" turns it off.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Front {

	public static function init() {
		if ( 'yes' !== AH_Settings::get( 'hide_site' ) ) {
			return;
		}
		// First of all: before WordPress redirects /login and /admin, or
		// adds headers that say what is running here.
		add_action( 'template_redirect', array( __CLASS__, 'nothing_here' ), 0 );
		add_filter( 'rest_pre_dispatch', array( __CLASS__, 'own_api_only' ), 0, 3 );

		// WooCommerce sends "Lost your password?" to a page of the website,
		// which is hidden now. WordPress's own page does the job.
		add_action( 'init', function () {
			remove_filter( 'lostpassword_url', 'wc_lostpassword_url', 10 );
		} );
	}

	/** No page, for anybody. The API has already answered before this runs. */
	public static function nothing_here() {
		nocache_headers();
		status_header( 404 );
		header( 'X-Robots-Tag: noindex, nofollow' );
		exit;
	}

	/**
	 * WordPress's own API lists posts and the names of users to anyone who
	 * asks. Without signing in, only our part of it answers.
	 */
	public static function own_api_only( $result, $server, $request ) {
		$route = $request->get_route();
		if ( is_user_logged_in() || 0 === strpos( $route, '/' . AH_Rest::NS . '/' ) ) {
			return $result;
		}
		return new WP_Error( 'ah_not_found', 'Not found', array( 'status' => 404 ) );
	}
}
