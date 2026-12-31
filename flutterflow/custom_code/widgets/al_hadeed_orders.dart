// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

// ╔═══════════════════════════════════════════════════════════════╗
// ║  NAME THIS CUSTOM WIDGET:   AlHadeedOrders                    ║
// ╚═══════════════════════════════════════════════════════════════╝
//
// FlutterFlow looks for a class with exactly the name typed in the
// "Custom Widget" box. The default is "NewCustomWidget", and leaving
// it there is what produces:
//
//     No widget "NewCustomWidget" found.
//
// So set the name field to:
//
//     AlHadeedOrders
//
// Spelling and capitals both matter. Then switch on "Width and Height
// (required)" — this widget already accepts them — and Save.
//
// The customer's own orders and where each one has reached.


// The shared core below is identical in all five screen files, so each
// file carries a few helpers it does not use itself. That is an analyzer
// warning, not an error, and silencing it keeps real warnings visible.
// ignore_for_file: unused_element

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:url_launcher/url_launcher.dart';

// ═══════════════════════════════════════════════════════════════
//  WHERE THE API LIVES
//
//  The one line to change when you deploy. Must match the value in
//  al_hadeed_shop.dart, al_hadeed_cart.dart,
//  al_hadeed_company.dart and al_hadeed_manager.dart.
//
//  On a real phone `localhost` means the phone itself, so while testing
//  use the computer's LAN address: http://192.168.1.14:4000
// ═══════════════════════════════════════════════════════════════
const String _apiBase = 'https://admin.alhadeed-ug.com';

// Everything from here down to the screen itself is repeated, identically,
// in all five screen files. That is deliberate: FlutterFlow generates
// `custom_code/widgets/index.dart` as a list of
// `export 'al_hadeed_orders.dart' show AlHadeedOrders;` lines, so a widget
// class is the only thing that crosses from one custom widget file to
// another. A shared helper is simply not visible, and the build fails
// with "The function '_txt' isn't defined".

// ═══════════════════════════════════════════════════════════════
//  TOKENS — identical in shop, cart, orders, company and manager.
// ═══════════════════════════════════════════════════════════════
const Color _white = Color(0xFFFFFFFF);
const Color _bg = Color(0xFFF4F6F3);
const Color _ink = Color(0xFF151916);
const Color _inkSoft = Color(0xFF34443C);
const Color _mid = Color(0xFF55645C);
const Color _light = Color(0xFF64726A);
const Color _hairline = Color(0xFFE1E7E1);
const Color _tile = Color(0xFFF0F3EF);
// Words on the green when something is late, or nearly.
const Color _lateDark = Color(0xFF8E1713);
// The limit card: the black of the web panel's menu, and the two warnings
// light enough to read on it.
const Color _black = Color(0xFF101211);
const Color _lateLight = Color(0xFFFF9A92);
const Color _soonLight = Color(0xFFFFC46B);
const Color _soonDark = Color(0xFF5E3300);
// #92D050 is the shop's green. It is light, so what sits on it is dark
// (_onLime). It is the only green: words and marks on white are ink.
const Color _lime = Color(0xFF92D050);
const Color _onLime = Color(0xFF151916);
const Color _brand = Color(0xFF1C211E);
const Color _brandDark = Color(0xFF1C211E);
const Color _brandPale = Color(0xFFEDF6E3);
const Color _green = Color(0xFF17753F);
const Color _greenPale = Color(0xFFE5F4EA);
const Color _blue = Color(0xFF1F5FA8);
const Color _bluePale = Color(0xFFE9F1FA);
const Color _amber = Color(0xFF98560B);
const Color _amberPale = Color(0xFFFCF2DF);
const Color _ember = Color(0xFFB82C28);
const Color _emberPale = Color(0xFFFBECEA);

const Cubic _ease = Cubic(0.23, 1, 0.32, 1);

/// Soft depth for cards: a tight contact shadow and a wide faint one —
/// the same layered shadow the staff panel's cards use.
// Flat: no shadows anywhere.
const List<BoxShadow> _cardShadow = [];

/// The brand's blue, deepening — hero cards, the header, the add button.
const LinearGradient _heroGradient = _Flat(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [_lime, _lime],
);

/// No gradients anywhere: each one paints flat, in its main colour.
/// (Kept as a gradient type so every screen's code stays the same.)
class _Flat extends LinearGradient {
  const _Flat({
    super.begin,
    super.end,
    required super.colors,
    super.stops,
  });

  Color get _main => colors[colors.length ~/ 2];

  @override
  Shader createShader(Rect rect, {ui.TextDirection? textDirection}) =>
      ui.Gradient.linear(rect.topLeft, rect.bottomRight, [_main, _main]);

  static Color _of(Gradient? g, Color fallback) => g is _Flat
      ? g._main
      : g is LinearGradient
          ? g.colors.last
          : fallback.withOpacity(0);

  @override
  Gradient? lerpFrom(Gradient? a, double t) {
    final c = Color.lerp(_of(a, _main), _main, t)!;
    return _Flat(colors: [c, c]);
  }

  @override
  Gradient? lerpTo(Gradient? b, double t) {
    final c = Color.lerp(_main, _of(b, _main), t)!;
    return _Flat(colors: [c, c]);
  }

  @override
  _Flat scale(double factor) =>
      _Flat(colors: [for (final c in colors) Color.lerp(null, c, factor)!]);
}

double _ui = 1.0;

bool get _isApple =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS);

double _trackingFor(double s) {
  // Big words close up a little; small ones stay as they were drawn.
  if (s >= 22) return -0.022;
  if (s >= 18) return -0.017;
  if (s >= 16) return -0.012;
  return 0;
}

/// The standard text sizes, and no others:
/// 12 small print, 13 text, 15 buttons and boxes to type in,
/// 16, 18 and 22 headings, 26 and 30 page names and big money.
const List<(double, double)> _ladder = [
  // (up to this, becomes this)
  (12.1, 12), (14.3, 13), (17.7, 15), (18.7, 16),
  (21.4, 18), (24.8, 22), (28.8, 26),
];

double _snap(double s) {
  for (final (upTo, size) in _ladder) {
    if (s <= upTo) return size;
  }
  return 30;
}

TextStyle _font(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = _inkSoft,
  double height = 1.3,
  String? family,
}) {
  // Every size lands on the standard list. Only a narrow phone shows
  // them a little smaller, always a whole number and never under 12.
  final shown = (_snap(size * 0.90) * (_ui < 1 ? _ui : 1.0)).roundToDouble();
  final s = shown < 12 ? 12.0 : shown;
  // Bold and easy to read: plain text 600, names 700, headings and money
  // 800. 900 is kept for page names (_heading).
  weight = weight.index <= FontWeight.w500.index
      ? FontWeight.w600
      : weight.index == FontWeight.w600.index
          ? FontWeight.w700
          : FontWeight.w800;
  final head = family == _display;
  // Each weight is its own font file, with its own name: that way bold
  // is the real bold and not a faked one.
  return TextStyle(
    fontSize: s,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: head ? s * _trackingFor(s) : 0,
    fontFamily: _inter(weight),
  );
}

// ── The font ──────────────────────────────────────────────────
// Inter for every word, the same as the web panel. Each weight is its
// own file, fetched once from Google Fonts, then kept on the phone. They
// need no package, so FlutterFlow builds them whatever version it has.
// Until one arrives, the phone's own font shows; the text changes by
// itself.
const Map<int, String> _interFiles = {
  600: 'inter/v21/UcCO3FwrK3iLTeHuS_nVMrMxCp50SjIw2boKoduKmMEVuGKYAZ9hjQ',
  700: 'inter/v21/UcCO3FwrK3iLTeHuS_nVMrMxCp50SjIw2boKoduKmMEVuFuYAZ9hjQ',
  800: 'inter/v21/UcCO3FwrK3iLTeHuS_nVMrMxCp50SjIw2boKoduKmMEVuDyYAZ9hjQ',
  900: 'inter/v21/UcCO3FwrK3iLTeHuS_nVMrMxCp50SjIw2boKoduKmMEVuBWYAZ9hjQ',
};
final Set<String> _fontAsked = {};
bool _fontsTidied = false;

/// The font's name for this weight, asking for its file the first time.
String _face(String name, Map<int, String> files, FontWeight weight) {
  final w = ((weight.index + 1) * 100).clamp(files.keys.first, files.keys.last);
  final face = '$name$w';
  if (_fontAsked.add(face)) _loadFace(face, files[w]!);
  return face;
}

String _inter(FontWeight weight) => _face('Inter', _interFiles, weight);

Future<void> _loadFace(String face, String path) async {
  final key = 'alhadeed.font.v2.$face';
  try {
    Uint8List? file;
    SharedPreferences? prefs;
    // The browser keeps the file itself; a phone does not.
    if (!kIsWeb) {
      prefs = await SharedPreferences.getInstance();
      // The fonts used before are not needed on the phone any more.
      if (!_fontsTidied) {
        _fontsTidied = true;
        for (final k in prefs.getKeys().toList()) {
          if (k.startsWith('alhadeed.font.') &&
              !k.startsWith('alhadeed.font.v2.Inter')) {
            await prefs.remove(k);
          }
        }
      }
      final kept = prefs.getString(key);
      if (kept != null) file = base64Decode(kept);
    }
    final fresh = file == null;
    if (file == null) {
      final res = await http
          .get(Uri.parse('https://fonts.gstatic.com/s/$path.ttf'))
          .timeout(const Duration(seconds: 30));
      if (res.statusCode != 200 || res.bodyBytes.length < 10000) {
        throw Exception('No font');
      }
      file = res.bodyBytes;
    }
    final loader = FontLoader(face)
      ..addFont(Future.value(ByteData.sublistView(file)));
    await loader.load();
    if (fresh) await prefs?.setString(key, base64Encode(file));
  } catch (_) {
    // No internet: the phone's own font for now. Ask again later.
    await Future<void>.delayed(const Duration(seconds: 20));
    _fontAsked.remove(face);
  }
}

/// A page's name, at the top of the page: weight 900.
TextStyle _heading(double size, {Color color = _ink}) =>
    _title(size, color: color).copyWith(
        fontFamily: _inter(FontWeight.w900),
        fontWeight: FontWeight.w900,
        fontFamilyFallback: [_inter(FontWeight.w800)]);

/// Words in a menu: the headings' font, at a text size.
TextStyle _menu(double size,
        {FontWeight weight = FontWeight.w600, Color color = _inkSoft}) =>
    _font(size * 1.15, weight: _calm(weight), color: color, family: _display);

/// Headings: Inter bold.
const String _display = 'display';

/// Cards and rows rise into place, one after another.
Widget _rise(Widget w, [int i = 0]) => w
    .animate()
    .fadeIn(duration: 220.ms, delay: (i.clamp(0, 6) * 30).ms, curve: _ease)
    .moveY(begin: 10, end: 0, duration: 260.ms, curve: _ease);

TextStyle _title(double size,
        {FontWeight weight = FontWeight.w700, Color color = _ink}) =>
    _font((size >= 18 ? size * 1.04 : size) * 1.08,
        weight: FontWeight.w700, color: color, height: 1.2, family: _display);

TextStyle _txt(double size,
        {FontWeight weight = FontWeight.w400,
        Color color = _inkSoft,
        double height = 1.35}) =>
    _font(size * 1.15, weight: _calm(weight), color: color, height: height);

/// Bold is bold: one heavy weight, the same as the web panel's.
FontWeight _calm(FontWeight w) =>
    w.index > FontWeight.w700.index ? FontWeight.w700 : w;

BoxDecoration _liquid({
  Color? tint,
  bool onDark = false,
  double radius = 999,
  bool circle = false,
}) {
  final List<Color> fill;
  final Color rim;
  if (tint != null) {
    // A button: one flat colour. No glow, no shadow.
    return BoxDecoration(
      gradient: _Flat(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color.lerp(tint, _white, 0.22)!,
          tint,
          Color.lerp(tint, const Color(0xFF000000), 0.10)!,
        ],
        stops: const [0, 0.55, 1],
      ),
      shape: circle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: circle ? null : BorderRadius.circular(radius),
    );
  } else if (onDark) {
    // The round buttons in the white header: soft grey, no rim.
    fill = const [_tile, _tile];
    rim = _tile;
  } else {
    fill = const [_white, _white];
    rim = _ink.withOpacity(0.10);
  }
  return BoxDecoration(
    gradient: _Flat(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: fill,
    ),
    shape: circle ? BoxShape.circle : BoxShape.rectangle,
    borderRadius: circle ? null : BorderRadius.circular(radius),
    border: Border.all(color: rim, width: 1),
  );
}

class _GradientRim extends BoxBorder {
  const _GradientRim(this.gradient, {this.width = 1});

  final Gradient gradient;
  final double width;

  @override
  BorderSide get top => BorderSide.none;
  @override
  BorderSide get bottom => BorderSide.none;
  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(width);
  @override
  bool get isUniform => true;

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    ui.TextDirection? textDirection,
    BoxShape shape = BoxShape.rectangle,
    BorderRadius? borderRadius,
  }) {
    final paint = Paint()
      ..strokeWidth = width
      ..shader = gradient.createShader(rect)
      ..style = PaintingStyle.stroke;
    final inner = rect.deflate(width / 2);
    if (borderRadius != null) {
      canvas.drawRRect(borderRadius.toRRect(inner), paint);
    } else {
      canvas.drawRect(inner, paint);
    }
  }

  @override
  ShapeBorder scale(double t) => _GradientRim(gradient, width: width * t);
}

class _Glass extends StatelessWidget {
  const _Glass({
    required this.child,
    this.height,
    this.radius = 22,
    this.blur = 24,
    this.padding,
  });

  final Widget child;
  final double? height;
  final double radius;
  final double blur;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: _NoBlur(child: Container(
            height: height,
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: _Flat(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_white, _white],
              ),
              border: _GradientRim(
                _Flat(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [_white.withOpacity(0.95), _ink.withOpacity(0.12)],
                ),
              ),
            ),
            child: child,
          ),
        ),
      );
}

/// Was a blur. Solid surfaces now: cheaper to draw, crisper to read.
class _NoBlur extends StatelessWidget {
  const _NoBlur({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => child;
}

class _Pressable extends StatefulWidget {
  const _Pressable({required this.child, this.onTap, this.scale = 0.96});

  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onTap: widget.onTap == null
            ? null
            : () {
                HapticFeedback.lightImpact();
                widget.onTap!();
              },
        child: AnimatedScale(
          scale: _down ? widget.scale : 1.0,
          duration: Duration(milliseconds: _down ? 100 : 160),
          curve: _ease,
          child: widget.child,
        ),
      );
}

class _Skeleton extends StatelessWidget {
  const _Skeleton(this.width, this.height, {this.radius = 12});

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
        width: width == 0 ? null : width,
        height: height,
        decoration: BoxDecoration(
          color: _tile,
          borderRadius: BorderRadius.circular(radius),
        ),
      )
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .fade(begin: 0.55, end: 1, duration: 700.ms);
}

/// A text field styled to match the tiles, with no Material underline
/// or outline fighting the flat look.
/// Money as it is typed: 1500000 shows as 1,500,000. Digits only.
class _MoneyFormatter extends TextInputFormatter {
  /// 1500000 → "1,500,000".
  static String show(int n) =>
      '$n'.replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp('[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue();
    final s = show(int.tryParse(digits.length > 15 ? digits.substring(0, 15) : digits) ?? 0);
    return TextEditingValue(text: s, selection: TextSelection.collapsed(offset: s.length));
  }
}

class _Field extends StatelessWidget {
  const _Field({
    super.key,
    required this.controller,
    this.obscure = false,
    required this.hint,
    this.validator,
    this.keyboardType,
    this.maxLines = 1,
    this.maxLength,
    this.autofocus = false,
    this.onChanged,
    this.capitalisation = TextCapitalization.none,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final bool obscure;
  final String hint;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final int maxLines;
  final int? maxLength;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final TextCapitalization capitalisation;
  final List<TextInputFormatter>? inputFormatters;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        inputFormatters: inputFormatters,
        validator: validator,
        obscureText: obscure,
        autocorrect: !obscure,
        keyboardType: keyboardType,
        maxLines: maxLines,
        maxLength: maxLength,
        autofocus: autofocus,
        onChanged: onChanged,
        textCapitalization: capitalisation,
        cursorColor: _brand,
        style: _txt(17.5, weight: FontWeight.w600, color: _ink),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: _txt(16.5, color: _light),
          counterText: '',
          // White with a clear edge: it always looks like a box to type in.
          filled: true,
          fillColor: _white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFC9D3CB), width: 1.5),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFC9D3CB), width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _lime, width: 2),
          ),
          errorStyle: _txt(12, color: _ember),
        ),
      );
}

// ═══════════════════════════════════════════════════════════════
//  THE API
// ═══════════════════════════════════════════════════════════════

class _ApiError implements Exception {
  _ApiError(this.message,
      {this.unauthorised = false, this.code, this.transport = false});
  final String message;
  final String? code;
  final bool unauthorised;
  /// True when the shop could not be reached at all (no reply, timed
  /// out, connection dropped) — the only failures worth trying again.
  final bool transport;
  @override
  String toString() => message;
}

/// The API answers `{ ...data }` or `{ "error": "in plain words" }`, so a
/// failure arrives with the wording the server wrote — including the
/// spending-limit and out-of-stock messages, which explain themselves far
/// better than a status code would.
Map<String, dynamic> _unwrap(http.Response res) {
  Map<String, dynamic> body;
  try {
    body = jsonDecode(res.body) as Map<String, dynamic>;
  } catch (_) {
    throw _ApiError('Something went wrong. Try again.');
  }

  final error = body['error'];
  // A sign-in that has run out: forget it, so the screen asks the person
  // to sign in again instead of showing "you are not allowed to do that".
  if (res.statusCode == 401 && _Session().token != null) {
    _Session().signOut();
    throw _ApiError('Please sign in again.', unauthorised: true);
  }
  if (error != null) {
    throw _ApiError(
      error is String ? error : 'Something went wrong.',
      unauthorised: res.statusCode == 401,
      code: body['code']?.toString(),
    );
  }
  return body;
}

Map<String, String> _headers({bool json = false}) => {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (_Session().token != null)
        'Authorization': 'Bearer ${_Session().token}',
    };

Future<Map<String, dynamic>> _apiGet(String path) async {
  try {
    final res = await http
        .get(Uri.parse(_apiBase).resolve(path), headers: _headers())
        .timeout(const Duration(seconds: 20));
    return _unwrap(res);
  } on _ApiError {
    rethrow;
  } catch (_) {
    throw _ApiError('Cannot reach the shop. Check your internet.',
        transport: true);
  }
}

Future<Map<String, dynamic>> _apiSend(
    String method, String path, Object body) async {
  try {
    final uri = Uri.parse(_apiBase).resolve(path);
    final headers = _headers(json: true);
    final payload = jsonEncode(body);
    final res = await switch (method) {
      'PATCH' => http.patch(uri, headers: headers, body: payload),
      'DELETE' => http.delete(uri, headers: headers, body: payload),
      _ => http.post(uri, headers: headers, body: payload),
    }
        .timeout(const Duration(seconds: 20));
    return _unwrap(res);
  } on _ApiError {
    rethrow;
  } catch (_) {
    throw _ApiError('Cannot reach the shop. Check your internet.',
        transport: true);
  }
}

Future<Map<String, dynamic>> _apiPost(String path, Object body) =>
    _apiSend('POST', path, body);

// ═══════════════════════════════════════════════════════════════
//  MONEY
// ═══════════════════════════════════════════════════════════════

