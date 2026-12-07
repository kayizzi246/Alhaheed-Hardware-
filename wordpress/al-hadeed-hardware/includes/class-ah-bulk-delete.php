<?php
/**
 * Deleting many at once, for the manager only.
 *
 * Only things with no money in them: a supplier's contact card (their
 * bills stay in the books under their name) and expenses that have not
 * been paid out. Paid expenses, receipts, payments and the cash book
 * are never deleted here, so the books keep adding up.
 *
 * Each delete leaves one line in History: who, what, when.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Bulk_Delete {

	public static function routes() {
		foreach ( array(
			'/manager/suppliers/delete' => 'suppliers',
			'/manager/expenses/delete'  => 'expenses',
		) as $path => $what ) {
			register_rest_route(
				AH_Rest::NS,
				$path,
				array(
					'methods'             => WP_REST_Server::CREATABLE,
					'permission_callback' => AH_Rest::desk( array( 'manager' ) ),
					'callback'            => array( __CLASS__, $what ),
				)
			);
		}
	}

	/** The ids sent, cleaned; or an error in plain words. */
	private static function ids( $req ) {
		$ids = array_values( array_unique( array_filter( array_map( 'intval', (array) $req->get_param( 'ids' ) ) ) ) );
		if ( ! $ids ) {
			return new WP_Error( 'ah_nothing_chosen', 'Choose what to delete first', array( 'status' => 400 ) );
		}
		if ( count( $ids ) > 500 ) {
			return new WP_Error( 'ah_too_many', 'Delete at most 500 at a time', array( 'status' => 400 ) );
		}
		return $ids;
	}

	public static function suppliers( $req ) {
		global $wpdb;
		$ids = self::ids( $req );
		if ( is_wp_error( $ids ) ) {
			return $ids;
		}
		$t     = AH_Install::table( 'suppliers' );
		$names = array();
		foreach ( $ids as $id ) {
			$name = $wpdb->get_var( $wpdb->prepare( "SELECT name FROM {$t} WHERE id = %d", $id ) );
			if ( null === $name ) {
				continue;
			}
			$wpdb->delete( $t, array( 'id' => $id ) );
			$names[] = $name;
		}
		if ( $names ) {
			AH_Flow::log_event( 0, 'manager', 'suppliers_deleted', null, null, null, count( $names ) . ' deleted: ' . implode( ', ', array_slice( $names, 0, 10 ) ) );
		}
		return array( 'deleted' => count( $names ), 'kept' => count( $ids ) - count( $names ), 'why' => '' );
	}

	public static function expenses( $req ) {
		global $wpdb;
		$ids = self::ids( $req );
		if ( is_wp_error( $ids ) ) {
			return $ids;
		}
		$t    = AH_Install::table( 'expenses' );
		$gone = array();
		$kept = 0;
		foreach ( $ids as $id ) {
			$row = $wpdb->get_row( $wpdb->prepare( "SELECT id, ref, status, kind FROM {$t} WHERE id = %d", $id ), ARRAY_A );
			if ( ! $row ) {
				continue;
			}
			// Money has gone out, or it belongs to a payslip: it stays.
			if ( 'paid' === $row['status'] || in_array( $row['kind'], array( 'salary', 'advance' ), true ) ) {
				++$kept;
				continue;
			}
			$wpdb->delete( $t, array( 'id' => $id ) );
			$gone[] = $row['ref'];
		}
		if ( $gone ) {
			AH_Flow::log_event( 0, 'manager', 'expenses_deleted', null, null, null, count( $gone ) . ' deleted: ' . implode( ', ', array_slice( $gone, 0, 10 ) ) );
		}
		return array(
			'deleted' => count( $gone ),
			'kept'    => $kept,
			'why'     => $kept ? $kept . ' kept: paid, or salary and advances' : '',
		);
	}
}
