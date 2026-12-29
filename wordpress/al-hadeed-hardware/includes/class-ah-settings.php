<?php
/**
 * Settings: the SMS gateway, the shop's name, who may call the API.
 *
 * Everything here has a working default, so the plugin runs the moment
 * it is activated and the shop can be set up in whatever order suits
 * them. The one setting worth changing before taking real orders is
 * `otp_dev_mode` — left on, every login code is 123456.
 *
 * @package AlHadeed
 */

defined( 'ABSPATH' ) || exit;

class AH_Settings {

	const OPTION = 'ah_settings';

	public static function defaults() {
		return array(
			'shop_name'     => get_bloginfo( 'name' ),
			// Printed at the top of the customer statement.
			'company_name'  => 'Al Hadeed Uganda Limited',
			'shop_address'  => 'Kisenyi Gwanda Shopping Mall, TA293',
			'shop_phone'    => '0740522750',
			'shop_email'    => 'info@alhadeed-ug.com',
			'currency'      => 'UGX',
			'sms_provider'  => 'log',
			'sms_api_key'   => '',
			'sms_username'  => '',
			'sms_sender_id' => '',
			'sms_url'       => '',
			// Mail. Without these, messages to suppliers go out through
			// whatever the host provides, which on cheap hosting is
			// usually nothing at all.
			'smtp_host'     => '',
			'smtp_port'     => '587',
			'smtp_secure'   => 'tls',
			'smtp_user'     => '',
			'smtp_pass'     => '',
			'from_email'    => '',
			'reply_email'   => '',
			'otp_dev_mode'  => 'yes',
			'cors_origins'  => '*',
			// Nobody sees a website here: only the app and the panel use it.
			'hide_site'     => 'yes',
			// Selling prices and buy prices both include 18% VAT. Margins
			// and zakat are worked out with it taken off.
			'vat_included'  => 'yes',
			// Push notifications to phones, through OneSignal.
			'onesignal_app_id'  => '',
			'onesignal_api_key' => '',
			// The staff panel: a tap on a computer alert opens it. Always read
			// from here, never from what a site saved: that can be an old one.
			'panel_url'         => 'https://alhadeed-ug.com',
			// Where customers send money for their loan, shown in the app.
			// Every customer can buy on their account up to a limit.
			'credit_default_limit' => 10000000,
			'credit_default_days'  => 30,
			'credit_payback_pct'   => 30,
			// The oldest app that may still be used. Older phones are asked to update.
			'app_min_version'      => '1.0.0',
			'app_update_url'       => '',
			// The newest app in the Play Store, and what is new in it.
			'app_latest_version'   => '',
			'app_update_news'      => '',
			'pay_mtn_number'    => '',
			'pay_mtn_name'      => '',
			'pay_airtel_number' => '',
			'pay_airtel_name'   => '',
			'pay_bank_name'     => '',
			'pay_bank_account'  => '',
			'pay_bank_holder'   => '',
			'pay_bank_branch'   => '',
		);
	}

	/** One setting, or its default. */
	public static function get( $key ) {
		$all = get_option( self::OPTION, array() );
		if ( is_array( $all ) && isset( $all[ $key ] ) && '' !== $all[ $key ] ) {
			return $all[ $key ];
		}
		$d = self::defaults();
		return isset( $d[ $key ] ) ? $d[ $key ] : null;
	}

	public static function init() {
		add_action( 'admin_init', array( __CLASS__, 'register' ) );
		add_action( 'admin_post_ah_test_sms', array( __CLASS__, 'test_sms' ) );
		add_action( 'phpmailer_init', array( __CLASS__, 'mailer' ) );
		add_action( 'update_option_' . self::OPTION, array( __CLASS__, 'log_change' ), 10, 2 );
	}