String _ugx(int amount) =>
    'UGX ${amount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')}';

String _shortUgx(int amount) {
  if (amount < 0) return "- ${_shortUgx(-amount)}";
  if (amount >= 1000000) {
    final m = amount / 1000000;
    final t = m >= 100 || m == m.roundToDouble()
        ? m.round().toString()
        : m.toStringAsFixed(1);
    return 'UGX ${t}M';
  }
  if (amount >= 1000) return 'UGX ${(amount / 1000).round()}K';
  return 'UGX $amount';
}

/// The server keeps its clock on UTC. The shop is three hours ahead,
/// so every time is moved to the phone's own clock before it is shown.
String _here(String stamp) {
  final d = DateTime.tryParse(
      '${stamp.substring(0, 16).replaceFirst(' ', 'T')}:00Z');
  if (d == null) return stamp;
  return d.toLocal().toIso8601String().replaceFirst('T', ' ');
}

/// "09:26" from the API's "2026-11-19 09:26:41".
String _shortTime(String? stamp) {
  if (stamp == null || stamp.length < 16) return '';
  return _here(stamp).substring(11, 16);
}

/// "19 Nov, 09:26" — enough to tell two orders apart without the year
/// taking up half the row.
String _when(String? raw) {
  if (raw == null || raw.length < 16) return '';
  final stamp = _here(raw);
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final month = int.tryParse(stamp.substring(5, 7)) ?? 1;
  final day = stamp.substring(8, 10);
  return '${int.parse(day)} ${months[month - 1]}, ${stamp.substring(11, 16)}';
}

// ═══════════════════════════════════════════════════════════════
//  WHO IS SIGNED IN
// ═══════════════════════════════════════════════════════════════

/// The signed-in customer, kept on the phone so the app opens straight
/// into the shop rather than asking for a code every time.
class _Session extends ChangeNotifier {
  factory _Session() => _instance;
  _Session._();
  static final _Session _instance = _Session._();

  static const _kToken = 'alhadeed.token';
  static const _kUser = 'alhadeed.user';

  SharedPreferences? _prefs;
  String? token;
  Map<String, dynamic>? user;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    token = _prefs!.getString(_kToken);
    final raw = _prefs!.getString(_kUser);
    if (raw != null) {
      try {
        user = jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {
        user = null;
      }
    } else {
      user = null;
    }
    notifyListeners();
  }

  bool get signedIn => token != null && user != null;

  /// 'customer', or the desk: 'store' | 'cashier' | 'accounts' | 'manager'.
  String get role => user?['role'] as String? ?? 'customer';
  bool get isStaff => signedIn && role != 'customer';
  String get fullName => user?['fullName'] as String? ?? '';
  String get phone => user?['phone'] as String? ?? '';
  String get accountType => user?['accountType'] as String? ?? 'individual';
  bool get isCompany => accountType != 'individual';
  bool get isCompanyOwner => accountType == 'company_owner';
  String? get staffRole => user?['staffRole'] as String?;
  int? get spendingLimit => (user?['spendingLimit'] as num?)?.toInt();
  // The sign-in response carries companyId but not the company's name, so
  // the name is fetched from /auth/me right after signing in and kept
  // alongside it. Both shapes are read here so an older stored session
  // still shows something sensible.
  String get companyName =>
      user?['companyName'] as String? ??
      (user?['company'] as Map<String, dynamic>?)?['company_name']
          as String? ??
      'Company account';

  /// The line under the logo. A company's buyer can see at a glance
  /// whose account an order will land on.
  String get subtitle {
    if (!signedIn) return 'Look around. Sign in to order.';
    if (!isCompany) return fullName;
    if (isCompanyOwner) return '$companyName · Owner view';
    return '$companyName · ordering as $fullName'
        '${staffRole == null ? '' : ' ($staffRole)'}';
  }

  Future<void> save(String newToken, Map<String, dynamic> newUser) async {
    _prefs ??= await SharedPreferences.getInstance();
    token = newToken;
    user = newUser;
    await _prefs!.setString(_kToken, newToken);
    await _prefs!.setString(_kUser, jsonEncode(newUser));
    notifyListeners();
  }

  Future<void> signOut() async {
    _prefs ??= await SharedPreferences.getInstance();
    token = null;
    user = null;
    await _prefs!.remove(_kToken);
    await _prefs!.remove(_kUser);
    notifyListeners();
  }
}

// ═══════════════════════════════════════════════════════════════
//  THE CART
// ═══════════════════════════════════════════════════════════════

/// Kept on the phone, not on the server: a cart is a private scribble
/// until it is submitted, and losing it to a dropped connection on the
/// way to the shop would be its own small disaster.
class _CartStore extends ChangeNotifier {
  factory _CartStore() => _instance;
  _CartStore._();
  static final _CartStore _instance = _CartStore._();

  static const _key = 'alhadeed.cart';
  SharedPreferences? _prefs;

  // Each screen file has its own copy of this class, so the cart is read
  // from the phone's saved copy every time, never from a copy in memory:
  // an order placed on the Cart screen empties the cart on the Shop too.
  String? _raw;
  List<Map<String, dynamic>> _lines = [];

  List<Map<String, dynamic>> get lines {
    final p = _prefs;
    if (p == null) return _lines;
    final raw = p.getString(_key);
    if (raw != _raw) {
      _raw = raw;
      _lines = _decode(raw);
    }
    return _lines;
  }

  set lines(List<Map<String, dynamic>> v) => _lines = v;

  static List<Map<String, dynamic>> _decode(String? raw) {
    if (raw == null) return [];
    try {
      return [
        for (final l in jsonDecode(raw) as List)
          (l as Map).cast<String, dynamic>(),
      ];
    } catch (_) {
      return [];
    }
  }

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    _raw = _prefs!.getString(_key);
    _lines = _decode(_raw);
    notifyListeners();
  }

  Future<void> _save() async {
    _prefs ??= await SharedPreferences.getInstance();
    final raw = jsonEncode(_lines);
    _raw = raw;
    await _prefs!.setString(_key, raw);
    notifyListeners();
  }

  /// A quantity: whole or half (steel is sold by the half sheet).
  static num q(Object? v) {
    final n = v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
    final h = (n * 2).round() / 2;
    return h == h.roundToDouble() ? h.round() : h;
  }

  /// 1.5 → "1.5", 2.0 → "2".
  static String text(num n) {
    final v = q(n);
    return v is int ? '$v' : v.toStringAsFixed(1);
  }

  /// One line's money: quantity × price, in whole shillings.
  static int lineTotal(Map<String, dynamic> l) =>
      ((l['price'] as num) * q(l['quantity'])).round();

  num get count => q(lines.fold<num>(0, (n, l) => n + q(l['quantity'])));

  int get subtotal => lines.fold(0, (n, l) => n + lineTotal(l));

  num quantityOf(int productId) {
    for (final l in lines) {
      if (l['productId'] == productId) return q(l['quantity']);
    }
    return 0;
  }

  /// How many more can go in the cart: never more than the shelf has.
  num roomFor(Map<String, dynamic> product) {
    final shelf = product['stock_available'] as num?;
    if (shelf == null) return 1 << 30;
    final have = quantityOf((product['id'] as num).toInt());
    return shelf - have < 0 ? 0 : q(shelf - have);
  }

  /// The most this line may have, or null when the stock is not known.
  num? maxOf(int productId) {
    for (final l in lines) {
      if (l['productId'] == productId) return l['stock'] as num?;
    }
    return null;
  }

  /// Fresh stock from the shop: a line never asks for more than is left.
  /// Gives back what changed, in plain words, to tell the customer.
  Future<List<String>> syncStock(List<Map<String, dynamic>> products) async {
    var changed = false;
    final said = <String>[];
    for (final p in products) {
      final id = (p['id'] as num?)?.toInt();
      final shelf = p['stock_available'] as num?;
      if (id == null || shelf == null) continue;
      final i = lines.indexWhere((l) => l['productId'] == id);
      if (i < 0) continue;
      if (lines[i]['stock'] != shelf) {
        lines[i]['stock'] = shelf;
        changed = true;
      }
      if (q(lines[i]['quantity']) > shelf) {
        final name = '${lines[i]['name'] ?? 'An item'}';
        if (shelf <= 0) {
          lines.removeAt(i);
          said.add('$name is out of stock. We took it out of your cart.');
        } else {
          lines[i]['quantity'] = q(shelf);
          said.add('Only ${text(shelf)} of $name left. Your cart now has ${text(shelf)}.');
        }
        changed = true;
      }
    }
    // A product the shop no longer sells: out of the cart too.
    if (products.isNotEmpty) {
      final known = {for (final p in products) (p['id'] as num?)?.toInt()};
      final gone = lines.where((l) => !known.contains(l['productId'])).toList();
      for (final l in gone) {
        lines.remove(l);
        said.add('${l['name'] ?? 'An item'} is not sold now. We took it out of your cart.');
        changed = true;
      }
    }
    if (changed) await _save();
    return said;
  }

  /// Adds up to what the shelf has. Gives back how many went in.
  Future<num> add(Map<String, dynamic> product, num quantity) async {
    final id = (product['id'] as num).toInt();
    final shelf = product['stock_available'] as num?;
    final have = quantityOf(id);
    var want = q(have + quantity);
    if (shelf != null && want > shelf) want = shelf;
    if (want <= have) return 0;
    final existing = lines.indexWhere((l) => l['productId'] == id);
    if (existing >= 0) {
      lines[existing]['quantity'] = want;
      if (shelf != null) lines[existing]['stock'] = shelf;
    } else {
      lines.add({
        'productId': id,
        'name': product['name'],
        'unit': product['unit'],
        'code': product['code'],
        'category': product['category_name'],
        'price': (product['price'] as num).toInt(),
        'quantity': want,
        if (shelf != null) 'stock': shelf,
      });
    }
    await _save();
    return q(want - have);
  }

  Future<void> setQuantity(int productId, num quantity) async {
    final i = lines.indexWhere((l) => l['productId'] == productId);
    if (i < 0) return;
    quantity = q(quantity);
    final shelf = lines[i]['stock'];
    if (shelf is num && quantity > shelf) quantity = q(shelf);
    if (quantity <= 0) {
      lines.removeAt(i);
    } else {
      lines[i]['quantity'] = quantity;
    }
    await _save();
  }

  Future<void> clear() async {
    lines = [];
    await _save();
  }
}

// ═══════════════════════════════════════════════════════════════
//  SHARED PIECES
// ═══════════════════════════════════════════════════════════════

/// A colour per category, so cement is always grey-blue and paint is
/// always violet. Hashed from the name rather than hard-coded, because
/// the Manager can add a category on the web panel at any time.
Color _categoryColour(String? name) {
  const palette = [
    Color(0xFF3F4A54),
    Color(0xFF98560B),
    Color(0xFF1F5FA8),
    Color(0xFF7A4A2E),
    Color(0xFF5C5470),
    Color(0xFF7A6A2E),
    Color(0xFF55645C),
  ];
  if (name == null || name.isEmpty) return palette[0];
  var h = 0;
  for (final c in name.codeUnits) {
    h = (h * 31 + c) & 0x7FFFFFFF;
  }
  return palette[h % palette.length];
}

/// One colour pair per status, used on every screen, so a chip means the
/// same thing wherever it turns up.
(Color, Color) _statusColours(String status) => switch (status) {
      'pending_payment' => (_amberPale, _amber),
      'paid' => (_bluePale, _blue),
      'payment_verified' => (_bluePale, _blue),
      'packed' => (_bluePale, _blue),
      'released' => (_greenPale, _green),
      'cancelled' => (_emberPale, _ember),
      'rejected' => (_emberPale, _ember),
      _ => (_tile, _mid),
    };

String _statusLabel(String status) => switch (status) {
      'pending_payment' => 'With Accounts',
      'paid' => 'Paid',
      'payment_verified' => 'With Store',
      'packed' => 'Being packed',
      'released' => 'Completed',
      'cancelled' => 'Cancelled',
      'rejected' => 'Payment refused',
      _ => status,
    };

class _Chip extends StatelessWidget {
  const _Chip(this.label,
      {required this.bg, required this.fg, this.bold = true});

  final String label;
  final Color bg;
  final Color fg;
  final bool bold;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          label,
          style: _txt(11.5,
              weight: bold ? FontWeight.w700 : FontWeight.w500, color: fg),
        ),
      );
}

/// The bottom bar. Four screens, and everything else the app does is a
/// sheet that slides over whichever one you are on — so you never lose
/// your place to look something up.
///
/// The other three screens are reached by their widget class, which is
/// the only thing FlutterFlow lets cross between custom widget files.
class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.current});

  /// 'shop' | 'cart' | 'orders' | 'loans' | 'rewards' | 'company'
  final String current;

  void _go(BuildContext context, Widget page, {String? open}) =>
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        settings: RouteSettings(arguments: open),
        pageBuilder: (_, __, ___) => page,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 140),
        transitionsBuilder: (_, a, __, child) {
          final c = CurvedAnimation(parent: a, curve: _ease);
          return FadeTransition(
            opacity: c,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.012), end: Offset.zero)
                  .animate(c),
              child: child,
            ),
          );
        },
      ));

  @override
  Widget build(BuildContext context) {
    final owner = _Session().isCompanyOwner;
    // Outline when idle, filled where you are.
    final items = <(String, String, IconData, IconData, Widget)>[
      ('shop', 'Shop', Icons.storefront_outlined, Icons.storefront_rounded,
          const AlHadeedShop()),
      ('cart', 'Cart', Icons.shopping_cart_outlined,
          Icons.shopping_cart_rounded, const AlHadeedCart()),
      ('orders', 'Orders', Icons.receipt_long_outlined,
          Icons.receipt_long_rounded, const AlHadeedOrders()),
      ('loans', 'Credit', Icons.account_balance_wallet_outlined,
          Icons.account_balance_wallet_rounded, const AlHadeedLoans()),
      (
        'company',
        owner ? 'Company' : 'Account',
        owner ? Icons.business_outlined : Icons.person_outline_rounded,
        owner ? Icons.business_rounded : Icons.person_rounded,
        const AlHadeedCompany()
      ),
    ];

    // A floating bar rather than a slab across the bottom: it sits on
    // the page, and the tab you are on is lit by a soft pill.
    // Flat and full width, a thin line on top. The chosen page: its
    // icon sits on a green pill and its word turns dark.
    return Container(
      decoration: const BoxDecoration(
        color: _white,
        border: Border(top: BorderSide(color: _hairline)),
      ),
      padding: EdgeInsets.fromLTRB(
          6, 8, 6, MediaQuery.paddingOf(context).bottom + 8),
      child: Row(
        children: [
          for (final (key, label, icon, iconOn, page) in items) ...[
            // Between Credit and Account, when the customer has points.
            if (key == 'company')
              _RewardTab(
                on: current == 'rewards',
                onTap: () => _go(context, page, open: 'rewards'),
              ),
            Expanded(
              flex: 100,
              child: _Pressable(
                scale: 0.92,
                onTap: key == current ? null : () => _go(context, page),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: _ease,
                      width: key == current ? 56 : 40,
                      height: 30,
                      decoration: BoxDecoration(
                        color: key == current ? _lime : _white.withOpacity(0),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          Icon(key == current ? iconOn : icon,
                              size: 22,
                              color: key == current ? _brand : _mid),
                          if (key == 'cart')
                            ListenableBuilder(
                              listenable: _CartStore(),
                              builder: (_, __) {
                                final n = _CartStore().count;
                                if (n == 0) return const SizedBox.shrink();
                                return Positioned(
                                  right: key == current ? 4 : -4,
                                  top: -6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: _ember,
                                      borderRadius: BorderRadius.circular(10),
                                      border:
                                          Border.all(color: _white, width: 2),
                                    ),
                                    constraints:
                                        const BoxConstraints(minWidth: 19),
                                    child: Text('$n',
                                        textAlign: TextAlign.center,
                                        style: _txt(10,
                                            weight: FontWeight.w700,
                                            color: _white)),
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    // Shrinks to fit: never wraps on a narrow phone.
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(' $label ',
                          semanticsLabel: label,
                          maxLines: 1,
                          style: _menu(11.5,
                              weight: key == current
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: key == current ? _brand : _mid)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Rewards in the bottom bar: only for a customer who has points. It
/// opens up in its place, and every few seconds the gift shakes and
/// throws a few sparks.
class _RewardTab extends StatefulWidget {
  const _RewardTab({required this.on, required this.onTap});
  final bool on;
  final VoidCallback onTap;

  @override
  State<_RewardTab> createState() => _RewardTabState();
}

class _RewardTabState extends State<_RewardTab> with TickerProviderStateMixin {
  static const _key = 'alhadeed.points';
  late final AnimationController _open = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 520));
  late final AnimationController _shake = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1500));
  Timer? _next;
  bool _show = false;

  String get _who => '${_Session().user?['id'] ?? ''}';

  /// Known from the last time, so the bar does not jump on each page.
  bool get _kept =>
      _Session().signedIn &&
      _Session()._prefs?.getString(_key) == 'yes:$_who';

  @override
  void initState() {
    super.initState();
    _show = widget.on || _kept;
    if (_show) _open.value = 1;
    _shake.addStatusListener((s) {
      if (s == AnimationStatus.completed) _again(3200);
    });
    _LoanStore().addListener(_look);
    _Session().addListener(_ask);
    _ask();
    if (_show) _again(700);
  }

  @override
  void dispose() {
    _next?.cancel();
    _LoanStore().removeListener(_look);
    _Session().removeListener(_ask);
    _open.dispose();
    _shake.dispose();
    super.dispose();
  }

  void _ask() {
    _LoanStore().load();
    _look();
  }

  void _again(int ms) {
    _next?.cancel();
    _next = Timer(Duration(milliseconds: ms), () {
      if (mounted && _show && !MediaQuery.disableAnimationsOf(context)) {
        _shake.forward(from: 0);
      }
    });
  }

  void _look() {
    if (!mounted) return;
    final store = _LoanStore();
    final s = _Session();
    var show = _kept;
    if (!s.signedIn) {
      show = false;
    } else if (store.data != null && store._for == s.token) {
      final r = store.data?['reward'] as Map?;
      show = ((r?['balance'] as num?) ?? 0) > 0;
      if (show != _kept) {
        s._prefs?.setString(_key, '${show ? 'yes' : 'no'}:$_who');
      }
    }
    show = show || widget.on;
    if (show == _show) return;
    _show = show;
    if (show) {
      _open.forward();
      _again(600);
    } else {
      _open.reverse();
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _open,
        builder: (_, child) {
          final v = _ease.transform(_open.value);
          final flex = (100 * v).round();
          if (flex == 0) return const SizedBox.shrink();
          return Expanded(
            flex: flex,
            child: Opacity(opacity: _open.value, child: child),
          );
        },
        child: _Pressable(
          scale: 0.92,
          onTap: widget.on ? null : widget.onTap,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: _shake,
                builder: (_, icon) {
                  final t = _shake.value;
                  final hop = math.sin((t * 2.4).clamp(0.0, 1.0) * math.pi) * 5;
                  final lean = math.sin(t * math.pi * 7) * 0.24 * (1 - t);
                  return CustomPaint(
                    foregroundPainter: _SparkPainter(t),
                    child: Container(
                      width: widget.on ? 56 : 40,
                      height: 30,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: widget.on ? _lime : _brandPale,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Transform.translate(
                        offset: Offset(0, -hop),
                        child: Transform.rotate(angle: lean, child: icon),
                      ),
                    ),
                  );
                },
                child: const Icon(Icons.card_giftcard_rounded,
                    size: 22, color: _brand),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(' Rewards ',
                  semanticsLabel: 'Rewards',
                  maxLines: 1,
                  style: _menu(11.5,
                      weight: widget.on ? FontWeight.w700 : FontWeight.w500,
                      color: widget.on ? _brand : _mid)),
            ),
          ]),
        ),
      );
}

/// Small sparks that fly out from the gift and fade.
class _SparkPainter extends CustomPainter {
  _SparkPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final k = ((t - 0.12) / 0.6).clamp(0.0, 1.0);
    if (k <= 0 || k >= 1) return;
    final far = _ease.transform(k);
    final c = Offset(size.width / 2, size.height / 2 - 2);
    for (var i = 0; i < 7; i++) {
      final a = -math.pi * (0.04 + i * 0.92 / 6);
      canvas.drawCircle(
          c + Offset(math.cos(a) * (12 + 16 * far), math.sin(a) * (9 + 12 * far)),
          (i.isEven ? 2.4 : 1.7) * (1 - k * 0.6),
          Paint()
            ..color = (i.isEven ? _lime : _onLime).withOpacity(1 - k * k));
    }
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.t != t;
}

/// The header every screen wears: the brand's blue, rounded at its foot.
class _Header extends StatelessWidget {
  const _Header(
      {required this.subtitle,
      this.title = 'Al Hadeed',
      this.trailing,
      this.guide,
      this.loan = true});

  /// The page's name, big and heavy, where the shop's name was.
  final String title;

  /// Show the credit strip. Off where the page shows the credit itself.
  final bool loan;

  final String subtitle;
  final Widget? trailing;

  /// Which "how this screen works" guide the ? button opens.
  final String? guide;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(
          color: _white,
          border: Border(bottom: BorderSide(color: _hairline)),
        ),
        child: Stack(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                  16, MediaQuery.paddingOf(context).top + 8, 14, 12),
              child: Column(children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // The page's name, big and heavy: no second line.
                        Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _heading(28)),
                      ],
                    ),
                  ),
                  if (guide != null) ...[
                    _GuideButton(guide!),
                    if (trailing != null) const SizedBox(width: 8),
                  ],
                  if (trailing != null) trailing!,
                ],
              ),
              // A customer sees their loan here, with the way to pay it.
              if (loan) const _LoanStrip(),
              // An app the shop no longer allows stops here.
              const _UpdateCheck(),
              ]),
            ),
          ],
        ),
      );
}

