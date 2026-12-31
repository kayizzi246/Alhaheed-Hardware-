<?php
/**
 * Documents a customer can keep: the order summary, a receipt for every
 * payment, and the loan statement. Real PDFs, drawn from the books.
 *
 * A receipt exists only for money that was recorded: a cashier's payment
 * that Accounts did not send back, or a payment in the loan book. A sale
 * put on loan is not a payment and gets no receipt; it is on the summary
 * and the statement.
 *
 * The phone opens documents in its browser, which carries no sign-in, so
 * the app first asks for a link. The link names one document for one
 * person and stops working after ten minutes. A customer only ever gets
 * links to their own; staff desks may open any.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Docs {

	const LIME  = array( 0.573, 0.816, 0.314 );
	const DARK  = array( 0.063, 0.129, 0.031 );
	const INK   = array( 0.06, 0.11, 0.2 );
	const SOFT  = array( 0.33, 0.39, 0.49 );
	const PALE  = array( 0.94, 0.97, 0.90 );
	const ZEBRA = array( 0.975, 0.98, 0.99 );
	const RED   = array( 0.75, 0.17, 0.17 );
	const GREEN = array( 0.05, 0.45, 0.27 );

	private static function err( $code, $msg, $status = 400 ) {
		return new WP_Error( $code, $msg, array( 'status' => $status ) );
	}

	public static function routes() {
		$ns = AH_Rest::NS;
		register_rest_route( $ns, '/orders/(?P<id>\d+)/documents', array( 'methods' => WP_REST_Server::READABLE, 'permission_callback' => array( 'AH_Rest', 'signed_in' ), 'callback' => array( __CLASS__, 'for_order' ) ) );
		register_rest_route( $ns, '/docs/link', array( 'methods' => WP_REST_Server::READABLE, 'permission_callback' => array( 'AH_Rest', 'signed_in' ), 'callback' => array( __CLASS__, 'link' ) ) );
		// Opened by the browser: the signed link is the permission.
		register_rest_route( $ns, '/docs/file', array( 'methods' => WP_REST_Server::READABLE, 'permission_callback' => '__return_true', 'callback' => array( __CLASS__, 'file' ) ) );
	}

	// -----------------------------------------------------------------
	// Who may see what
	// -----------------------------------------------------------------

	private static function staff( $user ) {
		return $user && ( AH_Roles::desk_of( $user ) || user_can( $user, 'manage_options' ) );
	}

	/** The customer a document belongs to, or an error. */
	private static function owner_of( $type, $id ) {
		global $wpdb;
		if ( 'order' === $type ) {
			$o = wc_get_order( (int) $id );
			return $o ? (int) $o->get_customer_id() : self::err( 'ah_not_found', 'Order not found', 404 );
		}
		if ( 'receipt' === $type ) {
			$r = self::receipt_row( (string) $id );
			return $r ? (int) $r['customer'] : self::err( 'ah_not_found', 'There is no recorded payment with that receipt number', 404 );
		}
		if ( 'sales' === $type ) {
			// "customer:from:to"; customer 0 means everyone (staff only).
			$who = (int) explode( ':', (string) $id )[0];
			return $who ? ( get_user_by( 'id', $who ) ? $who : self::err( 'ah_not_found', 'Customer not found', 404 ) ) : 0;
		}
		if ( 'statement' === $type ) {
			return get_user_by( 'id', (int) $id ) ? (int) $id : self::err( 'ah_not_found', 'Customer not found', 404 );
		}
		if ( 'supplier' === $type ) {
			return 0; // The shop's own paper: see allowed().
		}
		return self::err( 'ah_bad_doc', 'Unknown document' );
	}

	private static function allowed( $user, $type, $id ) {
		// What the shop owes a supplier is for the manager only.
		if ( 'supplier' === $type ) {
			return $user && user_can( $user, 'ah_desk_manager' ) ? true : self::err( 'ah_forbidden', 'Only the manager can open this', 403 );
		}
		// The store never sees money, and every one of these papers has it.
		if ( $user && 'store' === AH_Roles::desk_of( $user ) ) {
			return self::err( 'ah_forbidden', 'The store cannot open this', 403 );
		}
		$owner = self::owner_of( $type, $id );
		if ( is_wp_error( $owner ) ) {
			return $owner;
		}
		if ( self::staff( $user ) || ( $owner && (int) $owner === (int) $user->ID ) ) {
			return true;
		}
		return self::err( 'ah_forbidden', 'You can only open your own documents', 403 );
	}

	/** What there is to download for one order. */
	public static function for_order( $req ) {
		global $wpdb;
		$me    = AH_Auth::current();
		$order = wc_get_order( (int) $req['id'] );
		if ( ! $order ) {
			return self::err( 'ah_not_found', 'Order not found', 404 );
		}
		$ok = self::allowed( $me, 'order', $order->get_id() );
		if ( is_wp_error( $ok ) ) {
			return $ok;
		}
		$receipts = array();
		foreach ( (array) $wpdb->get_results( $wpdb->prepare( 'SELECT receipt_no, amount_paid, amount_due, method, created_at FROM ' . AH_Install::table( 'payments' ) . " WHERE order_id = %d AND method <> 'credit' AND verified <> -1 ORDER BY id", $order->get_id() ), ARRAY_A ) as $p ) {
			$receipts[] = array( 'receiptNo' => $p['receipt_no'], 'amount' => min( (int) $p['amount_paid'], (int) $p['amount_due'] ) ?: (int) $p['amount_paid'], 'method' => $p['method'], 'date' => $p['created_at'], 'kind' => 'order' );
		}
		foreach ( (array) $wpdb->get_results( $wpdb->prepare( 'SELECT receipt_no, amount, method, created_at FROM ' . AH_Install::table( 'credit_entries' ) . " WHERE order_id = %d AND kind = 'payment' AND receipt_no IS NOT NULL ORDER BY id", $order->get_id() ), ARRAY_A ) as $p ) {
			$receipts[] = array( 'receiptNo' => $p['receipt_no'], 'amount' => -(int) $p['amount'], 'method' => $p['method'], 'date' => $p['created_at'], 'kind' => 'loan' );
		}
		$cid  = (int) $order->get_customer_id();
		$loan = $cid && ( AH_Credit::account( $cid ) || (int) $wpdb->get_var( $wpdb->prepare( 'SELECT COUNT(*) FROM ' . AH_Install::table( 'credit_entries' ) . ' WHERE customer_id = %d', $cid ) ) );
		return array(
			'orderId'   => $order->get_id(),
			'receipts'  => $receipts,
			'statement' => $loan ? $cid : null,
		);
	}

	// -----------------------------------------------------------------
	// Signed links
	// -----------------------------------------------------------------

	private static function sign( $data ) {
		return hash_hmac( 'sha256', $data, wp_salt( 'auth' ) . 'ah-docs' );
	}

	public static function link( $req ) {
		$me   = AH_Auth::current();
		$type = sanitize_key( (string) $req->get_param( 'type' ) );
		$id   = sanitize_text_field( (string) $req->get_param( 'id' ) );
		// A customer's sales paper is their statement, like every other one.
		// Apps from before still ask for the old report.
		$cash = (bool) $req->get_param( 'cash' );
		if ( 'sales' === $type && ! self::staff( $me ) ) {
			$type = 'statement';
			$cash = true;
		}
		// A customer's statement is always their own.
		if ( 'statement' === $type ) {
			$cid = ( '' === $id || ! self::staff( $me ) ) ? (int) $me->ID : (int) $id;
			// The days it covers: up to today unless asked otherwise, and
			// from the start of the month when no first day is given.
			$ok   = '/^\d{4}-\d{2}-\d{2}$/';
			$from = (string) $req->get_param( 'from' );
			$to   = (string) $req->get_param( 'to' );
			$from = preg_match( $ok, $from ) ? $from : current_time( 'Y-m-01' );
			$to   = preg_match( $ok, $to ) ? $to : max( $from, current_time( 'Y-m-d' ) );
			if ( $to < $from ) {
				list( $from, $to ) = array( $to, $from );
			}
			// From the Orders page: orders paid at once are on it too.
			$id = $cid . ':' . $from . ':' . $to . ( $cash ? ':cash' : '' );
		}
		// The sales report: a period, for this customer (staff may ask for
		// one customer, or 0 for everyone).
		if ( 'sales' === $type ) {
			$from = (string) $req->get_param( 'from' );
			$to   = (string) $req->get_param( 'to' ) ?: $from;
			$ok   = '/^\d{4}-\d{2}-\d{2}$/';
			if ( ! preg_match( $ok, $from ) || ! preg_match( $ok, $to ) ) {
				return self::err( 'ah_bad_dates', 'Choose the days' );
			}
			if ( $to < $from ) {
				list( $from, $to ) = array( $to, $from );
			}
			$who = self::staff( $me ) ? (int) $req->get_param( 'customer' ) : (int) $me->ID;
			$id  = $who . ':' . $from . ':' . $to;
		}
		$ok = self::allowed( $me, $type, $id );
		if ( is_wp_error( $ok ) ) {
			return $ok;
		}
		$data  = rtrim( strtr( base64_encode( wp_json_encode( array( 't' => $type, 'i' => $id, 'u' => (int) $me->ID, 'e' => time() + 600 ) ) ), '+/', '-_' ), '=' );
		$token = $data . '.' . self::sign( $data );
		AH_Flow::log_event( 'order' === $type ? (int) $id : 0, self::staff( $me ) ? 'manager' : 'customer', 'document_opened', null, null, $me->ID, $type . ' ' . $id );
		return array( 'url' => rest_url( AH_Rest::NS . '/docs/file' ) . '?t=' . rawurlencode( $token ), 'expires' => 600 );
	}

	public static function file( $req ) {
		$token = (string) $req->get_param( 't' );
		$parts = explode( '.', $token );
		if ( 2 !== count( $parts ) || ! hash_equals( self::sign( $parts[0] ), $parts[1] ) ) {
			return self::err( 'ah_bad_link', 'This link is not valid. Open the document again from the app.', 403 );
		}
		$d = json_decode( base64_decode( strtr( $parts[0], '-_', '+/' ) ), true );
		if ( ! $d || time() > (int) $d['e'] ) {
			return self::err( 'ah_link_expired', 'This link has expired. Open the document again from the app.', 403 );
		}
		// Checked again: access could have changed since the link was made.
		$user = get_user_by( 'id', (int) $d['u'] );
		$ok   = $user ? self::allowed( $user, $d['t'], $d['i'] ) : self::err( 'ah_forbidden', 'Not allowed', 403 );
		if ( is_wp_error( $ok ) ) {
			return $ok;
		}
		switch ( $d['t'] ) {
			case 'order':
				list( $pdf, $name ) = self::order_summary( wc_get_order( (int) $d['i'] ) );
				break;
			case 'receipt':
				list( $pdf, $name ) = self::receipt( (string) $d['i'] );
				break;
			case 'supplier':
				list( $pdf, $name ) = self::supplier_statement( (string) $d['i'] );
				break;
			case 'sales':
				list( $who, $from, $to ) = array_pad( explode( ':', (string) $d['i'] ), 3, '' );
				list( $pdf, $name ) = self::sales_report( (int) $who, $from, $to ?: $from );
				break;
			default:
				list( $cid, $from, $to, $cash ) = array_pad( explode( ':', (string) $d['i'] ), 4, '' );
				list( $pdf, $name ) = self::statement( (int) $cid, $from, $to, 'cash' === $cash );
		}
		nocache_headers();
		header( 'Content-Type: application/pdf' );
		header( 'Content-Disposition: ' . ( $req->get_param( 'download' ) ? 'attachment' : 'inline' ) . '; filename="' . $name . '"' );
		header( 'Content-Length: ' . strlen( $pdf ) );
		echo $pdf; // phpcs:ignore WordPress.Security.EscapeOutput
		exit;
	}

	// -----------------------------------------------------------------
	// Drawing
	// -----------------------------------------------------------------

	private static function ugx( $n ) {
		return ( $n < 0 ? '-' : '' ) . 'UGX ' . number_format( abs( (int) $n ) );
	}

	/**
	 * Seconds from the site's clock to the clock on the shop's wall.
	 *
	 * The site runs on UTC and Uganda is three hours ahead. If somebody
	 * sets the right time zone in WordPress one day, this becomes 0.
	 */
	public static function ahead() {
		return 3 * HOUR_IN_SECONDS - (int) round( (float) get_option( 'gmt_offset' ) * HOUR_IN_SECONDS );
	}

	private static function day( $d, $time = false ) {
		$t = strtotime( (string) $d );
		return $t ? gmdate( $time ? 'j M Y, H:i' : 'j M Y', $time ? $t + self::ahead() : $t ) : '';
	}

	/** "12 Nov 26", for narrow table columns. */
	private static function short( $d ) {
		$t = strtotime( (string) $d );
		return $t ? gmdate( 'j M y', $t ) : '';
	}

	private static function shop() {
		return AH_Sms::shop_name() ?: 'Al Hadeed Hardware';
	}

	private static function method( $m ) {
		return array( 'cash' => 'Cash', 'mobile_money' => 'Mobile Money', 'mtn_momo' => 'MTN Mobile Money', 'airtel_money' => 'Airtel Money', 'bank' => 'Bank', 'cheque' => 'Cheque', 'card' => 'Card', 'credit' => 'On credit' )[ (string) $m ] ?? (string) $m;
	}

	/** The top of every A4 page: the mark, the name, the title. */
	private static function head( AH_Pdf $p, $title, $number, $date ) {
		$p->rect( 0, 0, $p->w, 6, self::LIME );
		$p->rect( 40, 30, 38, 38, self::LIME );
		$p->text( 59, 54, 'AH', 15, true, self::DARK, 'center' );
		$p->text( 88, 46, strtoupper( self::shop() ), 15, true, self::INK );
		$p->text( 88, 62, 'Steel and hardware · Kampala, Uganda', 9, false, self::SOFT );
		$p->text( $p->w - 40, 44, $title, 13, true, self::INK, 'right' );
		$p->text( $p->w - 40, 58, $number, 9.5, false, self::SOFT, 'right' );
		$p->text( $p->w - 40, 70, $date, 9.5, false, self::SOFT, 'right' );
		$p->line( 40, 84, $p->w - 40, 84, self::LIME, 1.2 );
	}

	private static function foot( AH_Pdf $p, $note ) {
		$p->line( 40, $p->h - 44, $p->w - 40, $p->h - 44 );
		$p->text( 40, $p->h - 30, $note, 8, false, self::SOFT );
		$p->text( $p->w - 40, $p->h - 30, 'Page {page} of {pages}', 8, false, self::SOFT, 'right' );
	}

	/**
	 * A table that runs over pages. $cols: [title, width, align]. Each row
	 * is a list of cells; a cell may be [text, rgb, bold].
	 */
	private static function table( AH_Pdf $p, &$y, $cols, $rows, $title, $number, $date, $note ) {
		$x0   = 40;
		$draw = function () use ( $p, &$y, $cols, $x0 ) {
			$p->rect( $x0, $y, $p->w - 80, 20, self::PALE );
			$x = $x0 + 6;
			foreach ( $cols as $c ) {
				$p->text( 'right' === $c[2] ? $x + $c[1] - 12 : $x, $y + 13.5, $c[0], 8.5, true, self::DARK, $c[2] );
				$x += $c[1];
			}
			$y += 20;
		};
		$draw();
		foreach ( $rows as $n => $r ) {
			// Long names go over more lines, and the row gets higher.
			$txt = array();
			$h   = 18;
			foreach ( $cols as $i => $c ) {
				$cell      = is_array( $r[ $i ] ) ? $r[ $i ] : array( $r[ $i ] );
				$txt[ $i ] = AH_Pdf::lines( (string) $cell[0], 8, $c[1] - 12, ! empty( $cell[2] ) );
				$h         = max( $h, 18 + ( count( $txt[ $i ] ) - 1 ) * 10 );
			}
			if ( $y + $h > $p->h - 52 ) {
				self::foot( $p, $note );
				$p->add_page();
				self::head( $p, $title, $number, $date );
				$y = 100;
				$draw();
			}
			if ( $n % 2 ) {
				$p->rect( $x0, $y, $p->w - 80, $h, self::ZEBRA );
			}
			$x = $x0 + 6;
			foreach ( $cols as $i => $c ) {
				$cell = is_array( $r[ $i ] ) ? $r[ $i ] : array( $r[ $i ] );
				foreach ( $txt[ $i ] as $k => $s ) {
					$p->text( 'right' === $c[2] ? $x + $c[1] - 12 : $x, $y + 12.5 + $k * 10, $s, 8, ! empty( $cell[2] ), $cell[1] ?? self::INK, $c[2] );
				}
				$x += $c[1];
			}
			$y += $h;
		}
		$p->line( $x0, $y, $p->w - 40, $y );
	}

	/** A label and a value, in a column. */
	private static function kv( AH_Pdf $p, $x, &$y, $k, $v, $w = 220 ) {
		$p->text( $x, $y, $k, 8, false, self::SOFT );
		$vals = AH_Pdf::lines( $v, 10, $w, true );
		foreach ( $vals as $i => $s ) {
			$p->text( $x, $y + 12 + $i * 12, $s, 10, true, self::INK );
		}
		$y += ( count( $vals ) - 1 ) * 12;
		$y += 28;
	}

	// -----------------------------------------------------------------
	// 1. The order summary
	// -----------------------------------------------------------------

	private static function payment_status( $order ) {
		global $wpdb;
		$s = AH_Shape::order( $order, false );
		if ( ! empty( $s['on_credit'] ) ) {
			return (int) ( $s['paid_now'] ?? 0 ) > 0
				? sprintf( 'Part paid (%s), the rest on loan', self::ugx( $s['paid_now'] ) )
				: 'On credit';
		}
		$p = $wpdb->get_row( $wpdb->prepare( 'SELECT * FROM ' . AH_Install::table( 'payments' ) . ' WHERE order_id = %d ORDER BY id DESC LIMIT 1', $order->get_id() ), ARRAY_A );
		if ( ! $p ) {
			return ( $s['credit_approval']['status'] ?? '' ) === 'pending' ? 'Not paid · loan waiting for approval' : 'Not paid';
		}
		if ( -1 === (int) $p['verified'] ) {
			return 'Payment sent back, not paid';
		}
		return 'Paid · ' . self::method( $p['method'] ) . ' · receipt ' . $p['receipt_no'];
	}

	public static function order_summary( $order ) {
		$s     = AH_Shape::order( $order, true );
		$no    = AH_Shape::order_no( $order );
		$title = 'ORDER SUMMARY';
		$date  = self::day( $s['created_at'] ?? $order->get_date_created(), true );
		$note  = self::shop() . ' · Order ' . $no . ' · printed ' . gmdate( 'j M Y H:i', current_time( 'timestamp' ) + self::ahead() );
		$p     = new AH_Pdf( AH_Pdf::A4_W, AH_Pdf::A4_H, false, 'Order ' . $no );
		self::head( $p, $title, 'Order ' . $no, $date );

		$y = 104;
		$l = $y;
		self::kv( $p, 40, $l, 'CUSTOMER', $s['company_name'] ?: ( $s['ordered_by_name'] ?? trim( $order->get_formatted_billing_full_name() ) ) );
		if ( ! empty( $s['placed_by'] ) ) {
			self::kv( $p, 40, $l, 'ORDERED BY', AH_Members::line( $order ) );
		} else {
			self::kv( $p, 40, $l, 'PHONE', $s['ordered_by_phone'] ?? $order->get_billing_phone() );
		}
		if ( ! empty( $s['delivery_address'] ) ) {
			self::kv( $p, 40, $l, 'DELIVER TO', $s['delivery_address'] );
		}
		$r = $y;
		self::kv( $p, 320, $r, 'ORDER STATUS', $s['status_label'] ?? '' );
		self::kv( $p, 320, $r, 'PAYMENT', self::payment_status( $order ), 235 );
		self::kv( $p, 320, $r, 'HOW IT GETS TO YOU', 'delivery' === ( $s['fulfilment'] ?? '' ) ? 'We deliver' : 'Collect from the shop' );
		$y = max( $l, $r ) + 6;

		$rows = array();
		$n    = 0;
		foreach ( (array) $s['items'] as $i ) {
			$rows[] = array( (string) ++$n, $i['product_name'], AH_Stock::qty_text( $i['quantity'] ) . ' ' . ( $i['unit'] ?? '' ), self::ugx( $i['unit_price'] ), array( self::ugx( $i['line_total'] ), self::INK, true ) );
		}
		self::table( $p, $y, array( array( '#', 26, 'left' ), array( 'ITEM', 245, 'left' ), array( 'QTY', 70, 'left' ), array( 'UNIT PRICE', 85, 'right' ), array( 'AMOUNT', 89, 'right' ) ), $rows, $title, 'Order ' . $no, $date, $note );

		// Totals.
		$y       += 14;
		$subtotal = AH_Shape::money( $order->get_subtotal() );
		$discount = AH_Shape::money( $order->get_discount_total() );
		$delivery = AH_Shape::money( $order->get_shipping_total() ) + AH_Shape::money( $order->get_total_fees() );
		$total    = AH_Shape::money( $order->get_total() );
		if ( $y > $p->h - 150 ) {
			self::foot( $p, $note );
			$p->add_page();
			self::head( $p, $title, 'Order ' . $no, $date );
			$y = 104;
		}
		$line = function ( $k, $v, $bold = false ) use ( $p, &$y ) {
			$p->text( 400, $y, $k, 9.5, $bold, $bold ? self::INK : self::SOFT );
			$p->text( $p->w - 46, $y, $v, 9.5, $bold, self::INK, 'right' );
			$y += 16;
		};
		$line( 'Subtotal', self::ugx( $subtotal ) );
		$line( 'Discount', $discount ? '-' . self::ugx( $discount ) : self::ugx( 0 ) );
		if ( $delivery ) {
			$line( 'Delivery', self::ugx( $delivery ) );
		}
		// Wide enough that a big amount never runs into the words.
		$x = min( 390, $p->w - 46 - AH_Pdf::width( self::ugx( $total ), 11.5, true ) - AH_Pdf::width( 'GRAND TOTAL', 10.5, true ) - 26 );
		$p->rect( $x, $y - 4, $p->w - 40 - $x, 24, self::LIME );
		$p->text( $x + 10, $y + 12, 'GRAND TOTAL', 10.5, true, self::DARK );
		$p->text( $p->w - 46, $y + 12, self::ugx( $total ), 11.5, true, self::DARK, 'right' );
		$y += 36;
		if ( ! empty( $s['on_credit'] ) ) {
			$p->text( 40, $y, 'This order is on the customer\'s loan. Payments on it are on the loan statement.', 9, false, self::SOFT );
			$y += 14;
		}
		$p->text( 40, $y, 'Show the order number at the store to collect your goods. Thank you for buying from ' . self::shop() . '.', 9, false, self::SOFT );
		self::foot( $p, $note );
		return array( $p->output(), 'Order-' . $no . '.pdf' );
	}

	// -----------------------------------------------------------------
	// 2. A payment receipt
	// -----------------------------------------------------------------

	/** One recorded payment, from either book, or null. */
	private static function receipt_row( $no ) {
		global $wpdb;
		$p = $wpdb->get_row( $wpdb->prepare( 'SELECT * FROM ' . AH_Install::table( 'payments' ) . " WHERE receipt_no = %s AND method <> 'credit' AND verified <> -1", $no ), ARRAY_A );
		if ( $p ) {
			$o = wc_get_order( (int) $p['order_id'] );
			if ( ! $o ) {
				return null;
			}
			$due  = (int) $p['amount_due'];
			$paid = min( (int) $p['amount_paid'], $due ) ?: (int) $p['amount_paid'];
			return array(
				'customer' => (int) $o->get_customer_id(),
				'name'     => $o->get_meta( '_ah_company_name' ) ?: trim( $o->get_formatted_billing_full_name() ),
				'phone'    => $o->get_billing_phone(),
				'order'    => AH_Shape::order_no( $o ),
				'goods'    => $o,
				'when'     => $p['created_at'],
				'amount'   => $paid,
				'handed'   => (int) $p['amount_paid'],
				'method'   => $p['method'],
				'ref'      => (string) $p['transaction_ref'],
				'by'       => (string) $p['cashier_name'],
				'before'   => $due,
				'after'    => $due - $paid,
				'what'     => 'Payment for order ' . AH_Shape::order_no( $o ),
			);
		}
		$e = $wpdb->get_row( $wpdb->prepare( 'SELECT * FROM ' . AH_Install::table( 'credit_entries' ) . " WHERE receipt_no = %s AND kind = 'payment'", $no ), ARRAY_A );
		if ( ! $e ) {
			return null;
		}
		$before = (int) $wpdb->get_var( $wpdb->prepare( 'SELECT COALESCE(SUM(amount),0) FROM ' . AH_Install::table( 'credit_entries' ) . ' WHERE customer_id = %d AND id < %d', $e['customer_id'], $e['id'] ) );
		$u      = get_user_by( 'id', (int) $e['customer_id'] );
		$o      = $e['order_id'] ? wc_get_order( (int) $e['order_id'] ) : null;
		return array(
			'customer' => (int) $e['customer_id'],
			'name'     => $u ? $u->display_name : '',
			'phone'    => $u ? ( get_user_meta( $u->ID, 'ah_phone', true ) ?: get_user_meta( $u->ID, 'billing_phone', true ) ) : '',
			'order'    => $o ? AH_Shape::order_no( $o ) : '',
			'goods'    => $o ?: null,
			'when'     => $e['created_at'],
			'amount'   => -(int) $e['amount'],
			'handed'   => -(int) $e['amount'],
			'method'   => $e['method'],
			'ref'      => (string) $e['ref'],
			'by'       => (string) $e['user_name'],
			'before'   => $before,
			'after'    => $before + (int) $e['amount'],
			'what'     => $o ? 'Paid on the loan, order ' . AH_Shape::order_no( $o ) : 'Payment on the loan account',
		);
	}

	public static function receipt( $no ) {
		$r = self::receipt_row( $no );
		// Every item is on it: a long order makes a longer paper.
		$items = ! empty( $r['goods'] ) ? AH_Shape::items( $r['goods'] ) : array();
		$p     = new AH_Pdf( AH_Pdf::ROLL, 2000 + 90 * count( $items ), true, 'Receipt ' . $no );
		$w = AH_Pdf::ROLL;
		$c = $w / 2;
		$y = 22;
		$p->rect( $c - 15, $y, 30, 30, self::LIME );
		$p->text( $c, $y + 19.5, 'AH', 12, true, self::DARK, 'center' );
		$y += 46;
		$p->text( $c, $y, strtoupper( self::shop() ), 11, true, self::INK, 'center' );
		$y += 12;
		$p->text( $c, $y, 'Kampala, Uganda', 8, false, self::SOFT, 'center' );
		$y += 18;
		$p->text( $c, $y, 'PAYMENT RECEIPT', 10, true, self::INK, 'center' );
		$y += 10;
		$p->line( 12, $y, $w - 12, $y, self::SOFT, 0.6, true );
		$y += 16;
		$row = function ( $k, $v, $bold = false, $rgb = self::INK ) use ( $p, &$y, $w ) {
			$p->text( 12, $y, $k, 8, false, self::SOFT );
			foreach ( AH_Pdf::lines( $v, $bold ? 9 : 8.5, 120, $bold ) as $i => $s ) {
				$y += $i ? 11 : 0;
				$p->text( $w - 12, $y, $s, $bold ? 9 : 8.5, $bold, $rgb, 'right' );
			}
			$y += 14;
		};
		$row( 'Receipt no.', $no, true );
		if ( $r['order'] ) {
			$row( 'Order', $r['order'] );
		}
		$row( 'Date', self::day( $r['when'], true ) );
		$row( 'Customer', $r['name'] );
		if ( $r['phone'] ) {
			$row( 'Phone', $r['phone'] );
		}
		$y += 2;
		foreach ( AH_Pdf::wrap( $r['what'], 8, $w - 24 ) as $l ) {
			$p->text( 12, $y, $l, 8, false, self::SOFT );
			$y += 11;
		}
		$p->line( 12, $y, $w - 12, $y, self::SOFT, 0.6, true );
		$y += 16;
		if ( $items ) {
			$p->text( 12, $y, 'ITEMS (' . count( $items ) . ')', 8, true, self::INK );
			$y  += 14;
			$sum = 0;
			foreach ( $items as $i ) {
				foreach ( AH_Pdf::lines( $i['product_name'], 8.5, $w - 24, true ) as $l ) {
					$p->text( 12, $y, $l, 8.5, true, self::INK );
					$y += 11;
				}
				$qty = rtrim( rtrim( number_format( $i['quantity'], 2 ), '0' ), '.' );
				$p->text( 12, $y, $qty . ' ' . $i['unit'] . ' x ' . number_format( $i['unit_price'] ), 8, false, self::SOFT );
				$p->text( $w - 12, $y, self::ugx( $i['line_total'] ), 8.5, true, self::INK, 'right' );
				$y   += 15;
				$sum += (int) $i['line_total'];
			}
			$total = AH_Shape::money( $r['goods']->get_total() );
			if ( $total !== $sum ) {
				$row( $total < $sum ? 'Discount' : 'Delivery and other', ( $total < $sum ? '-' : '' ) . self::ugx( abs( $total - $sum ) ) );
			}
			$row( 'Order total', self::ugx( $total ), true );
			$p->line( 12, $y - 4, $w - 12, $y - 4, self::SOFT, 0.6, true );
			$y += 12;
		}
		$row( 'Not paid before', self::ugx( max( 0, $r['before'] ) ) );
		$p->rect( 8, $y - 10, $w - 16, 24, self::LIME );
		$p->text( 14, $y + 5.5, 'AMOUNT PAID', 9, true, self::DARK );
		$p->text( $w - 14, $y + 5.5, self::ugx( $r['amount'] ), 11, true, self::DARK, 'right' );
		$y += 26;
		$row( 'Paid by', self::method( $r['method'] ) );
		if ( $r['ref'] ) {
			$row( 'Transaction ref', $r['ref'] );
		}
		if ( 'cash' === $r['method'] && $r['handed'] > $r['amount'] ) {
			$row( 'Cash given', self::ugx( $r['handed'] ) );
			$row( 'Change', self::ugx( $r['handed'] - $r['amount'] ) );
		}
		$row( $r['after'] < 0 ? 'Paid ahead' : 'Not paid yet', self::ugx( abs( $r['after'] ) ), true, $r['after'] > 0 ? self::RED : self::GREEN );
		$row( 'Received by', $r['by'] );
		$p->line( 12, $y, $w - 12, $y, self::SOFT, 0.6, true );
		$y += 16;
		$p->text( $c, $y, 'Thank you. Keep this receipt.', 8.5, true, self::INK, 'center' );
		$y += 12;
		$p->text( $c, $y, 'Printed ' . gmdate( 'j M Y H:i', current_time( 'timestamp' ) + self::ahead() ), 7, false, self::SOFT, 'center' );
		return array( $p->output(), 'Receipt-' . $no . '.pdf' );
	}

	// -----------------------------------------------------------------
	// 3. The loan statement
	// -----------------------------------------------------------------

	/**
	 * "Cash and Credit Sales Detailed Report", laid out like the one Venus
	 * prints: the period, then every line sold, cash sales first and then
	 * credit sales, each with its total, and the grand total.
	 *
	 * $who is a customer id, or 0 for every customer (staff only).
	 * Reference is the ECN from Venus and the shop's order number.
	 */
	public static function sales_report( $who, $from, $to ) {
		global $wpdb;
		$pay  = AH_Install::table( 'payments' );
		$rows = (array) $wpdb->get_results( $wpdb->prepare(
			"SELECT * FROM {$pay} WHERE verified <> -1 AND DATE(created_at) BETWEEN %s AND %s ORDER BY created_at, id",
			$from,
			$to
		), ARRAY_A );

		$cash   = array();
		$credit = array();
		$sum    = array( 'cash' => 0, 'credit' => 0 );
		$seen   = array();
		foreach ( $rows as $r ) {
			$order = wc_get_order( (int) $r['order_id'] );
			if ( ! $order || isset( $seen[ $order->get_id() ] ) ) {
				continue;
			}
			if ( $who && (int) $order->get_customer_id() !== (int) $who ) {
				continue;
			}
			$seen[ $order->get_id() ] = true;
			$kind = 'credit' === $r['method'] ? 'credit' : 'cash';
			$ref  = trim( (string) $r['ecn'] );
			$ref  = '' !== $ref ? $ref . ' - ' . AH_Shape::order_no( $order ) : AH_Shape::order_no( $order );
			$name = 'cash' === $kind ? 'Cash Sale' : ( trim( $order->get_formatted_billing_full_name() ) ?: 'Customer' );
			if ( 'credit' === $kind && $order->get_customer_id() ) {
				$u    = get_user_by( 'id', (int) $order->get_customer_id() );
				$name = $u ? $u->display_name : $name;
			}
			foreach ( $order->get_items() as $it ) {
				$qty    = (float) $it->get_quantity();
				$amount = AH_Shape::money( $it->get_total() );
				$line   = array(
					'date'  => self::venus_day( $r['created_at'] ),
					'ref'   => $ref,
					'who'   => $name,
					'item'  => $it->get_name(),
					'qty'   => $qty,
					'price' => $qty > 0 ? (int) round( $amount / $qty ) : $amount,
					'amt'   => $amount,
				);
				$sum[ $kind ] += $amount;
				if ( 'cash' === $kind ) {
					$cash[] = $line;
				} else {
					$credit[] = $line;
				}
			}
			// A discount the manager gave is a line of its own, so the
			// totals agree with what was actually charged.
			foreach ( $order->get_fees() as $fee ) {
				$amount = AH_Shape::money( $fee->get_total() );
				$line   = array( 'date' => self::venus_day( $r['created_at'] ), 'ref' => $ref, 'who' => $name, 'item' => $fee->get_name(), 'qty' => 1, 'price' => $amount, 'amt' => $amount );
				$sum[ $kind ] += $amount;
				if ( 'cash' === $kind ) {
					$cash[] = $line;
				} else {
					$credit[] = $line;
				}
			}
		}

		$red    = array( 0.48, 0.07, 0.05 );
		$brown  = array( 0.72, 0.28, 0.05 );
		$green  = array( 0.13, 0.62, 0.27 );
		$black  = array( 0.05, 0.05, 0.05 );
		$period = sprintf( 'From: %s   To: %s', self::venus_day( $from ), self::venus_day( $to ) );
		$printed = wp_date( 'l, F j, Y' );

		$p = new AH_Pdf( AH_Pdf::A4_W, AH_Pdf::A4_H, false, 'Cash and Credit Sales Detailed Report' );
		// Columns: x for left-aligned, right edge for numbers.
		$L = 60;
		$R = $p->w - 55;
		$c = array( 'date' => $L, 'ref' => $L + 78, 'who' => $L + 172, 'item' => $L + 252, 'qty' => $R - 118, 'price' => $R - 52, 'amt' => $R );

		$foot = function () use ( $p, $printed, $black ) {
			$p->text( 64, $p->h - 52, $printed, 9.5, true, $black );
			$p->text( $p->w / 2 + 70, $p->h - 52, 'Page {page} of {pages}', 9.5, true, $black, 'center' );
		};
		$bar = function ( $y ) use ( $p, $L, $R, $c, $red ) {
			$p->line( $L, $y, $R, $y, $red, 1.4 );
			$p->text( $c['date'], $y + 13, 'Date', 8.5, false, array( 0.1, 0.1, 0.1 ) );
			$p->text( $c['ref'], $y + 13, 'Reference', 8.5, false, array( 0.1, 0.1, 0.1 ) );
			$p->text( $c['ref'] + 66, $y + 13, 'Stock Item', 8.5, false, array( 0.1, 0.1, 0.1 ) );
			$p->text( $c['qty'], $y + 13, 'Qty', 8.5, false, array( 0.1, 0.1, 0.1 ), 'right' );
			$p->text( $c['price'], $y + 13, 'Unit Price', 8.5, false, array( 0.1, 0.1, 0.1 ), 'right' );
			$p->text( $c['amt'], $y + 13, 'Amount', 8.5, false, array( 0.1, 0.1, 0.1 ), 'right' );
			$p->line( $L, $y + 19, $R, $y + 19, $red, 1.4 );
			return $y + 36;
		};

		// First page: the heading, centred.
		$p->text( $p->w / 2, 74, strtoupper( self::shop() ), 15, true, $green, 'center' );
		$p->text( $p->w / 2, 108, 'Cash and Credit Sales Detailed Report', 12.5, false, $green, 'center' );
		$p->text( $p->w / 2 - 20, 140, $period, 9.5, true, $red, 'center' );
		$y = $bar( 155 );

		$section = function ( $title, $lines, $total ) use ( $p, &$y, $L, $R, $c, $red, $brown, $black, $bar, $foot ) {
			$under = function ( $x, $yy, $s, $align = 'left' ) use ( $p, $black ) {
				$w  = AH_Pdf::width( $s, 9, false );
				$x0 = 'right' === $align ? $x - $w : $x;
				$p->text( $x, $yy, $s, 9, false, $black, $align );
				$p->line( $x0, $yy + 2, $x0 + $w, $yy + 2, $black, 0.6 );
			};
			$room = function ( $need ) use ( $p, &$y, $bar, $foot ) {
				if ( $y + $need > $p->h - 80 ) {
					$foot();
					$p->add_page();
					$y = $bar( 60 );
				}
			};
			$room( 60 );
			$tw = AH_Pdf::width( $title, 11, true );
			$p->text( $L + 2, $y, $title, 11, true, $brown );
			$p->line( $L + 2, $y + 2.5, $L + 2 + $tw, $y + 2.5, $brown, 0.8 );
			$y += 18;
			$under( $c['date'], $y, 'Date' );
			$under( $c['ref'] + 4, $y, 'Reference' );
			$under( $c['who'], $y, 'Customer' );
			$under( $c['item'], $y, 'Stock Item' );
			$under( $c['qty'], $y, 'Qty', 'right' );
			$under( $c['price'], $y, 'Unit Price', 'right' );
			$under( $c['amt'], $y, 'Amount', 'right' );
			$y += 18;
			foreach ( $lines as $l ) {
				// Long names go over more lines: nothing is cut.
				$ref  = AH_Pdf::lines( $l['ref'], 9.5, 92 );
				$who  = AH_Pdf::lines( $l['who'], 8.5, 74 );
				$item = AH_Pdf::lines( $l['item'], 8.5, $c['qty'] - $c['item'] - 22 );
				$more = ( max( count( $ref ), count( $who ), count( $item ) ) - 1 ) * 10.5;
				$room( 18 + $more );
				$q = rtrim( rtrim( number_format( $l['qty'], 2, '.', '' ), '0' ), '.' );
				$p->text( $c['date'], $y, $l['date'], 9.5, false, $black );
				foreach ( $ref as $i => $s ) {
					$p->text( $c['ref'] + 44, $y + $i * 10.5, $s, 9.5, false, $black, 'center' );
				}
				foreach ( $who as $i => $s ) {
					$p->text( $c['who'], $y + $i * 10.5, $s, 8.5, false, $black );
				}
				foreach ( $item as $i => $s ) {
					$p->text( $c['item'], $y + $i * 10.5, $s, 8.5, false, $black );
				}
				$p->text( $c['qty'], $y, $q, 9.5, false, $black, 'right' );
				$p->text( $c['price'], $y, number_format( $l['price'] ), 9.5, false, $black, 'right' );
				$p->text( $c['amt'], $y, number_format( $l['amt'] ), 9.5, false, $black, 'right' );
				$y += 18.5 + $more;
			}
			if ( ! $lines ) {
				$p->text( $L + 2, $y, 'None in this period', 9, false, array( 0.4, 0.4, 0.4 ) );
				$y += 18;
			}
			$room( 24 );
			$p->line( $L, $y - 11, $R, $y - 11, $black, 0.6 );
			$p->text( $L + 6, $y + 1, 'Total ' . $title, 10, true, $red );
			$p->text( $c['amt'], $y + 1, number_format( $total ), 10, true, $red, 'right' );
			$p->line( $L, $y + 7, $R, $y + 7, $red, 0.6 );
			$y += 34;
		};

		$section( 'Cash Sale', $cash, $sum['cash'] );
		$section( 'Credit Sale', $credit, $sum['credit'] );

		$y -= 4;
		if ( $y > $p->h - 100 ) {
			$foot();
			$p->add_page();
			$y = 80;
		}
		$p->text( $L + 4, $y, 'Grand Total', 10, true, $red );
		$p->text( $c['amt'], $y, number_format( $sum['cash'] + $sum['credit'] ), 10, true, $red, 'right' );
		$p->line( $L, $y + 6, $R, $y + 6, $red, 0.6 );
		$foot();

		$tag = $from === $to ? $from : $from . '-to-' . $to;
		return array( $p->output(), 'sales-report-' . $tag . '.pdf' );
	}

	/** "26-Nov-26", the way Venus writes a date. */
	private static function venus_day( $d ) {
		$t = strtotime( (string) $d );
		return $t ? gmdate( 'd-M-y', $t ) : (string) $d;
	}

	/**
	 * A credit note's detail with the unit price on each line:
	 * "2 4.5 Metal Cutting Disc @ 2000; 0.5 MS Plate 4ft x 8ft x 20mm @ 2152500".
	 * The each-price comes from the order item it was ordered at, so a
	 * "Not given" line reads exactly like the invoice line it reverses.
	 */
	/**
	 * One "Not given" line per product, each on its own row like the
	 * invoice lines it reverses, and each with its own money so the rows
	 * add up to what came off the loan. They all carry the same credit-note
	 * number. Returns a list of array( 'text' => …, 'amt' => … ).
	 */
	private static function not_given_lines( $order, $what, $total ) {
		$prices = array();
		if ( $order ) {
			foreach ( $order->get_items() as $it ) {
				list( $qo, $to ) = AH_Shape::asked( $it );
				$prices[ $it->get_name() ] = $qo > 0 ? (int) round( $to / $qo ) : 0;
			}
		}
		$lines = array();
		foreach ( array_filter( array_map( 'trim', explode( ';', (string) $what ) ) ) as $seg ) {
			// "2 4.5 Metal Cutting Disc (had 3)" -> qty "2", name "4.5 Metal Cutting Disc".
			if ( preg_match( '/^([\d.]+)\s+(.*)$/', $seg, $m ) ) {
				$name    = preg_replace( '/\s*\(had[^)]*\)\s*$/i', '', $m[2] );
				$each    = $prices[ $name ] ?? 0;
				$lines[] = array(
					'text' => $each > 0 ? sprintf( 'Not given: %s - %s @ %s', $name, $m[1], $each ) : 'Not given: ' . $seg,
					'amt'  => $each > 0 ? (int) round( (float) $m[1] * $each ) : 0,
				);
			} else {
				$lines[] = array( 'text' => 'Not given: ' . $seg, 'amt' => 0 );
			}
		}
		if ( ! $lines ) {
			return array( array( 'text' => 'Not given: not enough stock', 'amt' => (int) $total ) );
		}
		// The rows must total exactly what came off the loan: the last line
		// takes any rounding difference.
		$sum = 0;
		foreach ( $lines as $l ) {
			$sum += $l['amt'];
		}
		if ( $sum !== (int) $total ) {
			$lines[ count( $lines ) - 1 ]['amt'] += (int) $total - $sum;
		}
		return $lines;
	}

	/**
	 * The customer statement, laid out like the one the shop prints from
	 * its accounts program: the company at the top, the customer and the
	 * period, then one ruled table. The first line brings forward what was
	 * owed before the period (B/F); then every item bought on credit is a
	 * line of its own ("MS Plate 4ft x 8ft x 2mm - 2 @ 156000") under the
	 * invoice number Accounts typed, and every payment is a line. Credit is
	 * what they took (goods), Debit what they paid (money), as the client
	 * asked; Balance is what they owe after.
	 *
	 * The period is one day unless asked otherwise: the daily statement.
	 *
	 * $with_cash adds the orders paid at once: the goods, then the money,
	 * so they show and the balance stays the same.
	 */
	public static function statement( $customer_id, $from = '', $to = '', $with_cash = false ) {
		global $wpdb;
		$today = current_time( 'Y-m-d' );
		$from  = $from ?: $today;
		$to    = $to ?: $from;
		$user  = get_user_by( 'id', (int) $customer_id );
		$name  = $user ? $user->display_name : 'Customer';

		// "Everything" is asked for as 2020: it starts on their first day.
		if ( $from <= '2020-01-01' ) {
			$first = (string) $wpdb->get_var( $wpdb->prepare( 'SELECT MIN(entry_date) FROM ' . AH_Install::table( 'credit_entries' ) . ' WHERE customer_id = %d', $customer_id ) );
			$old   = wc_get_orders( array( 'customer_id' => (int) $customer_id, 'limit' => 1, 'orderby' => 'date', 'order' => 'ASC' ) );
			$days  = array_filter( array( substr( $first, 0, 10 ), $old && $old[0]->get_date_created() ? $old[0]->get_date_created()->date( 'Y-m-d' ) : '' ) );
			$from  = $days ? min( min( $days ), $to ) : $to;
		}

		$all = (array) $wpdb->get_results( $wpdb->prepare(
			'SELECT * FROM ' . AH_Install::table( 'credit_entries' ) . ' WHERE customer_id = %d AND entry_date <= %s ORDER BY entry_date, id',
			$customer_id,
			$to
		), ARRAY_A );

		// Brought forward: everything before the first day.
		$bf   = 0;
		$rows = array();
		foreach ( $all as $e ) {
			if ( substr( $e['entry_date'], 0, 10 ) < $from ) {
				$bf += (int) $e['amount'];
			}
		}
		$rows[] = array( self::venus_day( $from ), '0', 'B/F', 'B/F', max( 0, $bf ), max( 0, -$bf ) );

		// The invoice number Accounts typed when the order was finished (the
		// ECN from Venus). That is what the customer looks the line up by. If
		// an old order has none saved, its order number (AH-123) stands in.
		$ecn = function ( $order_id ) {
			$o = $order_id ? wc_get_order( (int) $order_id ) : null;
			if ( ! $o ) {
				return '';
			}
			$inv = trim( (string) $o->get_meta( '_ah_ecn' ) );
			return '' !== $inv ? $inv : AH_Shape::order_no( $o );
		};
		$qty = function ( $q ) {
			return rtrim( rtrim( number_format( (float) $q, 2, '.', '' ), '0' ), '.' );
		};
		// The customer's own number for the order (their PD or LPO number),
		// else the order number: the column the customer looks things up by.
		$their = function ( $order_id ) {
			$o = $order_id ? wc_get_order( (int) $order_id ) : null;
			if ( ! $o ) {
				return '';
			}
			$t = trim( (string) $o->get_meta( '_ah_their_ref' ) );
			return '' !== $t ? $t : AH_Shape::order_no( $o );
		};
		$keys = array( '' );
		$told = AH_PayNotices::by_receipt( (int) $customer_id );

		foreach ( $all as $e ) {
			if ( substr( $e['entry_date'], 0, 10 ) < $from ) {
				continue;
			}
			$start = count( $rows );
			$day = self::venus_day( $e['entry_date'] );
			$amt = (int) $e['amount'];
			$oid = (int) $e['order_id'];
			switch ( $e['kind'] ) {
				case 'sale':
					$o   = $oid ? wc_get_order( $oid ) : null;
					$ref = $ecn( $oid );
					if ( ! $o ) {
						$rows[] = array( $day, $ref, 'Invoice', (string) ( $e['note'] ?: 'Goods on credit' ), $amt, 0 );
						break;
					}
					$sum = 0;
					foreach ( $o->get_items() as $it ) {
						// As it was sold: what the store did not have comes off
						// below as its own "Not given" line.
						list( $q, $line ) = AH_Shape::asked( $it );
						$line = AH_Shape::money( $line );
						$each = $q > 0 ? (int) round( $line / $q ) : $line;
						$sum += $line;
						$rows[] = array( $day, $ref, 'Invoice', $it->get_name() . ' - ' . $qty( $q ) . ' @ ' . $each, $line, 0 );
					}
					foreach ( $o->get_fees() as $fee ) {
						$line = AH_Shape::money( $fee->get_total() );
						$sum += $line;
						$rows[] = array( $day, $ref, $line < 0 ? 'Discount' : 'Invoice', $fee->get_name(), max( 0, $line ), max( 0, -$line ) );
					}
					$fee = AH_Shape::money( $o->get_shipping_total() );
					if ( $fee > 0 ) {
						$sum += $fee;
						$rows[] = array( $day, $ref, 'Invoice', 'Delivery', $fee, 0 );
					}
					// Accounts gave less than was ordered (not enough stock)
					// before the sale went on credit: its own Not given line.
					$desk_cut = (int) $o->get_meta( '_ah_desk_cut' );
					if ( $desk_cut > 0 ) {
						$sum   -= $desk_cut;
						$cutwhat = (string) $o->get_meta( '_ah_desk_cut_what' );
						$deskcn  = (string) $o->get_meta( '_ah_desk_cut_cn' ) ?: 'CN-' . $oid;
						// One row per product, all under the same number.
						foreach ( self::not_given_lines( $o, $cutwhat, $desk_cut ) as $l ) {
							$rows[] = array( $day, $deskcn, 'Credit Note from Accounts', $l['text'], 0, $l['amt'] );
						}
					}
					// Part paid on the day: only the rest went on credit.
					if ( $sum > $amt ) {
						$rows[] = array( $day, (string) ( $o->get_meta( '_ah_paid_now_receipt' ) ?: $ref ), 'Cash Received', 'Paid on the day', 0, $sum - $amt );
					} elseif ( $sum < $amt ) {
						$rows[] = array( $day, $ref, 'Invoice', AH_Shape::order_no( $o ), $amt - $sum, 0 );
					}
					break;
				case 'payment':
					$how    = self::method( $e['method'] );
					$pay    = AH_Credit::pay_line( $e, $told );
					// Money received gets its PD receipt number, the one the
					// customer saw when they paid -- never an INV. A bank or
					// Mobile Money code goes in the detail so nothing is lost.
					$pdno   = $pay['no'];
					$more   = array_values( array_unique( array_diff( array_filter( array( (string) $e['ref'], (string) $e['receipt_no'] ) ), array( $pdno ) ) ) );
					$amt   -= $pay['short'];
					$rows[] = array( $day, $pdno, 'Cash Received', trim( 'Payment' . ( $how ? ' - ' . $how : '' ) . ( $more ? ' ' . implode( ' ', $more ) : '' ) ), max( 0, $amt ), max( 0, -$amt ) );
					// Less came than the customer said: what did not come goes back.
					if ( $pay['short'] > 0 ) {
						$rows[] = array( $day, $pdno, 'Cash Not Received', AH_Credit::short_note( $e, $pay['short'] ), $pay['short'], 0 );
					}
					break;
				case 'reversal':
					$o      = $oid ? wc_get_order( $oid ) : null;
					$isNot  = 0 === stripos( (string) $e['note'], 'Not given' );
					$isRet  = false !== stripos( (string) $e['note'], 'return' );
					$revcn = '' !== (string) $e['ref'] ? (string) $e['ref'] : AH_Credit::line_ref( 'reversal', (int) $e['id'] );
					// The store gives out the goods, so a "not given" or a
					// return is theirs; a cancellation is the Accounts desk.
					if ( $isNot ) {
						// One row per product, all under the same number.
						foreach ( self::not_given_lines( $o, trim( substr( (string) $e['note'], 10 ) ), max( 0, -$amt ) ) as $l ) {
							$rows[] = array( $day, $revcn, 'Credit Note from Store', $l['text'], 0, $l['amt'] );
						}
					} else {
						$rows[] = array( $day, $revcn, $isRet ? 'Credit Note from Store' : 'Credit Note from Accounts', ( $isRet ? 'Goods returned' : 'Cancelled' ) . ( $o ? ' ' . AH_Shape::order_no( $o ) : '' ), max( 0, $amt ), max( 0, -$amt ) );
					}
					break;
				case 'opening':
					$rows[] = array( $day, '0', 'Opening', (string) ( $e['note'] ?: 'Old credit from before' ), max( 0, $amt ), max( 0, -$amt ) );
					break;
				case 'return':
				case 'discount':
					$o      = $oid ? wc_get_order( $oid ) : null;
					$cnref  = '' !== (string) $e['ref'] ? (string) $e['ref'] : AH_Credit::line_ref( $e['kind'], (int) $e['id'] );
					$cntype = 'return' === $e['kind'] ? 'Credit Note from Store' : 'Credit Note from Discount';
					$rows[] = array( $day, $cnref, $cntype, ( 'return' === $e['kind'] ? 'Goods returned' : 'Discount' ) . ( $o ? ' ' . AH_Shape::order_no( $o ) : '' ), max( 0, $amt ), max( 0, -$amt ) );
					// Full details: every product on the order, one line each.
					if ( 'discount' === $e['kind'] && $o ) {
						foreach ( AH_Credit::item_lines( $o ) as $dl ) {
							$rows[] = array( $day, $cnref, $cntype, $dl, 0, 0 );
						}
					}
					break;
				case 'writeoff':
					$rows[] = array( $day, AH_Credit::line_ref( 'writeoff', (int) $e['id'] ), 'Write off', (string) ( $e['note'] ?: 'Written off' ), max( 0, $amt ), max( 0, -$amt ) );
					break;
				default:
					$rows[] = array( $day, AH_Credit::line_ref( 'adjustment', (int) $e['id'] ), 'Journal', (string) ( $e['note'] ?: 'Correction' ), max( 0, $amt ), max( 0, -$amt ) );
			}
			for ( $i = $start; $i < count( $rows ); $i++ ) {
				$rows[ $i ][6] = $their( $oid ) ?: ( 'payment' === $e['kind'] ? $rows[ $i ][1] : '' );
				// Who ordered, once, on the first line of the order.
				$rows[ $i ][8] = $i === $start && $oid && 'sale' === $e['kind'] ? AH_Members::line( wc_get_order( $oid ) ) : '';
				$keys[ $i ]    = substr( $e['entry_date'], 0, 10 ) . sprintf( '|%010d|%04d', (int) $e['id'], $i );
			}
		}

		// Orders Accounts cancelled or sent back that never touched the
		// loan: a line with no money, so the customer sees what happened.
		$gone = wc_get_orders( array(
			'customer_id'   => (int) $customer_id,
			'status'        => array( 'cancelled', 'ah-rejected' ),
			'date_modified' => strtotime( $from . ' 00:00:00' ) . '...' . strtotime( $to . ' 23:59:59' ),
			'limit'         => 200,
		) );
		$touched = array_flip( array_map( 'intval', wp_list_pluck( $all, 'order_id' ) ) );
		foreach ( $gone as $o ) {
			if ( isset( $touched[ $o->get_id() ] ) ) {
				continue;
			}
			$when   = $o->get_date_modified() ? $o->get_date_modified()->date( 'Y-m-d' ) : $from;
			$no     = AH_Shape::order_no( $o );
			$why    = trim( (string) $o->get_meta( '_ah_cancel_reason' ) );
			$word   = 'cancelled' === $o->get_status() ? 'Cancelled' : 'Rejected';
			$dref   = self::venus_day( $when );
			$iref   = $ecn( $o->get_id() );
			$their6 = $their( $o->get_id() );
			// The order was placed, then stopped. It shows as the invoice
			// (goods, in the owe column) and the cancel (the same price, in
			// the reduction column), one pair per product, so the price and
			// its minus both show and the balance is unchanged.
			$pairs = array();
			foreach ( AH_Shape::items( $o ) as $it ) {
				$q    = $it['qty_ordered'] ?: $it['quantity'];
				$each = (int) $it['unit_price'];
				$line = (int) round( $each * (float) $q );
				$pairs[] = array( $it['product_name'] . ' - ' . $qty( $q ) . ' @ ' . number_format( $each ), $line );
			}
			if ( ! $pairs ) {
				$pairs[] = array( $no, (int) AH_Credit::asked_total( $o ) );
			}
			foreach ( $pairs as $n => $pr ) {
				$rows[] = array( $dref, $iref, 'Invoice', $pr[0], $pr[1], 0, $their6, 0, 0 === $n ? AH_Members::line( $o ) : '' );
				$keys[] = $when . sprintf( '|9999999998|%04d', count( $keys ) );
				$rows[] = array( $dref, preg_replace( '/^[A-Z]+-/i', '', $no ), $word, 'Cancelled: ' . $pr[0] . ( '' !== $why ? ' - ' . $why : '' ), 0, $pr[1], $their6 );
				$keys[] = $when . sprintf( '|9999999999|%04d', count( $keys ) );
			}
		}
		// Orders paid at once, which never went on credit.
		if ( $with_cash ) {
			$done = array();
			foreach ( (array) $wpdb->get_results( $wpdb->prepare(
				'SELECT order_id, receipt_no, method, created_at FROM ' . AH_Install::table( 'payments' ) . " WHERE verified <> -1 AND method <> 'credit' AND DATE(created_at) BETWEEN %s AND %s ORDER BY id",
				$from,
				$to
			), ARRAY_A ) as $r ) {
				$oid = (int) $r['order_id'];
				if ( isset( $touched[ $oid ] ) || isset( $done[ $oid ] ) ) {
					continue;
				}
				$o = wc_get_order( $oid );
				if ( ! $o || (int) $o->get_customer_id() !== (int) $customer_id || in_array( $o->get_status(), array( 'cancelled', 'ah-rejected', 'refunded' ), true ) ) {
					continue;
				}
				$done[ $oid ] = true;
				$when  = substr( (string) $r['created_at'], 0, 10 );
				$inv   = $ecn( $oid );
				$lines = array();
				foreach ( $o->get_items() as $it ) {
					$q       = (float) $it->get_quantity();
					$line    = AH_Shape::money( $it->get_total() );
					$lines[] = array( 'Invoice', $it->get_name() . ' - ' . $qty( $q ) . ' @ ' . ( $q > 0 ? (int) round( $line / $q ) : $line ), $line );
				}
				foreach ( $o->get_fees() as $fee ) {
					$line    = AH_Shape::money( $fee->get_total() );
					$lines[] = array( $line < 0 ? 'Discount' : 'Invoice', $fee->get_name(), $line );
				}
				$line = AH_Shape::money( $o->get_shipping_total() );
				if ( $line > 0 ) {
					$lines[] = array( 'Invoice', 'Delivery', $line );
				}
				$sum = 0;
				foreach ( $lines as $n => $l ) {
					$sum   += $l[2];
					$rows[] = array( self::venus_day( $when ), $inv, $l[0], $l[1], max( 0, $l[2] ), max( 0, -$l[2] ), $their( $oid ), 0, 0 === $n ? AH_Members::line( $o ) : '' );
					$keys[] = $when . sprintf( '|0000000000|%04d', count( $keys ) );
				}
				$how    = self::method( $r['method'] );
				$rows[] = array( self::venus_day( $when ), (string) ( $r['receipt_no'] ?: $inv ), 'Cash Received', 'Payment' . ( $how ? ' - ' . $how : '' ), 0, $sum, $their( $oid ) );
				$keys[] = $when . sprintf( '|0000000000|%04d', count( $keys ) );
			}
		}
		// In date order, B/F first.
		$bf_row = array_shift( $rows );
		array_shift( $keys );
		array_multisort( $keys, SORT_STRING, $rows );
		array_unshift( $rows, $bf_row );

		return self::draw_statement( 'Customer', $name, $from, $to, $rows );
	}

	/** What the shop owes one supplier, on the same paper: all of it. */
	private static function supplier_statement( $name ) {
		$req = new WP_REST_Request( 'GET' );
		$req->set_param( 'name', $name );
		$d = AH_Books::supplier_statement( $req );
		$lines = is_wp_error( $d ) ? array() : array_reverse( $d['lines'] );
		$to    = current_time( 'Y-m-d' );
		$from  = $lines ? min( $to, substr( (string) $lines[0]['date'], 0, 10 ) ) : $to;
		$rows  = array( array( self::venus_day( $from ), '0', 'B/F', 'B/F', 0, 0, '' ) );
		foreach ( $lines as $l ) {
			// "Payment · Cash": the type, then how.
			$what   = array_pad( explode( ' · ', $l['what'], 2 ), 2, '' );
			$rows[] = array(
				self::venus_day( $l['date'] ),
				$l['ref'],
				$what[0],
				$what[1] ?: ( $l['due'] ? 'Pay by ' . self::venus_day( $l['due'] ) : $what[0] ),
				$l['billed'],
				$l['paid'],
				$l['by'],
			);
		}
		return self::draw_statement( 'Supplier', $name, $from, $to, $rows );
	}

	/**
	 * The one statement paper, for customers and suppliers. $who is
	 * "Customer" or "Supplier"; each row is day, number, type, detail,
	 * credit (goods), debit (money), order number.
	 */
	private static function draw_statement( $who, $name, $from, $to, $rows ) {
		$ink   = array( 0, 0, 0 );
		$green = array( 0.13, 0.69, 0.30 );
		$navy  = array( 0.0, 0.0, 0.5 );
		$p     = new AH_Pdf( AH_Pdf::A4_W, AH_Pdf::A4_H, false, $who . ' Statement ' . $name );
		$L     = 49.5;
		$R     = 557.6;
		// Left edge of each column; numbers sit against the next edge.
		$x  = array( 49.5, 97.1, 145.4, 195.5, 318, 392.9, 446.1, 503.8 );
		$rh = 16.2;
		$printed = wp_date( 'l, F j, Y' );
		$s  = function ( $k ) { return (string) AH_Settings::get( $k ); };

		$foot = function () use ( $p, $printed, $L, $R ) {
			$p->text( $L, 723, $printed, 9.5, 'times-bold' );
			$p->text( $R, 723, 'Page {page} of {pages}', 9.5, 'times-bold', array( 0, 0, 0 ), 'right' );
		};
		// The words of one box over as many lines as they need: nothing is
		// cut.
		$lh   = 11;
		$over = function ( $s, $w ) {
			return AH_Pdf::lines( $s, 9.5, $w, 'times' );
		};
		$boxes = function ( $r ) use ( $over, $x ) {
			return array(
				1 => $over( $r[1], $x[2] - $x[1] - 4 ),
				2 => $over( $r[2], $x[3] - $x[2] - 7 ),
				3 => array_merge( $over( $r[3], $x[4] - $x[3] - 8 ), empty( $r[8] ) ? array() : $over( 'Ordered by ' . $r[8], $x[4] - $x[3] - 8 ) ),
				6 => $over( $r[6] ?? '', $x[5] - $x[4] - 8 ),
			);
		};
		// One row of the ruled table; $y is its top.
		$cell = function ( $y, $r, $head = false, $total = false, $box = null, $h = 0 ) use ( $p, $x, $R, $rh, $lh, $ink, $who ) {
			$base = $y + $rh - 4.6;
			$edge = array_merge( $x, array( $R ) );
			if ( $head ) {
				$p->line( $x[0], $y, $R, $y, $ink, 0.9 );
				$f = false;
				$p->text( $x[0] + 9, $base, 'Date', 9, $f, $ink );
				$p->text( ( $x[1] + $x[2] ) / 2, $base, 'Invoice no.', 8.5, $f, $ink, 'center' );
				$p->text( $x[2] + 6, $base, 'Type', 9, $f, $ink );
				$p->text( $x[3] + 4, $base, 'Detail', 9, $f, $ink );
				$p->text( $x[4] + 4, $base, 'Customer' === $who ? 'Order / Your no.' : 'By', 9, $f, $ink );
				$p->text( $x[6] - 5, $base, 'Debit', 9, $f, $ink, 'right' );
				$p->text( $x[7] - 4, $base, 'Credit', 9, $f, $ink, 'right' );
				$p->text( $R - 4, $base, 'Balance', 9, $f, $ink, 'right' );
				$p->line( $x[0], $y + $rh, $R, $y + $rh, $ink, 0.9 );
				foreach ( $edge as $e ) {
					$p->line( $e, $y, $e, $y + $rh, $ink, 0.6 );
				}
				return;
			}
			if ( $total ) {
				$p->text( $x[0] + 3, $base, 'Total', 9, true, $ink );
				// Debit column = money paid, Credit column = goods taken.
				$p->text( $x[6] - 5, $base, number_format( $r[1] ), 9.5, 'times-bold', $ink, 'right' );
				$p->text( $x[7] - 4, $base, number_format( $r[0] ), 9.5, 'times-bold', $ink, 'right' );
				foreach ( array( $x[0], $x[5], $x[6], $x[7], $R ) as $e ) {
					$p->line( $e, $y, $e, $y + $rh, $ink, 0.6 );
				}
				$p->line( $x[0], $y + $rh, $R, $y + $rh, $ink, 0.6 );
				return;
			}
			$t = 'times';
			$p->text( $x[0] + 3, $base, $r[0], 9.5, $t, $ink );
			foreach ( $box[1] as $i => $s ) {
				$p->text( ( $x[1] + $x[2] ) / 2, $base + $i * $lh, $s, 9.5, $t, $ink, 'center' );
			}
			foreach ( array( 2 => $x[2] + 5, 3 => $x[3] + 4, 6 => $x[4] + 4 ) as $k => $left ) {
				foreach ( $box[ $k ] as $i => $s ) {
					$p->text( $left, $base + $i * $lh, $s, 9.5, $t, $ink );
				}
			}
			// Debit column = money paid ($r[5]), Credit column = goods taken ($r[4]).
			$p->text( $x[6] - 5, $base, number_format( $r[5] ), 9.5, $t, $ink, 'right' );
			$p->text( $x[7] - 4, $base, number_format( $r[4] ), 9.5, $t, $ink, 'right' );
			$p->text( $R - 4, $base, number_format( $r[7] ), 9.5, $t, $ink, 'right' );
			foreach ( $edge as $e ) {
				$p->line( $e, $y, $e, $y + $h, $ink, 0.6 );
			}
			$p->line( $x[0], $y + $h, $R, $y + $h, $ink, 0.6 );
		};

		// The top of the first page.
		$p->text( $p->w / 2, 52, strtoupper( $s( 'company_name' ) ?: self::shop() ), 17, true, $green, 'center' );
		$p->text( $p->w / 2, 82, $s( 'shop_address' ), 9, false, $ink, 'center' );
		$p->text( $p->w / 2, 96, 'Tel :' . $s( 'shop_phone' ), 9, false, $ink, 'center' );
		$p->text( $p->w / 2, 119, 'Email :' . $s( 'shop_email' ), 9, false, $ink, 'center' );
		$p->line( $L, 132.5, $R, 132.5, $navy, 2.2 );
		$tw = AH_Pdf::width( $who . ' Statement ', 11 );
		$p->text( 289 - $tw / 2, 155, $who . ' Statement ', 11, false, $ink );
		$p->line( 289 - $tw / 2, 157.5, 289 + $tw / 2, 157.5, $ink, 0.7 );
		$p->text( 176.5, 177, $who . ' Name :', 9, true, $ink );
		$p->text( 176.5 + AH_Pdf::width( $who . ' Name :  ', 9, true ), 177, strtoupper( $name ), 10, 'times-bold', $ink );
		$lab = 'For the Period starting : ';
		$p->text( 176.5, 196.5, $lab, 9, true, $ink );
		$px = 176.5 + AH_Pdf::width( $lab, 9, true );
		$p->text( $px, 196.5, self::venus_day( $from ), 9, 'times-bold', $ink );
		$px += AH_Pdf::width( self::venus_day( $from ) . '   ', 9, 'times-bold' );
		$p->text( $px, 196.5, 'Ending: ', 9, true, $ink );
		$px += AH_Pdf::width( 'Ending: ', 9, true );
		$p->text( $px, 196.5, self::venus_day( $to ), 9, 'times-bold', $ink );

		$y = 207;
		$cell( $y, null, true );
		$y += $rh;
		$bal = 0;
		$deb = 0;
		$cre = 0;
		foreach ( $rows as $r ) {
			$box = $boxes( $r );
			// The row is as high as its longest box.
			$h   = $rh + ( max( array_map( 'count', $box ) ) - 1 ) * $lh;
			if ( $y + $h > 700 ) {
				$foot();
				$p->add_page();
				$y = 35;
				$cell( $y, null, true );
				$y += $rh;
			}
			$bal += $r[4] - $r[5];
			$deb += $r[4];
			$cre += $r[5];
			$r[6] = $r[6] ?? '';
			$r[7] = $bal;
			$cell( $y, $r, false, false, $box, $h );
			$y += $h;
		}
		if ( $y + $rh + 24 > 700 ) {
			$foot();
			$p->add_page();
			$y = 35;
		}
		$cell( $y, array( $deb, $cre ), false, true );
		$y += $rh + 13;
		$p->text( $L, $y, 'Net Balance', 9, true, $ink );
		$p->text( $R - 4, $y, number_format( $bal ), 9.5, 'times-bold', $ink, 'right' );
		$foot();

		$tag = $from === $to ? $from : $from . '-to-' . $to;
		return array( $p->output(), $who . ' Statement-' . sanitize_file_name( $name ) . '-' . $tag . '.pdf' );
	}
}
