<?php
/**
 * The whole story behind one alert.
 *
 * "Returned goods received at the store" says nothing about which
 * order, whose, or what came back. This adds it: the customer, the
 * goods, the reason, the money, who did it, and how the matter stands
 * now, so an alert already dealt with says so.
 */

defined( 'ABSPATH' ) || exit;

class AH_Alerts {

	const MOST_ITEMS = 3;

	/** How an order stands now, in a word or two. */
	const ORDER = array(
		'pending_payment'  => array( 'Not paid yet', 'warn' ),
		'paid'             => array( 'Paid', 'ok' ),
		'payment_verified' => array( 'At the store', 'info' ),
		'released'         => array( 'Completed', 'ok' ),
		'cancelled'        => array( 'Cancelled', 'bad' ),
		'rejected'         => array( 'Sent back', 'bad' ),
		'refunded'         => array( 'Money given back', 'off' ),
	);

	const RETURNS = array(
		'asked'    => array( 'Waiting for the store', 'warn' ),
		'received' => array( 'Waiting for Accounts', 'warn' ),
		'refunded' => array( 'Return approved', 'ok' ),
		'refused'  => array( 'Return refused', 'bad' ),
	);

	const NOTICES = array(
		'pending'   => array( 'Not checked yet', 'warn' ),
		'confirmed' => array( 'Received', 'ok' ),
		'rejected'  => array( 'Not received', 'bad' ),
	);

	const ASKS = array(
		'pending'   => array( 'Waiting for an answer', 'warn' ),
		'approved'  => array( 'Approved', 'ok' ),
		'rejected'  => array( 'Refused', 'bad' ),
		'withdrawn' => array( 'Taken back', 'off' ),
	);

	/**
	 * Everything about one event. The store never sees money, so for it
	 * every amount is left out.
	 *
	 * `todo` is true when this desk still has something to do about it.
	 */
	public static function detail( $event, $order, $desk ) {
		$action = (string) $event['action'];
		$money  = 'store' !== $desk;
		$desk   = 'cashier' === $desk ? 'accounts' : $desk;
		$out    = array(
			'by'       => (string) $event['handler_name'],
			'customer' => '',
			'phone'    => '',
			'items'    => array(),
			'more'     => 0,
			'reason'   => '',
			'amount'   => 0,
			'state'    => '',
			'tone'     => 'off',
			'todo'     => false,
			'note'     => self::note( $event ),
		);

		if ( $order ) {
			$status          = AH_Statuses::to_api( $order->get_status() );
			$out['customer'] = AH_Shape::text( $order->get_meta( '_ah_company_name' ) ?: trim( $order->get_formatted_billing_full_name() ) ) ?: 'Walk-in customer';
			$out['phone']    = (string) $order->get_billing_phone();
			$out['placedBy'] = AH_Members::line( $order );
			$out['amount']   = AH_Shape::money( $order->get_total() );
			list( $out['state'], $out['tone'] ) = self::ORDER[ $status ] ?? array( '', 'off' );
			$out['todo'] = ( 'accounts' === $desk && 'pending_payment' === $status ) || ( 'store' === $desk && 'payment_verified' === $status );
			$lines = null;

			if ( 0 === strpos( $action, 'return_' ) ) {
				$out['todo'] = false;
				$r = self::return_of( $event );
				if ( $r ) {
					$lines         = json_decode( (string) $r['goods'], true ) ?: array();
					$out['reason'] = (string) $r['reason'];
					$out['amount'] = (int) $r['amount'];
					list( $out['state'], $out['tone'] ) = self::RETURNS[ $r['status'] ] ?? array( '', 'off' );
					$out['todo'] = ( 'received' === $r['status'] && 'accounts' === $desk ) || ( 'asked' === $r['status'] && 'store' === $desk );
					$out['note'] = 'return_received' === $action ? (string) $r['store_note'] : ( 'return_refused' === $action ? (string) $r['reply'] : '' );
				}
			} elseif ( 0 === strpos( $action, 'store_' ) ) {
				$out['reason'] = AH_Shape::short_reason( $order );
				$out['note']   = self::rest( $out['note'], $out['reason'] );
			} elseif ( 'released' === $action ) {
				$out['note'] = self::rest( $out['note'], '' );
			} elseif ( 0 === strpos( $action, 'discount_' ) ) {
				$out['todo'] = false;
				$d = self::last( 'discounts', 'order_id', $order->get_id() );
				if ( $d ) {
					$out['amount'] = (int) ( 'approved' === $d['status'] ? $d['given'] : $d['asked'] );
					$out['reason'] = (string) $d['note'];
					$out['note']   = (string) $d['reply'];
					list( $out['state'], $out['tone'] ) = self::ASKS[ $d['status'] ] ?? array( '', 'off' );
					$out['todo'] = 'pending' === $d['status'] && 'manager' === $desk;
				}
			}
			self::goods( $out, $order, $lines );
		}

		if ( 'loan_payment_told' === $action && preg_match( '/^(PD-\d+)/', (string) $event['notes'], $m ) ) {
			$n = self::notice( $m[1] );
			if ( $n ) {
				$u               = get_user_by( 'id', (int) $n['customer_id'] );
				$out['number']   = $m[1];
				$out['customer'] = $u ? $u->display_name : $out['by'];
				$out['phone']    = $u ? (string) get_user_meta( $u->ID, 'ah_phone', true ) : '';
				$out['amount']   = (int) $n['amount'];
				$out['by']       = '';
				$out['note']     = 'someone' === $n['how']
					? trim( 'Cash, brought by ' . $n['payer_name'] . ' ' . $n['payer_phone'] )
					: ( 'bank' === $n['how'] ? 'Bank' : 'Mobile money' ) . ' · ' . $n['ref'];
				list( $out['state'], $out['tone'] ) = self::NOTICES[ $n['status'] ] ?? array( '', 'off' );
				$out['todo'] = 'pending' === $n['status'] && 'accounts' === $desk;
			}
		} elseif ( 'approval_requested' === $action && preg_match( '/^#(\d+)/', (string) $event['notes'], $m ) ) {
			$a = self::last( 'approvals', 'id', (int) $m[1] );
			if ( $a ) {
				$out['amount']   = (int) $a['amount'];
				$out['customer'] = $out['customer'] ?: (string) $a['party_name'];
				list( $out['state'], $out['tone'] ) = self::ASKS[ $a['status'] ] ?? array( '', 'off' );
				$out['todo'] = 'pending' === $a['status'] && 'manager' === $desk;
			}
		}

		if ( ! $money ) {
			$out['amount'] = 0;
			$out['note']   = trim( preg_replace( '/UGX\s*[\d,]+/', '', $out['note'] ) );
		}
		return $out;
	}