// ═══════════════════════════════════════════════════════════════
//  THE CUSTOMER'S LOAN: IN THE HEADER, AND PAYING IT
// ═══════════════════════════════════════════════════════════════

/// The signed-in customer's loan, fetched once a minute at most and
/// shared by every screen, so the header never waits on it twice.
class _LoanStore extends ChangeNotifier with WidgetsBindingObserver {
  factory _LoanStore() => _instance;
  _LoanStore._();
  static final _LoanStore _instance = _LoanStore._();

  // While a customer's screen shows the credit, the shop is asked every
  // 5 seconds "did anything change?" (one small number). When the
  // manager changes the limit, or a payment is taken, it changes, and the
  // credit is fetched again: the screen updates by itself.
  Timer? _tick;
  int? _seen;
  bool _asking = false;

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    if (_tick == null) {
      WidgetsBinding.instance.addObserver(this);
      _tick = Timer.periodic(const Duration(seconds: 5), (_) => _ask());
    }
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) _quiet();
  }

  void _quiet() {
    _tick?.cancel();
    _tick = null;
    WidgetsBinding.instance.removeObserver(this);
  }

  // Not on the screen: no asking. Back on it: ask at once.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && hasListeners) {
      _tick ??= Timer.periodic(const Duration(seconds: 5), (_) => _ask());
      _ask();
    } else if (state == AppLifecycleState.paused) {
      _tick?.cancel();
      _tick = null;
    }
  }

  Future<void> _ask() async {
    final s = _Session();
    if (_asking || !s.signedIn || s.isStaff) return;
    _asking = true;
    try {
      final at = ((await _apiGet('/api/pulse'))['at'] as num?)?.toInt();
      final was = _seen;
      _seen = at;
      if (was != null && at != null && was != at) await load(force: true);
    } catch (_) {
      // Offline: try again next time.
    } finally {
      _asking = false;
    }
  }

  Map<String, dynamic>? data;
  DateTime? _at;
  String? _for;
  bool _busy = false;

  Map<String, dynamic>? get account =>
      (data?['account'] as Map?)?.cast<String, dynamic>();
  Map<String, dynamic> get payTo =>
      (data?['payTo'] as Map?)?.cast<String, dynamic>() ?? const {};
  List<Map<String, dynamic>> get notices => [
        for (final n in (data?['notices'] as List? ?? const []))
          (n as Map).cast<String, dynamic>(),
      ];
  int get payFirst => (data?['payFirst'] as num?)?.toInt() ?? 0;
  int get waiting => notices.where((n) => n['status'] == 'pending').length;

  Future<void> load({bool force = false}) async {
    final s = _Session();
    if (!s.signedIn || s.isStaff) {
      if (data != null) {
        data = null;
        notifyListeners();
      }
      return;
    }
    if (_busy) return;
    if (!force &&
        _for == s.token &&
        _at != null &&
        DateTime.now().difference(_at!).inSeconds < 60) return;
    _busy = true;
    try {
      data = await _apiGet('/api/me/credit');
      _at = DateTime.now();
      _for = s.token;
      notifyListeners();
    } catch (_) {
      // The header simply shows nothing: the screen still works.
    } finally {
      _busy = false;
    }
  }
}

/// From this much of the limit on, the customer is warned. The same
/// number as AH_Credit::NEAR_LIMIT on the server.
const double _nearLimit = 0.8;

/// Opens the "Make a payment" sheet. True when something was sent.
Future<bool> _openPayLoan(BuildContext context, {int? suggest}) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (_) => _PayLoanSheet(suggest: suggest),
  );
  await _LoanStore().load(force: true);
  return sent == true;
}

/// The red line: how much of the limit is used, with a light that keeps
/// running along it. Shown when a bill is late, near the limit and
/// over it, until some is paid. Still when the phone is set to show no animations.
class _LimitLine extends StatefulWidget {
  const _LimitLine({required this.share, required this.track});

  /// 0 to 1: how much of the line is red.
  final double share;
  final Color track;

  @override
  State<_LimitLine> createState() => _LimitLineState();
}

class _LimitLineState extends State<_LimitLine>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _run.stop();
      _run.value = 0;
    } else if (!_run.isAnimating) {
      _run.repeat();
    }
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: SizedBox(
          height: 7,
          width: double.infinity,
          child: CustomPaint(
              painter: _LimitLinePainter(_run, widget.share, widget.track)),
        ),
      );
}

class _LimitLinePainter extends CustomPainter {
  _LimitLinePainter(this.run, this.share, this.track) : super(repaint: run);

  final Animation<double> run;
  final double share;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final round = Radius.circular(size.height / 2);
    canvas.drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, round), Paint()..color = track);
    final red = Rect.fromLTWH(0, 0, size.width * share.clamp(0.0, 1.0), size.height);
    if (red.width <= 0) return;
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(red, round));
    canvas.drawRect(red, Paint()..color = const Color(0xFFE5443C));
    // Starts before the line and leaves after it, so the loop has no jump.
    final glow = red.width * 0.4;
    final at = Rect.fromLTWH(
        -glow + (red.width + glow) * run.value, 0, glow, size.height);
    canvas.drawRect(
        at,
        Paint()
          ..shader = const LinearGradient(colors: [
            Color(0x00FFFFFF),
            Color(0xD9FFFFFF),
            Color(0x00FFFFFF),
          ]).createShader(at));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LimitLinePainter old) =>
      old.share != share || old.track != track;
}

// ═══════════════════════════════════════════════════════════════
//  LEVELS — the more a customer buys, the higher the level
// ═══════════════════════════════════════════════════════════════

/// The customer's level from the shop, or nothing (an older shop).
Map<String, dynamic>? _levelNow() {
  final s = _LoanStore();
  if (!_Session().signedIn || s._for != _Session().token) return null;
  return (s.data?['level'] as Map?)?.cast<String, dynamic>();
}

int _lvInt(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

/// How far on the way to the next level: 0 to 1.
double _lvShare(Map<String, dynamic> l) {
  if (l['next'] == null) return 1;
  final from = _lvInt(l['from']), next = _lvInt(l['next']);
  if (next <= from) return 1;
  return ((_lvInt(l['bought']) - from) / (next - from)).clamp(0.0, 1.0);
}

String _lvNext(Map<String, dynamic> l) => l['next'] == null
    ? 'You are at the top!'
    : '${_ugx(_lvInt(l['next']) - _lvInt(l['bought']))} more to Level ${_lvInt(l['n']) + 1}';

void _openLevels(BuildContext context) {
  final l = _levelNow();
  if (l == null) return;
  HapticFeedback.selectionClick();
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (_) => _LevelSheet(l),
  );
}

/// The level's mark: a steel nut with the number in it. It turns into
/// place, like a nut going tight.
class _LevelNut extends StatelessWidget {
  const _LevelNut(this.n, this.size, {this.on = true, this.turn = true});
  final int n;
  final double size;

  /// Reached: lime. Not yet: grey.
  final bool on;
  final bool turn;

  @override
  Widget build(BuildContext context) {
    final still = !turn || MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(alignment: Alignment.center, children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: still ? 1 : 0, end: 1),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutBack,
          builder: (_, v, __) => Transform.rotate(
            angle: (v - 1) * math.pi * 2 / 3,
            child: CustomPaint(
                size: Size.square(size), painter: _NutPainter(on)),
          ),
        ),
        SizedBox(
          width: size * 0.42,
          height: size * 0.42,
          child: FittedBox(
            child: Text('$n',
                textScaler: TextScaler.noScaling,
                style: _heading(22, color: on ? _onLime : _mid)
                    .copyWith(height: 1)),
          ),
        ),
      ]),
    );
  }
}

class _NutPainter extends CustomPainter {
  _NutPainter(this.on);
  final bool on;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    canvas.translate(r, r);
    final hex = Path();
    for (var i = 0; i < 6; i++) {
      final a = math.pi / 6 + i * math.pi / 3;
      final p = Offset(math.cos(a) * r * 0.9, math.sin(a) * r * 0.9);
      i == 0 ? hex.moveTo(p.dx, p.dy) : hex.lineTo(p.dx, p.dy);
    }
    hex.close();
    final body = on ? _lime : _hairline;
    canvas.drawPath(hex, Paint()..color = body);
    // Rounds the six corners.
    canvas.drawPath(
        hex,
        Paint()
          ..color = body
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = r * 0.18);
    canvas.drawCircle(Offset.zero, r * 0.58, Paint()..color = _white);
  }

  @override
  bool shouldRepaint(_NutPainter old) => old.on != on;
}

/// A bar that fills to where the customer is.
class _LevelBar extends StatelessWidget {
  const _LevelBar(this.share);
  final double share;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: Container(
          height: 10,
          color: _tile,
          alignment: Alignment.centerLeft,
          child: TweenAnimationBuilder<double>(
            tween: Tween(
                begin: MediaQuery.disableAnimationsOf(context) ? share : 0,
                end: share),
            duration: const Duration(milliseconds: 900),
            curve: _ease,
            builder: (_, v, __) => FractionallySizedBox(
              // Always a little to see, even at the very start.
              widthFactor: math.max(v, 0.03),
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                    color: _lime, borderRadius: BorderRadius.circular(5)),
              ),
            ),
          ),
        ),
      );
}

/// "Level 2" on the black card. A tap shows all the levels.
class _LevelChip extends StatelessWidget {
  const _LevelChip();

  @override
  Widget build(BuildContext context) {
    final l = _levelNow();
    if (l == null) return const SizedBox.shrink();
    return _Pressable(
      scale: 0.93,
      onTap: () => _openLevels(context),
      child: Container(
        padding: const EdgeInsets.fromLTRB(5, 4, 9, 4),
        decoration: BoxDecoration(
          color: _white.withOpacity(0.14),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _LevelNut(_lvInt(l['n']), 20),
          const SizedBox(width: 5),
          Text('Level ${_lvInt(l['n'])}',
              maxLines: 1,
              style: _txt(11.5, weight: FontWeight.w800, color: _white)),
        ]),
      ),
    );
  }
}

/// The level on the Account page, with the way to the next one.
class _LevelCard extends StatelessWidget {
  const _LevelCard();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _LoanStore(),
        builder: (context, _) {
          final l = _levelNow();
          if (l == null) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(top: 10),
            child: _Pressable(
              scale: 0.98,
              onTap: () => _openLevels(context),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
                decoration: BoxDecoration(
                  color: _white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _hairline),
                ),
                child: Row(children: [
                  _LevelNut(_lvInt(l['n']), 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Level ${_lvInt(l['n'])} · ${l['name']}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _title(17)),
                        const SizedBox(height: 7),
                        _LevelBar(_lvShare(l)),
                        const SizedBox(height: 6),
                        Text(_lvNext(l), style: _txt(12.5, color: _mid)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(Icons.chevron_right_rounded,
                      size: 22, color: _mid),
                ]),
              ),
            ),
          );
        },
      );
}

/// All the levels, one under the other, and where the customer is.
class _LevelSheet extends StatelessWidget {
  const _LevelSheet(this.l);
  final Map<String, dynamic> l;

  @override
  Widget build(BuildContext context) {
    final at = _lvInt(l['n']);
    final all = [
      for (final x in (l['all'] as List? ?? const []))
        (x as Map).cast<String, dynamic>(),
    ];
    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 8, 20, MediaQuery.paddingOf(context).bottom + 20),
        child: Column(children: [
          _LevelNut(at, 104),
          const SizedBox(height: 10),
          Text('Level $at', style: _heading(28)),
          Text('${l['name']}',
              style: _txt(16, weight: FontWeight.w700, color: _mid)),
          const SizedBox(height: 16),
          _LevelBar(_lvShare(l)),
          const SizedBox(height: 8),
          Text(_lvNext(l),
              textAlign: TextAlign.center,
              style: _txt(14.5, weight: FontWeight.w700, color: _ink)),
          const SizedBox(height: 2),
          Text('You bought ${_ugx(_lvInt(l['bought']))}',
              textAlign: TextAlign.center, style: _txt(13, color: _mid)),
          const SizedBox(height: 18),
          for (final (i, x) in all.indexed)
            _rise(_step(x, at, last: i == all.length - 1), i),
          const SizedBox(height: 6),
          Text('Buy more to go up.',
              textAlign: TextAlign.center, style: _txt(13, color: _mid)),
        ]),
      ),
    );
  }

  Widget _step(Map<String, dynamic> x, int at, {required bool last}) {
    final n = _lvInt(x['n']);
    final here = n == at, got = n <= at;
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 44,
          child: Column(children: [
            const SizedBox(height: 8),
            _LevelNut(n, 40, on: got, turn: false),
            if (!last)
              Expanded(
                child: Container(
                    width: 4, color: n < at ? _lime : _hairline),
              ),
          ]),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(14, 9, 12, 9),
            decoration: BoxDecoration(
              color: here ? _brandPale : _white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: here ? _lime : _hairline, width: here ? 2 : 1),
            ),
            child: Row(children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Level $n · ${x['name']}',
                        style: _txt(14.5,
                            weight: FontWeight.w800,
                            color: got ? _ink : _mid)),
                    Text(
                        n == 1
                            ? 'From the start'
                            : 'Buy ${_ugx(_lvInt(x['from']))}',
                        style: _txt(12.5, color: _mid)),
                  ],
                ),
              ),
              if (here)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                      color: _lime, borderRadius: BorderRadius.circular(10)),
                  child: Text('You',
                      style: _txt(12,
                          weight: FontWeight.w800, color: _onLime)),
                )
              else
                Icon(got ? Icons.check_circle_rounded : Icons.lock_rounded,
                    size: 20, color: got ? _green : _light),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// The loan, in the header: what is owed against the limit the manager
/// set, a bar that fills as it nears the limit, and the way to pay.
class _LoanStrip extends StatefulWidget {
  const _LoanStrip();

  @override
  State<_LoanStrip> createState() => _LoanStripState();
}

