<?php
/**
 * Backup, restore and "start fresh", for the manager only.
 *
 *   Backup       One file with everything in the shop's database:
 *                products, customers, staff, orders, receipts, loans,
 *                the cash book, stock, settings. Downloaded to keep.
 *   Restore      Puts a backup file back exactly as it was. Before it
 *                does, the shop as it is now is saved on the server, so
 *                a wrong file can be undone.
 *   Start fresh  Deletes the test sales: orders, receipts, payments, the
 *                cash book, loans, returns, discounts, expenses,
 *                payslips, supplier bills, reward points, History. Keeps products (with
 *                the stock on the shelf now), customers, staff, workers,
 *                suppliers and settings. A backup is made first.
 *
 * The backup is plain SQL, one statement per line, gzipped: the same
 * shape a hosting company's own backup tool would read.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Data {

	const MAX_KEEP = 10;

	public static function routes() {
		$manager = AH_Rest::desk( array( 'manager' ) );
		foreach ( array(
			array( '/manager/backup', WP_REST_Server::CREATABLE, 'backup' ),
			array( '/manager/backup/list', WP_REST_Server::READABLE, 'saved' ),
			array( '/manager/backup/file', WP_REST_Server::READABLE, 'download' ),
			array( '/manager/backup/delete', WP_REST_Server::CREATABLE, 'delete_saved' ),
			array( '/manager/backup/restore', WP_REST_Server::CREATABLE, 'restore' ),
			array( '/manager/start-fresh', WP_REST_Server::CREATABLE, 'start_fresh' ),
		) as $r ) {
			register_rest_route( AH_Rest::NS, $r[0], array(
				'methods'             => $r[1],
				'permission_callback' => $manager,
				'callback'            => array( __CLASS__, $r[2] ),
			) );
		}
	}

	private static function err( $code, $msg, $status = 400 ) {
		return new WP_Error( $code, $msg, array( 'status' => $status ) );
	}

	/** The private folder backups live in: the web server is told to keep out. */
	private static function dir() {
		$up  = wp_upload_dir( null, false );
		$dir = trailingslashit( $up['basedir'] ) . 'ah-backups';
		if ( ! is_dir( $dir ) ) {
			wp_mkdir_p( $dir );
		}
		if ( ! file_exists( $dir . '/.htaccess' ) ) {
			file_put_contents( $dir . '/.htaccess', "Require all denied\nDeny from all\n" );
		}
		if ( ! file_exists( $dir . '/index.php' ) ) {
			file_put_contents( $dir . '/index.php', "<?php // Silence.\n" );
		}
		return $dir;
	}

	// -----------------------------------------------------------------
	// Backup
	// -----------------------------------------------------------------

	/** Writes a backup file. Returns its name. */
	public static function make( $why = 'backup' ) {
		global $wpdb;
		@set_time_limit( 300 ); // phpcs:ignore
		$name = sprintf( 'al-hadeed-%s-%s-%s.sql.gz', sanitize_key( $why ), current_time( 'Ymd-His' ), strtolower( wp_generate_password( 6, false ) ) );
		$path = self::dir() . '/' . $name;
		$gz   = gzopen( $path, 'wb6' );
		if ( ! $gz ) {
			return self::err( 'ah_backup_write', 'The backup could not be written on the server.', 500 );
		}
		gzwrite( $gz, "-- Al Hadeed backup, " . current_time( 'mysql' ) . "\n" );
		gzwrite( $gz, "SET FOREIGN_KEY_CHECKS=0;\n" );
		$like   = $wpdb->esc_like( $wpdb->prefix ) . '%';
		$tables = $wpdb->get_col( $wpdb->prepare( 'SHOW TABLES LIKE %s', $like ) );
		foreach ( $tables as $t ) {
			$create = $wpdb->get_row( "SHOW CREATE TABLE `{$t}`", ARRAY_N );
			if ( ! $create ) {
				continue;
			}
			gzwrite( $gz, "DROP TABLE IF EXISTS `{$t}`;\n" );
			gzwrite( $gz, str_replace( array( "\r", "\n" ), ' ', $create[1] ) . ";\n" );
			$offset = 0;
			do {
				$rows = $wpdb->get_results( "SELECT * FROM `{$t}` LIMIT {$offset}, 500", ARRAY_A );
				if ( $rows ) {
					$vals = array();
					foreach ( $rows as $row ) {
						$cells = array();
						foreach ( $row as $v ) {
							// esc_sql() hides every % behind a code that only
							// this request can undo: put the % back.
							$cells[] = null === $v ? 'NULL' : "'" . str_replace( array( "\r", "\n" ), array( '\\r', '\\n' ), $wpdb->remove_placeholder_escape( esc_sql( $v ) ) ) . "'";
						}
						$vals[] = '(' . implode( ',', $cells ) . ')';
					}
					gzwrite( $gz, "INSERT INTO `{$t}` VALUES " . implode( ',', $vals ) . ";\n" );
				}
				$offset += 500;
			} while ( $rows && count( $rows ) === 500 );
		}
		gzwrite( $gz, "SET FOREIGN_KEY_CHECKS=1;\n" );
		gzclose( $gz );

		// Only the newest few stay on the server.
		$all = glob( self::dir() . '/al-hadeed-*.sql.gz' ) ?: array();
		usort( $all, function ( $a, $b ) { return filemtime( $b ) - filemtime( $a ); } );
		foreach ( array_slice( $all, self::MAX_KEEP ) as $old ) {
			@unlink( $old ); // phpcs:ignore
		}
		return $name;
	}

	public static function backup( $req ) {
		$name = self::make( 'backup' );
		if ( is_wp_error( $name ) ) {
			return $name;
		}
		$me = AH_Auth::current();
		AH_Flow::log_event( 0, 'manager', 'backup_made', null, null, $me ? $me->ID : null, 'Backup made: ' . $name );
		return array( 'file' => $name, 'size' => filesize( self::dir() . '/' . $name ) );
	}

	/** The backups kept on the server, newest first. */
	public static function saved( $req ) {
		$out = array();
		foreach ( glob( self::dir() . '/al-hadeed-*.sql.gz' ) ?: array() as $p ) {
			$out[] = array( 'file' => basename( $p ), 'size' => filesize( $p ), 'at' => wp_date( 'Y-m-d H:i', filemtime( $p ) ), 'time' => filemtime( $p ) );
		}
		usort( $out, function ( $a, $b ) { return $b['time'] <=> $a['time']; } );
		return array( 'backups' => $out );
	}

	/** Delete one backup file from the server. The shop is not touched. */
	public static function delete_saved( $req ) {
		$name = basename( (string) $req->get_param( 'file' ) );
		$path = self::dir() . '/' . $name;
		if ( ! preg_match( '/^al-hadeed-[A-Za-z0-9-]+\.sql\.gz$/', $name ) || ! file_exists( $path ) ) {
			return self::err( 'ah_not_found', 'That backup is not on the server.', 404 );
		}
		if ( ! @unlink( $path ) ) { // phpcs:ignore
			return self::err( 'ah_not_deleted', 'The backup could not be deleted.', 500 );
		}
		$me = AH_Auth::current();
		AH_Flow::log_event( 0, 'manager', 'backup_deleted', null, null, $me ? $me->ID : null, 'Backup deleted: ' . $name );
		return self::saved( $req );
	}

	public static function download( $req ) {
		$name = basename( (string) $req->get_param( 'file' ) );
		$path = self::dir() . '/' . $name;
		if ( ! preg_match( '/^al-hadeed-[A-Za-z0-9-]+\.sql\.gz$/', $name ) || ! file_exists( $path ) ) {
			return self::err( 'ah_not_found', 'That backup is not on the server.', 404 );
		}
		// Sent from here, so the panel's address must be let in here too:
		// without this the browser refuses the file.
		while ( ob_get_level() ) {
			ob_end_clean();
		}
		AH_Fast::cors_headers();
		nocache_headers();
		header( 'Content-Type: application/gzip' );
		header( 'Content-Disposition: attachment; filename="' . $name . '"' );
		header( 'Content-Length: ' . filesize( $path ) );
		readfile( $path ); // phpcs:ignore
		exit;
	}

	// -----------------------------------------------------------------
	// Restore
	// -----------------------------------------------------------------

	public static function restore( $req ) {
		global $wpdb;
		if ( 'RESTORE' !== strtoupper( trim( (string) $req->get_param( 'confirm' ) ) ) ) {
			return self::err( 'ah_confirm', 'Type RESTORE to confirm.' );
		}
		$files = $req->get_file_params();
		$from  = '';
		if ( ! empty( $files['file']['tmp_name'] ) && UPLOAD_ERR_OK === (int) $files['file']['error'] ) {
			$from = $files['file']['tmp_name'];
		} elseif ( $req->get_param( 'saved' ) ) {
			$name = basename( (string) $req->get_param( 'saved' ) );
			if ( preg_match( '/^al-hadeed-[A-Za-z0-9-]+\.sql\.gz$/', $name ) && file_exists( self::dir() . '/' . $name ) ) {
				$from = self::dir() . '/' . $name;
			}
		}
		if ( ! $from ) {
			return self::err( 'ah_no_file', 'Choose a backup file.' );
		}
		$gz = gzopen( $from, 'rb' );
		if ( ! $gz ) {
			return self::err( 'ah_bad_file', 'That file could not be opened.' );
		}
		$first = (string) gzgets( $gz, 200 );
		if ( 0 !== strpos( $first, '-- Al Hadeed backup' ) ) {
			gzclose( $gz );
			return self::err( 'ah_bad_file', 'That is not an Al Hadeed backup file.' );
		}
		gzrewind( $gz );

		// The shop as it is now, kept in case this was the wrong file.
		$safety = self::make( 'before-restore' );
		if ( is_wp_error( $safety ) ) {
			gzclose( $gz );
			return $safety;
		}

		@set_time_limit( 600 ); // phpcs:ignore
		$done = 0;
		$bad  = 0;
		$stmt = '';
		while ( ! gzeof( $gz ) ) {
			$line = gzgets( $gz );
			if ( false === $line ) {
				break;
			}
			if ( '' === $stmt && 0 === strpos( $line, '--' ) ) {
				continue;
			}
			$stmt .= $line;
			if ( ";\n" === substr( $stmt, -2 ) || ';' === substr( rtrim( $stmt ), -1 ) && gzeof( $gz ) ) {
				// Backups made before 1.52.41 hold a code in place of every %.
				$stmt = preg_replace( '/\{[0-9a-f]{64}\}/', '%', $stmt ) ?? $stmt;
				if ( false === $wpdb->query( rtrim( $stmt ) ) ) {
					++$bad;
				} else {
					++$done;
				}
				$stmt = '';
			}
		}
		gzclose( $gz );
		wp_cache_flush();
		AH_Flow::log_event( 0, 'manager', 'backup_restored', null, null, null, sprintf( 'Backup restored (%d steps%s). The shop before it is kept as %s', $done, $bad ? ", $bad failed" : '', $safety ) );
		return array( 'ok' => 0 === $bad, 'steps' => $done, 'failed' => $bad, 'savedBefore' => $safety );
	}

	// -----------------------------------------------------------------
	// Start fresh
	// -----------------------------------------------------------------

	/** The tables emptied: test sales and everything that hangs off them. */
	const SALES_TABLES = array(
		'payments', 'cash_book', 'events', 'overrides', 'till_closes',
		'credit_entries', 'approvals', 'pay_notices', 'discounts', 'returns',
		'expenses', 'payslips', 'supplier_bills', 'bill_payments',
		'purchase_orders', 'po_lines', 'supplier_mail', 'stock_counts',
		'stock_count_lines', 'journal', 'journal_lines', 'otp', 'rewards',
	);

	public static function start_fresh( $req ) {
		global $wpdb;
		if ( 'DELETE' !== strtoupper( trim( (string) $req->get_param( 'confirm' ) ) ) ) {
			return self::err( 'ah_confirm', 'Type DELETE to confirm.' );
		}
		@set_time_limit( 600 ); // phpcs:ignore

		// 1. A backup first, always.
		$saved = self::make( 'before-start-fresh' );
		if ( is_wp_error( $saved ) ) {
			return $saved;
		}

		// 2. Every order, refund included.
		$orders = wc_get_orders( array( 'limit' => -1, 'return' => 'ids', 'type' => array( 'shop_order', 'shop_order_refund' ), 'status' => array_keys( wc_get_order_statuses() ) ) );
		foreach ( (array) $orders as $oid ) {
			$o = wc_get_order( $oid );
			if ( $o ) {
				$o->update_meta_data( '_order_stock_reduced', 'no' );
				$o->delete( true );
			}
		}

		// 3. All the money and its paperwork, the loan accounts and limits,
		//    and the whole stock book — everything but the people, the
		//    products and the settings.
		$clear = array_merge( self::SALES_TABLES, array( 'credit_accounts', 'stock_in', 'stock_moves' ) );
		foreach ( $clear as $t ) {
			$name = AH_Install::table( $t );
			if ( $wpdb->get_var( $wpdb->prepare( 'SHOW TABLES LIKE %s', $name ) ) ) {
				$wpdb->query( "TRUNCATE TABLE `{$name}`" );
			}
		}

		// The levels start again with the orders gone, and give again.
		delete_metadata( 'user', 0, 'ah_level_got', '', true );

		// 4. Every product counted back to zero, so the shop counts it in
		//    fresh. The product and its price stay; only the number goes.
		$ids = $wpdb->get_col( "SELECT ID FROM {$wpdb->posts} WHERE post_type = 'product' AND post_status IN ('publish','private','draft')" );
		foreach ( $ids as $pid ) {
			$product = wc_get_product( (int) $pid );
			if ( ! $product ) {
				continue;
			}
			$product->set_manage_stock( true );
			$product->set_stock_quantity( 0 );
			$product->set_stock_status( 'outofstock' );
			$product->save();
		}

		// 5. The running numbers start over: receipts (PD), invoices (INV)
		//    and credit notes (CN) all begin again.
		delete_option( 'ah_receipt_counter' );
		delete_option( 'ah_pd_series' );
		delete_option( 'ah_inv_seq' );
		update_option( 'ah_cn_seq', 0, false );
		delete_option( 'ah_sms_last' );

		if ( class_exists( 'AH_Books' ) ) {
			AH_Books::sync();
		}
		if ( function_exists( 'wc_delete_product_transients' ) ) {
			wc_delete_product_transients();
		}

		$me = AH_Auth::current();
		AH_Flow::log_event( 0, 'manager', 'started_fresh', null, null, $me ? $me->ID : null, sprintf( 'Reset to a fresh start: %d orders deleted, stock set to 0, loans and points cleared, numbers restarted. Backup kept as %s', count( (array) $orders ), $saved ) );
		return array( 'ok' => true, 'orders' => count( (array) $orders ), 'backup' => $saved );
	}
}