	/**
	 * Point the mailer at a real mail service, if one is configured.
	 *
	 * Mail sent straight from a shared host is routinely refused by the
	 * receiving server — no reverse DNS, no SPF record, a From address
	 * on a domain the host does not own. The supplier never sees it and
	 * nobody at the shop finds out. Configuring a mail service here is
	 * the difference between a message that arrives and one that
	 * quietly vanishes.
	 *
	 * @param PHPMailer $mail The mailer, handed over by reference.
	 */
	public static function mailer( $mail ) {
		$o = wp_parse_args( get_option( self::OPTION, array() ), self::defaults() );

		if ( empty( $o['smtp_host'] ) ) {
			return;
		}

		$mail->isSMTP();
		$mail->Host = $o['smtp_host'];
		$mail->Port = (int) $o['smtp_port'] ? (int) $o['smtp_port'] : 587;

		if ( in_array( $o['smtp_secure'], array( 'tls', 'ssl' ), true ) ) {
			$mail->SMTPSecure = $o['smtp_secure'];
		} else {
			$mail->SMTPSecure  = '';
			$mail->SMTPAutoTLS = false;
		}

		// Some services want a username and password; some accept the
		// host's address alone and are given no credentials at all.
		if ( ! empty( $o['smtp_user'] ) ) {
			$mail->SMTPAuth = true;
			$mail->Username = $o['smtp_user'];
			$mail->Password = $o['smtp_pass'];
		}

		if ( ! empty( $o['from_email'] ) && is_email( $o['from_email'] ) ) {
			$shop = $o['shop_name'] ? $o['shop_name'] : get_bloginfo( 'name' );
			$mail->setFrom( $o['from_email'], $shop, false );
		}
	}

	public static function register() {
		register_setting(
			'ah_settings_group',
			self::OPTION,
			array( 'sanitize_callback' => array( __CLASS__, 'sanitize' ) )
		);
	}

	/** One real message through the saved gateway, and what it answered. */
	public static function test_sms() {
		if ( ! current_user_can( 'manage_options' ) ) {
			wp_die( 'Not allowed.', '', array( 'response' => 403 ) );
		}
		check_admin_referer( 'ah_test_sms' );

		$phone = isset( $_POST['phone'] ) ? sanitize_text_field( wp_unslash( $_POST['phone'] ) ) : '';
		$sent  = AH_Sms::send( $phone, AH_Sms::shop_name() . ': test message. SMS is working.', 'test' );
		if ( $sent['ok'] && 'log' === $sent['provider'] ) {
			$say = 'Nothing was sent: the gateway is still set to "log". Choose EgoSMS and save first.';
		} elseif ( $sent['ok'] ) {
			$say = 'Accepted by ' . $sent['provider'] . ' for ' . $sent['to'] . '. Check the phone.';
		} else {
			$say = 'Not sent. ' . $sent['provider'] . ' said: ' . $sent['error'];
		}
		set_transient( 'ah_test_sms_' . get_current_user_id(), $say, 60 );
		wp_safe_redirect( wp_get_referer() ?: admin_url() );
		exit;
	}

	/**
	 * Every change to Settings goes in History: which boxes changed, and
	 * by whom. Passwords and keys are named, never shown.
	 */
	public static function log_change( $old, $new ) {
		if ( ! is_array( $old ) || ! is_array( $new ) || ! class_exists( 'AH_Flow' ) ) {
			return;
		}
		$secret  = array( 'smtp_pass', 'sms_api_key', 'onesignal_api_key' );
		$changed = array();
		foreach ( $new as $k => $v ) {
			if ( (string) ( $old[ $k ] ?? '' ) !== (string) $v ) {
				$changed[] = in_array( $k, $secret, true ) ? $k . ' (hidden)' : $k . ' = ' . mb_substr( (string) $v, 0, 60 );
			}
		}
		if ( $changed ) {
			AH_Flow::log_event( 0, 'manager', 'settings_changed', null, null, get_current_user_id() ?: null, implode( '; ', $changed ) );
		}
	}