class _LoanStripState extends State<_LoanStrip> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _LoanStore().load());
  }

  int _n(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([_LoanStore(), _Session()]),
        builder: (context, _) {
          final store = _LoanStore();
          final a = store.account;
          if (!_Session().signedIn || _Session().isStaff || a == null) {
            return const SizedBox.shrink();
          }
          // The same number as the statement, the Account page and the
          // panel: what is booked. Orders still at Accounts show apart.
          final owed = _n(a['owed']);
          final atAccounts = _n(a['waiting']);
          final limit = _n(a['limit']);
          if (limit <= 0 && owed <= 0 && atAccounts <= 0) return const SizedBox.shrink();
          // Orders still at Accounts count against the limit too.
          final used = owed + atAccounts;
          final share = limit > 0
              ? (used / limit).clamp(0.0, 1.0).toDouble()
              : used > 0
                  ? 1.0
                  : 0.0;
          // Late, near the limit or over it: all of them only warn. The
          // customer can keep ordering.
          final full = store.payFirst > 0;
          final over = used > limit;
          final near = !over && share >= _nearLimit;
          final alarm = full || over || near;
          final line = store.waiting > 0
              ? 'Payment being checked'
              : full
                  ? 'Pay ${_ugx(store.payFirst)} (late)'
                  : over
                  ? 'Over your limit by ${_ugx(used - limit)}'
                  : near
                  ? 'Near your limit. ${_ugx(limit - used)} left'
                  : owed < 0
                      ? 'Paid ${_ugx(-owed)} extra'
                      : owed == 0
                      ? 'All paid'
                      : 'You can still take ${_ugx(_n(a['available']))}';
          return Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
              decoration: BoxDecoration(
                color: _black,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Text('NOT PAID',
                              style: _txt(10.5,
                                  weight: FontWeight.w800,
                                  color: _white)),
                          const SizedBox(width: 8),
                          const Flexible(child: _LevelChip()),
                        ]),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(owed < 0 ? "- ${_ugx(-owed)}" : _ugx(owed),
                              style: _title(22,
                                  weight: FontWeight.w800, color: _white)),
                        ),
                        Text('Limit ${_ugx(limit)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _txt(11.5,
                                weight: FontWeight.w600,
                                color: _white.withOpacity(0.8))),
                        if (atAccounts > 0)
                          Text('+ ${_ugx(atAccounts)} waiting at Accounts',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _txt(11.5,
                                  weight: FontWeight.w700,
                                  color: _soonLight)),
                        const SizedBox(height: 8),
                        if (alarm)
                          _LimitLine(
                              share: share, track: _white.withOpacity(0.2))
                        else
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: Stack(
                            children: [
                              Container(
                                  height: 6,
                                  color: _white.withOpacity(0.2)),
                              FractionallySizedBox(
                                widthFactor: share,
                                child: Container(
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: _lime,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ).animate().scaleX(
                                  begin: 0,
                                  alignment: Alignment.centerLeft,
                                  duration: 700.ms,
                                  curve: _ease),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                                store.waiting > 0
                                    ? Icons.hourglass_top_rounded
                                    : alarm
                                        ? Icons.error_rounded
                                        : Icons.check_circle_rounded,
                                size: 13,
                                color: alarm && store.waiting == 0
                                    ? _lateLight
                                    : _lime),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(line,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _txt(11.5,
                                      weight: FontWeight.w700,
                                      color: alarm && store.waiting == 0
                                          ? _lateLight
                                          : _white.withOpacity(0.8))),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _Pressable(
                    scale: 0.94,
                    onTap: () => _openPayLoan(context),
                    child: Container(
                      width: 74,
                      padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
                      decoration: BoxDecoration(
                        color: _lime,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _white.withOpacity(0.55),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.payments_rounded,
                                size: 17, color: _onLime),
                          ),
                          const SizedBox(height: 6),
                          Text('Pay',
                              textAlign: TextAlign.center,
                              style: _txt(14,
                                  weight: FontWeight.w800,
                                  color: _onLime,
                                  height: 1.15)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
}

/// "Make a payment": Mobile Money, the bank, or someone bringing cash.
/// The customer tells the shop what they sent; a cashier checks the
/// money came and only then takes it off the loan.
class _PayLoanSheet extends StatefulWidget {
  const _PayLoanSheet({this.suggest});

  /// How much to put in the amount box: what this order needs.
  final int? suggest;

  @override
  State<_PayLoanSheet> createState() => _PayLoanSheetState();
}

class _PayLoanSheetState extends State<_PayLoanSheet> {
  String? _way; // mobile | bank | someone
  String _network = 'mtn';
  final _amount = TextEditingController();
  final _ref = TextEditingController();
  final _payer = TextEditingController();
  final _payerPhone = TextEditingController();
  final _payerPlate = TextEditingController();
  bool _sending = false;
  bool _sent = false;
  String? _error;
  // The number the shop gave this payment (PD-00012).
  String _number = '';

  @override
  void initState() {
    super.initState();
    final first = widget.suggest ?? _LoanStore().payFirst;
    if (first > 0) _amount.text = _MoneyFormatter.show(first);
    final mobile = (_LoanStore().payTo['mobile'] as List?) ?? const [];
    if (mobile.isNotEmpty) {
      _network = ((mobile.first as Map)['key'] ?? 'mtn').toString();
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _ref.dispose();
    _payer.dispose();
    _payerPhone.dispose();
    _payerPlate.dispose();
    super.dispose();
  }

  int get _money => int.tryParse(_amount.text.replaceAll(RegExp('[^0-9]'), '')) ?? 0;

  bool get _ready {
    if (_money < 1000 || _sending) return false;
    if (_way == 'someone') return _payer.text.trim().length >= 2;
    return _ref.text.trim().length >= 4;
  }

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final sent = await _apiPost('/api/me/credit/notice', {
        'amount': _money,
        'how': _way == 'mobile' ? _network : _way,
        if (_way != 'someone') 'ref': _ref.text.trim(),
        if (_way == 'someone') 'payer': _payer.text.trim(),
        if (_way == 'someone') 'payerPhone': _payerPhone.text.trim(),
        if (_way == 'someone' && _payerPlate.text.trim().isNotEmpty)
          'payerPlate': _payerPlate.text.trim(),
      });
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      setState(() {
        _sending = false;
        _sent = true;
        _number = '${(sent['notice'] as Map?)?['number'] ?? ''}';
      });
      _LoanStore().load(force: true);
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => _Sheet(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
          child: AnimatedSwitcher(
            duration: 220.ms,
            switchInCurve: _ease,
            child: _sent
                ? _done()
                : _way == null
                    ? _choose()
                    : _form(),
          ),
        ),
      );

  Widget _head(String title, String line, {VoidCallback? back}) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (back != null) ...[
            _Pressable(
              scale: 0.9,
              onTap: back,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                    color: _tile, borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.arrow_back_rounded,
                    size: 18, color: _ink),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _title(20, weight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(line, style: _txt(13, color: _mid, height: 1.4)),
              ],
            ),
          ),
        ],
      );

  Widget _choose() {
    final s = _LoanStore();
    final a = s.account ?? const {};
    // The same number as the credit card and the statement: what is booked.
    final owed = (a['owed'] as num?)?.toInt() ?? 0;
    final waiting = s.notices.where((n) => n['status'] != 'confirmed').take(3).toList();
    return Column(
      key: const ValueKey('choose'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Pay credit', style: _title(24, weight: FontWeight.w800)),
        const SizedBox(height: 12),
        // What is not paid, big, on the green.
        _rise(
            Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              decoration: BoxDecoration(
                  color: _lime, borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(owed < 0 ? 'Paid extra' : 'Not paid',
                      style: _txt(13, weight: FontWeight.w700, color: _onLime)),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(_ugx(owed.abs()),
                        style: _title(30, weight: FontWeight.w800, color: _onLime)),
                  ),
                  if (s.payFirst > 0) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                          color: _white, borderRadius: BorderRadius.circular(18)),
                      child: Text('${_ugx(s.payFirst)} is late. Please pay it',
                          style: _txt(12.5, weight: FontWeight.w800, color: _ember)),
                    ),
                  ],
                ],
              ),
            ),
            0),
        const SizedBox(height: 18),
        Text('HOW WILL YOU PAY?',
            style: _txt(11.5, weight: FontWeight.w800, color: _mid)),
        const SizedBox(height: 8),
        _wayTile(1, 'mobile', Icons.phone_iphone_rounded, 'Mobile Money',
            'MTN or Airtel', const Color(0xFF7A5B00), const Color(0xFFFFF3C4)),
        _wayTile(2, 'bank', Icons.account_balance_rounded, 'Bank',
            'Into the shop\'s account', _blue, _bluePale),
        _wayTile(3, 'someone', Icons.directions_walk_rounded,
            'Send someone', 'They bring cash to the shop', _green, _greenPale),
        if (waiting.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text('YOU SENT',
              style: _txt(11.5, weight: FontWeight.w800, color: _mid)),
          for (final n in waiting) _noticeRow(n),
        ],
      ],
    );
  }

  Widget _wayTile(int i, String key, IconData icon, String title, String line,
          Color tone, Color bg) =>
      _rise(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _Pressable(
              scale: 0.97,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _way = key;
                  _error = null;
                });
              },
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                decoration: BoxDecoration(
                  color: _white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _hairline, width: 1.5),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                          color: bg, borderRadius: BorderRadius.circular(14)),
                      child: Icon(icon, size: 25, color: tone),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title,
                              style: _txt(16,
                                  weight: FontWeight.w800, color: _ink)),
                          const SizedBox(height: 2),
                          Text(line, style: _txt(12.5, color: _mid)),
                        ],
                      ),
                    ),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                      child: Icon(Icons.arrow_forward_rounded, size: 18, color: tone),
                    ),
                  ],
                ),
              ),
            ),
          ),
          i);

  Widget _noticeRow(Map<String, dynamic> n) {
    final st = n['status'];
    final tone = st == 'confirmed'
        ? _green
        : st == 'rejected'
            ? _ember
            : _amber;
    final label = st == 'confirmed'
        ? 'Received'
        : st == 'rejected'
            ? 'Not found'
            : 'Being checked';
    final amount = (n['amount'] as num?)?.toInt() ?? 0;
    final why = (n['reason'] ?? '').toString();
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      decoration: BoxDecoration(
          color: tone.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tone.withOpacity(0.25))),
      child: Row(
        children: [
          Icon(
              st == 'confirmed'
                  ? Icons.check_circle_rounded
                  : st == 'rejected'
                      ? Icons.cancel_rounded
                      : Icons.hourglass_top_rounded,
              size: 18,
              color: tone),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${'${n['number'] ?? ''}'.isNotEmpty ? '${n['number']} · ' : ''}${_ugx(amount)} · ${n['howLabel'] ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _txt(13, weight: FontWeight.w700, color: _ink)),
                if (st == 'rejected' && why.isNotEmpty)
                  Text(why, style: _txt(12, color: _ember)),
              ],
            ),
          ),
          Text(label, style: _txt(12, weight: FontWeight.w800, color: tone)),
        ],
      ),
    );
  }

  Widget _copyLine(String label, String value) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            SizedBox(
                width: 78,
                child: Text(label, style: _txt(12, color: _mid))),
            Expanded(
              child: Text(value,
                  style: _txt(14.5, weight: FontWeight.w800, color: _ink)),
            ),
            _Pressable(
              scale: 0.9,
              onTap: () {
                Clipboard.setData(ClipboardData(text: value));
                _toast(context, 'Copied');
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                    color: _white, borderRadius: BorderRadius.circular(10)),
                child: Text('Copy',
                    style:
                        _txt(12, weight: FontWeight.w800, color: _brand)),
              ),
            ),
          ],
        ),
      );

  Widget _whereTo() {
    final to = _LoanStore().payTo;
    final rows = <Widget>[];
    if (_way == 'mobile') {
      final ways = [
        for (final w in (to['mobile'] as List? ?? const []))
          (w as Map).cast<String, dynamic>(),
      ];
      final pick = ways.where((w) => w['key'] == _network).toList();
      if (ways.length > 1 || ways.isEmpty) {
        rows.add(Row(
          children: [
            for (final k in const ['mtn', 'airtel'])
              if (ways.isEmpty || ways.any((w) => w['key'] == k))
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _Pressable(
                    scale: 0.94,
                    onTap: () => setState(() => _network = k),
                    child: _Chip(k == 'mtn' ? 'MTN' : 'Airtel',
                        bg: _network == k ? _lime : _white,
                        fg: _network == k ? _onLime : _ink),
                  ),
                ),
          ],
        ));
      }
      if (pick.isNotEmpty) {
        rows
          ..add(_copyLine('Send to', '${pick.first['number']}'))
          ..add(_copyLine('Name', '${pick.first['name']}'));
      }
    } else if (_way == 'bank' && to['bank'] is Map) {
      final b = (to['bank'] as Map).cast<String, dynamic>();
      rows
        ..add(_copyLine('Bank', '${b['bank']}'))
        ..add(_copyLine('Account', '${b['account']}'))
        ..add(_copyLine('Name', '${b['name']}'));
      if ('${b['branch'] ?? ''}'.isNotEmpty) {
        rows.add(_copyLine('Branch', '${b['branch']}'));
      }
    }
    final missing = _way != 'someone' &&
        !rows.any((w) => w is Padding);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: BoxDecoration(
          color: _brandPale, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              _way == 'someone'
                  ? '1. Give them the money'
                  : '1. Send the money here',
              style: _txt(13, weight: FontWeight.w800, color: _brandDark)),
          if (_way == 'someone')
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                  'They pay at Accounts.',
                  style: _txt(12.5, color: _inkSoft, height: 1.4)),
            ),
          if (missing)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Call the shop for the number.',
                  style: _txt(12.5, color: _inkSoft)),
            ),
          ...rows,
        ],
      ),
    );
  }

  Widget _form() {
    final someone = _way == 'someone';
    return Column(
      key: ValueKey('form$_way'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _head(
            _way == 'mobile'
                ? 'Mobile Money'
                : _way == 'bank'
                    ? 'Bank'
                    : 'Send someone',
            someone
                ? 'Tell us who is coming with the money.'
                : 'Send money. Then type the code.',
            back: () => setState(() {
                  _way = null;
                  _error = null;
                })),
        const SizedBox(height: 14),
        _whereTo(),
        const SizedBox(height: 14),
        Text(someone ? '2. Who is coming' : '2. Tell us you paid',
            style: _txt(13, weight: FontWeight.w800, color: _ink)),
        const SizedBox(height: 8),
        Text('Amount (UGX)', style: _txt(13, weight: FontWeight.w700, color: _inkSoft)),
        const SizedBox(height: 6),
        _Field(
          controller: _amount,
          hint: 'Example: 50,000',
          keyboardType: TextInputType.number,
          inputFormatters: [_MoneyFormatter()],
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        if (someone) ...[
          _Field(
            controller: _payer,
            hint: 'Their name',
            capitalisation: TextCapitalization.words,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          _Field(
            controller: _payerPhone,
            hint: 'Their phone (if you have it)',
            keyboardType: TextInputType.phone,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          _Field(
            controller: _payerPlate,
            hint: 'Car number plate (if they come by car)',
            capitalisation: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
          ),
        ] else
          _Field(
            controller: _ref,
            hint: _way == 'bank' ? 'Slip number' : 'Code in the SMS',
            capitalisation: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
          ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          Text(_error!, style: _txt(13, color: _ember, weight: FontWeight.w600)),
        ],
        const SizedBox(height: 16),
        _Pressable(
          scale: 0.97,
          onTap: _ready ? _send : null,
          child: AnimatedOpacity(
            duration: 160.ms,
            opacity: _ready ? 1 : 0.45,
            child: Container(
              height: 54,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                gradient: _heroGradient,
                borderRadius: BorderRadius.circular(14),
              ),
              child: _sending
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.4, color: _onLime))
                  : Text(someone ? 'Send' : 'I have paid',
                      style: _txt(16, weight: FontWeight.w800, color: _onLime)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text('The shop checks it.',
            textAlign: TextAlign.center,
            style: _txt(11.5, color: _light, height: 1.4)),
      ],
    );
  }

  Widget _done() => Column(
        key: const ValueKey('done'),
        children: [
          const SizedBox(height: 10),
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
                color: _greenPale, shape: BoxShape.circle),
            child:
                const Icon(Icons.check_rounded, size: 40, color: _green),
          ).animate().scale(
              begin: const Offset(0.8, 0.8), duration: 320.ms, curve: _ease),
          const SizedBox(height: 14),
          Text('Sent', style: _title(22, weight: FontWeight.w800)),
          if (_number.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(color: _tile, borderRadius: BorderRadius.circular(14)),
              child: Text('Number $_number', style: _txt(15, weight: FontWeight.w800, color: _ink)),
            ),
          ],
          const SizedBox(height: 6),
          Text(
              _way == 'someone'
                  ? 'It comes off your credit when they pay.'
                  : 'The shop will check it.',
              textAlign: TextAlign.center,
              style: _txt(13.5, color: _mid, height: 1.45)),
          const SizedBox(height: 20),
          _Pressable(
            scale: 0.97,
            onTap: () => _Shut(context).pop(true),
            child: Container(
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: _tile, borderRadius: BorderRadius.circular(14)),
              child: Text('Done',
                  style: _txt(15, weight: FontWeight.w800, color: _ink)),
            ),
          ),
        ],
      );
}

// ═══════════════════════════════════════════════════════════════
//  "HOW THIS SCREEN WORKS": a few short steps, in plain words.
//  Opens by itself the first time; any time after from the ? button.
// ═══════════════════════════════════════════════════════════════

const Map<String, (String, List<(IconData, String, String)>)> _guides = {
  'shop': ('The shop', [
    (Icons.search_rounded, 'Find what you need', 'Search, or tap a group.'),
    (Icons.add_circle_rounded, 'Add to your order', 'Tap + on an item. It goes in your Cart.'),
    (Icons.account_balance_wallet_rounded, 'Your credit', 'At the top: what you owe. Tap Pay to pay.'),
  ]),
  'cart': ('Your order', [
    (Icons.shopping_cart_rounded, 'Check your items', 'Change how many with − and +.'),
    (Icons.account_balance_wallet_rounded, 'Take now, pay later', 'Your order goes on your credit.'),
    (Icons.local_offer_rounded, 'Want a discount?', 'Turn on Ask for a discount. The manager answers.'),
    (Icons.check_circle_rounded, 'Place the order', 'Tap Place order. You get an order number.'),
  ]),
  'orders': ('Your orders', [
    (Icons.today_rounded, 'Day by day', 'Your orders, day by day.'),
    (Icons.payments_rounded, 'Paid and left to pay', 'Paid: money you gave. Left: still to pay.'),
    (Icons.touch_app_rounded, 'See one order', 'Tap an order to see it and its receipt.'),
  ]),
  'account': ('Your account', [
    (Icons.person_rounded, 'Your details', 'Your name and phone.'),
    (Icons.receipt_long_rounded, 'Statement', 'Download what you took and paid.'),
  ]),
  'cashier': ('Accounts', [
    (Icons.people_alt_rounded, 'Orders', 'Each card is an order. Tap it, take the money or put it on credit.'),
    (Icons.payments_rounded, 'Take the money', 'Tap the order, choose how they pay, then confirm.'),
    (Icons.account_balance_wallet_rounded, 'Credit', 'In the Credit tab, check payments customers sent and take credit payments.'),
  ]),
  'accounts': ('Accounts', [
    (Icons.move_to_inbox_rounded, 'Approve stock', 'The store counted new stock. Type the invoice from Venus, then approve.'),
    (Icons.payments_rounded, 'Orders', 'Tap an order. Take cash, Mobile Money or card, or put it on credit.'),
    (Icons.inventory_2_rounded, 'Then the store', 'Then the order goes to the store. The store gives out the goods.'),
    (Icons.account_balance_wallet_rounded, 'Credit', 'In Credit, check payments customers sent and take credit payments.'),
  ]),
  'store': ('Store', [
    (Icons.move_to_inbox_rounded, 'Approve stock', 'New stock came? Count it. If less, type how many came. Then approve.'),
    (Icons.notifications_active_rounded, 'A new order', 'You get a message when Accounts finishes an order. Open it.'),
    (Icons.check_circle_rounded, 'View the order', 'Tap View the order to see what to give.'),
    (Icons.photo_camera_rounded, 'Photo, then Released', 'Choose what goes. Take a photo of the goods on the truck. Add a note if something is wrong.'),
  ]),
  'manager': ('Your shop today', [
    (Icons.payments_rounded, 'Today\'s money', 'The green card shows today\'s sales.'),
    (Icons.local_offer_rounded, 'Discount asked', 'A customer wants money off. Give it or refuse.'),
    (Icons.phone_iphone_rounded, 'Payments to check', 'A customer says they paid their credit. Check, then tap Received.'),
    (Icons.schedule_rounded, 'Waiting', 'Orders not finished yet. Tap Orders to see them.'),
  ]),
};

Future<void> _showGuide(BuildContext context, String key) async {
  final g = _guides[key];
  if (g == null) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (_) => _GuideSheet(title: g.$1, steps: g.$2),
  );
  final p = await SharedPreferences.getInstance();
  await p.setBool('alhadeed.guide.$key', true);
}

/// The round ? in the header. The first visit opens the guide by itself.
class _GuideButton extends StatefulWidget {
  const _GuideButton(this.guideKey);
  final String guideKey;

  @override
  State<_GuideButton> createState() => _GuideButtonState();
}

class _GuideButtonState extends State<_GuideButton> {
  static final Set<String> _shownNow = {};

  @override
  void initState() {
    super.initState();
    _firstTime();
  }

  Future<void> _firstTime() async {
    if (_shownNow.contains(widget.guideKey)) return;
    final p = await SharedPreferences.getInstance();
    if (p.getBool('alhadeed.guide.${widget.guideKey}') == true) return;
    _shownNow.add(widget.guideKey);
    await Future.delayed(const Duration(milliseconds: 900));
    if (mounted) _showGuide(context, widget.guideKey);
  }

  @override
  Widget build(BuildContext context) => _Pressable(
        scale: 0.9,
        onTap: () => _showGuide(context, widget.guideKey),
        child: Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: _liquid(circle: true, onDark: true),
          child: Text('?',
              style: _title(18, weight: FontWeight.w800, color: _onLime)),
        ),
      );
}

class _GuideSheet extends StatefulWidget {
  const _GuideSheet({required this.title, required this.steps});
  final String title;
  final List<(IconData, String, String)> steps;

  @override
  State<_GuideSheet> createState() => _GuideSheetState();
}

