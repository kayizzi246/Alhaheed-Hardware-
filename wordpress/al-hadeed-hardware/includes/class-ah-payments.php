<?php
/**
 * Every payment in one list, newest first: money for orders, money on
 * credit, and money customers say they sent. Each has its PD number and
 * says if the shop received it.
 *
 *   received  the money came (told more than came: the rest is 'missing')
 *   waiting   a customer says they paid; nobody has checked yet
 *   not       Accounts did not get the money
 *   back      it came, and was given back (the order was cancelled)
 *
 * Only reads. The money itself is taken in AH_Flow and AH_Credit.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Payments {

	const PER_PAGE = 50;

	public static function routes() {
		register_rest_route( AH_Rest::NS, '/payments', array(
			'methods'             => WP_REST_Server::READABLE,
			'permission_callback' => AH_Rest::desk( array( 'accounts', 'cashier', 'manager' ) ),
			'callback'            => array( __CLASS__, 'index' ),
		) );
	}

	/**
	 * The three places money is kept, as one table. Text is brought to
	 * one collation: the tables may have been made by different versions.
	 */
	private static function all() {
		global $wpdb;
		$pay = AH_Install::table( 'payments' );
		$ce  = AH_Install::table( 'credit_entries' );
		$pn  = AH_Install::table( 'pay_notices' );
		$t   = function ( $x ) {
			return "CONVERT(COALESCE({$x},'') USING utf8mb4) COLLATE utf8mb4_unicode_ci";
		};
		$pd = "COALESCE(NULLIF(n.number,''), CONCAT('PD-', LPAD(n.id, 5, '0')))";

		// Who paid for an order: the name on the order.
		$hpos = class_exists( '\Automattic\WooCommerce\Utilities\OrderUtil' )
			&& \Automattic\WooCommerce\Utilities\OrderUtil::custom_orders_table_usage_is_enabled();
		if ( $hpos ) {
			$join = "LEFT JOIN {$wpdb->prefix}wc_order_addresses a ON a.order_id = p.order_id AND a.address_type = 'billing'";
			$name = "CONCAT_WS(' ', a.first_name, a.last_name)";
			$tel  = 'a.phone';
		} else {
			$join = "LEFT JOIN {$wpdb->postmeta} f ON f.post_id = p.order_id AND f.meta_key = '_billing_first_name'
				LEFT JOIN {$wpdb->postmeta} l ON l.post_id = p.order_id AND l.meta_key = '_billing_last_name'
				LEFT JOIN {$wpdb->postmeta} h ON h.post_id = p.order_id AND h.meta_key = '_billing_phone'";
			$name = "CONCAT_WS(' ', f.meta_value, l.meta_value)";
			$tel  = 'h.meta_value';
		}
		$mine = "LEFT JOIN {$wpdb->users} u ON u.ID = %s.customer_id LEFT JOIN {$wpdb->usermeta} m ON m.user_id = u.ID AND m.meta_key = 'ah_phone'";

		// Sent back by Accounts has their reason and an event; a cancelled
		// order's payment was real money, given back.
		$ev    = AH_Install::table( 'events' );
		$money = "IF(p.method = 'cash', LEAST(p.amount_paid, p.amount_due), p.amount_paid)";
		$state = "CASE WHEN p.verified = 1 THEN 'received' WHEN p.verified = 0 THEN 'waiting'
			WHEN EXISTS (SELECT 1 FROM {$ev} e WHERE e.order_id = p.order_id AND e.action = 'rejected' AND e.created_at >= p.created_at) THEN 'not' ELSE 'back' END";

		$orders = "SELECT 'order' AS src, p.id AS id, {$t('p.receipt_no')} AS number, {$t('p.receipt_no')} AS receipt, p.order_id AS order_id,
			{$t($name)} AS customer, {$t($tel)} AS phone, {$t('p.method')} AS method, {$t('p.transaction_ref')} AS ref,
			{$money} AS told, IF(p.verified = 1, {$money}, 0) AS got, {$t($state)} AS status,
			{$t('p.cashier_name')} AS by_name, {$t('p.verify_remarks')} AS reason, p.created_at AS at
			FROM {$pay} p {$join} WHERE p.method <> 'credit'";

		$credit = "SELECT 'credit', c.id, {$t("IF(n.id IS NULL, c.receipt_no, {$pd})")}, {$t('c.receipt_no')}, c.order_id,
			{$t('u.display_name')}, {$t('m.meta_value')}, {$t('c.method')}, {$t('c.ref')},
			GREATEST(-c.amount, COALESCE(n.told, 0)), -c.amount, {$t("'received'")},
			{$t('c.user_name')}, {$t("''")}, c.created_at
			FROM {$ce} c LEFT JOIN {$pn} n ON n.receipt_no = c.receipt_no AND n.status = 'confirmed' AND n.customer_id = c.customer_id
			" . sprintf( $mine, 'c' ) . " WHERE c.kind = 'payment'";

		$told = "SELECT 'told', n.id, {$t($pd)}, {$t("''")}, 0,
			{$t('u.display_name')}, {$t('m.meta_value')}, {$t("CASE n.how WHEN 'mtn' THEN 'mtn_momo' WHEN 'airtel' THEN 'airtel_money' WHEN 'bank' THEN 'bank' ELSE 'cash' END")}, {$t('n.ref')},
			n.amount, 0, {$t("IF(n.status = 'rejected', 'not', 'waiting')")},
			{$t('n.decided_name')}, {$t('n.reason')}, n.created_at
			FROM {$pn} n " . sprintf( $mine, 'n' ) . " WHERE n.status <> 'confirmed'";

		return "({$orders} UNION ALL {$credit} UNION ALL {$told}) AS x";
	}

	public static function index( $req ) {
		global $wpdb;
		$where = array( '1=1' );
		$args  = array();
		foreach ( array( 'from' => '>=', 'to' => '<=' ) as $k => $op ) {
			$v = (string) $req->get_param( $k );
			if ( preg_match( '/^\d{4}-\d{2}-\d{2}$/', $v ) ) {
				$where[] = "x.at {$op} %s";
				$args[]  = $v . ( 'from' === $k ? ' 00:00:00' : ' 23:59:59' );
			}
		}
		// Every word must be found somewhere: PD number, name, phone, SMS
		// code, order number or the amount.
		foreach ( array_slice( preg_split( '/\s+/', trim( sanitize_text_field( (string) $req->get_param( 'q' ) ) ), -1, PREG_SPLIT_NO_EMPTY ), 0, 5 ) as $word ) {
			$like = '%' . $wpdb->esc_like( $word ) . '%';
			$or   = 'x.number LIKE %s OR x.receipt LIKE %s OR x.customer LIKE %s OR x.phone LIKE %s OR x.ref LIKE %s';
			array_push( $args, $like, $like, $like, $like, $like );
			if ( preg_match( '/^(?:ORD|AH)-?(\d+)$/i', $word, $m ) ) {
				$or    .= ' OR x.order_id = %d';
				$args[] = (int) $m[1];
			}
			$digits = str_replace( ',', '', $word );
			if ( ctype_digit( $digits ) ) {
				$or .= ' OR x.told = %d OR x.got = %d';
				array_push( $args, (int) $digits, (int) $digits );
			}
			$where[] = "({$or})";
		}
		$from = 'FROM ' . self::all() . ' WHERE ' . implode( ' AND ', $where );
		$run  = function ( $sql, $more = array() ) use ( $wpdb, $args ) {
			$all = array_merge( $args, $more );
			return (array) $wpdb->get_results( $all ? $wpdb->prepare( $sql, $all ) : $sql, ARRAY_A );
		};

		// The figures on top: the same days and words, whatever the filter.
		$sum = array();
		foreach ( array( 'received', 'waiting', 'not', 'back' ) as $s ) {
			$sum[ $s ] = array( 'count' => 0, 'amount' => 0 );
		}
		$missing = 0;
		foreach ( $run( "SELECT x.status, COUNT(*) AS c, SUM(x.told) AS told, SUM(x.got) AS got {$from} GROUP BY x.status" ) as $r ) {
			$ok = 'received' === $r['status'];
			$sum[ $r['status'] ] = array( 'count' => (int) $r['c'], 'amount' => (int) ( $ok ? $r['got'] : $r['told'] ) );
			if ( $ok ) {
				$missing = (int) $r['told'] - (int) $r['got'];
			}
		}

		$status = (string) $req->get_param( 'status' );
		$only   = isset( $sum[ $status ] );
		$total  = $only ? $sum[ $status ]['count'] : array_sum( array_column( $sum, 'count' ) );
		$pages  = max( 1, (int) ceil( $total / self::PER_PAGE ) );
		$page   = min( $pages, max( 1, (int) $req->get_param( 'page' ) ) );
		$more   = $only ? array( $status ) : array();
		array_push( $more, self::PER_PAGE, ( $page - 1 ) * self::PER_PAGE );
		$rows = $run( "SELECT x.* {$from}" . ( $only ? ' AND x.status = %s' : '' ) . ' ORDER BY x.at DESC, x.src, x.id DESC LIMIT %d OFFSET %d', $more );

		$out = array();
		foreach ( $rows as $r ) {
			$order = (int) $r['order_id'] ? wc_get_order( (int) $r['order_id'] ) : null;
			$out[] = array(
				'key'      => $r['src'] . '-' . $r['id'],
				'number'   => $r['number'],
				// The receipt to print. Only money that came has one.
				'receipt'  => 'received' === $r['status'] ? $r['receipt'] : '',
				'for'      => 'order' === $r['src'] ? 'order' : 'credit',
				'orderId'  => $order ? $order->get_id() : null,
				'orderNo'  => $order ? AH_Shape::order_no( $order ) : '',
				'customer' => ( $order ? (string) $order->get_meta( '_ah_company_name' ) : '' ) ?: trim( $r['customer'] ),
				'phone'    => $r['phone'],
				'method'   => $r['method'],
				// Cash brought in has its own PD number as the code: not shown twice.
				'ref'      => $r['ref'] === $r['number'] ? '' : $r['ref'],
				'told'     => (int) $r['told'],
				'got'      => (int) $r['got'],
				'missing'  => 'received' === $r['status'] ? max( 0, (int) $r['told'] - (int) $r['got'] ) : 0,
				'status'   => $r['status'],
				'by'       => $r['by_name'],
				'reason'   => $r['reason'],
				'at'       => $r['at'],
			);
		}
		return array( 'payments' => $out, 'summary' => $sum + array( 'missing' => $missing ), 'total' => $total, 'page' => $page, 'pages' => $pages );
	}
}
