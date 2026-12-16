<?php
/**
 * Super admin logins, set on the plugin's Settings page.
 *
 * A super admin is a manager who is also named as an owner in
 * AH_Approvals: they see everything and have the last word on credit and
 * big payments. They sign in to the panel and the app with their phone
 * number and the password typed here.
 *
 * They are not WordPress administrators: a shop login never opens the
 * plugins or the code of the site. Only a WordPress administrator sees
 * this card and can use it, so a manager cannot make themselves one.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Super {

	public static function init() {
		add_action( 'admin_post_ah_super_admin', array( __CLASS__, 'save' ) );
	}

	/** Everyone who is a super admin now. */
	public static function people() {
		$out = array();
		foreach ( get_users( array( 'role__in' => array( 'ah_manager', 'administrator' ), 'orderby' => 'display_name', 'number' => 100 ) ) as $u ) {
			if ( AH_Approvals::is_owner( $u->ID ) ) {
				$out[] = $u;
			}
		}
		return $out;
	}

	/** One that may be changed here. WordPress administrators use their own profile. */
	private static function editable( $id ) {
		$user = $id ? get_user_by( 'id', $id ) : false;
		return $user && in_array( 'ah_manager', (array) $user->roles, true )
			&& ! user_can( $user, 'manage_options' ) && AH_Approvals::is_owner( $id ) ? $user : null;
	}

	/**
	 * Add one, or change one.
	 *
	 * @param array $in id, name, phone, email, password — already unslashed.
	 * @return string|WP_Error What to tell the person.
	 */
	public static function put( $in ) {
		$id       = (int) $in['id'];
		$name     = trim( sanitize_text_field( $in['name'] ) );
		$typed    = trim( (string) $in['email'] );
		$email    = sanitize_email( $typed );
		$phone    = AH_Sms::normalise_phone( $in['phone'] );
		$password = (string) $in['password'];
		$user     = null;

		if ( $id ) {
			$user = self::editable( $id );
			if ( ! $user ) {
				return new WP_Error( 'ah_not_found', 'That login cannot be changed here.' );
			}
		}
		if ( mb_strlen( $name ) < 2 ) {
			return new WP_Error( 'ah_bad_name', 'Type their name.' );
		}
		if ( ! preg_match( '/^\+\d{10,15}$/', $phone ) || ( 0 === strpos( $phone, '+256' ) && ! preg_match( '/^\+256\d{9}$/', $phone ) ) || AH_Auth::is_review( $phone ) ) {
			return new WP_Error( 'ah_bad_phone', 'Check the phone number. It should be like 0772 123 456.' );
		}
		$taken = AH_Auth::user_by_phone( $phone );
		if ( $taken && (int) $taken->ID !== $id ) {
			return new WP_Error( 'ah_phone_taken', 'That phone number already has a login. Use another number.' );
		}
		if ( '' !== $typed && ! is_email( $email ) ) {
			return new WP_Error( 'ah_bad_email', 'Check the email, or leave it empty.' );
		}
		$mail_of = $email ? (int) email_exists( $email ) : 0;
		if ( $mail_of && $mail_of !== $id ) {
			return new WP_Error( 'ah_email_taken', 'That email already has a login. Use another, or leave it empty.' );
		}
		// A new login needs a password. On an old one, empty keeps it.
		if ( ! $id || '' !== $password ) {
			$ok = AH_Staff::check_password( $password );
			if ( is_wp_error( $ok ) ) {
				return $ok;
			}
		}

		if ( $id ) {
			$done = wp_update_user( array( 'ID' => $id, 'display_name' => $name, 'first_name' => $name, 'user_email' => $email ) );
			if ( is_wp_error( $done ) ) {
				return $done;
			}
			$moved = (string) get_user_meta( $id, 'ah_phone', true ) !== $phone;
			if ( '' !== $password ) {
				wp_set_password( $password, $id );
			}
			// A new password or number signs out every phone and computer.
			if ( '' !== $password || $moved ) {
				AH_Auth::end_sessions( $id );
			}
		} else {
			$login = 'ah' . preg_replace( '/\D/', '', $phone );
			if ( username_exists( $login ) ) {
				$login .= wp_rand( 100, 999 );
			}
			// Read before adding: with no list yet, every manager counts as
			// an owner, and naming one person must not take that from them.
			$before = AH_Approvals::policy()['owners'] ?: array_map( function ( $u ) { return (int) $u->ID; }, self::people() );
			$id     = wp_insert_user( array(
				'user_login'   => $login,
				'user_pass'    => $password,
				'user_email'   => $email,
				'display_name' => $name,
				'first_name'   => $name,
				'role'         => 'ah_manager',
			) );
			if ( is_wp_error( $id ) ) {
				return $id;
			}
			update_user_meta( $id, 'ah_status', 'active' );
			update_user_meta( $id, 'ah_hired_by', get_current_user_id() );
			AH_Approvals::set_owners( array_merge( $before, array( $id ) ) );
		}
		update_user_meta( $id, 'ah_phone', $phone );
		update_user_meta( $id, 'billing_phone', $phone );

		AH_Flow::log_event( 0, 'manager', $user ? 'super_admin_changed' : 'super_admin_added', null, null, get_current_user_id(), $name . ( '' !== $password ? ', password set' : '' ) );

		return $user
			? $name . ' saved.' . ( '' !== $password ? ' The new password works now.' : '' )
			: $name . ' added. They sign in with ' . $phone . ' and the password you typed.';
	}

	public static function save() {
		if ( ! current_user_can( 'manage_options' ) ) {
			wp_die( 'Not allowed.', '', array( 'response' => 403 ) );
		}
		check_admin_referer( 'ah_super_admin' );

		$in = array();
		foreach ( array( 'id', 'name', 'phone', 'email', 'password' ) as $k ) {
			$in[ $k ] = isset( $_POST[ 'ah_' . $k ] ) && is_string( $_POST[ 'ah_' . $k ] ) ? wp_unslash( $_POST[ 'ah_' . $k ] ) : '';
		}
		$done = self::put( $in );
		$bad  = is_wp_error( $done );

		// What was typed comes back after a mistake, but never the password.
		unset( $in['password'] );
		set_transient( 'ah_super_' . get_current_user_id(), array(
			'bad'   => $bad,
			'say'   => $bad ? $done->get_error_message() : $done,
			'typed' => $bad ? array_map( 'sanitize_text_field', $in ) : array(),
		), 60 );

		$back = admin_url( 'admin.php?page=al-hadeed-settings' );
		if ( $bad && (int) $in['id'] ) {
			$back = add_query_arg( 'ah_super', (int) $in['id'], $back );
		}
		wp_safe_redirect( $back . '#ah-super' );
		exit;
	}

	/** The card on the Settings page. */
	public static function card() {
		if ( ! current_user_can( 'manage_options' ) ) {
			return;
		}
		$key  = 'ah_super_' . get_current_user_id();
		$last = get_transient( $key );
		if ( $last ) {
			delete_transient( $key );
		}
		$page = admin_url( 'admin.php?page=al-hadeed-settings' );
		$edit = self::editable( isset( $_GET['ah_super'] ) ? absint( $_GET['ah_super'] ) : 0 );
		$v    = $edit ? array(
			'name'  => $edit->display_name,
			'phone' => get_user_meta( $edit->ID, 'ah_phone', true ),
			'email' => $edit->user_email,
		) : array( 'name' => '', 'phone' => '', 'email' => '' );
		if ( $last && $last['typed'] ) {
			$v = array_merge( $v, $last['typed'] );
		}
		?>
		<div class="ah-card" id="ah-super" style="max-width:860px">
			<h2 style="margin-top:0">Super admin logins</h2>
			<p>A super admin sees everything in the panel and the app, and approves credit.
			They sign in with their phone number and password. Only you can see this box.</p>

			<?php if ( $last ) : ?>
				<div class="notice inline <?php echo $last['bad'] ? 'notice-error' : 'notice-success'; ?>"><p><strong><?php echo esc_html( $last['say'] ); ?></strong></p></div>
			<?php endif; ?>

			<table class="widefat striped" style="margin:12px 0 18px">
				<thead><tr><th>Name</th><th>Signs in with</th><th></th></tr></thead>
				<tbody>
				<?php foreach ( self::people() as $u ) : ?>
					<tr>
						<td><strong><?php echo esc_html( $u->display_name ); ?></strong>
							<?php echo 'suspended' === get_user_meta( $u->ID, 'ah_status', true ) ? ' (stopped)' : ''; ?></td>
						<?php if ( self::editable( $u->ID ) ) : ?>
							<td><?php echo esc_html( get_user_meta( $u->ID, 'ah_phone', true ) ?: ( $u->user_email ?: $u->user_login ) ); ?></td>
							<td><a class="button" href="<?php echo esc_url( add_query_arg( 'ah_super', $u->ID, $page ) . '#ah-super' ); ?>">Change</a></td>
						<?php else : ?>
							<td><?php echo esc_html( $u->user_login ); ?></td>
							<td>WordPress login. <a href="<?php echo esc_url( get_edit_user_link( $u->ID ) ); ?>">Change in Users</a></td>
						<?php endif; ?>
					</tr>
				<?php endforeach; ?>
				</tbody>
			</table>

			<h3><?php echo $edit ? 'Change ' . esc_html( $edit->display_name ) : 'Add a super admin'; ?></h3>
			<form method="post" action="<?php echo esc_url( admin_url( 'admin-post.php' ) ); ?>" autocomplete="off">
				<input type="hidden" name="action" value="ah_super_admin">
				<input type="hidden" name="ah_id" value="<?php echo $edit ? (int) $edit->ID : 0; ?>">
				<?php wp_nonce_field( 'ah_super_admin' ); ?>
				<table class="form-table">
					<tr>
						<th><label for="ah_super_name">Name</label></th>
						<td><input id="ah_super_name" class="regular-text" type="text" name="ah_name" value="<?php echo esc_attr( $v['name'] ); ?>" required></td>
					</tr>
					<tr>
						<th><label for="ah_super_phone">Phone number</label></th>
						<td><input id="ah_super_phone" class="regular-text" type="tel" name="ah_phone" value="<?php echo esc_attr( $v['phone'] ); ?>" placeholder="0772 123 456" required></td>
					</tr>
					<tr>
						<th><label for="ah_super_email">Email (if any)</label></th>
						<td><input id="ah_super_email" class="regular-text" type="email" name="ah_email" value="<?php echo esc_attr( $v['email'] ); ?>"></td>
					</tr>
					<tr>
						<th><label for="ah_super_pass"><?php echo $edit ? 'New password' : 'Password'; ?></label></th>
						<td>
							<input id="ah_super_pass" class="regular-text" type="password" name="ah_password" autocomplete="new-password" minlength="8" <?php echo $edit ? '' : 'required'; ?>>
							<label><input type="checkbox" onclick="document.getElementById('ah_super_pass').type=this.checked?'text':'password'"> Show</label>
							<p class="description">At least 8 characters, with a letter and a number.
							<?php echo $edit ? 'Leave empty to keep the old one. A new password signs them out everywhere.' : ''; ?></p>
						</td>
					</tr>
				</table>
				<p>
					<button class="button button-primary"><?php echo $edit ? 'Save login' : 'Add super admin'; ?></button>
					<?php if ( $edit ) : ?>
						<a class="button" href="<?php echo esc_url( $page . '#ah-super' ); ?>">Cancel</a>
					<?php endif; ?>
				</p>
			</form>
		</div>
		<?php
	}
}