class _GuideSheetState extends State<_GuideSheet> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final (icon, head, text) = widget.steps[_i];
    final last = _i == widget.steps.length - 1;
    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            22, 6, 22, MediaQuery.paddingOf(context).bottom + 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text(
                    '${widget.title.toUpperCase()} · ${_i + 1} OF ${widget.steps.length}',
                    style: _txt(11.5, weight: FontWeight.w700, color: _mid)),
              ),
              GestureDetector(
                onTap: () => _Shut(context).pop(),
                child: Text('Skip',
                    style: _txt(14, weight: FontWeight.w700, color: _mid)),
              ),
            ]),
            const SizedBox(height: 18),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: _ease,
              transitionBuilder: (c, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0.06, 0), end: Offset.zero)
                      .animate(a),
                  child: c,
                ),
              ),
              child: Column(
                key: ValueKey(_i),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: _brandPale,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(icon, size: 34, color: _brand),
                  ),
                  const SizedBox(height: 16),
                  Text(head, style: _title(24)),
                  const SizedBox(height: 8),
                  Text(text, style: _txt(16.5, color: _inkSoft, height: 1.5)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(children: [
              for (var n = 0; n < widget.steps.length; n++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.only(right: 6),
                  width: n == _i ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: n == _i ? _lime : _light.withOpacity(0.28),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              const Spacer(),
              if (_i > 0)
                _Pressable(
                  scale: 0.95,
                  onTap: () => setState(() => _i--),
                  child: Container(
                    height: 50,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: _tile, borderRadius: BorderRadius.circular(14)),
                    child: Text('Back',
                        style: _txt(15.5, weight: FontWeight.w700, color: _ink)),
                  ),
                ),
              const SizedBox(width: 8),
              _Pressable(
                scale: 0.95,
                onTap: () => last
                    ? _Shut(context).pop()
                    : setState(() => _i++),
                child: Container(
                  height: 50,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: _lime, borderRadius: BorderRadius.circular(14)),
                  child: Text(last ? 'Got it' : 'Next',
                      style:
                          _txt(15.5, weight: FontWeight.w800, color: _onLime)),
                ),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  A NEW APP IS READY: the shop says which app is the newest, and
//  whether an older one must update or can wait.
//  Raise _appVersion with every new app you publish (in all 7 widgets),
//  then type the same number in the panel, on App update.
// ═══════════════════════════════════════════════════════════════

const String _appVersion = '1.1.0';

/// True when version a is older than b ("1.2.0" < "1.10.0").
bool _olderThan(String a, String b) {
  List<int> p(String v) =>
      v.split('.').map((x) => int.tryParse(x.trim()) ?? 0).toList();
  final x = p(a), y = p(b);
  for (var i = 0; i < 3; i++) {
    final m = i < x.length ? x[i] : 0, n = i < y.length ? y[i] : 0;
    if (m != n) return m < n;
  }
  return false;
}

/// Sits in the header, draws nothing. Asks the shop when the app opens,
/// and again every few hours while it stays open.
class _UpdateCheck extends StatefulWidget {
  const _UpdateCheck();

  @override
  State<_UpdateCheck> createState() => _UpdateCheckState();
}

class _UpdateCheckState extends State<_UpdateCheck> {
  static DateTime? _askedAt;
  static bool _showing = false;

  @override
  void initState() {
    super.initState();
    final was = _askedAt;
    if (was != null && DateTime.now().difference(was).inHours < 3) return;
    _askedAt = DateTime.now();
    _check();
  }

  Future<void> _check() async {
    try {
      final r = await _apiGet('/api/app/version');
      final min = '${r['min'] ?? '1.0.0'}';
      if (!mounted || _showing) return;
      if (!_olderThan(_appVersion, min)) {
        await _tell('${r['latest'] ?? ''}', '${r['url'] ?? ''}', '${r['news'] ?? ''}');
        return;
      }
      _showing = true;
      await Navigator.of(context, rootNavigator: true).push(PageRouteBuilder(
        opaque: true,
        pageBuilder: (_, __, ___) => _UpdateScreen(
            url: '${r['url'] ?? ''}', news: '${r['news'] ?? ''}'),
        transitionsBuilder: (_, a, __, c) =>
            FadeTransition(opacity: a, child: c),
      ));
      _showing = false;
    } catch (_) {
      // Offline or an older website: carry on.
    }
  }

  /// A newer app that can wait: a sheet with Later on it, once a day.
  Future<void> _tell(String latest, String url, String news) async {
    if (latest.isEmpty || url.isEmpty || !_olderThan(_appVersion, latest)) return;
    final p = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final day = '$latest ${now.year}-${now.month}-${now.day}';
    if (p.getString('alhadeed.updateTold') == day) return;
    // Let the page come in first. Something is open on top of it (the
    // guide, an order): do not cover it, ask again with the next page.
    await Future.delayed(const Duration(milliseconds: 1200));
    if (!mounted || _showing) return;
    if (ModalRoute.of(context)?.isCurrent == false) {
      _askedAt = null;
      return;
    }
    _showing = true;
    await p.setString('alhadeed.updateTold', day);
    if (!mounted) {
      _showing = false;
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (c) => _Sheet(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                      color: _lime, borderRadius: BorderRadius.circular(22)),
                  child: const Icon(Icons.system_update_rounded,
                      size: 36, color: _onLime),
                ),
              ),
              const SizedBox(height: 18),
              Text('A new app is ready',
                  textAlign: TextAlign.center, style: _title(24)),
              const SizedBox(height: 8),
              Text(news.isEmpty ? 'Please update it in the Play Store.' : news,
                  textAlign: TextAlign.center,
                  style: _txt(16, color: _inkSoft, height: 1.45)),
              const SizedBox(height: 22),
              _Pressable(
                scale: 0.97,
                onTap: () {
                  _Shut(c).pop();
                  launchURL(url);
                },
                child: Container(
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: _lime, borderRadius: BorderRadius.circular(14)),
                  child: Text('Update now',
                      style: _txt(17, weight: FontWeight.w800, color: _onLime)),
                ),
              ),
              const SizedBox(height: 8),
              _Pressable(
                scale: 0.97,
                onTap: () => _Shut(c).pop(),
                child: Container(
                  height: 50,
                  alignment: Alignment.center,
                  child: Text('Later',
                      style: _txt(16, weight: FontWeight.w700, color: _inkSoft)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    _showing = false;
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _UpdateScreen extends StatelessWidget {
  const _UpdateScreen({required this.url, this.news = ''});
  final String url;
  final String news;

  @override
  Widget build(BuildContext context) => PopScope(
        // The back button cannot get round it.
        canPop: false,
        child: Scaffold(
          backgroundColor: _bg,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
              child: Column(
                children: [
                  const Spacer(),
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      gradient: const _Flat(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF92D050), _lime],
                      ),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Icon(Icons.system_update_rounded,
                        size: 48, color: _onLime),
                  ).animate().scale(
                      begin: const Offset(0.85, 0.85),
                      duration: 400.ms,
                      curve: _ease),
                  const SizedBox(height: 24),
                  Text('Update the app',
                      textAlign: TextAlign.center, style: _title(28)),
                  const SizedBox(height: 10),
                  Text(
                      news.isEmpty
                          ? 'A new app is ready. Please update.'
                          : 'A new app is ready. $news',
                      textAlign: TextAlign.center,
                      style: _txt(16.5, color: _inkSoft, height: 1.5)),
                  const Spacer(),
                  if (url.isNotEmpty)
                    _Pressable(
                      scale: 0.97,
                      onTap: () => launchURL(url),
                      child: Container(
                        height: 58,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _lime,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text('Update now',
                            style: _txt(17,
                                weight: FontWeight.w800, color: _onLime)),
                      ),
                    )
                  else
                    Text('Ask the shop for the new app.',
                        textAlign: TextAlign.center,
                        style: _txt(15, weight: FontWeight.w700, color: _ink)),
                  const SizedBox(height: 10),
                  Text('Your orders and credit are safe.',
                      textAlign: TextAlign.center,
                      style: _txt(13, color: _mid)),
                ],
              ),
            ),
          ),
        ),
      );
}

/// Every screen's "nothing here yet" and "that did not work" state.
class _Empty extends StatelessWidget {
  const _Empty({
    required this.icon,
    required this.title,
    required this.line,
    this.action,
    this.onAction,
    this.tone = _mid,
  });

  final IconData icon;
  final String title;
  final String line;
  final String? action;
  final VoidCallback? onAction;
  final Color tone;

  @override
  Widget build(BuildContext context) => _rise(Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // A soft rounded tile with a ring, not a flat grey disc.
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  gradient: _Flat(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: tone == _ember
                        ? [_emberPale, _emberPale]
                        : [_brandPale, _brandPale],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                      color: tone == _ember
                          ? _ember.withOpacity(0.18)
                          : _brand.withOpacity(0.14)),
                ),
                child: Icon(icon,
                    size: 32, color: tone == _ember ? _ember : _brand),
              ),
              const SizedBox(height: 16),
              Text(title, textAlign: TextAlign.center, style: _title(19)),
              const SizedBox(height: 8),
              Text(line,
                  textAlign: TextAlign.center,
                  style: _txt(13.5, color: _mid, height: 1.5)),
              if (action != null) ...[
                const SizedBox(height: 20),
                _Pressable(
                  scale: 0.98,
                  onTap: onAction,
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 22),
                    alignment: Alignment.center,
                    decoration: _liquid(tint: _lime, radius: 14),
                    child: Text(action!,
                        style:
                            _txt(15, weight: FontWeight.w600, color: _onLime)),
                  ),
                ),
              ],
            ],
          ),
        ),
      ));
}

/// The shell every sheet in the app sits in: grab handle, rounded top,
/// lifted clear of the keyboard.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    _ui = (mq.size.width / 390).clamp(0.86, 1.08);
    return Padding(
      // Lifts the sheet above the keyboard, or the submit button sits
      // under it and cannot be reached.
      padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: _NoBlur(child: Container(
        decoration: BoxDecoration(
          color: _white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: _white.withOpacity(0.9), width: 1.2)),
        ),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                decoration: BoxDecoration(
                  color: _hairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              child,
            ],
          ),
        ),
      ),
      ),
      ),
    );
  }
}

/// Closes this pop-up or sheet, and nothing else. A quick second tap, or
/// swiping the sheet away while it is still sending, used to close the
/// page underneath: a black screen. Make it before any `await`.
class _Shut {
  _Shut(BuildContext context)
      : nav = Navigator.of(context),
        _route = ModalRoute.of(context);

  final NavigatorState nav;
  final ModalRoute<dynamic>? _route;

  void pop([Object? result]) {
    if (_route?.isCurrent ?? true) nav.pop(result);
  }
}

void _toast(BuildContext context, String message, {bool bad = false}) =>
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: bad ? _ember : _ink,
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: Row(
          children: [
            Icon(bad ? Icons.error_rounded : Icons.check_circle_rounded,
                color: _white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message,
                  style: _txt(14, weight: FontWeight.w600, color: _white)),
            ),
          ],
        ),
      ),
    );

// ═══════════════════════════════════════════════════════════════
//  SCREEN 3 OF 4 — MY ORDERS, LIVE
// ═══════════════════════════════════════════════════════════════

/// Every order and where it has got to.
///
/// A company owner gets a second tab here — every order placed by any of
/// the company's staff, with who placed it — because the owner's whole
/// reason for an account is seeing what is being spent in their name.
class AlHadeedOrders extends StatefulWidget {
  const AlHadeedOrders({super.key, this.width, this.height});

  /// FlutterFlow fills these in from the canvas when "Width and Height"
  /// is switched on. They are not something to wire up, but the
  /// constructor has to accept them or saving fails with:
  /// Parameter "width" not found.
  final double? width;
  final double? height;

  @override
  State<AlHadeedOrders> createState() => _AlHadeedOrdersState();
}

