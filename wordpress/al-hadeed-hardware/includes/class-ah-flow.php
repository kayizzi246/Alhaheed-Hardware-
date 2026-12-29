<?php
/**
 * The order flow: Cashier → Accounts → Store Manager.
 *
 * Every rule about who may move an order, and when, lives here. The
 * desk screens and the REST API both call these four methods and
 * neither gets to decide for itself — which is why a cashier cannot
 * release goods by typing a URL, and why an order cannot be verified
 * twice.
 *
 *   receive_payment()  pending      → ah-paid       (+ receipt, cash book)
 *   verify_payment()   ah-paid      → ah-verified   (or ah-rejected, back)
 *   release_order()    ah-verified  → completed     (+ stock reduced)
 *   cancel_order()     any early    → cancelled
 *
 * Each one writes an audit event, texts the customer, and leaves the
 * order where the next desk will find it.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Flow {

	public static function init() {
		// A website order arriving at checkout belongs to the cashier,
		// and the customer should be told so straight away.
		add_action( 'woocommerce_checkout_order_processed', array( __CLASS__, 'on_new_order' ), 10, 1 );
		add_action( 'woocommerce_store_api_checkout_order_processed', array( __CLASS__, 'on_new_order' ), 10, 1 );
	}

	/**
	 * A new website order: stamp it with the shop's own order number and
	 * text the customer what to do next.
	 */
	/**
	 * @param WC_Order|int $order
	 * @param bool         $notify Text the customer. The app's ordering
	 *                             routes text them themselves (they need to
	 *                             report whether it went), so they pass
	 *                             false — before, every app order sent the
	 *                             same "order placed" text twice.
	 */
	public static function on_new_order( $order, $notify = true ) {
		$order = is_numeric( $order ) ? wc_get_order( $order ) : $order;
		if ( ! $order ) {
			return;
		}
		if ( $order->get_meta( '_ah_order_no' ) ) {
			return; // already handled
		}

		$order->update_meta_data( '_ah_order_no', 'ORD-' . $order->get_order_number() );

		// Only if nobody has already said where it came from. This used
		// to overwrite unconditionally, and since it runs after the
		// ordering routes have stamped an order 'app', every order
		// placed on the phone was filed as a website order.
		if ( ! $order->get_meta( '_ah_source' ) ) {
			$order->update_meta_data( '_ah_source', 'web' );
		}
		$order->save();

		self::log_event(
			$order->get_id(),
			'customer',
			'placed',
			null,
			'pending_payment',
			null,
			$order->get_item_count() . ' item(s)'
		);
		do_action( 'ah_order_placed', $order );

		$phone = $order->get_billing_phone();
		if ( $phone && $notify ) {
			AH_Sms::send( $phone, AH_Sms::order_placed_message( $order ) );
		}
	}

	// -----------------------------------------------------------------
	// 1. Cashier takes the money
	// -----------------------------------------------------------------

	/**
	 * @param int    $order_id
	 * @param array  $args method, amount_paid, transaction_ref
	 * @param int    $cashier_id
	 * @return array|WP_Error the order, as the clients read it
	 */
	/**
	 * One payment at a time per order: a double click, or two people at
	 * once, must not take the money twice. The second waits, then finds
	 * the order already paid.
	 */
	public static function receive_payment( $order_id, $args, $cashier_id ) {
		global $wpdb;
		$lock = 'ah_pay_' . (int) $order_id;
		if ( ! $wpdb->get_var( $wpdb->prepare( 'SELECT GET_LOCK(%s, 10)', $lock ) ) ) {
			return new WP_Error( 'ah_busy', 'This order is being paid right now. Wait a moment.', array( 'status' => 409 ) );
		}
		try {
			// Read fresh: the order may have changed while we waited.
			clean_post_cache( (int) $order_id );
			if ( function_exists( 'wp_cache_delete' ) ) {
				wp_cache_delete( (int) $order_id, 'orders' );
			}
			return self::receive_payment_now( $order_id, $args, $cashier_id );
		} finally {
			$wpdb->query( $wpdb->prepare( 'SELECT RELEASE_LOCK(%s)', $lock ) );
		}
	}

	private static function receive_payment_now( $order_id, $args, $cashier_id ) {
		$order = wc_get_order( $order_id );
		if ( ! $order ) {
			return new WP_Error( 'ah_not_found', 'Order not found', array( 'status' => 404 ) );
		}

		$status = AH_Statuses::to_api( $order->get_status() );
		if ( ! in_array( $status, array( 'pending_payment', 'rejected' ), true ) ) {
			return new WP_Error(
				'ah_wrong_stage',
				sprintf( 'Order %s is already %s', AH_Shape::order_no( $order ), AH_Statuses::label_of( $order->get_status() ) ),
				array( 'status' => 409 )
			);
		}

		// The ECN number from Venus: every approved order carries one, and
		// one ECN belongs to one order. Without it nothing is approved.
		$ecn = self::clean_ecn( $args['ecn'] ?? '' );
		if ( '' === $ecn ) {
			return new WP_Error( 'ah_ecn_required', 'Type the invoice number from Venus. You cannot finish the order without it.', array( 'status' => 400 ) );
		}
		$used = self::ecn_used( $ecn, $order->get_id() );
		if ( $used ) {
			return $used;
		}
		$args['ecn'] = $ecn;

		// Stock is held only once an order is paid. Two people can order
		// the last 10 bags; the second to pay must not be sold goods
		// that are already sold. Checked again now, unless the manager
		// already said yes for this order.
		$short = self::not_enough_stock( $order );
		if ( $short ) {
			return new WP_Error( 'ah_no_stock', $short, array( 'status' => 409 ) );
		}

		// A discount the customer asked for does not hold the order up: it
		// goes through at its price. If the manager says yes later, the
		// discount comes off the customer's credit (AH_Discounts::approve).

		$method = isset( $args['method'] ) ? $args['method'] : '';
		if ( ! in_array( $method, array( 'cash', 'mobile_money', 'bank', 'card', 'credit' ), true ) ) {
			return new WP_Error( 'ah_bad_method', 'Unknown payment method', array( 'status' => 400 ) );
		}

		$ref = isset( $args['transaction_ref'] ) ? AH_Proofs::normalise_ref( $args['transaction_ref'] ) : '';
		// Mobile money and card leave a reference behind. Without it
		// Accounts has nothing to match against the statement, and the
		// order would stall there instead of here.
		if ( in_array( $method, array( 'mobile_money', 'bank', 'card' ), true ) && '' === $ref ) {
			return new WP_Error(
				'ah_ref_required',
				'Type the code from the SMS or the card slip',
				array( 'status' => 400 )
			);
		}

		// One mobile money transaction pays for one order. Used twice,
		// the shop has a receipt for money it received once — by mistake
		// or otherwise, and Accounts would only find out at month end.
		if ( '' !== $ref ) {
			$used = AH_Proofs::already_used( $ref, $order->get_id() );
			if ( $used ) {
				$other = wc_get_order( (int) $used['order_id'] );
				return new WP_Error(
					'ah_ref_used',
					sprintf(
						'Code %s already paid for order %s (receipt %s). Check the code.',
						$ref,
						$other ? AH_Shape::order_no( $other ) : '#' . $used['order_id'],
						$used['receipt_no']
					),
					array( 'status' => 409 )
				);
			}
		}

		$due  = AH_Shape::money( $order->get_total() );
		$paid = isset( $args['amount_paid'] ) ? (int) $args['amount_paid'] : $due;

		// On account: no money now. Late or over the limit is allowed and
		// written down; stopped credit needs the manager.
		// Part paid now, the rest on the loan: only the rest counts
		// against the limit. Everything about the part is checked here,
		// before anything is written.
		$paid_now = 0;
		if ( 'credit' === $method ) {
			$paid_now   = max( 0, min( (int) ( $args['paid_now'] ?? 0 ), $due ) );
			$now_method = (string) ( $args['paid_method'] ?? 'cash' ) ?: 'cash';
			$now_ref    = trim( (string) ( $args['paid_ref'] ?? '' ) );
			if ( $paid_now > 0 ) {
				if ( ! in_array( $now_method, array( 'cash', 'mobile_money', 'bank', 'card', 'cheque' ), true ) ) {
					return new WP_Error( 'ah_bad_method', 'Choose how the part was paid', array( 'status' => 400 ) );
				}
				if ( 'cash' !== $now_method && strlen( $now_ref ) < 3 ) {
					return new WP_Error( 'ah_ref_required', 'Type the code for the part paid now', array( 'status' => 400 ) );
				}
				if ( '' !== $now_ref && AH_Proofs::already_used( $now_ref, 0 ) ) {
					return new WP_Error( 'ah_ref_used', sprintf( 'Code %s was already used. Check the number.', $now_ref ), array( 'status' => 409 ) );
				}
				if ( ! $order->get_customer_id() ) {
					return new WP_Error( 'ah_no_customer', 'This sale has no customer. Choose the customer first.', array( 'status' => 400 ) );
				}
			}
			// Waits for the owner only when they refused it before, or the
			// credit is stopped.
			$gate = AH_Approvals::credit_gate( $order, $args, $cashier_id, $due - $paid_now );
			if ( is_wp_error( $gate ) ) {
				return $gate;
			}
			if ( is_array( $gate ) ) {
				return AH_Shape::order( wc_get_order( $order->get_id() ), true );
			}
			if ( empty( $args['approved'] ) ) {
				$refused = AH_Credit::check( $order, $due - $paid_now, $args['override'] ?? '', $cashier_id );
				if ( $refused ) {
					return $refused;
				}
			}
			$paid = $due;
		}
		// Only cash can be more than the bill (the rest is change). A
		// transfer or a card is for the bill: more would be sales that
		// never happened.
		if ( 'cash' !== $method && 'credit' !== $method && $paid > $due ) {
			return new WP_Error( 'ah_too_much', sprintf( 'The bill is %s. Type that amount.', self::money_label( $due ) ), array( 'status' => 400 ) );
		}
		if ( $paid < $due ) {
			return new WP_Error(
				'ah_short_payment',
				sprintf( 'That is %s short of the %s due', self::money_label( $due - $paid ), self::money_label( $due ) ),
				array( 'status' => 400 )
			);
		}

		global $wpdb;
		$cashier    = get_user_by( 'id', $cashier_id );
		$now        = current_time( 'mysql' );
		// A credit sale takes no money, so it is not a payment: it must
		// not burn a PD receipt number and must not mark the order paid.
		// The loan itself is the record. The payments row still needs a
		// reference for its own unique key, so on credit it carries the
		// order number, which is never shown as a receipt (receipts and
		// the Payments list skip credit rows) and never counted as money.
		$receipt_no = ( 'credit' === $method ) ? AH_Shape::order_no( $order ) : self::next_receipt_no();

		$wpdb->insert(
			AH_Install::table( 'payments' ),
			array(
				'order_id'        => $order->get_id(),
				'receipt_no'      => $receipt_no,
				'amount_due'      => $due,
				'amount_paid'     => $paid,
				'method'          => $method,
				'transaction_ref' => $ref ? $ref : null,
				'ecn'             => $ecn,
				'proof_file'      => ! empty( $args['proof_file'] ) ? $args['proof_file'] : null,
				'cashier_id'      => $cashier_id,
				'cashier_name'    => $cashier ? $cashier->display_name : '',
				'verified'        => 0,
				'created_at'      => $now,
			)
		);
		$payment_id = $wpdb->insert_id;

		// The cash book is the thing the shop reconciles at close of
		// day, so the money is entered the moment it is taken. A credit
		// sale takes no money, so it goes on the customer's account.
		$part_receipt = '';
		if ( 'credit' === $method ) {
			AH_Credit::charge( $order, $due, $receipt_no, $cashier_id );
			if ( $paid_now > 0 ) {
				$part_receipt = AH_Credit::take( (int) $order->get_customer_id(), $paid_now, $now_method, $now_ref, 'Paid at the counter for order ' . AH_Shape::order_no( $order ), true, $order->get_id(), $cashier_id );
				if ( is_wp_error( $part_receipt ) ) {
					// The sale is on the loan in full; the part can still be
					// taken on the Credit page. Said, not hidden.
					$order->add_order_note( 'Part payment not saved: ' . $part_receipt->get_error_message() );
					$part_receipt = '';
				} else {
					$order->update_meta_data( '_ah_paid_now', $paid_now );
					$order->update_meta_data( '_ah_paid_now_receipt', $part_receipt );
				}
			}
		} else $wpdb->insert(
			AH_Install::table( 'cash_book' ),
			array(
				'entry_date'  => current_time( 'Y-m-d' ),
				'details'     => sprintf( '%s · Order %s', $receipt_no, AH_Shape::order_no( $order ) ),
				// Cash handed over above the bill went back as change: the
				// drawer keeps only what was due.
				'cash_in'     => 'cash' === $method ? min( $paid, $due ) : $paid,
				'cash_out'    => 0,
				'method'      => $method,
				'order_id'    => $order->get_id(),
				'payment_id'  => $payment_id,
				'recorded_by' => $cashier_id,
				'created_at'  => $now,
			)
		);

		// Finished without the owner: a loan request for it is no longer
		// needed, and nothing says it still waits.
		if ( empty( $args['approved'] ) && class_exists( 'AH_Approvals' ) ) {
			AH_Approvals::withdraw_for_order( $order->get_id(), 'credit' === $method ? 'Finished at Accounts' : 'Paid by ' . $method . ' instead' );
			$asked = (array) $order->get_meta( '_ah_credit_approval' );
			if ( 'pending' === ( $asked['status'] ?? '' ) ) {
				$order->delete_meta_data( '_ah_credit_approval' );
			}
		}
		// Only a real payment stamps a receipt on the order. A credit
		// sale leaves it unstamped, so nothing counts the order as paid.
		if ( 'credit' !== $method ) {
			$order->update_meta_data( '_ah_receipt_no', $receipt_no );
		}
		$order->update_meta_data( '_ah_ecn', $ecn );
		if ( 'credit' === $method ) {
			$order->update_meta_data( '_ah_on_credit', 'yes' );
		}
		$order->set_status( 'ah-paid', 'credit' === $method ? 'Sold on loan at Accounts.' : 'Payment received at Accounts.' );
		$order->save();

		// One desk now: Accounts takes the money, and that is the check.
		// The order goes straight to the store, with one SMS to the
		// customer (the "checked, ready" one), not two.
		$flow_note = ( 'credit' === $method ) ? "On loan · Invoice {$ecn}" : "Receipt {$receipt_no} · Invoice {$ecn}";
		self::log_event( $order->get_id(), 'cashier', 'payment_received', 'pending_payment', 'paid', $cashier_id, $flow_note );
		self::verify_payment( $order->get_id(), true, 'Taken and checked by Accounts', $cashier_id );
		return AH_Shape::order( wc_get_order( $order->get_id() ), true );
	}

	// -----------------------------------------------------------------
	// 2. Accounts check it
	// -----------------------------------------------------------------

	public static function verify_payment( $order_id, $approve, $remarks, $user_id ) {
		global $wpdb;

		$order = wc_get_order( $order_id );
		if ( ! $order ) {
			return new WP_Error( 'ah_not_found', 'Order not found', array( 'status' => 404 ) );
		}
		if ( 'paid' !== AH_Statuses::to_api( $order->get_status() ) ) {
			return new WP_Error(
				'ah_wrong_stage',
				sprintf( 'Order %s is not waiting to be checked', AH_Shape::order_no( $order ) ),
				array( 'status' => 409 )
			);
		}

		$user    = get_user_by( 'id', $user_id );
		$payment = self::payment_for( $order->get_id() );

		if ( $payment ) {
			$wpdb->update(
				AH_Install::table( 'payments' ),
				array(
					'verified'       => $approve ? 1 : -1,
					'verified_by'    => $user_id,
					'verifier_name'  => $user ? $user->display_name : '',
					'verified_at'    => current_time( 'mysql' ),
					'verify_remarks' => $remarks ? $remarks : null,
				),
				array( 'id' => $payment['id'] )
			);
		}

		if ( $approve ) {
			$order->set_status( 'ah-verified', 'Payment checked by Accounts.' );
			$order->save();
			self::after_move( $order, 'accounts', 'verified', 'paid', 'payment_verified', $user_id, $remarks );
		} else {
			// A rejected payment goes back to the cashier, never
			// forward. The money is already in the till or it is not,
			// and that is the cashier's to sort out.
			$order->set_status( 'ah-rejected', 'Accounts could not match this payment.' );
			$order->save();

			// The cash book entry is reversed rather than deleted: the
			// shop needs to see that it happened and was undone.
			if ( $payment && 'credit' === $payment['method'] ) {
				AH_Credit::reverse_order( $order, 'Sent back by Accounts' . ( $remarks ? ': ' . $remarks : '' ) );
			} elseif ( $payment ) {
				$wpdb->insert(
					AH_Install::table( 'cash_book' ),
					array(
						'entry_date'  => current_time( 'Y-m-d' ),
						'details'     => sprintf( 'Reversal · %s · %s', $payment['receipt_no'], $remarks ? $remarks : 'payment not matched' ),
						'cash_in'     => 0,
						'cash_out'    => 'cash' === $payment['method'] ? min( (int) $payment['amount_paid'], (int) $payment['amount_due'] ) : (int) $payment['amount_paid'],
						'method'      => $payment['method'],
						'order_id'    => $order->get_id(),
						'payment_id'  => $payment['id'],
						'recorded_by' => $user_id,
						'created_at'  => current_time( 'mysql' ),
					)
				);
			}

			self::after_move( $order, 'accounts', 'rejected', 'paid', 'rejected', $user_id, $remarks );
		}

		return AH_Shape::order( $order, true );
	}

	// -----------------------------------------------------------------
	// 3. Store releases the goods
	// -----------------------------------------------------------------

	public static function release_order( $order_id, $args, $user_id ) {
		$order = wc_get_order( $order_id );
		if ( ! $order ) {
			return new WP_Error( 'ah_not_found', 'Order not found', array( 'status' => 404 ) );
		}
		if ( 'payment_verified' !== AH_Statuses::to_api( $order->get_status() ) ) {
			return new WP_Error(
				'ah_wrong_stage',
				sprintf( 'Accounts has not checked order %s yet', AH_Shape::order_no( $order ) ),
				array( 'status' => 409 )
			);
		}

		// Stock comes off the shelf when the goods leave it, not when the
		// order is placed, and only as much as leaves: a builder can take
		// ten lengths today and the other ten next week. Each delivery is
		// its own line in the stock book.
		$want    = isset( $args['lines'] ) && is_array( $args['lines'] ) ? $args['lines'] : null;
		$going   = array();
		$left    = 0;
		foreach ( $order->get_items() as $item_id => $item ) {
			$sold = (float) $item->get_quantity();
			$done = (float) $item->get_meta( '_ah_qty_released' );
			$rest = max( 0, round( $sold - $done, 2 ) );
			$now  = null === $want ? $rest : (float) ( $want[ $item_id ] ?? $want[ (string) $item_id ] ?? 0 );
			if ( $now < 0 || $now > $rest ) {
				return new WP_Error( 'ah_bad_qty', sprintf( 'Only %d of %s are still to deliver', $rest, $item->get_name() ), array( 'status' => 400 ) );
			}
			if ( $now > 0 ) {
				$going[] = array( $item, $now );
			}
			$left += $rest - $now;
		}
		if ( ! $going ) {
			return new WP_Error( 'ah_nothing', 'Choose what is being delivered now', array( 'status' => 400 ) );
		}

		$no = AH_Shape::order_no( $order );
		foreach ( $going as list( $item, $now ) ) {
			$product = $item->get_product();
			if ( $product ) {
				$sold_qty = max( 1, (float) $item->get_quantity() );
				AH_Stock::adjust( $product, -$now, 'sold', array(
					'order_id'   => $order->get_id(),
					'ref'        => $no,
					'unit_cost'  => (int) ( $item->get_meta( '_ah_unit_cost' ) ?: AH_Stock::cost_of( $product->get_id() ) ),
					'unit_price' => (int) round( (float) $item->get_total() / $sold_qty ),
					'note'       => ! empty( $args['collected_by'] ) ? 'Collected by ' . sanitize_text_field( $args['collected_by'] ) : '',
				) );
			}
			$item->update_meta_data( '_ah_qty_released', (float) $item->get_meta( '_ah_qty_released' ) + $now );
			$item->save();
		}

		if ( ! empty( $args['collected_by'] ) ) {
			$order->update_meta_data( '_ah_collected_by', sanitize_text_field( $args['collected_by'] ) );
		}
		if ( ! empty( $args['delivery_status'] ) ) {
			$order->update_meta_data( '_ah_delivery_status', sanitize_text_field( $args['delivery_status'] ) );
		}

		$what = implode( ', ', array_map( function ( $g ) { return $g[1] . ' ' . $g[0]->get_name(); }, $going ) );
		$comment = trim( sanitize_textarea_field( (string) ( $args['comment'] ?? '' ) ) );
		$note = trim( $what . ( ! empty( $args['collected_by'] ) ? ' · collected by ' . $args['collected_by'] : '' ) . ( '' !== $comment ? ' · Note: ' . $comment : '' ) );

		// Every release keeps its photo of the goods on the truck, the
		// store's comment, who and when.
		$who      = get_user_by( 'id', (int) $user_id );
		$releases = (array) $order->get_meta( '_ah_releases' );
		$releases[] = array(
			'at'      => current_time( 'mysql' ),
			'by'      => $who ? $who->display_name : '',
			'what'    => $what,
			'comment' => $comment,
			'photo'   => (string) ( $args['photo'] ?? '' ),
		);
		$order->update_meta_data( '_ah_releases', array_values( array_filter( $releases ) ) );

		if ( $left > 0 ) {
			// Part of it has gone; the order waits at the store for the rest.
			$order->update_meta_data( '_ah_part_released', 'yes' );
			$order->add_order_note( 'Part delivered: ' . $what );
			$order->save();
			self::log_event( $order->get_id(), 'store', 'part_released', 'payment_verified', 'payment_verified', $user_id, $note . " · {$left} still to deliver" );
			return AH_Shape::order( $order, true );
		}

		// Everything has gone. The stock was taken line by line above, so
		// WooCommerce is told not to take it again.
		$order->update_meta_data( '_order_stock_reduced', 'yes' );
		$order->set_status( 'completed', 'Goods released by the store.' );
		$order->save();

		self::after_move( $order, 'store', 'released', 'payment_verified', 'released', $user_id, $note );

		return AH_Shape::order( $order, true );
	}

	/**
	 * The store does not have it all: it says how many it CAN give of
	 * each item (0 = none). All 0 cancels the order. What is not given
	 * comes off the order (and off the loan); Accounts and the manager
	 * are told, to give money back and to check the stock.
	 *
	 * @param array  $have   { itemId: qty the store can give }
	 * @param string $reason the store's words
	 */
	public static function store_short( $order_id, $have, $reason, $user_id ) {
		$order = wc_get_order( $order_id );
		if ( ! $order ) {
			return new WP_Error( 'ah_not_found', 'Order not found', array( 'status' => 404 ) );
		}
		if ( 'payment_verified' !== AH_Statuses::to_api( $order->get_status() ) ) {
			return new WP_Error( 'ah_wrong_stage', 'This order is not at the store.', array( 'status' => 409 ) );
		}
		$reason = trim( sanitize_text_field( (string) $reason ) );
		if ( mb_strlen( $reason ) < 3 ) {
			return new WP_Error( 'ah_need_reason', 'Write why (for example: not on the shelf).', array( 'status' => 400 ) );
		}

		$cuts  = array();
		$value = 0;
		$left  = 0; // still to give after this
		foreach ( $order->get_items() as $item_id => $item ) {
			$sold = (float) $item->get_quantity();
			$done = (float) $item->get_meta( '_ah_qty_released' );
			$keep = array_key_exists( $item_id, (array) $have ) || array_key_exists( (string) $item_id, (array) $have )
				? round( (float) ( $have[ $item_id ] ?? $have[ (string) $item_id ] ), 2 )
				: $sold - $done;
			$keep = max( 0, min( $keep, $sold - $done ) ); // can give
			$new  = $done + $keep;                       // the order keeps
			$left += $keep;
			if ( $new >= $sold - 0.001 ) {
				continue;
			}
			$each = $sold > 0 ? (float) $item->get_total() / $sold : 0;
			$cut  = (int) round( $each * ( $sold - $new ) );
			if ( '' === (string) $item->get_meta( '_ah_qty_ordered' ) ) {
				// What was first ordered, for the statement.
				$item->update_meta_data( '_ah_qty_ordered', $sold );
				$item->update_meta_data( '_ah_total_ordered', (float) $item->get_total() );
			}
			$item->update_meta_data( '_ah_qty_not_given', (float) $item->get_meta( '_ah_qty_not_given' ) + ( $sold - $new ) );
			$item->set_quantity( $new );
			$item->set_subtotal( round( $each * $new ) );
			$item->set_total( round( $each * $new ) );
			$item->save();
			$value += $cut;
			$cuts[] = sprintf( '%s %s (had %s)', AH_Stock::qty_text( $sold - $new ), $item->get_name(), AH_Stock::qty_text( $sold ) );
		}
		if ( ! $cuts ) {
			return new WP_Error( 'ah_nothing', 'Nothing changed.', array( 'status' => 400 ) );
		}

		$no   = AH_Shape::order_no( $order );
		$what = implode( '; ', $cuts );
		$order->calculate_totals( false );
		$order->add_order_note( 'Store did not have: ' . $what . ' · ' . $reason );
		$order->update_meta_data( '_ah_store_short', 'yes' );
		$order->save();

		// A loan order: that much comes off the loan. The rest was paid in
		// money, which Accounts gives back.
		$off_loan = class_exists( 'AH_Credit' ) ? AH_Credit::not_given( $order, $value, $what ) : 0;
		$back     = max( 0, $value - $off_loan );
		if ( $back > 0 && $left <= 0 && ! self::any_released( $order ) ) {
			// Nothing at all: the whole payment goes back, as a cancel does.
			self::money_back_on_cancel( $order, $user_id );
		} elseif ( $back > 0 ) {
			global $wpdb;
			$pay = AH_Install::table( 'payments' );
			$p   = $wpdb->get_row( $wpdb->prepare( "SELECT * FROM {$pay} WHERE order_id = %d AND verified <> -1 AND method <> 'credit' ORDER BY id DESC LIMIT 1", $order->get_id() ), ARRAY_A );
			$order->update_meta_data( '_ah_money_back', (int) $order->get_meta( '_ah_money_back' ) + $back );
			$order->save();
			if ( $p ) {
				$wpdb->insert( AH_Install::table( 'cash_book' ), array(
					'entry_date'  => current_time( 'Y-m-d' ),
					'details'     => sprintf( '%s · Order %s · store did not have it · money back', $p['receipt_no'], AH_Shape::order_no( $order ) ),
					'cash_in'     => 0,
					'cash_out'    => $back,
					'method'      => $p['method'],
					'order_id'    => $order->get_id(),
					'payment_id'  => (int) $p['id'],
					'recorded_by' => (int) $user_id,
					'created_at'  => current_time( 'mysql' ),
				) );
				if ( class_exists( 'AH_Books' ) ) {
					AH_Books::sync();
				}
			}
		}

		// Kept for the manager's red alert, with all the details.
		$order->update_meta_data( '_ah_short_reason', $reason );
		$order->update_meta_data( '_ah_short_back', (int) $order->get_meta( '_ah_short_back' ) + $back );
		$order->update_meta_data( '_ah_short_loan', (int) $order->get_meta( '_ah_short_loan' ) + $off_loan );
		$order->save();

		$who  = get_user_by( 'id', (int) $user_id );
		$note = $what . ' · ' . $reason . ( $back > 0 ? ' · Give back UGX ' . number_format( $back ) : '' ) . ( $off_loan > 0 ? ' · UGX ' . number_format( $off_loan ) . ' off the loan' : '' );

		if ( $left <= 0 ) {
			if ( self::any_released( $order ) ) {
				// Some went before: the order is finished with what went.
				$order->update_meta_data( '_order_stock_reduced', 'yes' );
				$order->set_status( 'completed', 'Store: the rest was not there.' );
				$order->save();
				self::after_move( $order, 'store', 'released', 'payment_verified', 'released', $user_id, 'Closed. The rest was not there.' );
				self::log_event( $order->get_id(), 'store', 'store_closed', 'payment_verified', 'released', $user_id, $note );
			} else {
				$order->update_meta_data( '_ah_cancel_reason', 'Store: ' . $reason );
				$order->set_status( 'cancelled', 'Store: ' . $reason );
				$order->save();
				self::after_move( $order, 'store', 'store_cancelled', 'payment_verified', 'cancelled', $user_id, $note );
			}
		} else {
			self::log_event( $order->get_id(), 'store', 'store_short', 'payment_verified', 'payment_verified', $user_id, $note );
			$phone = $order->get_billing_phone() ?: get_user_meta( $order->get_customer_id(), 'ah_phone', true );
			if ( $phone ) {
				AH_Sms::send( $phone, sprintf( '%s: order %s. We do not have %s.%s', AH_Sms::shop_name(), $no, $what, $back > 0 ? ' Accounts gives you back UGX ' . number_format( $back ) . '.' : '' ) );
			}
		}

		// Fewer goods, less profit: the points follow.
		AH_Rewards::settle( wc_get_order( $order->get_id() ) );

		// Accounts and the manager look into it: the book said it was there.
		if ( class_exists( 'AH_Push' ) ) {
			$ids = array_values( array_unique( array_merge( AH_Push::desk( 'accounts' ), AH_Push::desk( 'manager' ) ) ) );
			AH_Push::send(
				$ids,
				( $left <= 0 ? '🔴 Store closed ' : '🔴 Store does not have it all: ' ) . $no,
				$note . ( $who ? ' · ' . $who->display_name : '' ),
				array( 'kind' => 'store_short', 'orderId' => $order->get_id() )
			);
		}
		return AH_Shape::order( wc_get_order( $order->get_id() ), true );
	}

	/** Has any of it left the store already? */
	private static function any_released( $order ) {
		foreach ( $order->get_items() as $item ) {
			if ( (float) $item->get_meta( '_ah_qty_released' ) > 0 ) {
				return true;
			}
		}
		return false;
	}

	// -----------------------------------------------------------------
	// 4. Cancelling
	// -----------------------------------------------------------------

	public static function cancel_order( $order_id, $reason, $user_id ) {
		$order = wc_get_order( $order_id );
		if ( ! $order ) {
			return new WP_Error( 'ah_not_found', 'Order not found', array( 'status' => 404 ) );
		}

		$status = AH_Statuses::to_api( $order->get_status() );
		if ( in_array( $status, array( 'released', 'cancelled', 'refunded' ), true ) ) {
			return new WP_Error(
				'ah_too_late',
				'This order is finished. Ask for the money to go back instead.',
				array( 'status' => 409 )
			);
		}

		// Once money has been taken, cancelling is the manager's call and
		// needs a reason: a paid order quietly cancelled is the oldest way
		// for takings to go missing.
		if ( ! in_array( $status, array( 'pending_payment', 'rejected' ), true ) ) {
			$who = get_user_by( 'id', (int) $user_id );
			if ( ! $who || 'manager' !== AH_Roles::desk_of( $who ) ) {
				return new WP_Error( 'ah_paid_order', 'This order is paid. Only the manager can cancel it.', array( 'status' => 403 ) );
			}
			if ( mb_strlen( trim( (string) $reason ) ) < 5 ) {
				return new WP_Error( 'ah_need_reason', 'Say why a paid order is being cancelled, and how the money goes back.', array( 'status' => 400 ) );
			}
		}

		// Goods that have left cannot be cancelled back onto the shelf.
		if ( 'yes' === $order->get_meta( '_ah_part_released' ) ) {
			return new WP_Error( 'ah_part_released', 'Some of this order is already delivered. Deliver the rest, or give money back for what is not wanted.', array( 'status' => 409 ) );
		}

		$order->update_meta_data( '_ah_cancel_reason', $reason ? sanitize_text_field( $reason ) : null );
		$order->set_status( 'cancelled', $reason ? $reason : 'Cancelled.' );
		$order->save();

		// Money taken for it (cash, MoMo, bank, card) goes back out of the
		// books the same way it came in, and the payment stops counting
		// in the day's takings. A loan is undone by the loan book.
		self::money_back_on_cancel( $order, $user_id );

		// Reward the customer used on this order goes back to them, so a
		// cancelled order does not eat their reward.
		$used = (int) $order->get_meta( '_ah_reward_used' );
		if ( $used > 0 && '' === (string) $order->get_meta( '_ah_reward_undone' ) && class_exists( 'AH_Rewards' ) ) {
			AH_Rewards::earn_back( (int) $order->get_customer_id(), $order->get_id(), $used, 'Order ' . AH_Shape::order_no( $order ) . ' cancelled' );
			$order->update_meta_data( '_ah_reward_undone', 1 );
			$order->save();
		}

		self::after_move( $order, 'manager', 'cancelled', $status, 'cancelled', $user_id, $reason );
		return AH_Shape::order( $order, true );
	}

	/** How many of an item are free: in the book, less what is sold and waiting. */
	public static function free_stock( $pid ) {
		$held = AH_Ledger::reserved( $pid );
		return max( 0, round( (float) AH_Ledger::book( $pid ) - (float) ( $held[ $pid ] ?? 0 ), 2 ) );
	}

	/** Null when the shelf has enough for the order; else what to say. */
	private static function not_enough_stock( $order ) {
		global $wpdb;
		$said_yes = (int) $wpdb->get_var( $wpdb->prepare(
			'SELECT COUNT(*) FROM ' . AH_Install::table( 'overrides' ) . " WHERE order_id = %d AND rule = 'negative_stock'",
			$order->get_id()
		) );
		if ( $said_yes ) {
			return null;
		}
		$want = array();
		foreach ( $order->get_items() as $item ) {
			$pid = (int) $item->get_product_id();
			if ( $pid ) {
				$want[ $pid ] = ( $want[ $pid ] ?? 0 ) + (float) $item->get_quantity();
			}
		}
		foreach ( $want as $pid => $qty ) {
			$free = self::free_stock( $pid );
			if ( $qty > $free + 0.001 ) {
				$p = wc_get_product( $pid );
				return sprintf(
					'Not enough %s. %s wanted, %s left. Other orders took the rest. Change the order first.',
					$p ? $p->get_name() : 'stock',
					AH_Stock::qty_text( $qty ),
					AH_Stock::qty_text( $free )
				);
			}
		}
		return null;
	}

	/** A paid order cancelled: one "money out" line per payment taken. */
	private static function money_back_on_cancel( $order, $user_id ) {
		global $wpdb;
		$pay  = AH_Install::table( 'payments' );
		$rows = (array) $wpdb->get_results( $wpdb->prepare(
			"SELECT * FROM {$pay} WHERE order_id = %d AND verified <> -1 AND method <> 'credit'",
			$order->get_id()
		), ARRAY_A );
		// Money already given back when the store was short: not twice.
		$already = (int) $order->get_meta( '_ah_money_back' );
		$gave    = 0;
		foreach ( $rows as $p ) {
			$amount  = min( (int) $p['amount_paid'], (int) $p['amount_due'] );
			$less    = min( $already, max( 0, $amount ) );
			$amount -= $less;
			$already -= $less;
			// Claim the payment first, so a second click does nothing.
			$took = $wpdb->query( $wpdb->prepare( "UPDATE {$pay} SET verified = -1 WHERE id = %d AND verified <> -1", (int) $p['id'] ) );
			if ( ! $took || $amount <= 0 ) {
				continue;
			}
			$wpdb->insert( AH_Install::table( 'cash_book' ), array(
				'entry_date'  => current_time( 'Y-m-d' ),
				'details'     => sprintf( '%s · Order %s cancelled · money back', $p['receipt_no'], AH_Shape::order_no( $order ) ),
				'cash_in'     => 0,
				'cash_out'    => $amount,
				'method'      => $p['method'],
				'order_id'    => $order->get_id(),
				'payment_id'  => (int) $p['id'],
				'recorded_by' => (int) $user_id,
				'created_at'  => current_time( 'mysql' ),
			) );
			$gave += $amount;
		}
		// Kept on the order too, so the order shows what went back.
		if ( $gave > 0 ) {
			$order->update_meta_data( '_ah_money_back', (int) $order->get_meta( '_ah_money_back' ) + $gave );
			$order->save();
		}
		if ( $rows && class_exists( 'AH_Books' ) ) {
			AH_Books::sync();
		}
	}

	// -----------------------------------------------------------------
	// The queues each desk looks at
	// -----------------------------------------------------------------

	/**
	 * Which order statuses sit at which desk.
	 *
	 * Public, because counting what is at a desk and listing it are two
	 * different jobs and only one of them should be loading orders.
	 */
	public static function stages() {
		return array(
			// On hold reads "With Accounts" everywhere, so it is in their list.
			'cashier'  => array( 'wc-pending', 'wc-on-hold', 'wc-ah-rejected' ),
			'accounts' => array( 'wc-ah-paid' ),
			'store'    => array( 'wc-ah-verified' ),
			'done'     => array( 'wc-completed' ),
		);
	}

	/**
	 * Accounts gets every order waiting, however many: the list is oldest
	 * first, so a limit would hide the newest ones.
	 */
	public static function queue_for( $stage, $limit = null ) {
		$by_stage = self::stages();
		if ( ! isset( $by_stage[ $stage ] ) ) {
			return array();
		}

		$orders = wc_get_orders(
			array(
				'status'  => $by_stage[ $stage ],
				'limit'   => null !== $limit ? $limit : ( 'cashier' === $stage ? -1 : 100 ),
				'orderby' => 'date',
				'order'   => 'ASC', // oldest first: a queue, not a stack
			)
		);

		return array_map(
			function ( $o ) {
				return AH_Shape::order( $o );
			},
			$orders
		);
	}

	// -----------------------------------------------------------------
	// Receipts, the audit trail, and the plumbing
	// -----------------------------------------------------------------

	/** R-00843 — one series, never reused, however many tills there are. */
	public static function next_receipt_no() {
		// An option update is atomic enough here: WordPress writes it in
		// one query, and two cashiers pressing at the same instant get
		// different numbers because each re-reads before writing.
		global $wpdb;
		$wpdb->query(
			$wpdb->prepare(
				"INSERT INTO {$wpdb->options} (option_name, option_value, autoload)
				 VALUES (%s, %d, 'no')
				 ON DUPLICATE KEY UPDATE option_value = option_value + 1",
				'ah_receipt_counter',
				801
			)
		);
		wp_cache_delete( 'ah_receipt_counter', 'options' );
		$n = (int) get_option( 'ah_receipt_counter', 801 );
		// One series for every payment, at the desk or told in the app:
		// PD-00845. Kept above the old app numbers (PD and the notice id),
		// so no two payments ever share a number.
		if ( ! get_option( 'ah_pd_series' ) ) {
			$top = (int) $wpdb->get_var( 'SELECT MAX(id) FROM ' . AH_Install::table( 'pay_notices' ) );
			if ( $top >= $n ) {
				$n = $top + 1;
				update_option( 'ah_receipt_counter', $n, false );
			}
			update_option( 'ah_pd_series', 1, false );
		}
		return 'PD-' . str_pad( $n, 5, '0', STR_PAD_LEFT );
	}

	/** An ECN as it is kept: no spaces, capital letters. */
	private static function clean_ecn( $ecn ) {
		return strtoupper( preg_replace( '/\s+/', '', sanitize_text_field( (string) $ecn ) ) );
	}

	/** One ECN belongs to one order. @return WP_Error|null */
	private static function ecn_used( $ecn, $order_id ) {
		global $wpdb;
		$on = $wpdb->get_var( $wpdb->prepare( 'SELECT order_id FROM ' . AH_Install::table( 'payments' ) . ' WHERE ecn = %s AND order_id <> %d LIMIT 1', $ecn, $order_id ) );
		if ( ! $on ) {
			return null;
		}
		$other = wc_get_order( (int) $on );
		return new WP_Error( 'ah_ecn_used', sprintf( 'Invoice %s is already on order %s. Check the number in Venus.', $ecn, $other ? AH_Shape::order_no( $other ) : '#' . $on ), array( 'status' => 409 ) );
	}

	/**
	 * The ECN from Venus was typed wrong: put the right one. No money or
	 * goods change. Statements, receipts and the invoice report read the
	 * number from here, so they all show the new one. History keeps the
	 * old number, the new one and who changed it.
	 */
	public static function correct_ecn( $order_id, $new, $user_id ) {
		global $wpdb;
		$order = wc_get_order( $order_id );
		if ( ! $order ) {
			return new WP_Error( 'ah_not_found', 'Order not found', array( 'status' => 404 ) );
		}
		$pay = self::payment_for( $order->get_id() );
		if ( ! $pay || in_array( AH_Statuses::to_api( $order->get_status() ), array( 'pending_payment', 'rejected' ), true ) ) {
			return new WP_Error( 'ah_not_approved', 'This order is not approved yet. Type the invoice number when you approve it.', array( 'status' => 409 ) );
		}
		$ecn = self::clean_ecn( $new );
		if ( strlen( $ecn ) < 3 || strlen( $ecn ) > 64 ) {
			return new WP_Error( 'ah_ecn_required', 'Type the right invoice number from Venus.', array( 'status' => 400 ) );
		}
		$old = (string) $order->get_meta( '_ah_ecn' ) ?: (string) $pay['ecn'];
		if ( $ecn === $old && $ecn === (string) $pay['ecn'] ) {
			return new WP_Error( 'ah_nothing', 'That is the number it has now.', array( 'status' => 400 ) );
		}
		$used = self::ecn_used( $ecn, $order->get_id() );
		if ( $used ) {
			return $used;
		}

		// The wrong number goes from every payment line of this order, so
		// the order it really belongs to can use it.
		$table = AH_Install::table( 'payments' );
		$done  = $wpdb->update( $table, array( 'ecn' => $ecn ), array( 'id' => $pay['id'] ) );
		if ( false === $done ) {
			return new WP_Error( 'ah_not_saved', 'The number was not saved. Try again.', array( 'status' => 500 ) );
		}
		if ( '' !== $old ) {
			$wpdb->update( $table, array( 'ecn' => $ecn ), array( 'order_id' => $order->get_id(), 'ecn' => $old ) );
		}
		$order->update_meta_data( '_ah_ecn', $ecn );
		$order->save();
		self::log_event( $order->get_id(), 'cashier', 'ecn_changed', null, null, $user_id, sprintf( 'Invoice %s → %s', '' !== $old ? $old : 'none', $ecn ) );
		return AH_Shape::order( wc_get_order( $order->get_id() ), true );
	}

	public static function payment_for( $order_id ) {
		global $wpdb;
		$table = AH_Install::table( 'payments' );
		$row   = $wpdb->get_row(
			$wpdb->prepare( "SELECT * FROM {$table} WHERE order_id = %d ORDER BY id DESC LIMIT 1", $order_id ),
			ARRAY_A
		);
		if ( ! $row ) {
			return null;
		}
		foreach ( array( 'id', 'order_id', 'amount_due', 'amount_paid', 'verified' ) as $k ) {
			$row[ $k ] = (int) $row[ $k ];
		}
		return $row;
	}

	public static function events_for( $order_id ) {
		global $wpdb;
		$table = AH_Install::table( 'events' );
		return $wpdb->get_results(
			$wpdb->prepare( "SELECT * FROM {$table} WHERE order_id = %d ORDER BY id ASC", $order_id ),
			ARRAY_A
		);
	}

	public static function log_event( $order_id, $stage, $action, $from, $to, $user_id = null, $notes = null ) {
		global $wpdb;
		$user = $user_id ? get_user_by( 'id', $user_id ) : null;

		$ok = $wpdb->insert(
			AH_Install::table( 'events' ),
			array(
				'order_id'     => $order_id,
				'stage'        => $stage,
				'action'       => $action,
				'from_status'  => $from,
				'to_status'    => $to,
				'handled_by'   => $user_id,
				'handler_name' => $user ? $user->display_name : null,
				'notes'        => $notes,
				'created_at'   => current_time( 'mysql' ),
			)
		);
		// The manager hears about everything that happens in the shop.
		if ( $ok && class_exists( 'AH_Push' ) ) {
			AH_Push::tell_manager( (int) $wpdb->insert_id, (int) $order_id, (string) $action, $notes, $user_id );
		}
	}

	/** Audit trail, then tell the customer. Done once, in one place. */
	private static function after_move( $order, $stage, $action, $from, $to, $user_id, $notes = null ) {
		self::log_event( $order->get_id(), $stage, $action, $from, $to, $user_id, $notes );

		$phone = $order->get_billing_phone();
		if ( ! $phone ) {
			$phone = get_user_meta( $order->get_customer_id(), 'ah_phone', true );
		}
		$message = AH_Sms::status_message( $order, $to );
		if ( $phone && $message ) {
			AH_Sms::send( $phone, $message );
		}

		/**
		 * Fires after an order moves between desks.
		 *
		 * @param WC_Order $order
		 * @param string   $to    the new status, in the API's vocabulary
		 */
		do_action( 'ah_order_moved', $order, $to );
	}

	private static function money_label( $amount ) {
		return AH_Sms::option( 'currency', 'UGX' ) . ' ' . number_format( (int) $amount );
	}
}