	public static function sanitize( $input ) {
		$out = array();
		foreach ( self::defaults() as $key => $default ) {
			$value = isset( $input[ $key ] ) ? $input[ $key ] : $default;

			// sanitize_text_field() strips characters that are perfectly
			// legal in a mail password, and a password silently altered
			// on save is an afternoon lost to "but I typed it right".
			$out[ $key ] = in_array( $key, array( 'smtp_pass', 'sms_api_key', 'onesignal_api_key' ), true ) ? (string) $value : sanitize_text_field( $value );
		}

		// An unticked box is not sent at all, so "missing" means "off".
		// Filling it from the default turned test mode back on at every
		// save: it could never be switched off.
		$out['otp_dev_mode'] = isset( $input['otp_dev_mode'] ) && 'yes' === $input['otp_dev_mode'] ? 'yes' : 'no';
		$out['hide_site']    = isset( $input['hide_site'] ) && 'yes' === $input['hide_site'] ? 'yes' : 'no';

		// A mistyped address here means every message bounces, and the
		// bounce goes somewhere nobody is watching. Better to refuse it
		// at the point it was typed.
		foreach ( array( 'from_email', 'reply_email' ) as $mail_key ) {
			if ( '' !== $out[ $mail_key ] && ! is_email( $out[ $mail_key ] ) ) {
				$out[ $mail_key ] = '';
				add_settings_error(
					self::OPTION,
					'ah_bad_' . $mail_key,
					'That mail address was not valid, so it has been left blank.'
				);
			}
		}
		// A blank origin list would lock every client out; '*' is the
		// honest default and the settings page says what it means.
		if ( '' === $out['cors_origins'] ) {
			$out['cors_origins'] = '*';
		}
		return $out;
	}