class _AlHadeedOrdersState extends State<AlHadeedOrders> {
  bool _sessionRead = false;
  List<Map<String, dynamic>> _orders = [];
  String _scope = 'mine';
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await _Session().load();
    if (!mounted) return;
    setState(() => _sessionRead = true);
    if (_Session().isStaff) return;
    await _CartStore().load();
    if (!mounted) return;
    await _load();
  }

  Future<void> _load() async {
    // Nobody signed in: there are no orders to ask for, and asking only
    // fetched a refusal that the screen then showed as an error —
    // "Couldn't load your orders — Sorry, you are not allowed to do
    // that" — to someone who had simply not ordered yet.
    if (!_Session().signedIn) {
      setState(() {
        _orders = [];
        _error = null;
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await _apiGet('/api/orders/mine?scope=$_scope');
      if (!mounted) return;
      setState(() {
        _orders = (r['orders'] as List).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } on _ApiError catch (e) {
      if (!mounted) return;
      // Signed out because the sign-in ran out: show the signed-out
      // screen, not an error.
      if (e.unauthorised) return _load();
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _openOrder(int id) => showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
    elevation: 0,
        builder: (_) => _TrackingSheet(orderId: id),
      ).then((changed) {
        // The sheet pops `true` after a cancellation, so the list behind
        // it is not left showing a status that is no longer true.
        if (changed == true) _load();
      });

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    _ui = (mq.size.width / 390).clamp(0.86, 1.08);
    if (!_sessionRead) return Container(color: _bg);
    // Staff have their own side of the app. It replaces this screen, so
    // there is no shop underneath to go back to.
    if (_Session().isStaff) {
      return AlHadeedStaff(width: widget.width, height: widget.height);
    }

    return MediaQuery(
      data: mq.copyWith(
        textScaler:
            mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.2),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark
            .copyWith(statusBarColor: Colors.transparent),
        child: Container(
          width: widget.width ?? mq.size.width,
          height: widget.height ?? mq.size.height,
          color: _bg,
          child: Scaffold(
            backgroundColor: _bg,
            body: Column(
              children: [
                _Header(
                  title: 'Orders',
                  guide: 'orders',
                  subtitle: 'Track your orders live',
                  trailing: _Pressable(
                    scale: 0.9,
                    onTap: _load,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: _liquid(circle: true, onDark: true),
                      child: const Icon(Icons.refresh_rounded,
                          size: 19, color: _onLime),
                    ),
                  ),
                ),
                if (_Session().isCompanyOwner) _scopeTabs(),
                Expanded(child: _body(mq)),
              ],
            ),
            bottomNavigationBar: const _BottomBar(current: 'orders'),
          ),
        ),
      ),
    );
  }

  Widget _scopeTabs() => Container(
        color: _white,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: _tile,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              _scopeTab('My orders', 'mine'),
              _scopeTab('All company orders', 'company'),
            ],
          ),
        ),
      );

  Widget _scopeTab(String label, String value) {
    final on = _scope == value;
    return Expanded(
      child: _Pressable(
        scale: 0.97,
        onTap: on
            ? null
            : () {
                setState(() => _scope = value);
                _load();
              },
        child: Container(
          height: 36,
          alignment: Alignment.center,
          decoration: on
              ? BoxDecoration(
                  color: _white,
                  borderRadius: BorderRadius.circular(10),
                )
              : const BoxDecoration(),
          child: Text(label,
              style: _txt(13,
                  weight: on ? FontWeight.w700 : FontWeight.w500,
                  color: on ? _ink : _mid)),
        ),
      ),
    );
  }

  Widget _body(MediaQueryData mq) {
    if (_loading) {
      return ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        children: [
          for (var i = 0; i < 5; i++) ...[
            _Skeleton(mq.size.width - 28, 96, radius: 16),
            const SizedBox(height: 10),
          ],
        ],
      );
    }

    if (!_Session().signedIn) {
      return _Empty(
        icon: Icons.receipt_long_outlined,
        title: 'Your orders will appear here',
        line: 'Your orders show here. Sign in under Account.',
        action: 'Go to the shop',
        onAction: () => Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const AlHadeedShop(),
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
          ),
        ),
      );
    }

    if (_error != null) {
      return _Empty(
        icon: Icons.cloud_off_rounded,
        tone: _ember,
        title: "Couldn't load your orders",
        line: _error!,
        action: 'Try again',
        onAction: _load,
      );
    }

    // Grouped by day, newest first. Each day says whether it is all
    // paid, or what is still to pay.
    // The screen is today's statement. Earlier days are in Previous
    // statements at the bottom.
    final now = DateTime.now();
    final ymd = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final todays = _orders.where((o) => '${o['created_at'] ?? ''}'.startsWith(ymd)).toList();
    _todayCount = todays.where((o) => !_gone(o)).length;
    // Today's orders, and from other days only orders not finished
    // yet or with a problem. Finished ones are in Other days.
    final days = <String, List<Map<String, dynamic>>>{};
    final recent = _orders
        .where((o) =>
            '${o['created_at'] ?? ''}'.startsWith(ymd) || _open(o))
        .toList()
      ..sort((x, y) => '${y['created_at']}'.compareTo('${x['created_at']}'));
    for (final o in recent) {
      days.putIfAbsent('${o['created_at']}'.substring(0, 10), () => []).add(o);
    }
    var spent = 0, paid = 0, balance = 0;
    for (final o in todays) {
      if (_gone(o)) continue;
      spent += _num(o['total']);
      paid += _num(o['paid_amount']);
      balance += _num(o['balance']);
    }

    final rows = <Widget>[_rise(_summary(spent, paid, balance), 0)];
    var i = 1;
    for (final e in days.entries) {
      rows.add(_rise(_dayHead(e.key, e.value), i++));
      for (final o in e.value) {
        rows.add(_rise(_orderCard(o), i++));
      }
    }
    if (todays.isEmpty) {
      // Nothing yet today: one short line, and the way to the shop.
      rows.add(_rise(
          Container(
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
            decoration: BoxDecoration(
              color: _white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _hairline),
            ),
            child: Row(children: [
              Expanded(child: Text('No orders today', style: _txt(14.5, weight: FontWeight.w700, color: _ink))),
              _Pressable(
                scale: 0.95,
                onTap: () => Navigator.of(context).pushReplacement(PageRouteBuilder(
                  pageBuilder: (_, __, ___) => const AlHadeedShop(),
                  transitionDuration: const Duration(milliseconds: 180),
                  transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
                )),
                child: Container(
                  height: 40,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: _lime, borderRadius: BorderRadius.circular(14)),
                  child: Text('Shop', style: _txt(14, weight: FontWeight.w800, color: _onLime)),
                ),
              ),
            ]),
          ),
          i++));
    }
    rows.add(_rise(_statements(ymd, todays.isNotEmpty), i++));

    return RefreshIndicator(
      color: _lime,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: rows,
      ),
    );
  }

  int _num(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

  int _todayCount = 0;

  /// At the foot of the list: today's statement, and any other days.
  Widget _statements(String today, bool any) => Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Row(children: [
          if (any) ...[
            Expanded(
              child: _Pressable(
                scale: 0.97,
                onTap: () => _openStatement(today, today),
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: _lime, borderRadius: BorderRadius.circular(14)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.picture_as_pdf_rounded, size: 18, color: _onLime),
                    const SizedBox(width: 6),
                    Text('Today PDF',
                        style: _txt(14.5, weight: FontWeight.w800, color: _onLime)),
                  ]),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: _Pressable(
              scale: 0.97,
              onTap: _askPeriod,
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _hairline),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.calendar_month_rounded, size: 18, color: _brand),
                  const SizedBox(width: 6),
                  Text('Other days',
                      style: _txt(14.5, weight: FontWeight.w800, color: _ink)),
                ]),
              ),
            ),
          ),
        ]),
      );

  /// The customer's statement for these days, the same paper the shop
  /// prints. cash=1: orders paid at once are on it too.
  Future<void> _openStatement(String from, String to) async {
    try {
      final r = await _apiGet(
          '/api/docs/link?type=statement&from=$from&to=$to&cash=1');
      await _openPdf('${r['url']}');
    } on _ApiError catch (e) {
      if (mounted) _toast(context, e.message, bad: true);
    }
  }

  /// Which days: quick choices in plain words, or any days on a
  /// calendar in the app's own colours.
  Future<void> _askPeriod() async {
    final picked = await showModalBottomSheet<DateTimeRange>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
    elevation: 0,
      builder: (_) => const _PeriodSheet(),
    );
    if (picked == null) return;
    String d(DateTime t) =>
        '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
    await _openStatement(d(picked.start), d(picked.end));
  }

  bool _gone(Map<String, dynamic> o) =>
      const ['cancelled', 'refunded'].contains(o['status']);

  /// Still open: not paid, payment refused, or not given out yet.
  bool _open(Map<String, dynamic> o) {
    // Not paid yet, payment refused, waiting at the store: all still open.
    return !const ['released', 'cancelled', 'refunded']
        .contains('${o['status'] ?? ''}');
  }

  /// The top card: today's orders, what is paid, what is left.
  Widget _summary(int spent, int paid, int balance) {
    Widget fig(String label, String value, Color tone) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: _txt(11.5, color: _mid)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(value,
                    style: _txt(15, weight: FontWeight.w800, color: tone)),
              ),
            ],
          ),
        );
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Expanded(
              child: Text('Today · $_todayCount ${_todayCount == 1 ? 'order' : 'orders'}',
                  style: _title(16)),
            ),
            Text(balance == 0 ? 'All paid' : 'To pay',
                style: _txt(12.5,
                    weight: FontWeight.w800, color: balance == 0 ? _green : _amber)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            fig('Bought', _ugx(spent), _ink),
            const SizedBox(width: 10),
            fig('Paid', _ugx(paid), _green),
            const SizedBox(width: 10),
            fig('Left', _ugx(balance), balance > 0 ? _amber : _ink),
          ]),
          if (spent > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (paid / spent).clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: _tile,
                color: _lime,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _dayName(String ymd) {
    final d = DateTime.tryParse(ymd);
    if (d == null) return 'Earlier';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(DateTime(d.year, d.month, d.day)).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    const wd = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const mo = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${wd[d.weekday - 1]} ${d.day} ${mo[d.month - 1]}';
  }

  /// One day: its name, and Paid, or what is left.
  Widget _dayHead(String ymd, List<Map<String, dynamic>> list) {
    final live = list.where((o) => !_gone(o)).toList();
    final left = live.fold<int>(0, (a, o) => a + _num(o['balance']));
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 6),
      child: Row(children: [
        Expanded(child: Text(_dayName(ymd), style: _title(15))),
        if (live.isNotEmpty)
          Text(left == 0 ? 'Paid ✓' : 'Left ${_ugx(left)}',
              style: _txt(12.5,
                  weight: FontWeight.w800, color: left == 0 ? _green : _amber)),
      ]),
    );
  }

  /// One order, one short row. Tap it for the steps and the receipt.
  Widget _orderCard(Map<String, dynamic> o) {
    final status = o['status'] as String? ?? '';
    final (bg, fg) = _statusColours(status);
    final showWho = _scope == 'company';
    final total = _num(o['total']);
    final left = _num(o['balance']);
    final gone = _gone(o);
    final d = (o['discount'] as Map?)?.cast<String, dynamic>();
    final loan = o['on_credit'] == true || o['wants_credit'] == true;
    final disc = d == null
        ? null
        : d['status'] == 'approved'
            ? ('${_shortUgx(_num(d['given']))} off', _green)
            : d['status'] == 'rejected'
                ? ('No discount', _ember)
                : ('Discount asked', _amber);

    return _Pressable(
      scale: 0.98,
      onTap: () => _openOrder((o['id'] as num).toInt()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _hairline),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
              child: Icon(
                  gone
                      ? Icons.close_rounded
                      : left == 0
                          ? Icons.check_rounded
                          : loan
                              ? Icons.account_balance_wallet_rounded
                              : Icons.shopping_bag_rounded,
                  size: 19,
                  color: fg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('#${o['order_no'] ?? ''}', style: _title(15.5)),
                  const SizedBox(height: 2),
                  Text(
                    [
                      _shortTime(o['created_at'] as String?),
                      '${o['item_count'] ?? 0} ${(o['item_count'] as num?)?.toInt() == 1 ? 'item' : 'items'}',
                      if (showWho) '${o['ordered_by_name'] ?? ''}',
                    ].where((s) => s.isNotEmpty).join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _txt(12, color: _mid),
                  ),
                  if (_orderedBy(o).isNotEmpty)
                    Text('Ordered by ${_orderedBy(o)}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _txt(12, weight: FontWeight.w700, color: _brandDark)),
                  if ('${o['item_names'] ?? ''}'.isNotEmpty)
                    Text('${o['item_names']}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _txt(12,
                            weight: FontWeight.w600, color: _inkSoft)),
                  if (!gone && left > 0 || disc != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (!gone && left > 0) 'Left ${_ugx(left)}',
                        if (disc != null) disc.$1,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _txt(12,
                          weight: FontWeight.w700,
                          color: !gone && left > 0 ? _amber : disc!.$2),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(_ugx(total),
                    style: _txt(15, weight: FontWeight.w800, color: gone ? _light : _ink)),
                const SizedBox(height: 4),
                _Chip(_statusLabel(status), bg: bg, fg: fg),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Where the order is, in three pictures: Accounts, Store, Done. The
  /// one it is at is green and bold; the ones passed have a tick.
  Widget _where(String status) {
    final at = switch (status) {
      'released' => 3,
      'paid' || 'payment_verified' || 'packed' => 1,
      _ => 0,
    };
    Widget step(int n, IconData icon, String label) {
      final done = n < at;
      final now = n == at;
      final tone = done || now ? _brandDark : _light;
      return Expanded(
        child: Column(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: done ? _lime : now ? _brandPale : _tile,
              shape: BoxShape.circle,
              border: now ? Border.all(color: _lime, width: 2) : null,
            ),
            child: Icon(done ? Icons.check_rounded : icon,
                size: 18, color: done ? _onLime : tone),
          ),
          const SizedBox(height: 4),
          Text(label,
              style: _txt(12,
                  weight: now ? FontWeight.w800 : FontWeight.w600,
                  color: tone)),
        ]),
      );
    }

    Widget line(int n) => Container(
          width: 18,
          height: 3,
          margin: const EdgeInsets.only(bottom: 18),
          decoration: BoxDecoration(
            color: n < at ? _lime : _hairline,
            borderRadius: BorderRadius.circular(2),
          ),
        );

    return Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      step(0, Icons.payments_rounded, 'Accounts'),
      line(0),
      step(1, Icons.inventory_2_rounded, 'Store'),
      line(1),
      step(2, Icons.check_circle_rounded, 'Done'),
    ]);
  }

  /// The discount the customer asked for, and the manager's answer.
  Widget _discountLine(Map<String, dynamic> d) {
    final st = d['status'];
    final (icon, tone, bg, text) = switch (st) {
      'approved' => (
          Icons.local_offer_rounded,
          _green,
          _greenPale,
          'Discount given: ${_ugx(_num(d['given']))} off'
        ),
      'rejected' => (
          Icons.do_not_disturb_on_rounded,
          _ember,
          _emberPale,
          'No discount${'${d['reply'] ?? ''}'.isNotEmpty ? ': ${d['reply']}' : ''}'
        ),
      _ => (
          Icons.hourglass_top_rounded,
          _amber,
          _amberPale,
          'Discount of ${_ugx(_num(d['asked']))} asked. Waiting for the manager.'
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          Icon(icon, size: 15, color: tone),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text,
                style: _txt(12, weight: FontWeight.w700, color: tone)),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  SHEET — ONE ORDER, TRACKED
// ═══════════════════════════════════════════════════════════════

/// The five-step progress list, the items, and the receipt once there
/// is one. Pops `true` if the order was cancelled from in here.
class _TrackingSheet extends StatefulWidget {
  const _TrackingSheet({required this.orderId});

  final int orderId;

  @override
  State<_TrackingSheet> createState() => _TrackingSheetState();
}

class _TrackingSheetState extends State<_TrackingSheet> {
  Map<String, dynamic>? _order;
  List<Map<String, dynamic>> _progress = [];
  String? _error;
  bool _loading = true;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/orders/${widget.orderId}/track');
      if (!mounted) return;
      setState(() {
        _order = (r['order'] as Map).cast<String, dynamic>();
        _progress = (r['progress'] as List).cast<Map<String, dynamic>>();
        _loading = false;
      });
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _cancel() async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
    elevation: 0,
      builder: (_) => const _ConfirmSheet(
        icon: Icons.cancel_outlined,
        title: 'Cancel this order?',
        line: 'The shop is told. Paid already? Ask Accounts for your money.',
        confirm: 'Cancel order',
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _apiPost('/api/orders/${widget.orderId}/cancel',
          {'reason': 'Cancelled by the customer in the app'});
      _changed = true;
      await _load();
      if (!mounted) return;
      _toast(context, 'Order cancelled.');
    } on _ApiError catch (e) {
      if (!mounted) return;
      _toast(context, e.message, bad: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);

    if (_loading) {
      return _Sheet(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, mq.padding.bottom + 40),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Skeleton(160, 24, radius: 8),
              SizedBox(height: 14),
              _Skeleton(220, 14, radius: 6),
              SizedBox(height: 26),
              _Skeleton(300, 150, radius: 16),
            ],
          ),
        ),
      );
    }

    if (_error != null || _order == null) {
      return _Sheet(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 10, 20, mq.padding.bottom + 30),
          child: _Empty(
            icon: Icons.cloud_off_rounded,
            tone: _ember,
            title: "Couldn't load this order",
            line: _error ?? 'Try again in a moment.',
            action: 'Try again',
            onAction: () {
              setState(() {
                _loading = true;
                _error = null;
              });
              _load();
            },
          ),
        ),
      );
    }

    final o = _order!;
    final status = o['status'] as String? ?? '';
    final (bg, fg) = _statusColours(status);
    final items = ((o['items'] as List?) ?? const [])
        .cast<Map<String, dynamic>>();
    final payment = o['payment'] as Map<String, dynamic>?;
    // Until Accounts approves it. After that only the shop can.
    final canCancel = const ['pending_payment', 'rejected'].contains(status);
    final askShop = const ['paid', 'payment_verified'].contains(status);

    return WillPopScope(
      onWillPop: () async {
        _Shut(context).pop(_changed);
        return false;
      },
      child: _Sheet(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Order ${o['order_no'] ?? ''}', style: _title(22)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (o['on_credit'] == true || o['wants_credit'] == true) ...[
                    _Chip(
                        (o['credit_pay_first'] as num? ?? 0) > 0
                            ? 'On credit · ${_shortUgx((o['credit_pay_first'] as num).toInt())} late'
                            : 'On credit',
                        bg: _amberPale,
                        fg: _amber),
                  ],
                  _Chip(_statusLabel(status), bg: bg, fg: fg),
                ],
              ),
              const SizedBox(height: 14),
              // The order in one look: the total, big, on green.
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                decoration: BoxDecoration(
                  gradient: const _Flat(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_lime, _lime],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_gap(o, items).notGiven > 0 ? 'To pay' : 'Total',
                        style: _txt(12.5, color: _onLime.withOpacity(0.78))),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(_ugx((o['total'] as num?)?.toInt() ?? 0),
                          style: _title(26, color: _onLime)),
                    ),
                    // The store gave less: the sum in full, so nothing
                    // the customer ordered is hidden.
                    if (_gap(o, items).notGiven > 0) ...[
                      const SizedBox(height: 10),
                      _sumRow('Ordered', _ugx(_gap(o, items).ordered)),
                      _sumRow('Not given', '− ${_ugx(_gap(o, items).notGiven)}'),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      [
                        '${_CartStore.text(_gap(o, items).count)} ${_gap(o, items).count == 1 ? 'item' : 'items'} ordered',
                        o['fulfilment'] == 'delivery' ? 'Delivery' : 'Pick-up',
                        if (_orderedBy(o).isNotEmpty)
                          'Ordered by ${_orderedBy(o)}'
                        else if (o['ordered_by_name'] != null)
                          'Ordered by ${o['ordered_by_name']}',
                      ].join(' · '),
                      style: _txt(12.5, color: _onLime.withOpacity(0.78)),
                    ),
                  ],
                ),
              ),

              // The store did not give it all: what, and why.
              _shortBox(o, items),

              // Paid and waiting to collect: the store types this number.
              if (status == 'payment_verified' || status == 'paid') ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                  decoration: BoxDecoration(
                    color: _brandPale,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _lime),
                  ),
                  child: Column(children: [
                    Text('Show this number at the store',
                        style: _txt(12.5, color: _mid)),
                    const SizedBox(height: 4),
                    Text('${o['order_no'] ?? ''}',
                        style: _title(32, weight: FontWeight.w800, color: _ink)),
                  ]),
                ),
              ],

              // What they ordered comes first, before the steps.
              const SizedBox(height: 22),
              Text('Items', style: _title(16)),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: _white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _hairline),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0)
                        const Padding(
                          padding: EdgeInsets.only(left: 14),
                          child: Divider(
                              height: 1, thickness: 1, color: _hairline),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(items[i]['product_name'] as String? ??
                                      items[i]['name'] as String? ??
                                      '',
                                      style: _txt(13.5,
                                          weight: FontWeight.w600,
                                          color: _ink)),
                                  const SizedBox(height: 2),
                                  // What was ordered, never changed.
                                  Text(
                                    '${_CartStore.text(_asked(items[i]))} ${items[i]['unit'] ?? ''} × '
                                    '${_ugx((items[i]['unit_price'] as num?)?.toInt() ?? 0)}',
                                    style: _txt(12, color: _mid),
                                  ),
                                  if (_num(items[i]['qty_not_given']) > 0)
                                    Text(
                                      'Not given ${_CartStore.text(_num(items[i]['qty_not_given']))} · '
                                      '− ${_ugx((_num(items[i]['qty_not_given']) * _num(items[i]['unit_price'])).round())}',
                                      style: _txt(12, weight: FontWeight.w700, color: _amber),
                                    ),
                                  // What the store has handed over so far.
                                  if (_num(items[i]['qty_released']) > 0)
                                    Builder(builder: (_) {
                                      final given =
                                          _num(items[i]['qty_released']);
                                      final due = _num(items[i]['quantity']);
                                      final left = due - given;
                                      final unit = '${items[i]['unit'] ?? ''}';
                                      return Text(
                                        left > 0.001
                                            ? 'Given ${_CartStore.text(given)} $unit · ${_CartStore.text(left)} to come'
                                            : 'Given ${_CartStore.text(given)} $unit ✓',
                                        style: _txt(12,
                                            weight: FontWeight.w700,
                                            color: _green),
                                      );
                                    }),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              _ugx((items[i]['line_total'] as num?)?.toInt() ??
                                  0),
                              style: _txt(13.5,
                                  weight: FontWeight.w700, color: _ink),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const Padding(
                      padding: EdgeInsets.only(left: 14),
                      child:
                          Divider(height: 1, thickness: 1, color: _hairline),
                    ),
                    Container(
                      color: _tile,
                      padding: const EdgeInsets.fromLTRB(16, 13, 16, 13),
                      child: Column(
                        children: [
                          if (_gap(o, items).notGiven > 0) ...[
                            Row(children: [
                              Text('Ordered', style: _txt(13.5, color: _inkSoft)),
                              const Spacer(),
                              Text(_ugx(_gap(o, items).ordered),
                                  style: _txt(13.5, weight: FontWeight.w600, color: _ink)),
                            ]),
                            const SizedBox(height: 4),
                            Row(children: [
                              Text('Not given', style: _txt(13.5, color: _amber)),
                              const Spacer(),
                              Text('− ${_ugx(_gap(o, items).notGiven)}',
                                  style: _txt(13.5, weight: FontWeight.w700, color: _amber)),
                            ]),
                            const SizedBox(height: 6),
                          ],
                          Row(
                            children: [
                              Text(_gap(o, items).notGiven > 0 ? 'To pay' : 'Total',
                                  style: _title(15)),
                              const Spacer(),
                              Text(_ugx((o['total'] as num?)?.toInt() ?? 0),
                                  style: _title(17, weight: FontWeight.w800)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),
              Text('Order progress', style: _title(16)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                decoration: BoxDecoration(
                  color: _white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _hairline),
                ),
                child: Column(children: [
                  for (var i = 0; i < _progress.length; i++)
                    _progressStep(_progress[i], last: i == _progress.length - 1),
                ]),
              ),

              if (status == 'rejected') ...[
                const SizedBox(height: 14),
                _banner(
                  Icons.error_outline_rounded,
                  _emberPale,
                  _ember,
                  'Payment not found. Go to Accounts with your receipt.',
                ),
              ],
              if (status == 'cancelled' &&
                  o['cancel_reason'] != null &&
                  '${o['short_reason'] ?? ''}'.isEmpty) ...[
                const SizedBox(height: 14),
                _banner(Icons.cancel_outlined, _emberPale, _ember,
                    o['cancel_reason'] as String),
              ],

              _DocsCard(orderId: widget.orderId, orderNo: '${o['order_no'] ?? ''}'),
              _ReturnCard(order: o),

              if (payment != null) ...[
                const SizedBox(height: 20),
                _Pressable(
                  scale: 0.98,
                  onTap: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    backgroundColor: Colors.transparent,
    elevation: 0,
                    builder: (_) =>
                        _ReceiptSheet(order: o, payment: payment),
                  ),
                  child: Container(
                    height: 46,
                    width: double.infinity,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: _lime, width: 1.5),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.receipt_outlined,
                            size: 18, color: _onLime),
                        const SizedBox(width: 8),
                        Text('View receipt',
                            style: _txt(14.5,
                                weight: FontWeight.w600, color: _onLime)),
                      ],
                    ),
                  ),
                ),
              ],

              if (canCancel) ...[
                const SizedBox(height: 10),
                _Pressable(
                  scale: 0.98,
                  onTap: _cancel,
                  child: Container(
                    height: 46,
                    width: double.infinity,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _emberPale,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text('Cancel this order',
                        style: _txt(14.5,
                            weight: FontWeight.w600, color: _ember)),
                  ),
                ),
              ],
              if (askShop) ...[
                const SizedBox(height: 14),
                Center(
                  child: Text('Already approved. To cancel, call the shop.',
                      textAlign: TextAlign.center,
                      style: _txt(13, weight: FontWeight.w600, color: _mid)),
                ),
              ],
              SizedBox(height: mq.padding.bottom + 4),
            ],
          ),
        ),
      ),
    );
  }

  static num _num(Object? v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;

  /// How many of a line the customer ordered. The store giving less
  /// never changes it. An older shop only sends what is left and what
  /// was not given.
  static num _asked(Map<String, dynamic> i) => i['qty_ordered'] != null
      ? _num(i['qty_ordered'])
      : _num(i['quantity']) + _num(i['qty_not_given']);

  /// The order as made, what the store did not have, and the count.
  ({int ordered, int notGiven, num count}) _gap(
      Map<String, dynamic> o, List<Map<String, dynamic>> items) {
    final total = _num(o['total']).round();
    num count = 0;
    var gone = 0;
    for (final i in items) {
      count += _asked(i);
      gone += (_num(i['qty_not_given']) * _num(i['unit_price'])).round();
    }
    final notGiven = o['not_given_total'] != null ? _num(o['not_given_total']).round() : gone;
    final ordered = o['ordered_total'] != null ? _num(o['ordered_total']).round() : total + notGiven;
    return (ordered: ordered, notGiven: notGiven, count: _CartStore.q(count));
  }

  Widget _sumRow(String label, String value) => Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Row(children: [
          Text(label, style: _txt(12.5, color: _onLime.withOpacity(0.78))),
          const Spacer(),
          Text(value,
              style: _txt(13, weight: FontWeight.w700, color: _onLime)),
        ]),
      );

  /// The store did not have all of it: each item, how many were ordered
  /// and given, and the store's reason.
  Widget _shortBox(Map<String, dynamic> o, List<Map<String, dynamic>> items) {
    num n(Object? v) => v is num ? v : 0;
    String q(num v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';
    final cut = items.where((i) => n(i['qty_not_given']) > 0).toList();
    if (cut.isEmpty) return const SizedBox.shrink();
    final why = '${o['short_reason'] ?? ''}';
    final back = n(o['moneyBack']).toInt();
    final off = n(o['short_off_credit']).toInt();
    final none = o['status'] == 'cancelled';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _amberPale,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEBD6AC)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.info_rounded, size: 19, color: _amber),
          const SizedBox(width: 8),
          Expanded(
            child: Text(none ? 'The store did not have it' : 'The store did not have it all',
                style: _title(15)),
          ),
        ]),
        for (final i in cut) ...[
          const SizedBox(height: 8),
          Text('${i['product_name'] ?? ''}',
              style: _txt(13.5, weight: FontWeight.w600, color: _ink)),
          Text(
              'You ordered ${q(_asked(i))} · Given ${q(n(i['quantity']))} · '
              'Not given ${q(n(i['qty_not_given']))}',
              style: _txt(13, color: _inkSoft)),
        ],
        if (why.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text('Reason', style: _txt(12, color: _mid)),
          Text(why, style: _txt(14, weight: FontWeight.w700, color: _ink)),
        ],
        if (off > 0) ...[
          const SizedBox(height: 8),
          Text('${_ugx(off)} is taken off your credit.',
              style: _txt(13, color: _inkSoft)),
        ],
        if (back > 0) ...[
          const SizedBox(height: 8),
          Text('Accounts gives you back ${_ugx(back)}.',
              style: _txt(13, color: _inkSoft)),
        ],
      ]),
    );
  }

  /// One step of the five, with the rail running down to the next. Done
  /// steps carry the time they happened; the one in progress pulses.
  Widget _progressStep(Map<String, dynamic> step, {required bool last}) {
    final done = step['done'] == true;
    final at = step['at'] as String?;

    // The first step that is not done is the one being worked on now.
    final index = _progress.indexOf(step);
    final current = !done &&
        (index == 0 || _progress[index - 1]['done'] == true) &&
        (_order?['status'] != 'cancelled');

    final colour = done || current ? _lime : _hairline;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: done || current ? colour : _white,
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: done || current ? colour : _hairline, width: 2),
                ),
                child: done
                    ? const Icon(Icons.check_rounded, size: 11, color: _onLime)
                    : null,
              ),
              if (!last)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    color: done ? _lime : _hairline,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(step['label'] as String? ?? '',
                      style: _txt(14,
                          weight: done || current
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: done || current ? _ink : _light)),
                  const SizedBox(height: 2),
                  Text(
                    at != null
                        ? _when(at)
                        : current
                            ? 'In progress'
                            : done
                                ? 'Done'
                                : 'Waiting',
                    style: _txt(12,
                        color: current ? _brandDark : _light,
                        weight:
                            current ? FontWeight.w600 : FontWeight.w400),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _banner(IconData icon, Color bg, Color fg, String text) => Container(
        padding: const EdgeInsets.all(16),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 10),
            Expanded(
                child:
                    Text(text, style: _txt(13, color: _inkSoft, height: 1.45))),
          ],
        ),
      );
}

