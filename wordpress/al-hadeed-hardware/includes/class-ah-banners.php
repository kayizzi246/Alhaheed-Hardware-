<?php
/**
 * Offers: the sliding pictures on top of the shop in the app.
 *
 * The manager adds a picture with a few words (an offer, new stock) and,
 * if they like, the product it is about: a tap in the app then opens
 * that product. At most 8; the newest first. Kept in one option, no
 * table needed.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Banners {

	const OPTION = 'ah_banners';
	const MOST   = 8;

	public static function routes() {
		$ns      = AH_Rest::NS;
		$manager = AH_Rest::desk( array( 'manager' ) );
		// The app shows them to everybody, signed in or not.
		register_rest_route( $ns, '/banners', array( 'methods' => WP_REST_Server::READABLE, 'permission_callback' => '__return_true', 'callback' => array( __CLASS__, 'index' ) ) );
		register_rest_route( $ns, '/manager/banners', array( 'methods' => WP_REST_Server::READABLE, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'index' ) ) );
		register_rest_route( $ns, '/manager/banners', array( 'methods' => WP_REST_Server::CREATABLE, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'add' ) ) );
		register_rest_route( $ns, '/manager/banners/(?P<id>\d+)/delete', array( 'methods' => WP_REST_Server::CREATABLE, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'remove' ) ) );
	}

	private static function all() {
		$rows = get_option( self::OPTION, array() );
		return is_array( $rows ) ? array_values( $rows ) : array();
	}

	/** What the app and the panel see. */
	private static function shape( $b ) {
		$url = wp_get_attachment_url( (int) $b['image'] );
		if ( ! $url ) {
			return null;
		}
		$pid  = (int) ( $b['product'] ?? 0 );
		$prod = $pid ? wc_get_product( $pid ) : null;
		return array(
			'id'          => (int) $b['id'],
			'image'       => $url,
			'title'       => (string) ( $b['title'] ?? '' ),
			'line'        => (string) ( $b['line'] ?? '' ),
			'productId'   => $prod ? $pid : null,
			'productName' => $prod ? $prod->get_name() : null,
		);
	}

	public static function index() {
		return array( 'banners' => array_values( array_filter( array_map( array( __CLASS__, 'shape' ), self::all() ) ) ) );
	}

	public static function add( $req ) {
		$rows = self::all();
		if ( count( $rows ) >= self::MOST ) {
			return new WP_Error( 'ah_too_many', 'There are ' . self::MOST . ' offers already. Remove one first.', array( 'status' => 400 ) );
		}
		$title = mb_substr( trim( sanitize_text_field( (string) $req->get_param( 'title' ) ) ), 0, 40 );
		$line  = mb_substr( trim( sanitize_text_field( (string) $req->get_param( 'line' ) ) ), 0, 70 );
		$pid   = (int) $req->get_param( 'productId' );
		if ( $pid && ! wc_get_product( $pid ) ) {
			$pid = 0;
		}
		$image = AH_Catalogue::save_picture( $req, $title ? $title : 'Offer' );
		if ( is_wp_error( $image ) ) {
			return $image;
		}
		$id = 1 + array_reduce( $rows, function ( $m, $b ) { return max( $m, (int) $b['id'] ); }, 0 );
		array_unshift( $rows, array(
			'id'      => $id,
			'image'   => (int) $image,
			'title'   => $title,
			'line'    => $line,
			'product' => $pid,
		) );
		update_option( self::OPTION, $rows, false );
		$user = AH_Auth::current();
		AH_Flow::log_event( 0, 'manager', 'offer_added', null, null, $user ? $user->ID : null, $title ? $title : 'Picture' );
		return self::index();
	}

	public static function remove( $req ) {
		$id   = (int) $req['id'];
		$gone = null;
		$rows = array();
		foreach ( self::all() as $b ) {
			if ( (int) $b['id'] === $id ) {
				$gone = $b;
			} else {
				$rows[] = $b;
			}
		}
		if ( ! $gone ) {
			return new WP_Error( 'ah_not_found', 'That offer is gone already.', array( 'status' => 404 ) );
		}
		update_option( self::OPTION, $rows, false );
		// The picture is not used anywhere else: free the space.
		wp_delete_attachment( (int) $gone['image'], true );
		$user = AH_Auth::current();
		AH_Flow::log_event( 0, 'manager', 'offer_removed', null, null, $user ? $user->ID : null, $gone['title'] ? $gone['title'] : 'Picture' );
		return self::index();
	}
}
