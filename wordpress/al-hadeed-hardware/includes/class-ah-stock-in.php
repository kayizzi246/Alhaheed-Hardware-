<?php
/**
 * Stock in: how new stock gets onto the shelf.
 *
 *   1. The manager lists the goods: how many, the buying price and the
 *      selling price of each, who supplied it, and remarks. Sent to the
 *      store.
 *   2. The store counts what really came. Less than the list: they say
 *      so ("less by 3") before they approve. They can put remarks on any
 *      item ("damaged"). The store never sees money.
 *   3. Accounts types the EFRIS number, the invoice number from Venus and
 *      remarks, and approves.
 *   4. Only then does the stock go up, with the new prices.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Stock_In {

	private static function t() {
		return AH_Install::table( 'stock_in' );
	}

	private static function err( $code, $msg, $status = 400 ) {
		return new WP_Error( $code, $msg, array( 'status' => $status ) );
	}

	public static function routes() {
		$ns       = AH_Rest::NS;
		$get      = WP_REST_Server::READABLE;
		$post     = WP_REST_Server::CREATABLE;
		$manager  = AH_Rest::desk( array( 'manager' ) );
		$store    = AH_Rest::desk( array( 'store', 'manager' ) );
		$accounts = AH_Rest::desk( array( 'accounts', 'cashier', 'manager' ) );

		register_rest_route( $ns, '/manager/stock-in', array(
			array( 'methods' => $get, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'index' ) ),
			array( 'methods' => $post, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'create' ) ),
		) );
		register_rest_route( $ns, '/manager/stock-in/products', array( 'methods' => $get, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'products' ) ) );
		register_rest_route( $ns, '/manager/stock-in/(?P<id>\d+)/cancel', array( 'methods' => $post, 'permission_callback' => $manager, 'callback' => array( __CLASS__, 'cancel' ) ) );
		register_rest_route( $ns, '/store/stock-in', array( 'methods' => $get, 'permission_callback' => $store, 'callback' => array( __CLASS__, 'for_store' ) ) );
		register_rest_route( $ns, '/store/stock-in/(?P<id>\d+)/approve', array( 'methods' => $post, 'permission_callback' => $store, 'callback' => array( __CLASS__, 'store_approve' ) ) );
		register_rest_route( $ns, '/accounts/stock-in', array( 'methods' => $get, 'permission_callback' => $accounts, 'callback' => array( __CLASS__, 'for_accounts' ) ) );
		register_rest_route( $ns, '/accounts/stock-in/(?P<id>\d+)/approve', array( 'methods' => $post, 'permission_callback' => $accounts, 'callback' => array( __CLASS__, 'accounts_approve' ) ) );
		register_rest_route( $ns, '/accounts/stock-in/(?P<id>\d+)/invoice', array( 'methods' => $post, 'permission_callback' => $accounts, 'callback' => array( __CLASS__, 'correct_invoice' ) ) );
	}

	/** SI-00012 */
	public static function number( $id ) {
		return 'SI-' . str_pad( (string) (int) $id, 5, '0', STR_PAD_LEFT );
	}

	private static function row( $id ) {
		global $wpdb;
		return $wpdb->get_row( $wpdb->prepare( 'SELECT * FROM ' . self::t() . ' WHERE id = %d', (int) $id ), ARRAY_A );
	}

	private static function words( $v, $most ) {
		return mb_substr( trim( sanitize_text_field( (string) $v ) ), 0, $most );
	}

	private static function items_of( $r ) {
		$items = json_decode( (string) $r['items'], true );
		return is_array( $items ) ? $items : array();
	}

	/** The list as the screens read it. The store gets no money on it. */
	private static function shape( $r, $money = true ) {
		$items = array();
		$cost  = 0;
		foreach ( self::items_of( $r ) as $l ) {
			$got  = isset( $l['received'] ) ? (float) $l['received'] : null;
			$line = array(
				'productId' => (int) $l['productId'],
				'name'      => (string) $l['name'],
				'code'      => (string) ( $l['code'] ?? '' ),
				'unit'      => (string) ( $l['unit'] ?? 'pc' ),
				'have'      => (float) ( $l['have'] ?? 0 ),
				'qty'       => (float) $l['qty'],
				'received'  => $got,
				// What the store said: "Less by 3", and why.
				'less'      => null !== $got ? max( 0, round( (float) $l['qty'] - $got, 2 ) ) : 0,
				'note'      => (string) ( $l['note'] ?? '' ),
				'supplier'  => (string) ( $l['supplier'] ?? '' ),
				// What the manager said about it.
				'remark'    => (string) ( $l['remark'] ?? '' ),
			);
			if ( $money ) {
				$line['cost']  = (int) $l['cost'];
				$line['price'] = (int) $l['price'];
				$line['total'] = (int) round( (int) $l['cost'] * ( null !== $got ? $got : (float) $l['qty'] ) );
				$cost         += $line['total'];
			}
			$items[] = $line;
		}
		$out = array(
			'id'          => (int) $r['id'],
			'number'      => self::number( $r['id'] ),
			'status'      => $r['status'],
			'statusLabel' => array(
				'store'     => 'At the store',
				'accounts'  => 'At Accounts',
				'done'      => 'Stock added',
				'cancelled' => 'Cancelled',
			)[ $r['status'] ] ?? $r['status'],
			'items'       => $items,
			'count'       => count( $items ),
			'note'        => (string) $r['note'],
			'by'          => (string) $r['created_name'],
			'createdAt'   => $r['created_at'],
			'storeBy'     => (string) $r['store_name'],
			'storeAt'     => $r['store_at'],
			'storeNote'   => (string) $r['store_note'],
			'accountsBy'  => (string) $r['accounts_name'],
			'accountsAt'  => $r['accounts_at'],
			'invoice'     => (string) $r['invoice'],
			'efris'       => (string) ( $r['efris'] ?? '' ),
			'accountsNote' => (string) ( $r['accounts_note'] ?? '' ),
		);
		if ( $money ) {
			$out['total'] = $cost;
		}
		return $out;
	}

	private static function list_where( $where, $money = true, $limit = 100 ) {
		global $wpdb;
		$rows = (array) $wpdb->get_results( 'SELECT * FROM ' . self::t() . " WHERE {$where} ORDER BY id DESC LIMIT " . (int) $limit, ARRAY_A );
		return array_map( function ( $r ) use ( $money ) {
			return self::shape( $r, $money );
		}, $rows );
	}

	// -----------------------------------------------------------------
	// Manager
	// -----------------------------------------------------------------

	public static function index() {
		return array( 'lists' => self::list_where( '1=1', true, 60 ) );
	}

	/** Every item, small: what the "Add stock" search needs. */
	public static function products() {
		$held = AH_Ledger::reserved();
		$out  = array();
		foreach ( AH_Ledger::items() as $p ) {
			$out[] = array(
				'id'       => $p['id'],
				'name'     => $p['name'],
				'code'     => $p['code'],
				'category' => $p['category'],
				'unit'     => $p['unit'],
				'have'     => max( 0, round( (float) $p['book'] - (float) ( $held[ $p['id'] ] ?? 0 ), 2 ) ),
				'cost'     => (int) $p['cost'],
				'price'    => (int) $p['price'],
				'supplier' => (string) get_post_meta( $p['id'], '_ah_supplier', true ),
			);
		}
		usort( $out, function ( $a, $b ) {
			return strcasecmp( $a['name'], $b['name'] );
		} );
		return array( 'products' => $out );
	}

	public static function create( $req ) {
		global $wpdb;
		$me    = AH_Auth::current();
		$items = array();
		$seen  = array();
		foreach ( (array) $req->get_param( 'items' ) as $l ) {
			$id    = (int) ( $l['productId'] ?? 0 );
			$qty   = round( (float) ( $l['qty'] ?? 0 ), 2 );
			$cost  = (int) ( $l['cost'] ?? 0 );
			$price = (int) ( $l['price'] ?? 0 );
			$p     = $id ? wc_get_product( $id ) : null;
			if ( ! $p ) {
				return self::err( 'ah_bad_product', 'An item on the list is not in the shop' );
			}
			if ( isset( $seen[ $id ] ) ) {
				return self::err( 'ah_twice', sprintf( '%s is on the list twice', $p->get_name() ) );
			}
			if ( $qty <= 0 ) {
				return self::err( 'ah_bad_qty', sprintf( 'How many %s came in?', $p->get_name() ) );
			}
			if ( $cost <= 0 ) {
				return self::err( 'ah_no_cost', sprintf( 'Type the buying price of %s', $p->get_name() ) );
			}
			if ( $price <= 0 ) {
				return self::err( 'ah_no_price', sprintf( 'Type the selling price of %s', $p->get_name() ) );
			}
			$seen[ $id ] = true;
			$items[]     = array(
				'productId' => $id,
				'name'      => $p->get_name(),
				'code'      => $p->get_sku(),
				'unit'      => (string) ( get_post_meta( $id, '_ah_unit', true ) ?: 'pc' ),
				'have'      => (float) AH_Ledger::book( $id ),
				'qty'       => $qty,
				'cost'      => $cost,
				'price'     => $price,
				'supplier'  => self::words( $l['supplier'] ?? '', 120 ),
				'remark'    => self::words( $l['remark'] ?? '', 200 ),
			);
		}
		if ( ! $items ) {
			return self::err( 'ah_empty', 'Add at least one item' );
		}
		$note = mb_substr( trim( sanitize_textarea_field( (string) $req->get_param( 'note' ) ) ), 0, 500 );
		$wpdb->insert( self::t(), array(
			'status'       => 'store',
			'items'        => wp_json_encode( $items ),
			'note'         => $note,
			'created_by'   => $me->ID,
			'created_name' => $me->display_name,
			'created_at'   => current_time( 'mysql' ),
		) );
		$id = (int) $wpdb->insert_id;
		if ( ! $id ) {
			return self::err( 'ah_not_saved', 'The list was not saved. Try again.', 500 );
		}
		$no = self::number( $id );
		AH_Flow::log_event( 0, 'store', 'stock_in_sent', null, null, $me->ID, sprintf( '%s · %d %s', $no, count( $items ), 1 === count( $items ) ? 'item' : 'items' ) );
		if ( class_exists( 'AH_Push' ) ) {
			AH_Push::send( AH_Push::desk( 'store' ), 'Approve stock', sprintf( '%s: %d %s came in. Count them, then approve.', $no, count( $items ), 1 === count( $items ) ? 'item' : 'items' ), array( 'kind' => 'stock_in', 'id' => $id ) );
		}
		return array( 'list' => self::shape( self::row( $id ) ) );
	}

	public static function cancel( $req ) {
		global $wpdb;
		$r = self::row( (int) $req['id'] );
		if ( ! $r ) {
			return self::err( 'ah_not_found', 'That list was not found', 404 );
		}
		if ( ! in_array( $r['status'], array( 'store', 'accounts' ), true ) ) {
			return self::err( 'ah_done', 'This list is finished. It cannot be cancelled.', 409 );
		}
		$me = AH_Auth::current();
		$wpdb->update( self::t(), array( 'status' => 'cancelled' ), array( 'id' => (int) $r['id'] ) );
		AH_Flow::log_event( 0, 'manager', 'stock_in_cancelled', null, null, $me->ID, self::number( $r['id'] ) );
		return array( 'list' => self::shape( self::row( (int) $r['id'] ) ) );
	}

	// -----------------------------------------------------------------
	// Store: count it
	// -----------------------------------------------------------------

	public static function for_store() {
		return array( 'lists' => self::list_where( "status = 'store'", false ) );
	}

	public static function store_approve( $req ) {
		global $wpdb;
		$r = self::row( (int) $req['id'] );
		if ( ! $r ) {
			return self::err( 'ah_not_found', 'That list was not found', 404 );
		}
		if ( 'store' !== $r['status'] ) {
			return self::err( 'ah_moved', 'This list is already approved.', 409 );
		}
		$said = array();
		foreach ( (array) $req->get_param( 'items' ) as $l ) {
			$said[ (int) ( $l['productId'] ?? 0 ) ] = $l;
		}
		$items = self::items_of( $r );
		$less  = array();
		foreach ( $items as &$l ) {
			$s   = $said[ (int) $l['productId'] ] ?? null;
			$got = null !== $s && isset( $s['received'] ) && '' !== (string) $s['received'] ? round( (float) $s['received'], 2 ) : (float) $l['qty'];
			if ( $got < 0 ) {
				return self::err( 'ah_bad_qty', sprintf( 'How many %s came?', $l['name'] ) );
			}
			if ( $got > (float) $l['qty'] + 0.001 ) {
				return self::err( 'ah_too_many', sprintf( '%s: the list says %s. More than that, ask the manager.', $l['name'], AH_Stock::qty_text( $l['qty'] ) ) );
			}
			$note        = self::words( $s['note'] ?? '', 200 );
			$short       = round( (float) $l['qty'] - $got, 2 );
			if ( $short > 0 && 'less' === strtolower( $note ) ) {
				$note = ''; // "Less by 3" says it already.
			}
			$l['received'] = $got;
			$l['note']   = $short > 0 ? trim( 'Less by ' . AH_Stock::qty_text( $short ) . ( $note ? '. ' . $note : '' ) ) : $note;
			if ( '' !== $l['note'] ) {
				$less[] = $l['name'] . ': ' . $l['note'];
			}
		}
		unset( $l );
		$me = AH_Auth::current();
		$wpdb->update( self::t(), array(
			'status'     => 'accounts',
			'items'      => wp_json_encode( $items ),
			'store_by'   => $me->ID,
			'store_name' => $me->display_name,
			'store_at'   => current_time( 'mysql' ),
			'store_note' => mb_substr( trim( sanitize_textarea_field( (string) $req->get_param( 'note' ) ) ), 0, 500 ),
		), array( 'id' => (int) $r['id'] ) );
		$no   = self::number( $r['id'] );
		$what = $less ? implode( '; ', $less ) : 'All came';
		AH_Flow::log_event( 0, 'store', 'stock_in_store', null, null, $me->ID, $no . ' · ' . $what );
		if ( class_exists( 'AH_Push' ) ) {
			AH_Push::send( AH_Push::desk( 'accounts' ), 'Approve stock', sprintf( '%s: the store counted it. Type the EFRIS number and the Venus invoice, then approve.', $no ), array( 'kind' => 'stock_in', 'id' => (int) $r['id'] ) );
		}
		return array( 'list' => self::shape( self::row( (int) $r['id'] ), false ) );
	}

	// -----------------------------------------------------------------
	// Accounts: the invoice, then the stock goes up
	// -----------------------------------------------------------------

	public static function for_accounts() {
		return array(
			'lists' => self::list_where( "status = 'accounts'" ),
			// Approved ones, newest first: their invoice can be corrected.
			'done'  => self::list_where( "status = 'done'", true, 30 ),
		);
	}

	/** An invoice number as it is kept: no spaces, capital letters. */
	private static function clean_invoice( $invoice ) {
		return strtoupper( preg_replace( '/\s+/', '', sanitize_text_field( (string) $invoice ) ) );
	}

	/** One invoice belongs to one stock list. @return WP_Error|null */
	private static function invoice_used( $invoice, $id ) {
		global $wpdb;
		$used = $wpdb->get_var( $wpdb->prepare( 'SELECT id FROM ' . self::t() . " WHERE invoice = %s AND id <> %d AND status = 'done' LIMIT 1", $invoice, (int) $id ) );
		return $used ? self::err( 'ah_invoice_used', sprintf( 'Invoice %s is already on %s. Check the number in Venus.', $invoice, self::number( $used ) ), 409 ) : null;
	}

	/**
	 * The invoice was typed wrong: put the right one. Only the number
	 * changes, on the list and on its lines in the stock book; the stock
	 * and the prices stay. History keeps the old number.
	 */
	public static function correct_invoice( $req ) {
		global $wpdb;
		$r = self::row( (int) $req['id'] );
		if ( ! $r ) {
			return self::err( 'ah_not_found', 'That list was not found', 404 );
		}
		if ( 'done' !== $r['status'] ) {
			return self::err( 'ah_not_approved', 'This stock is not approved yet. Type the invoice when you approve it.', 409 );
		}
		$invoice = self::clean_invoice( $req->get_param( 'invoice' ) );
		if ( strlen( $invoice ) < 2 || strlen( $invoice ) > 64 ) {
			return self::err( 'ah_no_invoice', 'Type the right invoice number from Venus.' );
		}
		$old = (string) $r['invoice'];
		// The EFRIS number can be put right here too.
		$old_efris = (string) ( $r['efris'] ?? '' );
		$efris     = $req->has_param( 'efris' ) ? self::clean_invoice( $req->get_param( 'efris' ) ) : $old_efris;
		if ( $efris !== $old_efris && ( strlen( $efris ) < 3 || strlen( $efris ) > 64 ) ) {
			return self::err( 'ah_no_efris', 'Type the right EFRIS number.' );
		}
		if ( $invoice === $old && $efris === $old_efris ) {
			return self::err( 'ah_nothing', 'That is the number it has now.' );
		}
		$used = self::invoice_used( $invoice, $r['id'] );
		if ( $used ) {
			return $used;
		}
		if ( false === $wpdb->update( self::t(), array( 'invoice' => $invoice, 'efris' => $efris ), array( 'id' => (int) $r['id'] ) ) ) {
			return self::err( 'ah_not_saved', 'The number was not saved. Try again.', 500 );
		}
		$no = self::number( $r['id'] );
		$wpdb->update( AH_Install::table( 'stock_moves' ), array( 'ref' => $invoice ), array( 'kind' => 'received', 'note' => $no, 'ref' => $old ) );
		$me = AH_Auth::current();
		$said = array();
		if ( $invoice !== $old ) {
			$said[] = sprintf( 'invoice %s → %s', '' !== $old ? $old : 'none', $invoice );
		}
		if ( $efris !== $old_efris ) {
			$said[] = sprintf( 'EFRIS %s → %s', '' !== $old_efris ? $old_efris : 'none', $efris );
		}
		AH_Flow::log_event( 0, 'accounts', 'stock_in_invoice', null, null, $me->ID, $no . ' · ' . implode( ' · ', $said ) );
		return array( 'list' => self::shape( self::row( (int) $r['id'] ) ) );
	}

	public static function accounts_approve( $req ) {
		global $wpdb;
		$lock = 'ah_stock_in_' . (int) $req['id'];
		if ( ! $wpdb->get_var( $wpdb->prepare( 'SELECT GET_LOCK(%s, 10)', $lock ) ) ) {
			return self::err( 'ah_busy', 'Someone is approving this now. Wait a moment.', 409 );
		}
		try {
			$r = self::row( (int) $req['id'] );
			if ( ! $r ) {
				return self::err( 'ah_not_found', 'That list was not found', 404 );
			}
			if ( 'accounts' !== $r['status'] ) {
				return self::err( 'ah_moved', 'store' === $r['status'] ? 'The store has not counted it yet.' : 'This list is already finished.', 409 );
			}
			$invoice = self::clean_invoice( $req->get_param( 'invoice' ) );
			if ( strlen( $invoice ) < 2 ) {
				return self::err( 'ah_no_invoice', 'Type the invoice number from Venus.' );
			}
			$used = self::invoice_used( $invoice, $r['id'] );
			if ( $used ) {
				return $used;
			}
			// An app from before these boxes does not send them: it still
			// works, or Accounts could approve nothing until it is updated.
			$efris  = self::clean_invoice( $req->get_param( 'efris' ) );
			$remark = mb_substr( trim( sanitize_textarea_field( (string) $req->get_param( 'note' ) ) ), 0, 500 );
			if ( $req->has_param( 'efris' ) ) {
				if ( strlen( $efris ) < 3 || strlen( $efris ) > 64 ) {
					return self::err( 'ah_no_efris', 'Type the EFRIS number.' );
				}
				if ( mb_strlen( $remark ) < 2 ) {
					return self::err( 'ah_no_remarks', 'Type the remarks. If all is good, type All good.' );
				}
			}
			$me = AH_Auth::current();
			$no = self::number( $r['id'] );
			foreach ( self::items_of( $r ) as $l ) {
				$product = wc_get_product( (int) $l['productId'] );
				if ( ! $product ) {
					continue;
				}
				$got   = isset( $l['received'] ) ? (float) $l['received'] : (float) $l['qty'];
				$cost  = (int) $l['cost'];
				$price = (int) $l['price'];
				if ( $got > 0 ) {
					AH_Stock::blend_cost( $product->get_id(), $got, $cost );
					update_post_meta( $product->get_id(), '_ah_cost', $cost );
					AH_Stock::adjust( $product, $got, 'received', array(
						'unit_cost' => $cost,
						'ref'       => $invoice,
						'note'      => $no,
					) );
				}
				// The new selling price, as the manager typed it.
				$product = wc_get_product( $product->get_id() );
				if ( $price > 0 && (int) round( (float) $product->get_price() ) !== $price ) {
					$product->set_regular_price( (string) $price );
					$product->set_sale_price( '' );
					$product->set_price( (string) $price );
					$product->save();
				}
			}
			$wpdb->update( self::t(), array(
				'status'        => 'done',
				'invoice'       => $invoice,
				'efris'         => $efris,
				'accounts_note' => $remark,
				'accounts_by'   => $me->ID,
				'accounts_name' => $me->display_name,
				'accounts_at'   => current_time( 'mysql' ),
			), array( 'id' => (int) $r['id'] ) );
			AH_Flow::log_event( 0, 'accounts', 'stock_in_done', null, null, $me->ID, $no . ' · invoice ' . $invoice . ( $efris ? ' · EFRIS ' . $efris : '' ) . ( $remark ? ' · ' . $remark : '' ) );
			if ( class_exists( 'AH_Push' ) ) {
				AH_Push::send( AH_Push::desk( 'store' ), 'Stock added', sprintf( '%s is approved. The stock is updated.', $no ), array( 'kind' => 'stock_in', 'id' => (int) $r['id'] ) );
			}
			return array( 'list' => self::shape( self::row( (int) $r['id'] ) ) );
		} finally {
			$wpdb->query( $wpdb->prepare( 'SELECT RELEASE_LOCK(%s)', $lock ) );
		}
	}
}