// ═══════════════════════════════════════════════════════════════
//  SHEET — THE RECEIPT
// ═══════════════════════════════════════════════════════════════

/// The digital receipt. Laid out like the paper one Accounts prints,
/// so the two can be put side by side without anyone having to work out
/// which number matches which.
class _ReceiptSheet extends StatelessWidget {
  const _ReceiptSheet({required this.order, required this.payment});

  final Map<String, dynamic> order;
  final Map<String, dynamic> payment;

  String get _method => switch (payment['method'] as String? ?? '') {
        'cash' => 'Cash',
        'mobile_money' => 'Mobile Money',
        'card' => 'Card',
        'credit' => 'On credit',
        _ => payment['method'] as String? ?? '',
      };

  /// Everything bought, one line for each item, then the total.
  List<Widget> _goods() {
    final items = ((order['items'] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .toList();
    if (items.isEmpty) return const [];
    int n(Object? v) => (v as num?)?.toInt() ?? 0;
    final sum = items.fold<int>(0, (a, i) => a + n(i['line_total']));
    final total = n(order['total']);
    return [
      const SizedBox(height: 4),
      const Divider(height: 1, thickness: 1, color: _hairline),
      const SizedBox(height: 14),
      Text('Items (${items.length})', style: _title(15)),
      const SizedBox(height: 10),
      for (final i in items)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${i['product_name'] ?? i['name'] ?? ''}',
                    style: _txt(13.5, weight: FontWeight.w700, color: _ink)),
                const SizedBox(height: 2),
                Text(
                    '${_CartStore.text(i['quantity'] as num? ?? 0)} ${i['unit'] ?? ''} × ${_ugx(n(i['unit_price']))}',
                    style: _txt(12.5, color: _mid)),
              ]),
            ),
            const SizedBox(width: 12),
            Text(_ugx(n(i['line_total'])),
                style: _txt(13.5, weight: FontWeight.w700, color: _ink)),
          ]),
        ),
      const Divider(height: 1, thickness: 1, color: _hairline),
      const SizedBox(height: 12),
      if (total != sum)
        _row(total < sum ? 'Discount' : 'Delivery and other',
            '${total < sum ? '− ' : ''}${_ugx((total - sum).abs())}'),
      Row(children: [
        Expanded(child: Text('Total', style: _title(16))),
        Text(_ugx(total), style: _title(17, weight: FontWeight.w800)),
      ]),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);

    return _Sheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('AL HADEED ',
                          style: _title(16, weight: FontWeight.w800)),
                      Text('HARDWARE',
                          style: _title(16,
                              weight: FontWeight.w800, color: _brand)),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text('Kampala, Uganda', style: _txt(12, color: _mid)),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: _greenPale,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('RECEIPT ${payment['receipt_no'] ?? ''}',
                    style: _txt(13.5,
                        weight: FontWeight.w800, color: _green)),
              ),
            ),
            const SizedBox(height: 20),
            _row('Order', '#${order['order_no'] ?? ''}'),
            _row('Paid', _ugx((payment['amount_paid'] as num?)?.toInt() ?? 0)),
            _row('Method', _method),
            if ((payment['transaction_ref'] as String?)?.isNotEmpty == true)
              _row('Code', payment['transaction_ref'] as String),
            _row('Received by', payment['cashier_name'] as String? ?? ''),
            _row('When', _when(payment['created_at'] as String?)),
            ..._goods(),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _tile,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.verified_outlined,
                      size: 17, color: _green),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Keep this receipt.',
                      style: _txt(12.5, color: _mid, height: 1.45),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _Pressable(
              scale: 0.98,
              onTap: () => _Shut(context).pop(),
              child: Container(
                height: 46,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: _liquid(tint: _lime, radius: 14),
                child: Text('Done',
                    style: _txt(14.5, weight: FontWeight.w600, color: _onLime)),
              ),
            ),
            SizedBox(height: mq.padding.bottom + 4),
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(k, style: _txt(13.5, color: _mid))),
            const SizedBox(width: 12),
            Expanded(
              child: Text(v,
                  textAlign: TextAlign.right,
                  style: _txt(13.5, weight: FontWeight.w600, color: _ink)),
            ),
          ],
        ),
      );
}

// ═══════════════════════════════════════════════════════════════
//  SHEET — ARE YOU SURE
// ═══════════════════════════════════════════════════════════════

/// One sheet for every "are you sure", so a destructive answer always
/// looks and reads the same way. Pops `true` when confirmed.
class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({
    required this.icon,
    required this.title,
    required this.line,
    required this.confirm,
  });

  final IconData icon;
  final String title;
  final String line;
  final String confirm;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);

    return _Sheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                  color: _emberPale, shape: BoxShape.circle),
              child: Icon(icon, size: 26, color: _ember),
            ),
            const SizedBox(height: 14),
            Text(title, style: _title(20)),
            const SizedBox(height: 6),
            Text(line, style: _txt(13.5, color: _mid, height: 1.5)),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _Pressable(
                    scale: 0.98,
                    onTap: () => _Shut(context).pop(false),
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _tile,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text('Keep it',
                          style: _txt(14.5,
                              weight: FontWeight.w600, color: _inkSoft)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Pressable(
                    scale: 0.98,
                    onTap: () => _Shut(context).pop(true),
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: _liquid(tint: _ember, radius: 14),
                      child: Text(confirm,
                          style: _txt(14.5,
                              weight: FontWeight.w600, color: _white)),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: mq.padding.bottom + 4),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  DOCUMENTS — order summary, receipts and the loan statement, as PDF
// ═══════════════════════════════════════════════════════════════

/// "Previous statements": pick the days. Pops the range.
class _PeriodSheet extends StatelessWidget {
  const _PeriodSheet();

  Future<void> _calendar(BuildContext context) async {
    final now = DateTime.now();
    final nav = _Shut(context);
    final r = await _pickDays(
      context,
      first: DateTime(now.year - 3),
      last: now,
      title: 'Choose the days',
    );
    if (r != null) nav.pop(r);
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yest = today.subtract(const Duration(days: 1));
    final choices = <(IconData, String, DateTimeRange)>[
      (Icons.today_rounded, 'Yesterday', DateTimeRange(start: yest, end: yest)),
      (Icons.date_range_rounded, 'Last 7 days',
          DateTimeRange(start: today.subtract(const Duration(days: 6)), end: today)),
      (Icons.calendar_view_month_rounded, 'This month',
          DateTimeRange(start: DateTime(now.year, now.month, 1), end: today)),
      (Icons.history_rounded, 'Last month',
          DateTimeRange(
              start: DateTime(now.year, now.month - 1, 1),
              end: DateTime(now.year, now.month, 0))),
    ];
    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 4, 20, MediaQuery.paddingOf(context).bottom + 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Previous statements', style: _title(22)),
            const SizedBox(height: 4),
            Text('Which days?', style: _txt(14, color: _mid)),
            const SizedBox(height: 16),
            for (final (icon, label, range) in choices)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _Pressable(
                  scale: 0.98,
                  onTap: () => _Shut(context).pop(range),
                  child: Container(
                    height: 58,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: _tile,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                            color: _brandPale,
                            borderRadius: BorderRadius.circular(10)),
                        child: Icon(icon, size: 19, color: _brand),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Text(label,
                              style: _txt(16,
                                  weight: FontWeight.w700, color: _ink))),
                      const Icon(Icons.chevron_right_rounded,
                          size: 22, color: _light),
                    ]),
                  ),
                ),
              ),
            const SizedBox(height: 6),
            _Pressable(
              scale: 0.98,
              onTap: () => _calendar(context),
              child: Container(
                height: 54,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _lime,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.calendar_month_rounded,
                      size: 20, color: _onLime),
                  const SizedBox(width: 8),
                  Text('Pick days on the calendar',
                      style: _txt(15.5,
                          weight: FontWeight.w800, color: _onLime)),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens a PDF from the shop. A phone's in-app browser cannot draw a
/// PDF and shows a white page, so on a phone the file is handed to the
/// phone itself: it downloads and opens in the PDF viewer.
Future<void> _openPdf(String url) async {
  if (kIsWeb) {
    await launchURL(url);
    return;
  }
  final u = Uri.parse(url.contains('download=') ? url : '$url&download=1');
  try {
    if (await launchUrl(u, mode: LaunchMode.externalApplication)) return;
  } catch (_) {}
  await launchURL(u.toString());
}

/// Asks the shop for a link to one of the customer's own documents and
/// opens it. The phone's browser shows the PDF, with Download, Share and
/// Print. The link works for ten minutes only.
Future<void> _openDoc(BuildContext context, String type, String id,
    {bool download = false}) async {
  try {
    final r = await _apiGet(
        '/api/docs/link?type=$type&id=${Uri.encodeQueryComponent(id)}');
    final url = '${r['url']}';
    await _openPdf(download ? '$url&download=1' : url);
  } on _ApiError catch (e) {
    if (context.mounted) _toast(context, e.message, bad: true);
  }
}

Widget _docButton(IconData icon, String label, String note, VoidCallback onTap,
        {VoidCallback? onPrint}) =>
    _Pressable(
      scale: 0.98,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _hairline),
        ),
        child: Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: _brandPale, borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 19, color: _brand),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label,
                  style: _txt(13.5, weight: FontWeight.w700, color: _ink)),
              const SizedBox(height: 2),
              Text(note, style: _txt(12, color: _mid)),
            ]),
          ),
          if (onPrint != null)
            IconButton(
              tooltip: 'Print',
              onPressed: onPrint,
              icon: const Icon(Icons.print_outlined, size: 20, color: _inkSoft),
            ),
          const Icon(Icons.download_rounded, size: 20, color: _brand),
          const SizedBox(width: 4),
        ]),
      ),
    );

/// The order's documents: the summary, a receipt for every payment the
/// shop recorded, and the loan statement when there is a loan.

/// The shop's return rules, in a few plain words.
const List<String> _returnRules = [
  'Bring goods back within 7 days.',
  'Not used, not broken by you.',
  'Show your order number.',
  'The money comes off your credit.',
];

Widget _rulesBox() => Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: _tile, borderRadius: BorderRadius.circular(18)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Return policy', style: _title(16)),
        const SizedBox(height: 8),
        for (final t in _returnRules)
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.check_circle_rounded, size: 18, color: _green),
              const SizedBox(width: 8),
              Expanded(child: Text(t, style: _txt(14.5, color: _ink))),
            ]),
          ),
      ]),
    );

/// Return goods from this order: within 7 days, only what was given out.
class _ReturnCard extends StatefulWidget {
  const _ReturnCard({required this.order});
  final Map<String, dynamic> order;

  @override
  State<_ReturnCard> createState() => _ReturnCardState();
}

class _ReturnCardState extends State<_ReturnCard> {
  List<Map<String, dynamic>> _mine = const [];

  int get _id => (widget.order['id'] as num?)?.toInt() ?? 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/me/returns');
      if (!mounted) return;
      setState(() => _mine = [
            for (final x in (r['returns'] as List? ?? const []))
              if (((x as Map)['orderId'] as num?)?.toInt() == _id) x.cast<String, dynamic>(),
          ]);
    } on _ApiError {
      // An older website: no returns yet.
    }
  }

  /// Within 7 days and not cancelled: the button shows.
  bool get _inTime {
    if ('${widget.order['status'] ?? ''}'.contains('cancel')) return false;
    final made = DateTime.tryParse('${widget.order['created_at'] ?? ''}'.replaceFirst(' ', 'T'));
    return made != null && DateTime.now().difference(made).inDays < 7;
  }

  /// Only goods already given out can go back.
  bool get _hasGoods => (widget.order['items'] as List? ?? const [])
      .any((i) => (((i as Map)['qty_released'] as num?) ?? 0) > 0);

  Future<void> _ask() async {
    // The sheet always opens: it shows every item, and says plainly which
    // ones have not been taken from the store yet.
    final sent = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
    elevation: 0,
      builder: (_) => _ReturnAskSheet(order: widget.order),
    );
    if (sent == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_mine.isEmpty && !_inTime) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final r in _mine)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: r['status'] == 'refused' ? _emberPale : r['status'] == 'refunded' ? _greenPale : _amberPale,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(children: [
              const Icon(Icons.assignment_return_rounded, size: 24, color: _ink),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Return: ${r['statusLabel']}',
                      style: _txt(15, weight: FontWeight.w800, color: _ink)),
                  if (r['amount'] != null)
                    Text(_ugx((r['amount'] as num).toInt()), style: _txt(14, color: _inkSoft)),
                  if ('${r['reply'] ?? ''}'.isNotEmpty)
                    Text('${r['reply']}', style: _txt(14, color: _ember)),
                ]),
              ),
            ]),
          ),
        if (_inTime)
          _Pressable(
            scale: 0.97,
            onTap: _ask,
            child: Container(
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _lime, width: 1.8),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.assignment_return_rounded, size: 24, color: _brand),
                const SizedBox(width: 8),
                Text('Return goods', style: _txt(16.5, weight: FontWeight.w800, color: _ink)),
              ]),
            ),
          ),
      ]),
    );
  }
}

/// Why goods come back: a big tile for each, so nobody has to type.
const List<(IconData, String)> _returnWhy = [
  (Icons.heart_broken_rounded, 'Broken'),
  (Icons.swap_horiz_rounded, 'Wrong item'),
  (Icons.exposure_plus_1_rounded, 'Too many'),
  (Icons.thumb_down_alt_rounded, 'Not good'),
  (Icons.straighten_rounded, 'Wrong size'),
  (Icons.edit_rounded, 'Other'),
];

/// Pick what goes back, then why. Two steps, few words.
class _ReturnAskSheet extends StatefulWidget {
  const _ReturnAskSheet({required this.order});
  final Map<String, dynamic> order;

  @override
  State<_ReturnAskSheet> createState() => _ReturnAskSheetState();
}

class _ReturnAskSheetState extends State<_ReturnAskSheet> {
  final Map<int, double> _qty = {};
  final _other = TextEditingController();
  String? _why;
  bool _busy = false;
  String? _error;

  List<Map<String, dynamic>> get _items => [
        for (final i in (widget.order['items'] as List? ?? const []))
          (i as Map).cast<String, dynamic>(),
      ];

  int _idOf(Map<String, dynamic> i) => (i['id'] as num).toInt();
  double _maxOf(Map<String, dynamic> i) => ((i['qty_released'] as num?) ?? 0).toDouble();

  /// Items the customer has taken from the store: only these can go back.
  List<Map<String, dynamic>> get _taken => _items.where((i) => _maxOf(i) > 0).toList();

  bool get _all => _taken.isNotEmpty && _taken.every((i) => (_qty[_idOf(i)] ?? 0) >= _maxOf(i));

