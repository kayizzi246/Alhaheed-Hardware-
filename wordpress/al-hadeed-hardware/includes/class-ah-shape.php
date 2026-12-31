<?php
/**
 * WooCommerce objects, in the exact JSON the apps already expect.
 *
 * The Next.js panel and the FlutterFlow app were written against the
 * Node API, and they read fields like `order_no`, `stock_available`,
 * `line_total` and `ordered_by_name`. WooCommerce calls all of those
 * something else.
 *
 * Rather than rewrite two clients, the translation lives here — in one
 * file, where the mapping can be read top to bottom and checked against
 * what the clients actually use. Change a shape here and both clients
 * change with it.
 *
 * Money is returned as a whole-shilling integer, because that is what
 * the clients format. A WooCommerce price is a decimal string, so every
 * one of them goes through `money()`.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Shape {

	/** WooCommerce's "12345.00" -> 12345, the way the clients want it. */
	/**
	 * A name as a person would write it.
	 *
	 * WordPress stores titles and term names HTML-encoded, so a category
	 * called "Iron & Steel" comes back as "Iron &amp; Steel". That is
	 * correct for a web page, which decodes it on the way in — and wrong
	 * for everything else. The phone app paints the string onto a canvas
	 * and the receipt printer prints bytes, so both of them showed the
	 * ampersand spelled out. JSON is data, not markup: it is decoded
	 * here, once, and every client gets the real name.
	 */
	public static function text( $value ) {
		return html_entity_decode( (string) $value, ENT_QUOTES | ENT_HTML5, 'UTF-8' );
	}

	public static function money( $value ) {
		return (int) round( (float) $value );
	}

	/** MySQL-ish 'YYYY-MM-DD HH:MM:SS', which is what the clients parse. */
	public static function stamp( $date ) {
		if ( ! $date ) {
			return null;
		}
		if ( is_a( $date, 'WC_DateTime' ) || is_a( $date, 'DateTime' ) ) {
			return $date->date( 'Y-m-d H:i:s' );
		}
		return (string) $date;
	}

	// -----------------------------------------------------------------
	// Products
	// -----------------------------------------------------------------

	/**
	 * A WooCommerce product as the catalogue row the apps draw.
	 *
	 * `code` is the SKU and `unit` is a product attribute (bag, length,
	 * tin…) falling back to "pc" — a hardware shop sells by the bag and
	 * the length, and a price with no unit beside it is half a price.
	 */
	public static function product( $product ) {
		if ( is_numeric( $product ) ) {
			$product = wc_get_product( $product );
		}
		if ( ! $product ) {
			return null;
		}

		$terms    = get_the_terms( $product->get_id(), 'product_cat' );
		$category = ( $terms && ! is_wp_error( $terms ) ) ? $terms[0] : null;

		$unit = $product->get_attribute( 'unit' );
		if ( ! $unit ) {
			$unit = get_post_meta( $product->get_id(), '_ah_unit', true );
		}

		$stock = $product->get_manage_stock()
			? (float) $product->get_stock_quantity()
			: ( $product->is_in_stock() ? 9999 : 0 );

		return array(
			'id'              => $product->get_id(),
			'code'            => $product->get_sku(),
			'name'            => self::text( $product->get_name() ),
			'category_id'     => $category ? $category->term_id : null,
			'category_parent' => $category ? (int) $category->parent : null,
			'category_name'   => $category ? self::text( $category->name ) : null,
			'description'     => wp_strip_all_tags( $product->get_short_description() ?: $product->get_description() ),
			'unit'            => $unit ? $unit : 'pc',
			'price'           => self::money( $product->get_price() ),
			'picture'         => wp_get_attachment_url( $product->get_image_id() ) ?: null,
			'stock_available' => $stock,
			'reorder_level'   => (int) get_post_meta( $product->get_id(), '_ah_reorder_level', true ),
			'supplier'        => get_post_meta( $product->get_id(), '_ah_supplier', true ) ?: null,
			'remarks'         => null,
			'active'          => $product->get_status() === 'publish' ? 1 : 0,
		);
	}

	// -----------------------------------------------------------------
	// Users
	// -----------------------------------------------------------------

	/** A WordPress user as the account object the clients hold onto. */
	public static function user( $user ) {
		if ( is_numeric( $user ) ) {
			$user = get_user_by( 'id', $user );
		}
		if ( ! $user ) {
			return null;
		}

		$desk  = AH_Roles::desk_of( $user );
		$name  = $user->display_name ? $user->display_name : $user->user_login;
		$phone = get_user_meta( $user->ID, 'ah_phone', true );
		if ( ! $phone ) {
			$phone = get_user_meta( $user->ID, 'billing_phone', true );
		}

		return array(
			'id'            => (int) $user->ID,
			'fullName'      => $name,
			'phone'         => $phone ? $phone : null,
			'email'         => $user->user_email ? $user->user_email : null,
			'role'          => $desk ? $desk : 'customer',
			'accountType'   => get_user_meta( $user->ID, 'ah_account_type', true ) ?: 'individual',
			'companyId'     => (int) get_user_meta( $user->ID, 'ah_company_id', true ) ?: null,
			'companyName'   => get_user_meta( $user->ID, 'ah_company_name', true ) ?: null,
			'staffRole'     => get_user_meta( $user->ID, 'ah_staff_role', true ) ?: null,
			'spendingLimit' => get_user_meta( $user->ID, 'ah_spending_limit', true ) !== ''
				? (int) get_user_meta( $user->ID, 'ah_spending_limit', true )
				: null,
			'status'        => get_user_meta( $user->ID, 'ah_status', true ) ?: 'active',
			'memberSince'   => substr( (string) $user->user_registered, 0, 10 ),
			// Where a customer came from: added at the counter, or by
			// ordering on the app. Staff accounts leave these empty.
			'source'        => $desk ? null : ( get_user_meta( $user->ID, 'ah_source', true ) ?: 'app' ),
			'addedBy'       => $desk ? null : self::added_by( $user->ID ),
		);
	}

	private static function added_by( $user_id ) {
		$by = (int) get_user_meta( $user_id, 'ah_added_by', true );
		if ( ! $by ) {
			return null;
		}
		$who = get_user_by( 'id', $by );
		return $who ? $who->display_name : null;
	}

	// -----------------------------------------------------------------
	// Orders
	// -----------------------------------------------------------------

	/**
	 * An order as the list row every screen shows.
	 *
	 * `$full` adds the items, the payment and the audit trail — the
	 * things only the detail views and the tracking screen need, and
	 * three extra queries nobody should pay for on a 100-row list.
	 */
	public static function order( $order, $full = false ) {
		if ( is_numeric( $order ) ) {
			$order = wc_get_order( $order );
		}
		if ( ! $order ) {
			return null;
		}

		$status   = $order->get_status();
		$customer = $order->get_customer_id() ? get_user_by( 'id', $order->get_customer_id() ) : null;
		$name     = trim( $order->get_formatted_billing_full_name() );
		if ( ! $name && $customer ) {
			$name = $customer->display_name;
		}

		$row = array(
			'id'               => $order->get_id(),
			'order_no'         => self::order_no( $order ),
			'customer_id'      => (int) $order->get_customer_id(),
			'company_id'       => (int) $order->get_meta( '_ah_company_id' ) ?: null,
			'company_name'     => $order->get_meta( '_ah_company_name' ) ?: null,
			'status'           => AH_Statuses::to_api( $status ),
			'status_label'     => AH_Statuses::label_of( $status ),
			'current_stage'    => AH_Statuses::stage_of( $status ),
			'subtotal'         => self::money( $order->get_subtotal() ),
			'delivery_fee'     => self::money( $order->get_shipping_total() ),
			'total'            => self::money( $order->get_total() ),
			'fulfilment'       => $order->get_meta( '_ah_fulfilment' ) ?: ( $order->has_shipping_address() ? 'delivery' : 'pickup' ),
			'delivery_address' => $order->get_shipping_address_1()
				? trim( $order->get_shipping_address_1() . ', ' . $order->get_shipping_city(), ', ' )
				: null,
			'notes'            => str_replace( array( ' — ', '—' ), array( ', ', ', ' ), $order->get_customer_note() ) ?: null,
			'cancel_reason'    => $order->get_meta( '_ah_cancel_reason' ) ?: null,
			'ordered_by_name'  => $name,
			'ordered_by_phone' => $order->get_billing_phone() ?: null,
			// The person who ordered on the customer's account: { name, phone },
			// or null when the customer did it.
			'placed_by'        => AH_Members::placed_by( $order ),
			'item_count'       => $order->get_item_count(),
			'item_names'       => self::item_names( $order ),
			'source'           => $order->get_meta( '_ah_source' ) ?: 'web',
			'on_credit'        => 'yes' === $order->get_meta( '_ah_on_credit' ),
			// Part paid at the counter on a loan sale, and its own receipt.
			'paid_now'         => (int) $order->get_meta( '_ah_paid_now' ),
			'ecn'              => (string) $order->get_meta( '_ah_ecn' ) ?: null,
			'store_received'   => $order->get_meta( '_ah_store_received' ) ?: null,
			'releases'         => array_values( array_map( function ( $r ) {
				return array( 'at' => $r['at'] ?? '', 'by' => $r['by'] ?? '', 'what' => $r['what'] ?? '', 'comment' => $r['comment'] ?? '', 'hasPhoto' => ! empty( $r['photo'] ) );
			}, (array) $order->get_meta( '_ah_releases' ) ) ),
			'discount'         => class_exists( 'AH_Discounts' ) ? AH_Discounts::for_order( $order ) : null,
			// Money in for this order, and what is still to pay.
			'paid_amount'      => self::paid_amount( $order ),
			'balance'          => self::balance_of( $order ),
			'paid_now_receipt' => (string) $order->get_meta( '_ah_paid_now_receipt' ),
			'wants_credit'     => 'yes' === $order->get_meta( '_ah_wants_credit' ),
			// A loan waiting for the owner, or the owner's answer.
			'credit_approval'  => $order->get_meta( '_ah_credit_approval' ) ?: null,
			// The customer's own delivery man, when they send one.
			'collector'        => $order->get_meta( '_ah_collector' ) ?: null,
			'theirRef'         => (string) $order->get_meta( '_ah_their_ref' ),
			'moneyBack'        => (int) $order->get_meta( '_ah_money_back' ),
			// The store did not have it all: its reason, and what came off
			// the customer's credit.
			'short_reason'     => self::short_reason( $order ),
			'short_off_credit' => (int) $order->get_meta( '_ah_short_loan' ),
			// What this customer has late: Accounts sees it and can still
			// finish the order. Worked out now, so it falls as they pay.
			'credit_pay_first' => ( 'yes' === $order->get_meta( '_ah_wants_credit' ) && 'yes' !== $order->get_meta( '_ah_on_credit' ) && class_exists( 'AH_Credit' ) )
				? (int) AH_Credit::late_first( (int) $order->get_customer_id() )
				: 0,
			// How far this order goes over the customer's limit: it was
			// taken, and Accounts can finish it.
			'credit_over'      => ( 'yes' === $order->get_meta( '_ah_wants_credit' ) && 'yes' !== $order->get_meta( '_ah_on_credit' ) && class_exists( 'AH_Credit' ) )
				? (int) AH_Credit::over_limit( (int) $order->get_customer_id(), self::money( $order->get_total() ), $order->get_id() )
				: 0,
			'created_at'       => self::stamp( $order->get_date_created() ),
			'updated_at'       => self::stamp( $order->get_date_modified() ),
		);

		if ( ! $full ) {
			return self::for_desk( $row );
		}

		$row['items']   = self::items( $order );
		// Not paid yet, and the shop is looking: how many of each item are
		// free, so "Change quantity" knows how high it can go.
		if ( in_array( $row['status'], array( 'pending_payment', 'rejected' ), true ) ) {
			$me = class_exists( 'AH_Auth' ) ? AH_Auth::current() : null;
			if ( $me && AH_Roles::desk_of( $me ) ) {
				foreach ( $row['items'] as $k => $it ) {
					$row['items'][ $k ]['stock_free'] = $it['product_id'] ? AH_Flow::free_stock( $it['product_id'] ) : null;
				}
			}
		}
		// The order as the customer made it, and what the store did not
		// have: ordered − not given = total to pay.
		$asked = 0;
		$given = 0;
		$count = 0;
		foreach ( $row['items'] as $it ) {
			$asked += $it['ordered_total'];
			$given += $it['line_total'];
			$count += $it['qty_ordered'];
		}
		$row['ordered_total']   = $asked + (int) ( $row['delivery_fee'] ?? 0 );
		$row['not_given_total'] = max( 0, $asked - $given );
		$row['ordered_count']   = $count;
		$row['payment'] = AH_Flow::payment_for( $order->get_id() );

		// Where the screenshot sits on disk is nobody's business —
		// customers read this shape too. Whether there is one is enough;
		// the picture itself comes from /payments/{id}/proof, which
		// checks the desk first.
		if ( $row['payment'] ) {
			$row['payment']['has_proof'] = ! empty( $row['payment']['proof_file'] );
			unset( $row['payment']['proof_file'] );
		}
		$row['events']  = AH_Flow::events_for( $order->get_id() );
		return self::for_desk( $row );
	}

	/** "AH-10427" — the number the customer reads out at the counter. */
	/**
	 * Why the store did not give it all, in the store's words. An order
	 * from before this was kept has it inside the line in History.
	 */
	public static function short_reason( $order ) {
		if ( 'yes' !== $order->get_meta( '_ah_store_short' ) ) {
			return '';
		}
		$kept = (string) $order->get_meta( '_ah_short_reason' );
		if ( '' !== $kept ) {
			return $kept;
		}
		global $wpdb;
		$notes = (array) $wpdb->get_col( $wpdb->prepare( 'SELECT notes FROM ' . AH_Install::table( 'events' ) . " WHERE order_id = %d AND stage = 'store' AND notes LIKE %s ORDER BY id DESC", $order->get_id(), '%(had %' ) );
		foreach ( $notes as $n ) {
			if ( preg_match( '/.*\(had [^)]*\) · (.+?)(?: · Give back UGX [\d,]+)?(?: · UGX [\d,]+ off the loan)?$/u', (string) $n, $m ) ) {
				return $m[1];
			}
		}
		return '';
	}

	/**
	 * Money in for an order. Paid at the cashier: all of it. On loan:
	 * only the part paid on the day. Not paid yet, or cancelled: nothing.
	 */
	/**
	 * The store gives out goods; money is not its business. For a store
	 * login every amount is taken out of the order: totals, prices, what
	 * was paid, the receipt and the discount. Only the goods remain.
	 */
	public static function for_desk( $row ) {
		$me = class_exists( 'AH_Auth' ) ? AH_Auth::current() : null;
		if ( ! $me || 'store' !== AH_Roles::desk_of( $me ) ) {
			return $row;
		}
		foreach ( array( 'subtotal', 'delivery_fee', 'total', 'ordered_total', 'not_given_total', 'paid_now', 'paid_now_receipt', 'paid_amount', 'balance', 'discount', 'credit_pay_first', 'credit_over', 'credit_approval', 'payment', 'moneyBack', 'short_off_credit' ) as $k ) {
			unset( $row[ $k ] );
		}
		if ( ! empty( $row['items'] ) && is_array( $row['items'] ) ) {
			foreach ( $row['items'] as &$it ) {
				unset( $it['unit_price'], $it['line_total'], $it['ordered_total'], $it['price'], $it['total'] );
			}
			unset( $it );
		}
		if ( ! empty( $row['events'] ) && is_array( $row['events'] ) ) {
			foreach ( $row['events'] as &$ev ) {
				// Receipt lines and payment notes carry amounts.
				if ( isset( $ev['notes'] ) && preg_match( '/UGX|R-\d|receipt/i', (string) $ev['notes'] ) ) {
					$ev['notes'] = null;
				}
			}
			unset( $ev );
		}
		return $row;
	}

	public static function paid_amount( $order ) {
		$stage = AH_Statuses::to_api( $order->get_status() );
		if ( ! in_array( $stage, array( 'paid', 'payment_verified', 'released' ), true ) ) {
			return 0;
		}
		if ( 'yes' === $order->get_meta( '_ah_on_credit' ) ) {
			return (int) $order->get_meta( '_ah_paid_now' );
		}
		return self::money( $order->get_total() );
	}

	/** What is still to pay on an order. Nothing on a cancelled one. */
	public static function balance_of( $order ) {
		if ( in_array( AH_Statuses::to_api( $order->get_status() ), array( 'cancelled', 'refunded' ), true ) ) {
			return 0;
		}
		return max( 0, self::money( $order->get_total() ) - self::paid_amount( $order ) );
	}

	public static function order_no( $order ) {
		$custom = $order->get_meta( '_ah_order_no' );
		if ( $custom ) {
			return $custom;
		}
		return 'ORD-' . $order->get_order_number();
	}

	/** What is in the order, in one line for a list: "2 Cement, 1 Nails + 3 more". */
	public static function item_names( $order ) {
		$names = array();
		foreach ( $order->get_items() as $item ) {
			$qty = (float) $item->get_quantity();
			if ( $qty > 0 ) {
				$names[] = AH_Stock::qty_text( $qty ) . ' ' . self::text( $item->get_name() );
			}
		}
		$more = count( $names ) - 3;
		return implode( ', ', array_slice( $names, 0, 3 ) ) . ( $more > 0 ? " + {$more} more" : '' );
	}

	/**
	 * What was ordered on one line: array( how many, the money ). The store
	 * or Accounts giving less never changes it. Giving more does: the line
	 * is never shown as ordered for less than it now holds.
	 */
	public static function asked( $item ) {
		$qty   = (float) $item->get_quantity();
		$total = (float) $item->get_total();
		$q     = $item->get_meta( '_ah_qty_ordered' );
		$t     = $item->get_meta( '_ah_total_ordered' );
		$q     = '' !== (string) $q ? (float) $q : $qty;
		$t     = '' !== (string) $t ? (float) $t : $total;
		return $qty > $q + 0.001 ? array( $qty, $total ) : array( $q, $t );
	}

	public static function items( $order ) {
		$out = array();
		foreach ( $order->get_items() as $item ) {
			$product = $item->get_product();
			$qty     = (float) $item->get_quantity();
			$total   = self::money( $item->get_total() );
			// What the customer first asked for. The store giving less
			// never changes this: it is what was ordered.
			list( $asked, $asked_sum ) = self::asked( $item );
			$asked_sum = self::money( $asked_sum );
			$each      = $asked > 0 ? (int) round( $asked_sum / $asked ) : ( $qty > 0 ? (int) round( $total / $qty ) : $total );

			$out[] = array(
				'id'           => $item->get_id(),
				'product_id'   => $product ? $product->get_id() : null,
				'product_name' => self::text( $item->get_name() ),
				'code'         => $product ? $product->get_sku() : null,
				'unit'         => $product ? ( $product->get_attribute( 'unit' ) ?: 'pc' ) : 'pc',
				// What is given and paid for (the ordered amount less what
				// the store did not have).
				'quantity'     => $qty,
				'unit_price'   => $each,
				'line_total'   => $total,
				'qty_ordered'  => $asked,
				'ordered_total' => $asked_sum,
				'qty_released' => (float) $item->get_meta( '_ah_qty_released' ),
				// What the store did not have (taken off the order).
				'qty_not_given' => (float) $item->get_meta( '_ah_qty_not_given' ),
			);
		}
		return $out;
	}
}