	public static function render() {
		if ( ! current_user_can( 'manage_options' ) && ! current_user_can( 'ah_desk_manager' ) ) {
			wp_die( 'You do not have access to this.' );
		}

		$o = wp_parse_args( get_option( self::OPTION, array() ), self::defaults() );
		$api_base = home_url( '/api' );
		?>
		<div class="wrap ah-wrap">
			<h1>Al Hadeed Hardware Settings</h1>

			<div class="ah-card" style="max-width:860px">
				<h2 style="margin-top:0">Point the apps here</h2>
				<p>The web panel and the phone app both talk to this address. It is the
				only line either of them needs changed.</p>
				<table class="form-table">
					<tr>
						<th>Web panel (<code>web/.env.local</code>)</th>
						<td><code>NEXT_PUBLIC_API_URL=<?php echo esc_html( home_url() ); ?></code></td>
					</tr>
					<tr>
						<th>Phone app (all five <code>.dart</code> files)</th>
						<td><code>const String _apiBase = '<?php echo esc_html( home_url() ); ?>';</code></td>
					</tr>
					<tr>
						<th>Check it works</th>
						<td><a href="<?php echo esc_url( $api_base . '/health' ); ?>" target="_blank"><?php echo esc_html( $api_base ); ?>/health</a></td>
					</tr>
				</table>
			</div>

			<?php AH_Super::card(); ?>

			<form method="post" action="options.php" style="max-width:860px">
				<?php settings_fields( 'ah_settings_group' ); ?>

				<div class="ah-card">
					<h2 style="margin-top:0">The shop</h2>
					<table class="form-table">
						<tr>
							<th><label for="ah_shop_name">Shop name</label></th>
							<td><input id="ah_shop_name" class="regular-text" type="text"
								name="<?php echo esc_attr( self::OPTION ); ?>[shop_name]"
								value="<?php echo esc_attr( $o['shop_name'] ); ?>">
								<p class="description">Used on receipts and at the start of every SMS.</p></td>
						</tr>
						<?php foreach ( array( 'company_name' => 'Company name', 'shop_address' => 'Address', 'shop_phone' => 'Phone', 'shop_email' => 'Email' ) as $k => $label ) : ?>
						<tr>
							<th><label for="ah_<?php echo esc_attr( $k ); ?>"><?php echo esc_html( $label ); ?></label></th>
							<td><input id="ah_<?php echo esc_attr( $k ); ?>" class="regular-text" type="text"
								name="<?php echo esc_attr( self::OPTION ); ?>[<?php echo esc_attr( $k ); ?>]"
								value="<?php echo esc_attr( $o[ $k ] ); ?>">
								<?php if ( 'company_name' === $k ) : ?><p class="description">These four are printed at the top of the customer statement.</p><?php endif; ?></td>
						</tr>
						<?php endforeach; ?>
						<tr>
							<th><label for="ah_currency">Currency</label></th>
							<td><input id="ah_currency" class="small-text" type="text"
								name="<?php echo esc_attr( self::OPTION ); ?>[currency]"
								value="<?php echo esc_attr( $o['currency'] ); ?>"></td>
						</tr>
					</table>
				</div>

				<div class="ah-card">
					<h2 style="margin-top:0">SMS</h2>
					<p class="description" style="margin-bottom:12px">Only two kinds of text go out:
					sign-in (codes, and how a new person signs in) and discounts. Everything
					else is shown in the app. <strong>log</strong> writes the message to the server's error
					log and sends nothing, free, and useful while setting up.</p>
					<?php
					// The last SMS the shop tried, and what the gateway said.
					$last = get_option( 'ah_sms_last' );
					if ( is_array( $last ) ) {
						printf(
							'<p style="padding:10px 12px;border-radius:8px;background:%s;color:%s"><strong>Last SMS (%s, to %s): %s</strong></p>',
							$last['ok'] ? '#e6f6ed' : '#fdecec',
							$last['ok'] ? '#0e7444' : '#c02b2b',
							esc_html( $last['at'] ),
							esc_html( $last['to'] ),
							$last['ok'] ? 'sent' : esc_html( 'not sent. The gateway said: ' . $last['why'] )
						);
					}
					// The credit left on EgoSMS: no credit, no SMS.
					if ( 'egosms' === ( $o['sms_provider'] ?? '' ) && class_exists( 'AH_Sms' ) ) {
						$left = AH_Sms::egosms_balance();
						if ( null !== $left ) {
							printf(
								'<p style="padding:10px 12px;border-radius:8px;background:%s;color:%s"><strong>EgoSMS balance: UGX %s%s</strong></p>',
								(float) $left < 50 ? '#fdecec' : '#e6f6ed',
								(float) $left < 50 ? '#c02b2b' : '#0e7444',
								esc_html( number_format( (float) $left ) ),
								(float) $left < 50 ? '. Too low to send. Top up EgoSMS.' : ''
							);
						}
					}
					?>
					<table class="form-table">
						<tr>
							<th><label for="ah_sms_provider">Gateway</label></th>
							<td>
								<select id="ah_sms_provider" name="<?php echo esc_attr( self::OPTION ); ?>[sms_provider]">
									<?php
									foreach ( array(
										'log'            => 'log: write to the debug log, send nothing',
										'egosms'         => 'EgoSMS',
										'africastalking' => "Africa's Talking",
										'generic'        => 'Generic: any JSON POST endpoint',
									) as $value => $label ) {
										printf(
											'<option value="%s"%s>%s</option>',
											esc_attr( $value ),
											selected( $o['sms_provider'], $value, false ),
											esc_html( $label )
										);
									}
									?>
								</select>
							</td>
						</tr>
						<tr>
							<th><label for="ah_sms_username">API username</label></th>
							<td><input id="ah_sms_username" class="regular-text" type="text"
								name="<?php echo esc_attr( self::OPTION ); ?>[sms_username]"
								value="<?php echo esc_attr( $o['sms_username'] ); ?>">
							<p class="description">EgoSMS: both of these are on comms.egosms.co under
							Settings &rsaquo; API Settings. They are not your login password.</p></td>
						</tr>
						<tr>
							<th><label for="ah_sms_api_key">API password / key</label></th>
							<td><input id="ah_sms_api_key" class="regular-text" type="password"
								name="<?php echo esc_attr( self::OPTION ); ?>[sms_api_key]"
								value="<?php echo esc_attr( $o['sms_api_key'] ); ?>"></td>
						</tr>
						<tr>
							<th><label for="ah_sms_sender_id">Sender ID</label></th>
							<td><input id="ah_sms_sender_id" class="regular-text" type="text"
								name="<?php echo esc_attr( self::OPTION ); ?>[sms_sender_id]"
								value="<?php echo esc_attr( $o['sms_sender_id'] ); ?>"
								placeholder="Empty: sends as EgoSMS" maxlength="11">
								<p class="description">Leave empty to send as <strong>EgoSMS</strong>. To send as AL HADEED, EgoSMS must approve that name first; then type it here (11 letters at most).</p></td>
						</tr>
						<tr>
							<th><label for="ah_sms_url">Generic gateway URL</label></th>
							<td><input id="ah_sms_url" class="regular-text" type="url"
								name="<?php echo esc_attr( self::OPTION ); ?>[sms_url]"
								value="<?php echo esc_attr( $o['sms_url'] ); ?>"></td>
						</tr>
					</table>
				</div>

				<div class="ah-card">
					<h2 style="margin-top:0">App updates</h2>
					<p class="description" style="margin-bottom:12px">
						When a new app is in the Play Store, type its version here. Phones with
						an older app are told to update. The manager can do this in the panel
						too, on "App update".
					</p>
					<table class="form-table">
						<tr>
							<th><label for="ah_app_latest_version">Newest app</label></th>
							<td><input id="ah_app_latest_version" type="text" placeholder="1.2.0"
								name="<?php echo esc_attr( self::OPTION ); ?>[app_latest_version]"
								value="<?php echo esc_attr( $o['app_latest_version'] ); ?>">
								<p class="description">Older apps show "A new app is ready". People can press Later. Leave empty for no note.</p></td>
						</tr>
						<tr>
							<th><label for="ah_app_update_news">What is new</label></th>
							<td><input id="ah_app_update_news" class="regular-text" type="text" maxlength="120"
								name="<?php echo esc_attr( self::OPTION ); ?>[app_update_news]"
								value="<?php echo esc_attr( $o['app_update_news'] ); ?>"></td>
						</tr>
						<tr>
							<th><label for="ah_app_min_version">Oldest app allowed</label></th>
							<td><input id="ah_app_min_version" type="text" placeholder="1.0.0"
								name="<?php echo esc_attr( self::OPTION ); ?>[app_min_version]"
								value="<?php echo esc_attr( $o['app_min_version'] ); ?>">
								<p class="description">Apps older than this must update before they can go on. Leave 1.0.0 to let every app in.</p></td>
						</tr>
						<tr>
							<th><label for="ah_app_update_url">Where to get the new app</label></th>
							<td><input id="ah_app_update_url" class="regular-text" type="url" placeholder="https://play.google.com/store/apps/details?id=..."
								name="<?php echo esc_attr( self::OPTION ); ?>[app_update_url]"
								value="<?php echo esc_attr( $o['app_update_url'] ); ?>"></td>
						</tr>
					</table>
				</div>

				<div class="ah-card">
					<h2 style="margin-top:0">Buying on account</h2>
					<p class="description" style="margin-bottom:12px">
						Every customer can take goods now and pay later, up to a limit.
						You can change the limit for one customer in the app or on Credit.
					</p>
					<table class="form-table">
						<tr>
							<th><label for="ah_credit_default_limit">Limit for a new customer (UGX)</label></th>
							<td><input id="ah_credit_default_limit" class="regular-text" type="number" min="0" step="1000"
								name="<?php echo esc_attr( self::OPTION ); ?>[credit_default_limit]"
								value="<?php echo esc_attr( $o['credit_default_limit'] ); ?>"></td>
						</tr>
						<tr>
							<th><label for="ah_credit_default_days">Days to pay each order</label></th>
							<td><input id="ah_credit_default_days" type="number" min="1" max="365"
								name="<?php echo esc_attr( self::OPTION ); ?>[credit_default_days]"
								value="<?php echo esc_attr( $o['credit_default_days'] ); ?>"></td>
						</tr>
						<tr>
							<th><label for="ah_credit_payback_pct">At the limit, pay back first (%)</label></th>
							<td><input id="ah_credit_payback_pct" type="number" min="0" max="100"
								name="<?php echo esc_attr( self::OPTION ); ?>[credit_payback_pct]"
								value="<?php echo esc_attr( $o['credit_payback_pct'] ); ?>">
								<p class="description">Only old versions of the app use this. In the new one a customer over the limit is warned and can keep ordering, and Accounts can finish the order.</p></td>
						</tr>
					</table>
				</div>

				<div class="ah-card">
					<h2 style="margin-top:0">How customers pay the shop</h2>
					<p class="description" style="margin-bottom:12px">
						Shown in the app when a customer taps Make a payment on their loan.
						Leave a box empty and that way is not offered.
					</p>
					<table class="form-table">
						<?php
						foreach ( array(
							'pay_mtn_number'    => array( 'MTN Mobile Money number', '0772 000 000' ),
							'pay_mtn_name'      => array( 'Name on the MTN number', 'Al Hadeed Hardware' ),
							'pay_airtel_number' => array( 'Airtel Money number', '0752 000 000' ),
							'pay_airtel_name'   => array( 'Name on the Airtel number', 'Al Hadeed Hardware' ),
							'pay_bank_name'     => array( 'Bank', 'Stanbic Bank' ),
							'pay_bank_holder'   => array( 'Account name', 'Al Hadeed Hardware Ltd' ),
							'pay_bank_account'  => array( 'Account number', '9030 0000 00000' ),
							'pay_bank_branch'   => array( 'Branch', 'Kampala Road' ),
						) as $key => list( $label, $hint ) ) :
							?>
							<tr>
								<th><label for="ah_<?php echo esc_attr( $key ); ?>"><?php echo esc_html( $label ); ?></label></th>
								<td><input id="ah_<?php echo esc_attr( $key ); ?>" class="regular-text" type="text"
									name="<?php echo esc_attr( self::OPTION ); ?>[<?php echo esc_attr( $key ); ?>]"
									value="<?php echo esc_attr( $o[ $key ] ); ?>"
									placeholder="<?php echo esc_attr( $hint ); ?>"></td>
							</tr>
						<?php endforeach; ?>
					</table>
				</div>

				<div class="ah-card">
					<h2 style="margin-top:0">Push notifications (OneSignal)</h2>
					<p class="description" style="margin-bottom:12px">
						Messages on the phone, even when the app is closed: sales to the manager,
						work waiting to each desk, and order news to customers. Both are on
						onesignal.com, in your app under Settings &rsaquo; Keys &amp; IDs.
					</p>
					<table class="form-table">
						<tr>
							<th><label for="ah_onesignal_app_id">OneSignal App ID</label></th>
							<td><input id="ah_onesignal_app_id" class="regular-text" type="text"
								name="<?php echo esc_attr( self::OPTION ); ?>[onesignal_app_id]"
								value="<?php echo esc_attr( $o['onesignal_app_id'] ); ?>"
								placeholder="xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"></td>
						</tr>
						<tr>
							<th><label for="ah_onesignal_api_key">REST API key</label></th>
							<td><input id="ah_onesignal_api_key" class="regular-text" type="password"
								name="<?php echo esc_attr( self::OPTION ); ?>[onesignal_api_key]"
								value="<?php echo esc_attr( $o['onesignal_api_key'] ); ?>"></td>
						</tr>
					</table>
				</div>

				<div class="ah-card">
					<h2 style="margin-top:0">Email to suppliers</h2>
					<p class="description" style="margin-bottom:12px">
						The cashier writes to suppliers from the Suppliers screen. Without a
						mail service set up below, those messages are handed to the web host,
						and most hosts either refuse them outright or deliver them into a spam
						folder. Any mail service will do, the one that came with the shop's
						email address, or a sending service. The Suppliers screen reports
						whether messages are actually getting out.
					</p>
					<table class="form-table">
						<tr>
							<th><label for="ah_smtp_host">Mail server</label></th>
							<td><input id="ah_smtp_host" class="regular-text" type="text"
								name="<?php echo esc_attr( self::OPTION ); ?>[smtp_host]"
								value="<?php echo esc_attr( $o['smtp_host'] ); ?>"
								placeholder="smtp.yourprovider.com">
								<p class="description">Leave this blank to use whatever the host provides.</p></td>
						</tr>
						<tr>
							<th><label for="ah_smtp_port">Port</label></th>
							<td><input id="ah_smtp_port" class="small-text" type="number"
								name="<?php echo esc_attr( self::OPTION ); ?>[smtp_port]"
								value="<?php echo esc_attr( $o['smtp_port'] ); ?>">
								<p class="description">587 for TLS, 465 for SSL.</p></td>
						</tr>
						<tr>
							<th><label for="ah_smtp_secure">Encryption</label></th>
							<td>
								<select id="ah_smtp_secure" name="<?php echo esc_attr( self::OPTION ); ?>[smtp_secure]">
									<?php foreach ( array( 'tls' => 'TLS (usual)', 'ssl' => 'SSL', 'none' => 'None' ) as $value => $label ) : ?>
										<option value="<?php echo esc_attr( $value ); ?>"
											<?php selected( $o['smtp_secure'], $value ); ?>>
											<?php echo esc_html( $label ); ?></option>
									<?php endforeach; ?>
								</select>
							</td>
						</tr>
						<tr>
							<th><label for="ah_smtp_user">Username</label></th>
							<td><input id="ah_smtp_user" class="regular-text" type="text"
								name="<?php echo esc_attr( self::OPTION ); ?>[smtp_user]"
								value="<?php echo esc_attr( $o['smtp_user'] ); ?>"
								autocomplete="off"></td>
						</tr>
						<tr>
							<th><label for="ah_smtp_pass">Password</label></th>
							<td><input id="ah_smtp_pass" class="regular-text" type="password"
								name="<?php echo esc_attr( self::OPTION ); ?>[smtp_pass]"
								value="<?php echo esc_attr( $o['smtp_pass'] ); ?>"
								autocomplete="new-password">
								<p class="description">
									Kept on this site. Where the provider offers a sending key, use
									that rather than the shop's own mail password.
								</p></td>
						</tr>
						<tr>
							<th><label for="ah_from_email">Send as</label></th>
							<td><input id="ah_from_email" class="regular-text" type="email"
								name="<?php echo esc_attr( self::OPTION ); ?>[from_email]"
								value="<?php echo esc_attr( $o['from_email'] ); ?>"
								placeholder="orders@alhadeedhardware.com">
								<p class="description">
									Must be an address on a domain the shop owns, or the receiving
									server will treat it as forged.
								</p></td>
						</tr>
						<tr>
							<th><label for="ah_reply_email">Replies go to</label></th>
							<td><input id="ah_reply_email" class="regular-text" type="email"
								name="<?php echo esc_attr( self::OPTION ); ?>[reply_email]"
								value="<?php echo esc_attr( $o['reply_email'] ); ?>"
								placeholder="shop@alhadeedhardware.com">
								<p class="description">
									Where a supplier's reply lands. Somebody has to actually read it.
								</p></td>
						</tr>
					</table>
				</div>

				<div class="ah-card">
					<h2 style="margin-top:0">Security</h2>
					<table class="form-table">
						<tr>
							<th>Login codes</th>
							<td>
								<label>
									<input type="checkbox" value="yes"
										name="<?php echo esc_attr( self::OPTION ); ?>[otp_dev_mode]"
										<?php checked( $o['otp_dev_mode'], 'yes' ); ?>>
									Test mode: every code is <code>123456</code>
								</label>
								<p class="description" style="color:#b32d2e">
									<strong>Turn this off before taking real orders.</strong> Left on,
									anyone who knows a registered phone number can sign in as that person.
								</p>
							</td>
						</tr>
						<tr>
							<th>Website</th>
							<td>
								<label>
									<input type="checkbox" value="yes"
										name="<?php echo esc_attr( self::OPTION ); ?>[hide_site]"
										<?php checked( $o['hide_site'], 'yes' ); ?>>
									Hide the website
								</label>
								<p class="description">Anyone who opens this address sees "page can't be found".
								The app, the panel and <code>/wp-admin</code> still work.</p>
							</td>
						</tr>
						<tr>
							<th><label for="ah_cors">Allowed app addresses</label></th>
							<td><input id="ah_cors" class="large-text" type="text"
								name="<?php echo esc_attr( self::OPTION ); ?>[cors_origins]"
								value="<?php echo esc_attr( $o['cors_origins'] ); ?>">
								<p class="description">Comma-separated, e.g.
								<code>https://alhadeed-ug.com</code>. <code>*</code> allows
								any site to call the API, fine while testing, worth narrowing once the
								panel has its address.</p></td>
						</tr>
					</table>
				</div>

				<?php submit_button( 'Save settings' ); ?>
			</form>

			<div class="ah-card">
				<h2 style="margin-top:0">Send a test SMS</h2>
				<?php
				$say = get_transient( 'ah_test_sms_' . get_current_user_id() );
				if ( $say ) {
					delete_transient( 'ah_test_sms_' . get_current_user_id() );
					printf( '<p><strong>%s</strong></p>', esc_html( $say ) );
				}
				?>
				<form method="post" action="<?php echo esc_url( admin_url( 'admin-post.php' ) ); ?>">
					<input type="hidden" name="action" value="ah_test_sms">
					<?php wp_nonce_field( 'ah_test_sms' ); ?>
					<input class="regular-text" type="tel" name="phone" placeholder="0772 123 456" required>
					<button class="button">Send test</button>
					<p class="description">Save the settings first. This uses one SMS of credit.</p>
				</form>
			</div>
		</div>
		<?php
	}
}