  String get _reason => _why == 'Other' ? _other.text.trim() : (_why ?? '');

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  void _set(Map<String, dynamic> i, double v) {
    HapticFeedback.selectionClick();
    setState(() => _qty[_idOf(i)] = v.clamp(0, _maxOf(i)).toDouble());
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _apiPost('/api/me/returns', {
        'orderId': widget.order['id'],
        'lines': {for (final e in _qty.entries) if (e.value > 0) '${e.key}': e.value},
        'reason': _reason,
      });
      HapticFeedback.mediumImpact();
      if (mounted) {
        _Shut(context).pop(true);
        _toast(context, 'Sent. Bring the goods to the store.');
      }
    } on _ApiError catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    }
  }

  Widget _round(IconData icon, VoidCallback? onTap, {bool fill = false}) => _Pressable(
        scale: 0.86,
        onTap: onTap,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: onTap == null ? _tile : fill ? _lime : _white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: onTap == null ? _tile : const Color(0xFFC9D3CB), width: 1.2),
          ),
          child: Icon(icon, size: 26, color: onTap == null ? _light : fill ? _onLime : _ink),
        ),
      );

  Widget _stepTitle(String n, String t) => Row(children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: _lime, shape: BoxShape.circle),
          child: Text(n, style: _txt(13, weight: FontWeight.w800, color: _onLime)),
        ),
        const SizedBox(width: 10),
        Text(t, style: _title(18)),
      ]);

  @override
  Widget build(BuildContext context) {
    final any = _qty.values.any((v) => v > 0);
    final ok = any && _reason.length >= 3 && !_busy;
    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.paddingOf(context).bottom + 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text('Return goods', style: _title(23))),
            GestureDetector(
              onTap: () => _Shut(context).pop(),
              child: const Icon(Icons.close_rounded, size: 28, color: _mid),
            ),
          ]),
          const SizedBox(height: 4),
          Text('Within 7 days. Bring them to the store.', style: _txt(14, color: _mid)),
          const SizedBox(height: 18),

          // Nothing taken from the store yet: say so first, in plain words.
          if (_taken.isEmpty) ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: _amberPale, borderRadius: BorderRadius.circular(18)),
              child: Row(children: [
                const Icon(Icons.storefront_rounded, size: 26, color: _amber),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Get the goods from the store first.',
                      style: _txt(14.5, weight: FontWeight.w700, color: _amber, height: 1.4)),
                ),
              ]),
            ),
            const SizedBox(height: 16),
          ],

          // 1. What
          Row(children: [
            Expanded(child: _stepTitle('1', 'What?')),
            if (_taken.isNotEmpty)
              _Pressable(
                scale: 0.94,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    final all = !_all;
                    for (final i in _taken) {
                      _qty[_idOf(i)] = all ? _maxOf(i) : 0;
                    }
                  });
                },
                child: _Chip(_all ? 'Clear' : 'Return all',
                    bg: _all ? _tile : _onLime, fg: _all ? _ink : _white),
              ),
          ]),
          const SizedBox(height: 8),
          for (final i in _items)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
              decoration: BoxDecoration(
                color: (_qty[_idOf(i)] ?? 0) > 0 ? _greenPale : _tile,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${i['product_name']}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _txt(15, weight: FontWeight.w700, color: _maxOf(i) > 0 ? _ink : _mid)),
                    if (_maxOf(i) <= 0)
                      Text('Not taken yet', style: _txt(12.5, weight: FontWeight.w700, color: _amber)),
                  ]),
                ),
                _round(Icons.remove_rounded,
                    (_qty[_idOf(i)] ?? 0) > 0 ? () => _set(i, (_qty[_idOf(i)] ?? 0) - 1) : null),
                SizedBox(
                  width: 46,
                  child: Text('${(_qty[_idOf(i)] ?? 0).toInt()}',
                      textAlign: TextAlign.center, style: _title(21)),
                ),
                _round(Icons.add_rounded,
                    (_qty[_idOf(i)] ?? 0) < _maxOf(i) ? () => _set(i, (_qty[_idOf(i)] ?? 0) + 1) : null,
                    fill: true),
              ]),
            ),
          const SizedBox(height: 14),

          // 2. Why
          _stepTitle('2', 'Why?'),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 1.15,
            children: [
              for (final (icon, label) in _returnWhy)
                _Pressable(
                  scale: 0.95,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _why = label);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    curve: Curves.easeOut,
                    decoration: BoxDecoration(
                      color: _why == label ? _lime : _white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                          color: _why == label ? _onLime : const Color(0xFFC9D3CB),
                          width: _why == label ? 2 : 1.2),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(icon, size: 28, color: _why == label ? _onLime : _brand),
                      const SizedBox(height: 6),
                      Text(label,
                          textAlign: TextAlign.center,
                          style: _txt(13.5, weight: FontWeight.w800, color: _ink)),
                    ]),
                  ),
                ),
            ],
          ),
          if (_why == 'Other') ...[
            const SizedBox(height: 10),
            _Field(controller: _other, hint: 'Say why', onChanged: (_) => setState(() {})),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: _txt(14, color: _ember)),
          ],
          const SizedBox(height: 18),
          _Pressable(
            scale: 0.98,
            onTap: ok ? _send : null,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 160),
              opacity: ok || _busy ? 1 : 0.45,
              child: Container(
                height: 58,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: _lime, borderRadius: BorderRadius.circular(14)),
                child: _busy
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.6, color: _onLime))
                    : Text('Send', style: _txt(17, weight: FontWeight.w800, color: _onLime)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _DocsCard extends StatefulWidget {
  const _DocsCard({required this.orderId, required this.orderNo});
  final int orderId;
  final String orderNo;

  @override
  State<_DocsCard> createState() => _DocsCardState();
}

class _DocsCardState extends State<_DocsCard> {
  Map<String, dynamic>? _d;

  @override
  void initState() {
    super.initState();
    _apiGet('/api/orders/${widget.orderId}/documents').then((r) {
      if (mounted) setState(() => _d = r);
    }).catchError((_) {});
  }

  String _method(Object? m) => switch ('${m ?? ''}') {
        'cash' => 'Cash',
        'mobile_money' => 'Mobile Money',
        'bank' => 'Bank',
        'card' => 'Card',
        'cheque' => 'Cheque',
        final o => o,
      };

  @override
  Widget build(BuildContext context) {
    final d = _d;
    if (d == null) return const SizedBox.shrink();
    final receipts = ((d['receipts'] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .toList();
    final id = '${widget.orderId}';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const SizedBox(height: 22),
      Text('Documents (PDF)', style: _title(16)),
      const SizedBox(height: 10),
      _docButton(Icons.description_outlined, 'Order summary',
          'Items, prices, total and status', () => _openDoc(context, 'order', id, download: true),
          onPrint: () => _openDoc(context, 'order', id)),
      if (receipts.isEmpty)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: _tile, borderRadius: BorderRadius.circular(14)),
          child: Text(
              'No payment yet.',
              style: _txt(12, color: _mid)),
        )
      else
        for (final r in receipts)
          _docButton(
              Icons.receipt_long_outlined,
              'Payment receipt ${r['receiptNo']}',
              '${_ugx((r['amount'] as num?)?.toInt() ?? 0)} · ${_method(r['method'])} · ${_when('${r['date']}')}',
              () => _openDoc(context, 'receipt', '${r['receiptNo']}', download: true),
              onPrint: () => _openDoc(context, 'receipt', '${r['receiptNo']}')),
      if (d['statement'] != null)
        _docButton(Icons.account_balance_wallet_outlined, 'Account statement',
            'Your credit',
            () => _openDoc(context, 'statement', '${d['statement']}', download: true),
            onPrint: () => _openDoc(context, 'statement', '${d['statement']}')),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════════
//  CALENDAR — pick one day, or from one day to another.
//  The same look as the panel: Monday first, Sundays red, today
//  ringed, the chosen day green. Tap the title for months, again
//  for years. Swipe left or right to change the month.
// ═══════════════════════════════════════════════════════════════

const List<String> _calMonths = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const List<String> _calMonthsLong = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];
const List<String> _calDays = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
const List<String> _calWeek = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

DateTime _calDay(DateTime t) => DateTime(t.year, t.month, t.day);

String _calSay(DateTime d) =>
    '${_calWeek[d.weekday - 1]}, ${d.day} ${_calMonths[d.month - 1]} ${d.year}';

/// One day. Gives null if the sheet is closed without a pick.
Future<DateTime?> _pickDay(
  BuildContext context, {
  DateTime? initial,
  DateTime? first,
  DateTime? last,
  String title = 'Pick a day',
}) =>
    showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => _Calendar(
        title: title,
        range: false,
        initial: initial,
        first: first ?? DateTime(2020),
        last: last ?? DateTime.now(),
      ),
    );

/// From one day to another. Gives null if closed without a pick.
Future<DateTimeRange?> _pickDays(
  BuildContext context, {
  DateTimeRange? initial,
  DateTime? first,
  DateTime? last,
  String title = 'Pick the days',
}) =>
    showModalBottomSheet<DateTimeRange>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => _Calendar(
        title: title,
        range: true,
        initial: initial?.start,
        initialEnd: initial?.end,
        first: first ?? DateTime(2020),
        last: last ?? DateTime.now(),
      ),
    );

class _Calendar extends StatefulWidget {
  const _Calendar({
    required this.title,
    required this.range,
    required this.first,
    required this.last,
    this.initial,
    this.initialEnd,
  });

  final String title;
  final bool range;
  final DateTime first;
  final DateTime last;
  final DateTime? initial;
  final DateTime? initialEnd;

  @override
  State<_Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<_Calendar> {
  late final DateTime _first = _calDay(widget.first);
  late final DateTime _last = _calDay(widget.last);
  final DateTime _today = _calDay(DateTime.now());
  DateTime? _a;
  DateTime? _b;
  late DateTime _month;
  int _view = 0; // 0 days, 1 months, 2 years
  int _dir = 1;

  @override
  void initState() {
    super.initState();
    _a = widget.initial == null ? null : _calDay(widget.initial!);
    _b = widget.initialEnd == null ? null : _calDay(widget.initialEnd!);
    if (_a != null && _b == _a) _b = null;
    final DateTime start =
        _a ?? (_today.isAfter(_last) ? _last : (_today.isBefore(_first) ? _first : _today));
    _month = DateTime(start.year, start.month);
  }

  bool _ok(DateTime d) => !d.isBefore(_first) && !d.isAfter(_last);

  int get _yearsFrom => _month.year - (_month.year % 12);

  bool get _canBack {
    if (_view == 0) {
      return DateTime(_month.year, _month.month)
          .isAfter(DateTime(_first.year, _first.month));
    }
    if (_view == 1) return _month.year > _first.year;
    return _yearsFrom > _first.year;
  }

  bool get _canNext {
    if (_view == 0) {
      return DateTime(_month.year, _month.month + 1)
          .isBefore(DateTime(_last.year, _last.month + 1));
    }
    if (_view == 1) return _month.year < _last.year;
    return _yearsFrom + 11 < _last.year;
  }

  void _move(int step) {
    HapticFeedback.selectionClick();
    setState(() {
      _dir = step;
      if (_view == 0) {
        _month = DateTime(_month.year, _month.month + step);
      } else if (_view == 1) {
        _month = DateTime(_month.year + step, _month.month);
      } else {
        _month = DateTime(_month.year + 12 * step, _month.month);
      }
    });
  }

  void _tap(DateTime d) {
    HapticFeedback.selectionClick();
    if (!widget.range) {
      _Shut(context).pop(d);
      return;
    }
    setState(() {
      if (_a == null || _b != null || d.isBefore(_a!)) {
        _a = d;
        _b = null;
      } else if (d != _a) {
        _b = d;
      }
    });
  }

  void _quick(DateTime a, [DateTime? b]) {
    if (a.isBefore(_first)) a = _first;
    if (b != null && b.isAfter(_last)) b = _last;
    if (!widget.range) {
      _Shut(context).pop(a);
    } else {
      _Shut(context).pop(DateTimeRange(start: a, end: b ?? a));
    }
  }

  void _done() {
    if (_a == null) return;
    _Shut(context).pop(DateTimeRange(start: _a!, end: _b ?? _a!));
  }

  String get _hint {
    if (!widget.range) {
      return _a == null ? 'Tap a day.' : 'Now: ${_calSay(_a!)}';
    }
    if (_a == null) return 'Tap the first day, then the last day.';
    if (_b == null) return 'From ${_calSay(_a!)}. Now tap the last day.';
    return '${_calSay(_a!)}  →  ${_calSay(_b!)}';
  }

  Widget _arrow(IconData icon, VoidCallback? onTap) => _Pressable(
        scale: 0.9,
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: _tile,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon,
              size: 26, color: onTap == null ? _light.withOpacity(0.35) : _ink),
        ),
      );

  Widget _cell(DateTime d, int col) {
    final inMonth = d.month == _month.month;
    final ok = _ok(d);
    final picked = d == _a || d == _b;
    final isToday = d == _today;
    final band = widget.range &&
        _a != null &&
        _b != null &&
        !d.isBefore(_a!) &&
        !d.isAfter(_b!);
    final Color fg = !ok
        ? _light.withOpacity(0.3)
        : picked
            ? _onLime
            : !inMonth
                ? _light.withOpacity(0.6)
                : col == 6
                    ? _ember
                    : _ink;
    return Semantics(
      button: true,
      selected: picked,
      label: _calSay(d),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: ok ? () => _tap(d) : null,
        child: SizedBox(
          height: 46,
          child: Stack(alignment: Alignment.center, children: [
            if (band)
              Positioned(
                left: 0,
                right: 0,
                top: 4,
                bottom: 4,
                child: Row(children: [
                  Expanded(
                      child: ColoredBox(
                          color: d == _a ? Colors.transparent : _brandPale)),
                  Expanded(
                      child: ColoredBox(
                          color: d == _b ? Colors.transparent : _brandPale)),
                ]),
              ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              curve: Curves.easeOut,
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: picked ? _lime : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                border: isToday && !picked
                    ? Border.all(color: _lime, width: 1.6)
                    : null,
              ),
              child: Text(
                '${d.day}',
                style: _txt(15.5,
                    weight: picked || isToday ? FontWeight.w700 : FontWeight.w500,
                    color: fg),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _days() {
    final lead = DateTime(_month.year, _month.month, 1).weekday - 1;
    final cells = [
      for (var i = 0; i < 42; i++)
        DateTime(_month.year, _month.month, 1 - lead + i),
    ];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Row(children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Center(
              child: Text(_calDays[i],
                  style: _txt(12.5,
                      weight: FontWeight.w600,
                      color: i == 6 ? _ember : _mid)),
            ),
          ),
      ]),
      const SizedBox(height: 4),
      for (var r = 0; r < 6; r++)
        Row(children: [
          for (var c = 0; c < 7; c++)
            Expanded(child: _cell(cells[r * 7 + c], c)),
        ]),
    ]);
  }

  Widget _box(String label,
          {required bool picked,
          required bool now,
          required bool ok,
          required VoidCallback onTap}) =>
      Padding(
        padding: const EdgeInsets.all(4),
        child: _Pressable(
          scale: 0.96,
          onTap: ok ? onTap : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: picked ? _lime : _tile,
              borderRadius: BorderRadius.circular(14),
              border: now && !picked
                  ? Border.all(color: _lime, width: 1.6)
                  : null,
            ),
            child: Text(label,
                style: _txt(15.5,
                    weight: FontWeight.w600,
                    color: !ok
                        ? _light.withOpacity(0.4)
                        : picked
                            ? _onLime
                            : _ink)),
          ),
        ),
      );

  Widget _months() => Column(mainAxisSize: MainAxisSize.min, children: [
        for (var r = 0; r < 4; r++)
          Row(children: [
            for (var c = 0; c < 3; c++)
              Expanded(
                child: _box(
                  _calMonths[r * 3 + c],
                  picked: _a != null &&
                      _a!.year == _month.year &&
                      _a!.month == r * 3 + c + 1,
                  now: _today.year == _month.year &&
                      _today.month == r * 3 + c + 1,
                  ok: !DateTime(_month.year, r * 3 + c + 2, 0)
                          .isBefore(_first) &&
                      !DateTime(_month.year, r * 3 + c + 1).isAfter(_last),
                  onTap: () => setState(() {
                    _dir = 1;
                    _month = DateTime(_month.year, r * 3 + c + 1);
                    _view = 0;
                  }),
                ),
              ),
          ]),
      ]);

  Widget _years() {
    final from = _yearsFrom;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      for (var r = 0; r < 4; r++)
        Row(children: [
          for (var c = 0; c < 3; c++)
            Expanded(
              child: _box(
                '${from + r * 3 + c}',
                picked: _a != null && _a!.year == from + r * 3 + c,
                now: _today.year == from + r * 3 + c,
                ok: from + r * 3 + c >= _first.year &&
                    from + r * 3 + c <= _last.year,
                onTap: () => setState(() {
                  _dir = 1;
                  _month = DateTime(from + r * 3 + c, _month.month);
                  _view = 1;
                }),
              ),
            ),
        ]),
    ]);
  }

  Widget _chip(String label, VoidCallback onTap) => _Pressable(
        scale: 0.95,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: _brandPale,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(label,
              style: _txt(14, weight: FontWeight.w600, color: _brand)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final head = _view == 0
        ? '${_calMonthsLong[_month.month - 1]} ${_month.year}'
        : _view == 1
            ? '${_month.year}'
            : '$_yearsFrom – ${_yearsFrom + 11}';
    final yest = _today.subtract(const Duration(days: 1));
    final chips = <Widget>[
      if (_ok(_today))
        _chip('Today', () => _quick(_today)),
      if (!widget.range && _ok(yest))
        _chip('Yesterday', () => _quick(yest)),
      if (!widget.range && _ok(DateTime(_today.year, _today.month, 1)))
        _chip('1st of month',
            () => _quick(DateTime(_today.year, _today.month, 1))),
      if (widget.range)
        _chip('Last 7 days',
            () => _quick(_today.subtract(const Duration(days: 6)), _today)),
      if (widget.range)
        _chip('This month',
            () => _quick(DateTime(_today.year, _today.month, 1), _today)),
    ];
    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 2, 16, MediaQuery.paddingOf(context).bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(widget.title, style: _title(22)),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(_hint, style: _txt(14, color: _mid)),
            ),
            const SizedBox(height: 14),
            Row(children: [
              _arrow(Icons.chevron_left_rounded,
                  _canBack ? () => _move(-1) : null),
              Expanded(
                child: Center(
                  child: _Pressable(
                    scale: 0.96,
                    onTap: () => setState(() => _view = (_view + 1) % 3),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 9),
                      decoration: BoxDecoration(
                        color: _tile,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(head,
                            style: _txt(16,
                                weight: FontWeight.w700, color: _ink)),
                        const SizedBox(width: 4),
                        Icon(
                            _view == 2
                                ? Icons.expand_less_rounded
                                : Icons.expand_more_rounded,
                            size: 20,
                            color: _mid),
                      ]),
                    ),
                  ),
                ),
              ),
              _arrow(Icons.chevron_right_rounded,
                  _canNext ? () => _move(1) : null),
            ]),
            const SizedBox(height: 12),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragEnd: (e) {
                final v = e.primaryVelocity ?? 0;
                if (v < -200 && _canNext) {
                  _move(1);
                } else if (v > 200 && _canBack) {
                  _move(-1);
                }
              },
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeOut,
                layoutBuilder: (cur, prev) => Stack(
                  alignment: Alignment.topCenter,
                  children: [...prev, if (cur != null) cur],
                ),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                            begin: Offset(0.05 * _dir, 0), end: Offset.zero)
                        .animate(anim),
                    child: child,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey('$_view-${_month.year}-${_month.month}'),
                  child: _view == 0
                      ? _days()
                      : _view == 1
                          ? _months()
                          : _years(),
                ),
              ),
            ),
            if (chips.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(height: 1, color: _hairline),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: chips),
            ],
            if (widget.range) ...[
              const SizedBox(height: 14),
              _Pressable(
                scale: 0.98,
                onTap: _a == null ? null : _done,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  height: 54,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _a == null ? _tile : _lime,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _a == null ? 'Pick the days' : 'Show these days',
                    style: _txt(15.5,
                        weight: FontWeight.w800,
                        color: _a == null ? _light : _onLime),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Who ordered on the customer's account: "Moses · 0772 123 456", or
/// nothing when the customer did it.
String _orderedBy(Map o) {
  final by = o['placed_by'];
  if (by is! Map) return '';
  final p = '${by['phone'] ?? ''}';
  final local = p.startsWith('+256') ? '0${p.substring(4)}' : p;
  return [by['name'], local].where((x) => '${x ?? ''}'.isNotEmpty).join(' · ');
}