	/** One line for a phone message: what came back, or what was ordered. */
	public static function goods_line( $order, $lines = null ) {
		$out = array( 'items' => array(), 'more' => 0 );
		self::goods( $out, $order, $lines );
		$bits = array_map( function ( $i ) { return AH_Stock::qty_text( $i['qty'] ) . ' ' . $i['unit'] . ' ' . $i['name']; }, $out['items'] );
		return implode( ', ', $bits ) . ( $out['more'] ? ' + ' . $out['more'] . ' more' : '' );
	}

	private static function goods( &$out, $order, $lines ) {
		foreach ( $order->get_items() as $id => $item ) {
			if ( null !== $lines && empty( $lines[ $id ] ) ) {
				continue;
			}
			if ( count( $out['items'] ) >= self::MOST_ITEMS ) {
				$out['more']++;
				continue;
			}
			$product = $item->get_product();
			$asked   = $item->get_meta( '_ah_qty_ordered' );
			$out['items'][] = array(
				'name'    => AH_Shape::text( $item->get_name() ),
				'unit'    => $product ? ( $product->get_attribute( 'unit' ) ?: 'pc' ) : 'pc',
				'qty'     => null !== $lines ? (float) $lines[ $id ] : ( '' !== (string) $asked ? (float) $asked : (float) $item->get_quantity() ),
				'missing' => null !== $lines ? 0 : (float) $item->get_meta( '_ah_qty_not_given' ),
			);
		}
	}

	/** The note, unless it only says again what the rest already says. */
	private static function note( $event ) {
		$note = trim( (string) $event['notes'] );
		if ( in_array( $event['action'], array( 'placed', 'counter_sale', 'store_received', 'looked_up', 'verified' ), true ) || 0 === strpos( $note, 'Receipt ' ) ) {
			return '';
		}
		return $note;
	}

	/** What is left of a note without the goods and the reason, which show by themselves. */
	private static function rest( $note, $reason ) {
		return implode( ' · ', array_filter( explode( ' · ', $note ), function ( $bit ) use ( $reason ) {
			return '' !== trim( $bit ) && $bit !== $reason && ! preg_match( '/^\d/', $bit );
		} ) );
	}

	/**
	 * The return an event is about. An order can have several, and the
	 * event keeps only the order, so the one whose own time is nearest.
	 */
	private static function return_of( $event ) {
		global $wpdb;
		static $memo = array();
		$oid = (int) $event['order_id'];
		if ( ! isset( $memo[ $oid ] ) ) {
			$memo[ $oid ] = (array) $wpdb->get_results( $wpdb->prepare( 'SELECT * FROM ' . AH_Install::table( 'returns' ) . ' WHERE order_id = %d', $oid ), ARRAY_A );
		}
		$col  = array( 'return_asked' => 'created_at', 'return_received' => 'received_at' )[ $event['action'] ] ?? 'decided_at';
		$at   = strtotime( $event['created_at'] );
		$best = null;
		$gap  = PHP_INT_MAX;
		foreach ( $memo[ $oid ] as $r ) {
			if ( empty( $r[ $col ] ) ) {
				continue;
			}
			$g = abs( strtotime( $r[ $col ] ) - $at );
			if ( $g < $gap ) {
				$gap  = $g;
				$best = $r;
			}
		}
		return $best;
	}

	/** A payment a customer told us about, by its PD number. */
	private static function notice( $pd ) {
		global $wpdb;
		$t = AH_Install::table( 'pay_notices' );
		return $wpdb->get_row( $wpdb->prepare( "SELECT * FROM {$t} WHERE number = %s", $pd ), ARRAY_A )
			?: $wpdb->get_row( $wpdb->prepare( "SELECT * FROM {$t} WHERE id = %d AND (number IS NULL OR number = '')", (int) substr( $pd, 3 ) ), ARRAY_A );
	}

	private static function last( $table, $col, $id ) {
		global $wpdb;
		return $wpdb->get_row( $wpdb->prepare( 'SELECT * FROM ' . AH_Install::table( $table ) . " WHERE {$col} = %d ORDER BY id DESC LIMIT 1", $id ), ARRAY_A );
	}
}
