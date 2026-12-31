// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

// ╔═══════════════════════════════════════════════════════════════╗
// ║  NAME THIS CUSTOM WIDGET:   AlHadeedManager                   ║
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
//     AlHadeedManager
//
// Spelling and capitals both matter. Then switch on "Width and Height
// (required)" — this widget already accepts them — and Save.
//
// The desks on a phone — cashier, accounts, store, manager.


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

// ═══════════════════════════════════════════════════════════════
//  WHERE THE API LIVES
//
//  The one line to change when you deploy. Must match the value in
//  al_hadeed_shop.dart, al_hadeed_cart.dart,
//  al_hadeed_orders.dart and al_hadeed_company.dart.
//
//  On a real phone `localhost` means the phone itself, so while testing
//  use the computer's LAN address: http://192.168.1.14:4000
// ═══════════════════════════════════════════════════════════════
const String _apiBase = 'https://admin.alhadeed-ug.com';

// Everything from here down to the screen itself is repeated, identically,
// in all five screen files. That is deliberate: FlutterFlow generates
// `custom_code/widgets/index.dart` as a list of
// `export 'al_hadeed_manager.dart' show AlHadeedManager;` lines, so a widget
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
    (Icons.photo_camera_rounded, 'Photo, then Issued', 'Choose what goes. Take a photo of the goods on the truck. Add a note if something is wrong.'),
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

/// A pop-up is still on the screen for a moment while it closes: its
/// text box goes only after that, or the whole screen breaks.
void _later(TextEditingController box) => Future<void>.delayed(
    const Duration(milliseconds: 600), box.dispose);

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
//  THE MANAGER SIDE
// ═══════════════════════════════════════════════════════════════

/// Where a manager's phone number lands after signing in.
///
/// The manager does not shop, so none of the customer chrome belongs
/// here — no cart, no bottom bar. One scrolling overview of the whole
/// shop, and the two things a manager actually has to *do* from a
/// phone: look into a stage that is backing up, and decide a refund.
class AlHadeedManager extends StatefulWidget {
  const AlHadeedManager({super.key, this.width, this.height});

  /// FlutterFlow fills these in from the canvas when "Width and Height"
  /// is switched on. They are not something to wire up, but the
  /// constructor has to accept them or saving fails with:
  /// Parameter "width" not found.
  final double? width;
  final double? height;

  @override
  State<AlHadeedManager> createState() => _AlHadeedManagerState();
}

class _AlHadeedManagerState extends State<AlHadeedManager> with _Live<AlHadeedManager> {
  // New orders and money: the numbers change with no spinner.
  @override
  void onPulse() => _load(quiet: true);

  Map<String, dynamic>? _data;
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
    await _load();
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final r = await _apiGet('/api/manager/dashboard');
      if (!mounted) return;
      setState(() {
        _data = r;
        _loading = false;
      });
      // The latest orders: nice to have, so a failure here is quiet.
      _apiGet('/api/orders?limit=5').then((o) {
        if (!mounted) return;
        setState(() => _latest = ((o['orders'] as List?) ?? const [])
            .map((x) => (x as Map).cast<String, dynamic>())
            .take(5)
            .toList());
      }).catchError((_) {});
    } on _ApiError catch (e) {
      if (!mounted) return;
      if (e.unauthorised) {
        await _Session().signOut();
        if (!mounted) return;
        Navigator.of(context).pushReplacement(PageRouteBuilder(
          pageBuilder: (_, __, ___) => const AlHadeedShop(),
          transitionDuration: Duration.zero,
        ));
        return;
      }
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _openStage(String stage, String label) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
    elevation: 0,
        builder: (_) => _StageSheet(stage: stage, label: label),
      );

  Future<void> _openRefund(Map<String, dynamic> refund) =>
      showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
    elevation: 0,
        builder: (_) => _RefundSheet(refund: refund),
      ).then((decided) {
        if (decided == true) _load();
      });

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    _ui = (mq.size.width / 390).clamp(0.86, 1.08);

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
                  title: 'Home',
                  guide: 'manager',
                  subtitle: 'Manager · ${_Session().fullName}',
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _Pressable(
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
                    ],
                  ),
                ),
                Expanded(child: _body(mq)),
              ],
            ),
          ),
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
          _Skeleton(mq.size.width - 28, 96, radius: 18),
          const SizedBox(height: 12),
          _Skeleton(mq.size.width - 28, 78, radius: 16),
          const SizedBox(height: 12),
          _Skeleton(mq.size.width - 28, 170, radius: 18),
        ],
      );
    }

    if (_error != null || _data == null) {
      return _Empty(
        icon: Icons.cloud_off_rounded,
        tone: _ember,
        title: "Couldn't load the dashboard",
        line: _error ?? 'Try again in a moment.',
        action: 'Try again',
        onAction: _load,
      );
    }

    final d = _data!;
    final byStage = (d['byStage'] as Map?)?.cast<String, dynamic>() ?? {};
    final lowStock =
        ((d['lowStock'] as List?) ?? const []).cast<Map<String, dynamic>>();
    final refunds = ((d['pendingRefunds'] as List?) ?? const [])
        .cast<Map<String, dynamic>>();

    return RefreshIndicator(
      color: _lime,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: [
          // The headline. One number, stated in words — not a chart,
          // because there is nothing here to compare.
          // The day's sales, as the panel shows it: deep blue, the week
          // drawn faintly in its corner.
          // A warm hello, then the day.
          _greeting(),
          const SizedBox(height: 14),
          // Red, and they stay: orders the store did not give in full.
          const _StoreAlerts(),
          // The day at a glance: green glass. Tap for the full breakdown.
          _Pressable(
            scale: 0.99,
            onTap: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              useSafeArea: true,
              backgroundColor: Colors.transparent,
              elevation: 0,
              builder: (_) => _TodaySheet(d),
            ),
            child: Container(
            width: double.infinity,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: const _Flat(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [_lime, _lime],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: _white.withOpacity(0.55),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.payments_rounded,
                                size: 18, color: _onLime),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text('Sales today',
                                style: _txt(13.5,
                                    weight: FontWeight.w700,
                                    color: _onLime.withOpacity(0.78))),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: _white.withOpacity(0.55),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text('${d['ordersToday'] ?? 0} orders',
                                style: _txt(11.5, weight: FontWeight.w700, color: _onLime)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(_ugx((d['salesToday'] as num?)?.toInt() ?? 0),
                            style: _title(32, weight: FontWeight.w800, color: _onLime)),
                      ),
                      const SizedBox(height: 8),
                      Row(children: [
                        Text('Tap to see the day',
                            style: _txt(11.5,
                                weight: FontWeight.w700,
                                color: _onLime.withOpacity(0.78))),
                        const SizedBox(width: 4),
                        Icon(Icons.arrow_forward_rounded,
                            size: 14, color: _onLime.withOpacity(0.78)),
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
          ),
          const SizedBox(height: 12),

          Row(
            children: [
              Expanded(
                child: _tile(
                  'Low stock',
                  '${lowStock.length}',
                  tone: lowStock.isEmpty ? null : _ember,
                  icon: Icons.inventory_2_outlined,
                  accent: lowStock.isEmpty ? _green : _ember,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _tile(
                  'Waiting',
                  '${((byStage['cashier'] as num?) ?? 0) + ((byStage['accounts'] as num?) ?? 0) + ((byStage['store'] as num?) ?? 0)}',
                  icon: Icons.schedule_rounded,
                  accent: _amber,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          _salesChart(((d['last7Days'] as List?) ?? const [])
              .map((x) => (x as Map).cast<String, dynamic>())
              .toList()),
          const SizedBox(height: 12),
          _barsCard(
            'Orders not finished',
            Icons.receipt_long_rounded,
            empty: 'All orders are finished.',
            rows: [
              for (final s in const [
                ('cashier', 'Waiting to pay'),
                ('accounts', 'Paid, to check'),
                ('store', 'At the store'),
              ])
                if (((byStage[s.$1] as num?) ?? 0) > 0)
                  (
                    s.$2,
                    (byStage[s.$1] as num).toInt(),
                    0,
                    '${byStage[s.$1]}',
                    false,
                    () => _openStage(s.$1, s.$2),
                  ),
            ],
          ),
          const SizedBox(height: 12),
          const _OwedCard(),
          const SizedBox(height: 12),
          _barsCard(
            'Low on stock',
            Icons.inventory_2_outlined,
            empty: 'All stocked.',
            rows: [
              for (final p in lowStock.take(5))
                (
                  '${p['name'] ?? ''}',
                  ((p['stock_available'] as num?) ?? 0).toInt().clamp(0, 1 << 30),
                  (((p['reorder_level'] as num?) ?? 0).toInt() * 2).clamp(1, 1 << 30),
                  '${((p['stock_available'] as num?) ?? 0).toInt()} left',
                  ((p['stock_available'] as num?) ?? 0) < ((p['reorder_level'] as num?) ?? 0),
                  null,
                ),
            ],
          ),
          if (_latest.isNotEmpty) ...[
            const SizedBox(height: 12),
            _latestCard(),
          ],
          const SizedBox(height: 14),
          const _DiscountsCard(),
          const _PayChecks(),
          const _ApprovalsCard(),
          if (refunds.isNotEmpty) ...[
            const SizedBox(height: 22),
            _homeHead('Money back waiting', 'These need your answer.'),
            const SizedBox(height: 10),
            for (final r in refunds) _refundCard(r),
          ],

        ],
      ),
    );
  }

  /// A figure, as the panel draws one: an icon in a soft tinted tile,
  /// the label beside it, the number large beneath.
  Widget _tile(String label, String value,
          {Color? tone, IconData? icon, Color accent = _brand}) =>
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 16, color: accent),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _txt(12, weight: FontWeight.w600, color: _mid)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _title(18,
                    weight: FontWeight.w800, color: tone ?? _ink)),
          ],
        ),
      );

  /// A white card of bars, like the panel's: a name, a bar, a number.
  /// Each row: (label, value, max (0 = the biggest row), shown, bad, onTap).
  Widget _barsCard(String title, IconData icon,
      {required String empty,
      required List<(String, int, int, String, bool, VoidCallback?)> rows}) {
    final top = rows.fold<int>(1, (m, r) => r.$2 > m ? r.$2 : m);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 17, color: _brand),
            const SizedBox(width: 6),
            Text(title, style: _title(14)),
          ]),
          const SizedBox(height: 8),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                const Icon(Icons.check_circle_rounded, size: 16, color: _green),
                const SizedBox(width: 6),
                Text(empty, style: _txt(12.5, color: _mid)),
              ]),
            ),
          for (final r in rows)
            _Pressable(
              scale: 0.98,
              onTap: r.$6,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  SizedBox(
                    width: 112,
                    child: Text(r.$1,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _txt(12.5, color: _inkSoft)),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (r.$2 / (r.$3 > 0 ? r.$3 : top)).clamp(0.0, 1.0),
                        minHeight: 8,
                        backgroundColor: _hairline,
                        color: r.$5 ? _ember : _lime,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(r.$4,
                      style: _txt(12.5,
                          weight: FontWeight.w800,
                          color: r.$5 ? _ember : _ink)),
                  if (r.$6 != null)
                    const Icon(Icons.chevron_right_rounded,
                        size: 18, color: _light),
                ]),
              ),
            ),
        ],
      ),
    );
  }

  /// The last few orders: number, who, state, total.
  Widget _latestCard() => Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.shopping_bag_outlined, size: 17, color: _brand),
              const SizedBox(width: 6),
              Text('Latest orders', style: _title(14)),
            ]),
            const SizedBox(height: 6),
            for (final o in _latest)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: _hairline)),
                ),
                child: Row(children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${o['order_no'] ?? ''}',
                            style: _txt(13, weight: FontWeight.w800, color: _ink)),
                        Text(
                            '${o['company_name'] ?? o['ordered_by_name'] ?? ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _txt(11.5, color: _mid)),
                        if (_orderedBy(o).isNotEmpty)
              Text('Ordered by ${_orderedBy(o)}',
                  style: _txt(11.5, weight: FontWeight.w700, color: _brandDark)),
                      ],
                    ),
                  ),
                  _Chip('${o['status_label'] ?? ''}',
                      bg: o['status'] == 'cancelled' ? _emberPale : const Color(0xFFEDF6E3),
                      fg: o['status'] == 'cancelled' ? _ember : _brandDark),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 74,
                    child: Text(_shortUgx(((o['total'] as num?) ?? 0).toInt()),
                        textAlign: TextAlign.right,
                        style: _txt(13, weight: FontWeight.w800, color: _ink)),
                  ),
                ]),
              ),
          ],
        ),
      );

  /// A section title on the home screen: big and heavy, with one plain
  /// line under it.
  Widget _homeHead(String title, String line) => Padding(
        padding: const EdgeInsets.only(left: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: _title(19)),
            const SizedBox(height: 2),
            Text(line, style: _txt(12.5, color: _mid)),
          ],
        ),
      );

  Widget _greeting() {
    final now = DateTime.now();
    final hello = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    final first = _Session().fullName.trim().split(' ').first;
    const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
    return Padding(
      padding: const EdgeInsets.only(left: 2, top: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${days[now.weekday - 1]} ${now.day} ${months[now.month - 1]}'.toUpperCase(),
              style: _txt(11.5, weight: FontWeight.w700, color: _brand)),
          const SizedBox(height: 4),
          Text(first.isEmpty ? hello : '$hello, $first', style: _title(26)),
        ],
      ),
    );
  }

  Widget _stageTile(String label, String key, Map<String, dynamic> byStage,
      {bool tappable = true}) {
    final n = (byStage[key] as num?)?.toInt() ?? 0;
    final busy = n > 0 && tappable;
    return Expanded(
      child: _Pressable(
        scale: 0.95,
        onTap: busy ? () => _openStage(key, label) : null,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            gradient: busy
                ? const _Flat(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFEDF6E3), _white],
                  )
                : null,
            color: busy ? null : _white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              // Green where a desk has work; quiet where it has none.
              Text('$n',
                  style: _title(24, color: busy ? _brand : _ink)),
              const SizedBox(height: 3),
              Text(label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: _txt(11.5, color: _mid)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _refundCard(Map<String, dynamic> r) => _Pressable(
        scale: 0.98,
        onTap: () => _openRefund(r),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _ember.withOpacity(0.35)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('#${r['order_no'] ?? ''}',
                            style: _txt(14,
                                weight: FontWeight.w700, color: _ink)),
                        const SizedBox(width: 8),
                        _Chip(_ugx((r['amount'] as num?)?.toInt() ?? 0),
                            bg: _emberPale, fg: _ember),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(r['reason'] as String? ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _txt(12.5, color: _mid, height: 1.35)),
                    const SizedBox(height: 2),
                    Text('asked by ${r['requested_by_name'] ?? ''}',
                        style: _txt(11.5, color: _light)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  size: 20, color: _light),
            ],
          ),
        ),
      );

  // --- The chart --------------------------------------------------------

  /// Sales over the last seven days.
  ///
  /// One series, so no legend — the title names it. The orange of the
  /// bars does not carry 3:1 against this surface, so the figures are
  /// never left to colour alone: the day under every bar, and the exact
  /// amount for whichever day is selected (today, until you tap another).
  ///
  /// The API returns only days that had sales, so the missing ones are
  /// filled in at zero here. Seven bars with gaps is the truth; one bar
  /// labelled "last 7 days" is not.
  Widget _salesChart(List<Map<String, dynamic>> raw) {
    final byDay = <String, int>{
      for (final r in raw)
        (r['day'] as String? ?? ''): (r['total'] as num?)?.toInt() ?? 0,
    };

    final today = DateTime.now();
    final days = <(String, String, int, bool)>[];
    for (var i = 6; i >= 0; i--) {
      final d = DateTime(today.year, today.month, today.day)
          .subtract(Duration(days: i));
      final key = '${d.year.toString().padLeft(4, '0')}-'
          '${d.month.toString().padLeft(2, '0')}-'
          '${d.day.toString().padLeft(2, '0')}';
      const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      days.add((key, i == 0 ? 'Today' : names[d.weekday - 1],
          byDay[key] ?? 0, i == 0));
    }

    final selected = _selectedDay.clamp(0, days.length - 1);
    final max = days.fold<int>(0, (m, d) => d.$3 > m ? d.$3 : m);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sales this week', style: _title(15.5)),
          const SizedBox(height: 2),
          // The selected day, in words. This is the chart's label layer:
          // it is what makes the bars readable without relying on colour.
          Text(
            '${days[selected].$2} · ${_ugx(days[selected].$3)}',
            style: _txt(13, weight: FontWeight.w600, color: _brandDark),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 108,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < days.length; i++) ...[
                  if (i > 0) const SizedBox(width: 2),
                  Expanded(
                    child: _Pressable(
                      scale: 0.94,
                      onTap: () => setState(() => _selectedDay = i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          // Anchored to the baseline, rounded at the data
                          // end only, with a floor of 3px so a zero day is
                          // still visibly a day.
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 320),
                            curve: _ease,
                            height: max == 0
                                ? 3
                                : (3 + (days[i].$3 / max) * 82),
                            // The chosen day in solid green;
                            // the rest a pale wash of the same.
                            decoration: BoxDecoration(
                              gradient: i == selected
                                  ? _heroGradient
                                  : _Flat(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        _brand.withOpacity(0.22),
                                        _brand.withOpacity(0.22),
                                      ],
                                    ),
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(10),
                                  bottom: Radius.circular(3)),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            days[i].$2,
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: _txt(10.5,
                                weight: i == selected
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: i == selected ? _ink : _light),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 4),
          const Divider(height: 1, thickness: 1, color: _hairline),
          const SizedBox(height: 8),
          Text('Tap a day.',
              style: _txt(11.5, color: _light)),
        ],
      ),
    );
  }

  int _selectedDay = 6;
  List<Map<String, dynamic>> _latest = const [];
}

// ═══════════════════════════════════════════════════════════════
//  SHEET — WHAT IS SITTING AT ONE STAGE
// ═══════════════════════════════════════════════════════════════

/// The orders waiting at a desk. The manager's question when a number
/// on the dashboard looks wrong is always "which ones?", so that is
/// one tap away.
class _StageSheet extends StatefulWidget {
  const _StageSheet({required this.stage, required this.label});

  final String stage;
  final String label;

  @override
  State<_StageSheet> createState() => _StageSheetState();
}

class _StageSheetState extends State<_StageSheet> with _Live<_StageSheet> {
  @override
  void onPulse() => _load();

  List<Map<String, dynamic>> _orders = [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/orders/queue/${widget.stage}');
      if (!mounted) return;
      setState(() {
        _orders = (r['orders'] as List).cast<Map<String, dynamic>>();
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
            Text('At ${widget.label}', style: _title(21)),
            const SizedBox(height: 4),
            Text(
              _loading
                  ? 'Loading…'
                  : '${_orders.length} '
                      '${_orders.length == 1 ? 'order is' : 'orders are'} '
                      'waiting at this desk.',
              style: _txt(13, color: _mid, height: 1.45),
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Column(
                children: [
                  _Skeleton(0, 64, radius: 14),
                  SizedBox(height: 8),
                  _Skeleton(0, 64, radius: 14),
                ],
              )
            else if (_error != null)
              Text(_error!, style: _txt(13.5, color: _ember))
            else if (_orders.isEmpty)
              Text('Nothing waiting here. The desk is clear.',
                  style: _txt(13.5, color: _mid))
            else
              for (final o in _orders)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _tile,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('#${o['order_no'] ?? ''}',
                                style: _txt(14,
                                    weight: FontWeight.w700, color: _ink)),
                            const SizedBox(height: 3),
                            Text(
                              '${o['company_name'] ?? o['ordered_by_name'] ?? ''}'
                              ' · ${_when(o['created_at'] as String?)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _txt(12, color: _mid),
                            ),
                            if (_orderedBy(o).isNotEmpty)
              Text('Ordered by ${_orderedBy(o)}',
                  style: _txt(12, weight: FontWeight.w700, color: _brandDark)),
                          ],
                        ),
                      ),
                      Text(_ugx((o['total'] as num?)?.toInt() ?? 0),
                          style: _txt(14,
                              weight: FontWeight.w800, color: _ink)),
                    ],
                  ),
                ),
            SizedBox(height: mq.padding.bottom + 4),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  SHEET — DECIDE A REFUND
// ═══════════════════════════════════════════════════════════════

/// Approve or decline, with a note. Approving moves money out of the
/// cash book and tells the customer, so the amount is stated in full
/// rather than abbreviated.
class _RefundSheet extends StatefulWidget {
  const _RefundSheet({required this.refund});

  final Map<String, dynamic> refund;

  @override
  State<_RefundSheet> createState() => _RefundSheetState();
}

class _RefundSheetState extends State<_RefundSheet> {
  final _notes = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _decide(bool approve) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = _Shut(context);
    try {
      await _apiPost(
        '/api/manager/refunds/${(widget.refund['id'] as num).toInt()}/decide',
        {'approve': approve, 'notes': _notes.text.trim()},
      );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      navigator.pop(true);
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.refund;
    final mq = MediaQuery.of(context);

    return _Sheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Money back on #${r['order_no'] ?? ''}', style: _title(21)),
            const SizedBox(height: 4),
            Text('Asked by ${r['requested_by_name'] ?? ''}',
                style: _txt(13, color: _mid)),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _emberPale,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('MONEY TO GIVE BACK',
                      style: _txt(11,
                          weight: FontWeight.w700, color: _ember)),
                  const SizedBox(height: 6),
                  Text(_ugx((r['amount'] as num?)?.toInt() ?? 0),
                      style: _title(24,
                          weight: FontWeight.w800, color: _ember)),
                  const SizedBox(height: 8),
                  Text(r['reason'] as String? ?? '',
                      style: _txt(13, color: _inkSoft, height: 1.45)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _Field(
              controller: _notes,
              hint: 'A note for the record (optional)',
              maxLines: 2,
              capitalisation: TextCapitalization.sentences,
            ),
            const SizedBox(height: 10),
            Text(
              'If you say yes, it comes out of the cash book and the '
              'customer is told. You cannot undo it in the app.',
              style: _txt(12, color: _light, height: 1.45),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline_rounded,
                      size: 16, color: _ember),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(_error!,
                        style: _txt(12.5, color: _ember, height: 1.4)),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _Pressable(
                    scale: 0.98,
                    onTap: _busy ? null : () => _decide(false),
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _tile,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text('Decline',
                          style: _txt(14.5,
                              weight: FontWeight.w600, color: _inkSoft)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _Pressable(
                    scale: 0.98,
                    onTap: _busy ? null : () => _decide(true),
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: _liquid(tint: _lime, radius: 14),
                      child: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: _white),
                            )
                          : Text('Give it back',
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
//  SHEET — WHO AM I (and sign out)
// ═══════════════════════════════════════════════════════════════

class _ProfileSheet extends StatelessWidget {
  const _ProfileSheet();

  @override
  Widget build(BuildContext context) {
    final s = _Session();
    final mq = MediaQuery.of(context);

    return _Sheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                      color: _brandPale, shape: BoxShape.circle),
                  alignment: Alignment.center,
                  child: Text(
                    s.fullName.isEmpty
                        ? '?'
                        : s.fullName.characters.first.toUpperCase(),
                    style:
                        _title(22, weight: FontWeight.w800, color: _brandDark),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.fullName, style: _title(18)),
                      const SizedBox(height: 3),
                      Text(s.phone, style: _txt(13, color: _mid)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            _row('Signed in as', 'Manager'),
            _row('Shop', 'Al Hadeed Hardware'),
            const SizedBox(height: 20),
            _Pressable(
              scale: 0.98,
              onTap: () async {
                final navigator = _Shut(context);
                await _Session().signOut();
                await _CartStore().clear();
                navigator.pop();
              },
              child: Container(
                height: 46,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _emberPale,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text('Sign out',
                    style: _txt(15, weight: FontWeight.w600, color: _ember)),
              ),
            ),
            const _VersionLine(),
            SizedBox(height: mq.padding.bottom + 4),
          ],
        ),
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(k, style: _txt(14, color: _mid))),
            const SizedBox(width: 12),
            Expanded(
              child: Text(v,
                  textAlign: TextAlign.right,
                  style: _txt(14, weight: FontWeight.w600, color: _ink)),
            ),
          ],
        ),
      );
}

/// Customers on credit: what is owed to the shop, what is late, and who
/// owes the most. Shows nothing when nobody buys on credit.
class _OwedCard extends StatefulWidget {
  const _OwedCard();

  @override
  State<_OwedCard> createState() => _OwedCardState();
}

class _OwedCardState extends State<_OwedCard> {
  Map<String, dynamic>? _d;

  @override
  void initState() {
    super.initState();
    _apiGet('/api/credit').then((r) {
      if (mounted) setState(() => _d = r);
    }).catchError((_) {});
  }

  int _n(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

  @override
  Widget build(BuildContext context) {
    final s = (_d?['summary'] as Map?)?.cast<String, dynamic>();
    if (s == null || (_n(s['owed']) == 0 && _n(s['customers']) == 0)) {
      return const SizedBox.shrink();
    }
    final top = ((_d?['accounts'] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .where((a) => _n(a['owed']) > 0)
        .take(3)
        .toList();
    final max = top.isEmpty ? 1 : _n(top.first['owed']);
    Widget fig(String k, String v, Color c) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(k, style: _txt(11, color: _mid)),
              const SizedBox(height: 2),
              Text(v,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _txt(14, weight: FontWeight.w800, color: c)),
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.account_balance_wallet_outlined,
                size: 17, color: _brand),
            const SizedBox(width: 6),
            Text('Credit customers', style: _title(14)),
            const Spacer(),
            Text('${_n(s['owing'])} not paid', style: _txt(11.5, color: _mid)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            fig('Not paid to the shop', _shortUgx(_n(s['owed'])), _ink),
            fig('Late', _shortUgx(_n(s['overdue'])),
                _n(s['overdue']) > 0 ? _ember : _green),
            fig('Paid in today', _shortUgx(_n(s['paidToday'])), _green),
          ]),
          if (top.isNotEmpty) const SizedBox(height: 10),
          for (final a in top)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(children: [
                SizedBox(
                  width: 90,
                  child: Text('${a['name']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _txt(12, color: _inkSoft)),
                ),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: _n(a['owed']) / max,
                      minHeight: 6,
                      backgroundColor: _hairline,
                      color: _n(a['overdue']) > 0 ? _ember : _lime,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(_shortUgx(_n(a['owed'])),
                    style: _txt(12, weight: FontWeight.w700, color: _ink)),
              ]),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  LOANS — who owes the shop, and taking a payment on a loan.
//
//  The same in al_hadeed_manager.dart and al_hadeed_staff.dart: the
//  manager opens it from Debts & books, Accounts from the Loans tab.
// ═══════════════════════════════════════════════════════════════

int _bn(Object? v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}') ?? 0;

/// "27 Nov 2026" from "2026-11-27".
String _bDay(Object? iso) {
  final s = '${iso ?? ''}';
  if (s.length < 10) return '';
  const m = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final mo = int.tryParse(s.substring(5, 7)) ?? 1;
  return '${int.tryParse(s.substring(8, 10)) ?? ''} ${m[(mo - 1).clamp(0, 11)]} ${s.substring(0, 4)}';
}

String _bToday() {
  final n = DateTime.now();
  return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
}

String _bMethod(Object? m) => switch ('${m ?? ''}') {
      'cash' => 'Cash',
      'mobile_money' => 'Mobile Money',
      'mtn_momo' => 'MTN MoMo',
      'airtel_money' => 'Airtel Money',
      'bank' => 'Bank',
      'cheque' => 'Cheque',
      'card' => 'Card',
      'credit' => 'On credit',
      final o => o,
    };

/// Paid, Partly paid, Unpaid, Overdue: one look everywhere.
(String, Color, Color) _bStatus(String s) => switch (s) {
      'paid' => ('Paid', _green, _greenPale),
      'part' => ('Partly paid', _blue, _bluePale),
      'overdue' => ('Late', _ember, _emberPale),
      _ => ('Not paid', _amber, _amberPale),
    };

Widget _bPill(String label, Color fg, Color bg) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18)),
      child: Text(label, style: _txt(10.5, weight: FontWeight.w800, color: fg)),
    );

/// A loan account's state in one word, coloured.
(String, Color, Color) _bLoanState(Map<String, dynamic> a) {
  final owed = _bn(a['owed']);
  final limit = _bn(a['limit']);
  if (a['status'] == 'hold') return ('Stopped', _ember, _emberPale);
  if (a['status'] == 'closed') return ('Closed', _mid, _tile);
  if (a['status'] == 'none') return ('No credit', _mid, _tile);
  if (_bn(a['overdue']) > 0) return ('Late', _ember, _emberPale);
  if (owed > limit) return ('Over limit', _ember, _emberPale);
  if (limit > 0 && owed >= limit * 0.8) return ('Near limit', _amber, _amberPale);
  if (owed <= 0) return ('All paid', _green, _greenPale);
  return ('Good', _green, _greenPale);
}

Widget _bChoice(List<(String, String)> options, String value,
        ValueChanged<String> onPick) =>
    Wrap(spacing: 6, runSpacing: 6, children: [
      for (final (k, l) in options)
        _Pressable(
          scale: 0.95,
          onTap: () => onPick(k),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: value == k ? _lime : _tile,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: value == k ? _lime : _hairline),
            ),
            child: Text(l,
                style: _txt(12.5,
                    weight: FontWeight.w700,
                    color: value == k ? _onLime : _inkSoft)),
          ),
        ),
    ]);

Widget _bButton(String label, VoidCallback? onTap,
        {bool busy = false, Color tint = _lime}) =>
    _Pressable(
      scale: 0.98,
      onTap: busy ? null : onTap,
      child: Opacity(
        opacity: onTap == null && !busy ? 0.45 : 1,
        child: Container(
          height: 46,
          alignment: Alignment.center,
          decoration: _liquid(tint: tint, radius: 14),
          child: busy
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: tint == _lime ? _onLime : _white))
              : Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _txt(14.5,
                      weight: FontWeight.w700,
                      color: tint == _lime ? _onLime : _white)),
        ),
      ),
    );

String _bInitials(String name) {
  final w = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((x) => x.isNotEmpty)
      .take(2)
      .toList();
  return w.isEmpty ? '?' : w.map((x) => x.characters.first.toUpperCase()).join();
}

Widget _bHead(String t, {String? trailing}) => Padding(
      padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
      child: Row(children: [
        Text(t, style: _txt(11.5, weight: FontWeight.w800, color: _light)),
        const Spacer(),
        if (trailing != null) Text(trailing, style: _txt(11.5, color: _mid)),
      ]),
    );

/// A tick box that reads as a sentence.
Widget _bTick(String label, bool on, VoidCallback onTap) => _Pressable(
      scale: 0.98,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(on ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
              size: 22, color: on ? _brand : _light),
          const SizedBox(width: 8),
          Expanded(child: Text(label, style: _txt(13, color: _ink))),
        ]),
      ),
    );

/// The dark loan card: what is owed against the limit.
Widget _bLoanCard(Map<String, dynamic> a) {
  final owed = _bn(a['owed']);
  final limit = _bn(a['limit']);
  final late = _bn(a['overdue']);
  final used = limit > 0 ? owed / limit : (owed > 0 ? 1.0 : 0.0);
  final (label, fg, bg) = _bLoanState(a);
  Widget fig(String k, String v, Color c) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: _txt(10.5, color: _onLime.withOpacity(0.78))),
          const SizedBox(height: 2),
          Text(v,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _txt(13.5, weight: FontWeight.w800, color: c)),
        ]),
      );
  return Container(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
    decoration: BoxDecoration(color: _lime, borderRadius: BorderRadius.circular(18)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('Credit account', style: _txt(12.5, weight: FontWeight.w700, color: _onLime.withOpacity(0.78))),
        const Spacer(),
        _bPill(label, fg, bg),
      ]),
      const SizedBox(height: 10),
      Text(owed < 0 ? 'Paid ahead' : 'To pay',
          style: _txt(11.5, color: _onLime.withOpacity(0.78))),
      Text(owed < 0 ? "- ${_ugx(-owed)}" : _ugx(owed), style: _title(27, weight: FontWeight.w800, color: _onLime)),
      const SizedBox(height: 12),
      ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: LinearProgressIndicator(
          value: used.clamp(0.0, 1.0).toDouble(),
          minHeight: 8,
          backgroundColor: _white.withOpacity(0.55),
          color: owed > limit
              ? _lateDark
              : used >= 0.8
                  ? _soonDark
                  : _onLime,
        ),
      ),
      const SizedBox(height: 6),
      Text(
          limit > 0
              ? '${(used * 100).clamp(0, 999).round()}% of the ${_shortUgx(limit)} limit'
              : 'No limit set',
          style: _txt(11, color: _onLime.withOpacity(0.78))),
      const SizedBox(height: 12),
      Row(children: [
        fig('Left to use', _shortUgx(_bn(a['available'])), _onLime),
        fig('Late', late > 0 ? _shortUgx(late) : 'Nothing',
            late > 0 ? _lateDark : _onLime),
        fig('Days to pay', '${_bn(a['termsDays'])}', _onLime),
      ]),
      // All the money that came so far.
      if (a['paid'] != null) ...[
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
              color: _white, borderRadius: BorderRadius.circular(12)),
          child: Row(children: [
            const Icon(Icons.check_circle_rounded, size: 20, color: _green),
            const SizedBox(width: 8),
            Text('Paid so far', style: _txt(12.5, weight: FontWeight.w700, color: _ink)),
            const SizedBox(width: 8),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(_ugx(_bn(a['paid'])),
                    style: _title(16, weight: FontWeight.w800, color: _green)),
              ),
            ),
          ]),
        ),
      ],
    ]),
  );
}

/// Everyone with a loan: search, filter, tap to see and take a payment.
class _LoansList extends StatefulWidget {
  const _LoansList({this.top = const [], this.summary = true});

  /// Shown above the list, inside the same scroll.
  final List<Widget> top;

  /// The three boxes of totals; off where the page already shows them.
  final bool summary;

  @override
  State<_LoansList> createState() => _LoansListState();
}

class _LoansListState extends State<_LoansList> with _Live<_LoansList> {
  @override
  void onPulse() => _load();

  Map<String, dynamic>? _d;
  String? _error;
  String _show = 'owing';
  final _q = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  int _tick = 0;

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/credit');
      if (mounted) setState(() {
        _tick++;
        _d = r;
        _error = null;
      });
    } on _ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _open(Map<String, dynamic> a) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
    elevation: 0,
      builder: (_) => _LoanSheet(customerId: _bn(a['customerId']), name: '${a['name']}'),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final all = ((_d?['accounts'] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .toList();
    final s = (_d?['summary'] as Map?)?.cast<String, dynamic>();
    bool keep(Map<String, dynamic> a, String k) => switch (k) {
          'owing' => _bn(a['owed']) > 0,
          'late' => _bn(a['overdue']) > 0,
          _ => true,
        };
    final q = _q.text.trim().toLowerCase();
    final rows = all
        .where((a) => keep(a, _show))
        .where((a) => q.isEmpty || '${a['name']} ${a['phone']}'.toLowerCase().contains(q))
        .toList();

    return RefreshIndicator(
      color: _lime,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          ...widget.top,
          _PayChecks(key: ValueKey(_tick), onDone: _load),
          if (s != null && widget.summary) ...[
            Row(children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: _lime, borderRadius: BorderRadius.circular(18)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('To pay', style: _txt(11, color: _onLime.withOpacity(0.78))),
                    const SizedBox(height: 2),
                    Text(_shortUgx(_bn(s['owed'])), style: _title(19, weight: FontWeight.w800, color: _onLime)),
                    Text('${_bn(s['owing'])} customers', style: _txt(10.5, color: _onLime.withOpacity(0.78))),
                  ]),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _bn(s['overdue']) > 0 ? _emberPale : _greenPale,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Late', style: _txt(11, color: _mid)),
                    const SizedBox(height: 2),
                    Text(_shortUgx(_bn(s['overdue'])),
                        style: _title(19, weight: FontWeight.w800, color: _bn(s['overdue']) > 0 ? _ember : _green)),
                    Text('${_bn(s['overdueCount'])} late', style: _txt(10.5, color: _mid)),
                  ]),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(18), border: Border.all(color: _hairline)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Paid in today', style: _txt(11, color: _mid)),
                    const SizedBox(height: 2),
                    Text(_shortUgx(_bn(s['paidToday'])), style: _title(19, weight: FontWeight.w800, color: _green)),
                    Text('${_shortUgx(_bn(s['soldToday']))} sold on credit', style: _txt(10.5, color: _mid)),
                  ]),
                ),
              ),
            ]),
            if (s['paid'] != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(color: _greenPale, borderRadius: BorderRadius.circular(18)),
                child: Row(children: [
                  const Icon(Icons.check_circle_rounded, size: 20, color: _green),
                  const SizedBox(width: 8),
                  Text('Paid so far', style: _txt(13, weight: FontWeight.w700, color: _ink)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(_ugx(_bn(s['paid'])), style: _title(17, weight: FontWeight.w800, color: _green)),
                    ),
                  ),
                ]),
              ),
            ],
            const SizedBox(height: 12),
          ],
          _Field(
            controller: _q,
            hint: 'Search name or phone',
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          _bChoice([
            ('owing', 'To pay ${all.where((a) => keep(a, 'owing')).length}'),
            ('late', 'Late ${all.where((a) => keep(a, 'late')).length}'),
            ('all', 'All ${all.length}'),
          ], _show, (v) => setState(() => _show = v)),
          const SizedBox(height: 10),
          if (_d == null && _error == null)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: CircularProgressIndicator(color: _lime)),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(_error!, style: _txt(13, color: _ember)),
            ),
          if (_d != null && rows.isEmpty)
            _Empty(
              icon: Icons.account_balance_wallet_outlined,
              title: all.isEmpty ? 'No credit yet' : 'Nobody here',
              line: all.isEmpty ? 'The manager opens credit on the panel.' : 'Try another filter.',
            ),
          for (final (i, a) in rows.indexed) _rise(_row(a), i),
        ],
      ),
    );
  }

  Widget _row(Map<String, dynamic> a) {
    final owed = _bn(a['owed']);
    final limit = _bn(a['limit']);
    final (label, fg, bg) = _bLoanState(a);
    final used = limit > 0 ? (owed / limit).clamp(0.0, 1.0).toDouble() : 0.0;
    return _Pressable(
      scale: 0.98,
      onTap: () => _open(a),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _bn(a['overdue']) > 0 ? _ember.withOpacity(0.3) : _hairline),
        ),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Text(_bInitials('${a['name']}'),
                style: _txt(13, weight: FontWeight.w800, color: fg)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text('${a['name']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _txt(13.5, weight: FontWeight.w700, color: _ink)),
                ),
                const SizedBox(width: 6),
                _bPill(label, fg, bg),
              ]),
              const SizedBox(height: 7),
              // What they paid, and what they must still pay.
              Row(children: [
                if (a['paid'] != null) _two('Paid', _bn(a['paid']), _green),
                _two(owed < 0 ? 'Paid ahead' : 'To pay', owed.abs(),
                    owed < 0 ? _green : _bn(a['overdue']) > 0 ? _ember : _ink),
              ]),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: used,
                  minHeight: 5,
                  backgroundColor: _hairline,
                  color: owed > limit || _bn(a['overdue']) > 0 ? _ember : used >= 0.8 ? _amber : _lime,
                ),
              ),
              const SizedBox(height: 5),
              Row(children: [
                Expanded(
                  child: Text(
                      [
                        if (limit > 0) 'Limit ${_shortUgx(limit)}',
                        if (_bn(a['overdue']) > 0) '${_shortUgx(_bn(a['overdue']))} late',
                        if (a['nextDue'] != null && _bn(a['overdue']) == 0) 'Due ${_bDay(a['nextDue'])}',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _txt(11, color: _mid)),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  /// A name with its money under it: two sit side by side.
  Widget _two(String k, int v, Color c) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: _txt(11, color: _mid)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(_ugx(v),
                maxLines: 1,
                style: _txt(13.5, weight: FontWeight.w800, color: c)),
          ),
        ]),
      );
}

/// "Payments to check": a customer says they sent money for their loan
/// (Mobile Money, bank, or someone bringing cash). The cashier looks for
/// it, then taps Received (it comes off the loan, with a receipt) or
/// Not found (the customer gets an SMS saying why).
class _PayChecks extends StatefulWidget {
  const _PayChecks({super.key, this.onDone});

  /// Called after one is dealt with, so the list around it can refresh.
  final VoidCallback? onDone;

  @override
  State<_PayChecks> createState() => _PayChecksState();
}

class _PayChecksState extends State<_PayChecks> with _Live<_PayChecks> {
  @override
  void onPulse() => _load();

  List<Map<String, dynamic>> _list = const [];
  int? _busy;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/credit/notices');
      if (!mounted) return;
      setState(() => _list = [
            for (final n in (r['notices'] as List? ?? const []))
              (n as Map).cast<String, dynamic>(),
          ]);
    } on _ApiError {
      // Not this desk's to see, or offline: show nothing.
    }
  }

  Future<void> _received(Map<String, dynamic> n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        elevation: 0,
        backgroundColor: _white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Did the money come?', style: _title(18, weight: FontWeight.w800)),
        content: Text(
            n['how'] == 'someone'
                ? '${n['payer']} gave you ${_ugx(_bn(n['amount']))} in cash?'
                : 'Check your ${n['how'] == 'bank' ? 'bank' : 'phone'}: ${_ugx(_bn(n['amount']))}, code ${n['ref']}.',
            style: _txt(14, color: _inkSoft, height: 1.45)),
        actions: [
          TextButton(
              onPressed: () => _Shut(c).pop(false),
              child: Text('Not yet', style: _txt(14, weight: FontWeight.w700, color: _mid))),
          TextButton(
              onPressed: () => _Shut(c).pop(true),
              child: Text('Yes, it came', style: _txt(14, weight: FontWeight.w800, color: _green))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = _bn(n['id']));
    try {
      final r = await _apiPost('/api/credit/notices/${n['id']}/confirm', {});
      HapticFeedback.mediumImpact();
      if (mounted) _toast(context, 'Taken off the credit. Receipt ${r['receiptNo']}.');
    } on _ApiError catch (e) {
      if (mounted) _toast(context, e.message, bad: true);
    }
    if (!mounted) return;
    setState(() => _busy = null);
    await _load();
    widget.onDone?.call();
  }

  Future<void> _notFound(Map<String, dynamic> n) async {
    final why = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          scrollable: true,
        elevation: 0,
          backgroundColor: _white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text('Not found', style: _title(18, weight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('The customer reads this.', style: _txt(13, color: _mid)),
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final t in const ['Money not found', 'Wrong amount', 'Nobody came'])
                  _Pressable(
                    scale: 0.95,
                    onTap: () => set(() => why.text = t),
                    child: _Chip(t, bg: why.text == t ? _lime : _tile, fg: why.text == t ? _onLime : _ink),
                  ),
              ]),
              const SizedBox(height: 10),
              _Field(controller: why, hint: 'Or type why', onChanged: (_) => set(() {})),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => _Shut(c).pop(),
                child: Text('Back', style: _txt(14, weight: FontWeight.w700, color: _mid))),
            TextButton(
                onPressed: why.text.trim().length < 3 ? null : () => _Shut(c).pop(why.text.trim()),
                child: Text('Send', style: _txt(14, weight: FontWeight.w800, color: _ember))),
          ],
        ),
      ),
    );
    _later(why);
    if (reason == null || !mounted) return;
    setState(() => _busy = _bn(n['id']));
    try {
      await _apiPost('/api/credit/notices/${n['id']}/reject', {'note': reason});
      if (mounted) _toast(context, 'The customer was told.');
    } on _ApiError catch (e) {
      if (mounted) _toast(context, e.message, bad: true);
    }
    if (!mounted) return;
    setState(() => _busy = null);
    await _load();
    widget.onDone?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (_list.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _bHead('PAYMENTS TO CHECK', trailing: '${_list.length} waiting'),
        for (final (i, n) in _list.indexed) _rise(_card(n), i),
      ]),
    );
  }

  Widget _card(Map<String, dynamic> n) {
    final someone = n['how'] == 'someone';
    final busy = _busy == _bn(n['id']);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: someone ? _greenPale : n['how'] == 'bank' ? _bluePale : const Color(0xFFFFF7D6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
                someone
                    ? Icons.directions_walk_rounded
                    : n['how'] == 'bank'
                        ? Icons.account_balance_rounded
                        : Icons.phone_iphone_rounded,
                size: 20,
                color: someone ? _green : n['how'] == 'bank' ? _blue : const Color(0xFF7A5B00)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${n['customer']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _txt(13.5, weight: FontWeight.w700, color: _ink)),
              Text(
                  someone
                      ? 'Sending ${n['payer']}${'${n['payerPhone'] ?? ''}'.isNotEmpty ? ' · ${n['payerPhone']}' : ''}${'${n['payerPlate'] ?? ''}'.isNotEmpty ? ' · Car ${n['payerPlate']}' : ''}'
                      : '${n['howLabel']} · ${n['ref']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _txt(11.5, color: _mid)),
            ]),
          ),
          Text(_ugx(_bn(n['amount'])), style: _txt(14, weight: FontWeight.w800, color: _ink)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: _Pressable(
              scale: 0.98,
              onTap: busy ? null : () => _notFound(n),
              child: Container(
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: _emberPale, borderRadius: BorderRadius.circular(14)),
                child: Text('Not found', style: _txt(14.5, weight: FontWeight.w700, color: _ember)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: _bButton('Received', busy ? null : () => _received(n), busy: busy)),
        ]),
      ]),
    );
  }
}

/// The manager changes how much this customer may owe.
class _LimitEditor extends StatefulWidget {
  const _LimitEditor({required this.customerId, required this.limit, required this.onSaved});
  final int customerId;
  final int limit;
  final ValueChanged<Map<String, dynamic>> onSaved;

  @override
  State<_LimitEditor> createState() => _LimitEditorState();
}

class _LimitEditorState extends State<_LimitEditor> {
  bool _open = false;
  bool _busy = false;
  String? _error;
  late final _c = TextEditingController(text: _MoneyFormatter.show(widget.limit));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  int get _v => _bn(_c.text.replaceAll(RegExp('[^0-9]'), ''));

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _apiPost('/api/manager/credit/${widget.customerId}', {'limit': _v});
      final r = await _apiGet('/api/credit/${widget.customerId}');
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _open = false;
      });
      _toast(context, 'Limit is now ${_ugx(_v)}');
      widget.onSaved(r);
    } on _ApiError catch (e) {
      if (mounted) setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_open) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: _bButton('Change limit', () => setState(() => _open = true), tint: _onLime),
      );
    }
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(18),),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Text('Credit limit', style: _title(16, weight: FontWeight.w800)),
          const Spacer(),
          GestureDetector(
            onTap: () => setState(() => _open = false),
            child: Text('Cancel', style: _txt(13, weight: FontWeight.w700, color: _mid)),
          ),
        ]),
        const SizedBox(height: 4),
        Text('The credit limit for this customer.', style: _txt(12, color: _mid)),
        const SizedBox(height: 10),
        _Field(
          controller: _c,
          hint: 'UGX',
          keyboardType: TextInputType.number,
          inputFormatters: [_MoneyFormatter()],
          autofocus: true,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final m in const [5, 10, 20, 35, 50])
            _Pressable(
              scale: 0.95,
              onTap: () => setState(() => _c.text = _MoneyFormatter.show(m * 1000000)),
              child: _Chip('${m}M',
                  bg: _v == m * 1000000 ? _lime : _brandPale,
                  fg: _v == m * 1000000 ? _onLime : _brandDark),
            ),
        ]),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: _txt(12.5, color: _ember)),
        ],
        const SizedBox(height: 12),
        _bButton('Save ${_ugx(_v)}', _v > 0 && _v != widget.limit ? _save : null, busy: _busy),
      ]),
    );
  }
}

/// One customer's loan: the card, bills not paid, every line, and
/// taking a payment.
class _LoanSheet extends StatefulWidget {
  const _LoanSheet({required this.customerId, required this.name});
  final int customerId;
  final String name;

  @override
  State<_LoanSheet> createState() => _LoanSheetState();
}

class _LoanSheetState extends State<_LoanSheet> {
  Map<String, dynamic>? _d;
  String? _error;
  bool _taking = false;
  final _amount = TextEditingController();
  final _ref = TextEditingController();
  final _note = TextEditingController();
  String _how = 'cash';
  bool _busy = false;
  String? _formError;
  String? _done;
  bool _twice = false;
  bool _again = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _amount.dispose();
    _ref.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/credit/${widget.customerId}');
      if (mounted) setState(() => _d = r);
    } on _ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  int get _n => _bn(_amount.text.replaceAll(RegExp(r'[^0-9]'), ''));

  Future<void> _pay() async {
    setState(() {
      _busy = true;
      _formError = null;
    });
    try {
      final r = await _apiPost('/api/credit/${widget.customerId}/payment', {
        'amount': _n,
        'method': _how,
        'ref': _how == 'cash' ? '' : _ref.text.trim(),
        'note': _note.text.trim(),
        'again': _again,
      });
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      final left = _bn((r['account'] as Map?)?['owed']);
      setState(() {
        _d = r;
        _busy = false;
        _taking = false;
        _twice = false;
        _again = false;
        _done = 'Received ${_ugx(_n)}. Receipt ${r['receiptNo']}. '
            '${left > 0 ? 'Not paid now: ${_ugx(left)}.' : left < 0 ? 'All paid, ${_ugx(-left)} paid ahead.' : 'All paid now.'}';
        _amount.clear();
        _ref.clear();
        _note.clear();
      });
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _formError = e.message;
        if (e.code == 'ah_paid_twice') _twice = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = (_d?['account'] as Map?)?.cast<String, dynamic>();
    final bills = ((_d?['bills'] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .toList();
    final lines = ((_d?['statement'] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .toList();
    // The money that came, newest first.
    final paid = lines.where((l) => l['kind'] == 'payment').toList();
    final today = _bToday();

    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 4, 16, MediaQuery.paddingOf(context).bottom + 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: const BoxDecoration(color: _lime, shape: BoxShape.circle),
                child: Text(_bInitials(widget.name),
                    style: _title(15, weight: FontWeight.w800, color: _onLime)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.name, style: _title(18, weight: FontWeight.w800)),
                  if ('${a?['phone'] ?? ''}'.isNotEmpty)
                    Text('${a!['phone']}', style: _txt(12, color: _mid)),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            if (_d == null && _error == null)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(child: CircularProgressIndicator(color: _lime)),
              ),
            if (_error != null) Text(_error!, style: _txt(13, color: _ember)),
            if (a != null) ...[
              _bLoanCard(a),
              if (_done != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: _greenPale, borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    const Icon(Icons.check_circle_rounded, size: 20, color: _green),
                    const SizedBox(width: 8),
                    Expanded(child: Text(_done!, style: _txt(12.5, weight: FontWeight.w600, color: _green))),
                  ]),
                ),
              ],
              if ('${a['blocked'] ?? ''}'.isNotEmpty && _bn(a['owed']) > 0) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: _emberPale, borderRadius: BorderRadius.circular(14)),
                  child: Text('${a['blocked']}', style: _txt(12.5, weight: FontWeight.w600, color: _ember)),
                ),
              ],
              const SizedBox(height: 12),
              if (!_taking)
                _bButton('Take a payment', () => setState(() {
                      _taking = true;
                      _done = null;
                    }))
              else
                _payForm(a),
              // Only the manager sets how much a customer may owe.
              if (_Session().role == 'manager')
                _LimitEditor(
                  customerId: widget.customerId,
                  limit: _bn(a['limit']),
                  onSaved: (r) => setState(() => _d = r),
                ),
              if (bills.isNotEmpty) ...[
                _bHead('TO PAY', trailing: 'oldest paid first'),
                for (final b in bills)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      color: _white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: '${b['due']}'.compareTo(today) < 0 ? _ember.withOpacity(0.4) : _hairline),
                    ),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${_bDay(b['date'])}${b['ref'] != null ? ' · ${b['ref']}' : ''}',
                              style: _txt(12.5, weight: FontWeight.w700, color: _ink)),
                          Text(
                              '${b['due']}'.compareTo(today) < 0
                                  ? 'Late since ${_bDay(b['due'])}'
                                  : 'Pay by ${_bDay(b['due'])}',
                              style: _txt(11.5, color: '${b['due']}'.compareTo(today) < 0 ? _ember : _mid)),
                        ]),
                      ),
                      Text(_ugx(_bn(b['left'])), style: _txt(13, weight: FontWeight.w800, color: _ink)),
                    ]),
                  ),
              ],
              if (paid.isNotEmpty) ...[
                _bHead('PAYMENTS RECEIVED',
                    trailing: '${a['payments'] ?? paid.length} in all'),
                for (final p in paid.take(_allPaid ? paid.length : 5)) _paidRow(p),
                if (paid.length > 5)
                  TextButton(
                    onPressed: () => setState(() => _allPaid = !_allPaid),
                    child: Text(_allPaid ? 'Show less' : 'Show all ${paid.length}',
                        style: _txt(13, weight: FontWeight.w800, color: _brandDark)),
                  ),
              ],
              if (lines.isNotEmpty) ...[
                _bHead('LATEST', trailing: '${lines.length} lines'),
                Container(
                  decoration: BoxDecoration(
                    color: _white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(children: [
                    for (var i = 0; i < lines.length && i < 12; i++) _line(lines[i], i > 0),
                  ]),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  bool _allPaid = false;

  /// One payment that came: how, its receipt, the day and how much.
  Widget _paidRow(Map<String, dynamic> p) {
    final got = _bn(p['received']) > 0 ? _bn(p['received']) : _bn(p['credit']);
    final how = _bMethod(p['method']);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
          color: _greenPale, borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        const Icon(Icons.check_circle_rounded, size: 20, color: _green),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(how.isEmpty ? 'Payment' : how,
                style: _txt(12.5, weight: FontWeight.w700, color: _ink)),
            Text(
                [
                  _bDay(p['date']),
                  if ('${p['ref'] ?? ''}'.isNotEmpty) '${p['ref']}',
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _txt(11.5, color: _mid)),
          ]),
        ),
        const SizedBox(width: 8),
        Text(_ugx(got), style: _txt(13, weight: FontWeight.w800, color: _green)),
      ]),
    );
  }

  Widget _payForm(Map<String, dynamic> a) {
    final owed = _bn(a['owed']);
    final late = _bn(a['overdue']);
    final quick = <(String, int)>[
      if (owed > 0) ('All', owed),
      if (late > 0 && late != owed) ('Late part', late),
      if (owed > 1) ('Half', (owed / 2).round()),
    ];
    final ok = !_busy && _n > 0 && (_how == 'cash' || _ref.text.trim().length >= 3);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Text('Payment', style: _title(16, weight: FontWeight.w800)),
          const Spacer(),
          GestureDetector(
            onTap: () => setState(() => _taking = false),
            child: Text('Cancel', style: _txt(13, weight: FontWeight.w700, color: _mid)),
          ),
        ]),
        const SizedBox(height: 10),
        _Field(
          controller: _amount,
          hint: 'Amount paid (UGX)',
          keyboardType: TextInputType.number,
          inputFormatters: [_MoneyFormatter()],
          autofocus: true,
          onChanged: (_) => setState(() {}),
        ),
        if (quick.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final (k, v) in quick)
              _Pressable(
                scale: 0.95,
                onTap: () => setState(() => _amount.text = _MoneyFormatter.show(v)),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: _brandPale,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text('$k · ${_shortUgx(v)}',
                      style: _txt(11.5, weight: FontWeight.w700, color: _brandDark)),
                ),
              ),
          ]),
        ],
        const SizedBox(height: 12),
        Text('How did they pay?', style: _txt(12.5, weight: FontWeight.w700, color: _mid)),
        const SizedBox(height: 6),
        _bChoice(const [
          ('cash', 'Cash'),
          ('mobile_money', 'Mobile Money'),
          ('bank', 'Bank'),
          ('cheque', 'Cheque'),
        ], _how, (v) => setState(() => _how = v)),
        if (_how != 'cash') ...[
          const SizedBox(height: 10),
          _Field(
            controller: _ref,
            hint: _how == 'cheque' ? 'Cheque number' : _how == 'bank' ? 'Slip number' : 'Code in the SMS',
            capitalisation: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
          ),
        ],
        const SizedBox(height: 10),
        _Field(controller: _note, hint: 'Note (optional)'),
        if (_n > 0) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(color: _tile, borderRadius: BorderRadius.circular(14)),
            child: Text(
                owed - _n >= 0
                    ? 'After this, not paid: ${_ugx(owed - _n)}.'
                    : 'All paid, and ${_ugx(_n - owed)} is kept for their next credit order.',
                style: _txt(12.5, color: _inkSoft)),
          ),
        ],
        if (_formError != null) ...[
          const SizedBox(height: 10),
          Text(_formError!, style: _txt(12.5, color: _ember, height: 1.4)),
        ],
        if (_twice)
          _bTick('It is a second payment, not the same one again', _again,
              () => setState(() => _again = !_again)),
        const SizedBox(height: 12),
        _bButton(_n > 0 ? 'Receive ${_ugx(_n)}' : 'Type the amount', ok ? _pay : null, busy: _busy),
        const SizedBox(height: 6),
        Text('A receipt is made and it goes in the cash book. The customer sees it in the app.',
            textAlign: TextAlign.center, style: _txt(11, color: _mid)),
      ]),
    );
  }

  Widget _line(Map<String, dynamic> l, bool rule) {
    final paid = _bn(l['credit']) > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        border: rule ? const Border(top: BorderSide(color: _hairline)) : null,
      ),
      child: Row(children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(color: paid ? _greenPale : _amberPale, shape: BoxShape.circle),
          child: Icon(paid ? Icons.south_west_rounded : Icons.north_east_rounded,
              size: 14, color: paid ? _green : _amber),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${l['what']}', style: _txt(12.5, weight: FontWeight.w700, color: _ink)),
            if ('${l['orderedBy'] ?? ''}'.isNotEmpty)
              Text('Ordered by ${l['orderedBy']}',
                  style: _txt(11.5, weight: FontWeight.w700, color: _brandDark)),
            Text(
                [
                  _bDay(l['date']),
                  if (l['orderNo'] != null) '${l['orderNo']}',
                  if (l['ref'] != null) '${l['ref']}',
                  if ('${l['by'] ?? ''}'.isNotEmpty) '${l['by']}',
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _txt(10.5, color: _mid)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(paid ? '− ${_ugx(_bn(l['credit']))}' : '+ ${_ugx(_bn(l['debit']))}',
              style: _txt(12.5, weight: FontWeight.w800, color: paid ? _green : _ink)),
          Text('Owes ${_shortUgx(_bn(l['balance']))}', style: _txt(10, color: _light)),
        ]),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  DEBTS & BOOKS — the manager's view of money owed, both ways.
// ═══════════════════════════════════════════════════════════════

/// On the home screen: who owes the shop, whom the shop owes, and that
/// the books add up. Tap to open the whole page.
class _BooksCard extends StatefulWidget {
  const _BooksCard();

  @override
  State<_BooksCard> createState() => _BooksCardState();
}

class _BooksCardState extends State<_BooksCard> with _Live<_BooksCard> {
  @override
  void onPulse() => _load();

  Map<String, dynamic>? _d;
  bool _old = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/manager/books');
      if (mounted) setState(() => _d = r);
    } on _ApiError {
      // An older shop has no books yet: say nothing rather than fail.
      if (mounted) setState(() => _old = true);
    }
  }

  Future<void> _open() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const _BooksPage()));
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_old) return const SizedBox.shrink();
    final d = _d;
    if (d == null) {
      return const Padding(
        padding: EdgeInsets.only(bottom: 14),
        child: _Skeleton(0, 150, radius: 18),
      );
    }
    final t = (d['today'] as Map?)?.cast<String, dynamic>() ?? {};
    final ok = (d['check'] as Map?)?['balanced'] == true;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: _Pressable(
        scale: 0.99,
        onTap: _open,
        child: Container(
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 0),
              child: Row(children: [
                const Icon(Icons.account_balance_rounded, size: 18, color: _brand),
                const SizedBox(width: 7),
                Text('Debts & books', style: _title(14.5, weight: FontWeight.w800)),
                const SizedBox(width: 8),
                _bPill(ok ? 'Books add up' : 'Check the books', ok ? _green : _ember, ok ? _greenPale : _emberPale),
                const Spacer(),
                Text('Open', style: _txt(12, weight: FontWeight.w700, color: _brand)),
                const Icon(Icons.chevron_right_rounded, size: 18, color: _brand),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: _lime, borderRadius: BorderRadius.circular(14)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Customers not paid', style: _txt(11, color: _onLime.withOpacity(0.78))),
                      const SizedBox(height: 3),
                      Text(_shortUgx(_bn(d['receivable'])), style: _title(20, weight: FontWeight.w800, color: _onLime)),
                      const SizedBox(height: 3),
                      Text(_bn(d['overdueIn']) > 0 ? '${_shortUgx(_bn(d['overdueIn']))} late' : 'Nothing late',
                          style: _txt(11, weight: FontWeight.w700,
                              color: _bn(d['overdueIn']) > 0 ? _lateDark : _onLime)),
                    ]),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: _amberPale, borderRadius: BorderRadius.circular(14)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('We must pay suppliers', style: _txt(11, color: _mid)),
                      const SizedBox(height: 3),
                      Text(_shortUgx(_bn(d['payable'])), style: _title(20, weight: FontWeight.w800, color: _ink)),
                      const SizedBox(height: 3),
                      Text(_bn(d['overdueOut']) > 0 ? '${_shortUgx(_bn(d['overdueOut']))} late' : '${_bList(d['upcoming']).length} bills due soon',
                          style: _txt(11, weight: FontWeight.w700, color: _bn(d['overdueOut']) > 0 ? _ember : _amber)),
                    ]),
                  ),
                ),
              ]),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 9, 14, 11),
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: _hairline))),
              child: Row(children: [
                Expanded(child: Text('Today: ${_shortUgx(_bn(t['creditSales']))} on credit', style: _txt(11.5, color: _mid))),
                Text('${_shortUgx(_bn(t['collections']))} paid in', style: _txt(11.5, weight: FontWeight.w700, color: _green)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

List<dynamic> _bList(Object? v) => v is List ? v : const [];

/// The whole page: both debts, today, and the lists.
class _BooksPage extends StatefulWidget {
  const _BooksPage();

  @override
  State<_BooksPage> createState() => _BooksPageState();
}

class _BooksPageState extends State<_BooksPage> {
  Map<String, dynamic>? _d;
  String? _error;
  String _tab = 'customers';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/manager/books');
      if (mounted) setState(() {
        _d = r;
        _error = null;
      });
    } on _ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  List<Widget> get _top {
    final d = _d;
    if (d == null) {
      return [
        if (_error != null) Text(_error!, style: _txt(13, color: _ember)),
        if (_error == null)
          const Padding(
            padding: EdgeInsets.all(30),
            child: Center(child: CircularProgressIndicator(color: _lime)),
          ),
      ];
    }
    final t = (d['today'] as Map?)?.cast<String, dynamic>() ?? {};
    Widget today(String k, int v, IconData icon, Color c) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, size: 16, color: c),
              const SizedBox(height: 5),
              Text(_shortUgx(v), maxLines: 1, style: _txt(13.5, weight: FontWeight.w800, color: _ink)),
              Text(k, maxLines: 2, style: _txt(10, color: _mid, height: 1.2)),
            ]),
          ),
        );
    return [
      // Both debts, side by side.
      Row(children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: _lime, borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.south_west_rounded, size: 15, color: _onLime),
                const SizedBox(width: 5),
                Text('Customers not paid', style: _txt(11.5, color: _onLime.withOpacity(0.78))),
              ]),
              const SizedBox(height: 6),
              Text(_shortUgx(_bn(d['receivable'])), style: _title(22, weight: FontWeight.w800, color: _onLime)),
              Text('${_bn(d['debtors'])} customers', style: _txt(11, color: _onLime.withOpacity(0.78))),
              const SizedBox(height: 8),
              _bPill(_bn(d['overdueIn']) > 0 ? '${_shortUgx(_bn(d['overdueIn']))} late' : 'Nothing late',
                  _bn(d['overdueIn']) > 0 ? _ember : _green, _bn(d['overdueIn']) > 0 ? _emberPale : _greenPale),
            ]),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Icon(Icons.north_east_rounded, size: 15, color: _amber),
                const SizedBox(width: 5),
                Text('We must pay suppliers', style: _txt(11.5, color: _mid)),
              ]),
              const SizedBox(height: 6),
              Text(_shortUgx(_bn(d['payable'])), style: _title(22, weight: FontWeight.w800, color: _ink)),
              Text('${_bn(d['creditors'])} suppliers', style: _txt(11, color: _mid)),
              const SizedBox(height: 8),
              _bPill(_bn(d['overdueOut']) > 0 ? '${_shortUgx(_bn(d['overdueOut']))} late' : 'Nothing late',
                  _bn(d['overdueOut']) > 0 ? _ember : _green, _bn(d['overdueOut']) > 0 ? _emberPale : _greenPale),
            ]),
          ),
        ),
      ]),
      _bHead('TODAY'),
      Row(children: [
        today('Sold on credit', _bn(t['creditSales']), Icons.receipt_long_rounded, _amber),
        const SizedBox(width: 6),
        today('Credit payments in', _bn(t['collections']), Icons.south_west_rounded, _green),
        const SizedBox(width: 6),
        today('Cash sales', _bn(t['cashSales']), Icons.payments_rounded, _brand),
        const SizedBox(width: 6),
        today('Paid to suppliers', _bn(t['supplierPayments']), Icons.north_east_rounded, _ember),
      ]),
      const SizedBox(height: 14),
      _bChoice(const [
        ('customers', 'Customers not paid'),
        ('suppliers', 'We must pay suppliers'),
        ('due', 'Due & books'),
      ], _tab, (v) => setState(() => _tab = v)),
      const SizedBox(height: 12),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    _ui = (mq.size.width / 390).clamp(0.86, 1.08);
    final ok = (_d?['check'] as Map?)?['balanced'] == true;
    return Scaffold(
      backgroundColor: _bg,
      body: Column(children: [
        Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            color: _lime,
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
          ),
          padding: EdgeInsets.fromLTRB(8, mq.padding.top + 8, 14, 14),
          child: Row(children: [
            IconButton(
              onPressed: () => _Shut(context).pop(),
              icon: const Icon(Icons.arrow_back_rounded, color: _onLime),
            ),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Debts & books', style: _title(18, weight: FontWeight.w800, color: _onLime)),
                Text('Who has not paid us, who we must pay', style: _txt(12, color: _onLime.withOpacity(0.85))),
              ]),
            ),
            if (_d != null) _bPill(ok ? 'Books add up' : 'Does not add up', ok ? _green : _ember, _white),
          ]),
        ),
        Expanded(
          child: KeyedSubtree(
            key: ValueKey('$_tab ${_d != null}'),
            child: switch (_tab) {
              'customers' => _LoansList(top: _top, summary: false),
              'suppliers' => _SupplierList(top: _top),
              _ => _dueTab(),
            },
          ),
        ),
      ]),
    );
  }

  Widget _dueTab() {
    final d = _d;
    final c = (d?['check'] as Map?)?.cast<String, dynamic>() ?? {};
    final up = _bList(d?['upcoming']).map((x) => (x as Map).cast<String, dynamic>()).toList();
    final late = _bList(d?['overdueCustomers']).map((x) => (x as Map).cast<String, dynamic>()).toList();
    Widget row(String k, String v, {bool? good}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Expanded(child: Text(k, style: _txt(12.5, color: _inkSoft))),
            Text(v, style: _txt(12.5, weight: FontWeight.w700, color: _ink)),
            if (good != null) ...[
              const SizedBox(width: 6),
              Icon(good ? Icons.check_circle_rounded : Icons.error_rounded, size: 16, color: good ? _green : _ember),
            ],
          ]),
        );
    return RefreshIndicator(
      color: _lime,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          ..._top,
          _bHead('SUPPLIER BILLS DUE IN 14 DAYS'),
          if (up.isEmpty)
            Text('Nothing due soon.', style: _txt(12.5, color: _mid))
          else
            for (final b in up)
              _Pressable(
                scale: 0.98,
                onTap: () async {
                  await showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    backgroundColor: Colors.transparent,
    elevation: 0,
                    builder: (_) => _SupplierSheet(name: '${b['supplier']}'),
                  );
                  await _load();
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: b['late'] == true ? _ember.withOpacity(0.35) : _hairline),
                  ),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${b['supplier']}', style: _txt(13, weight: FontWeight.w700, color: _ink)),
                        Text('${b['invoice']} · ${b['late'] == true ? 'Late since' : 'Due'} ${_bDay(b['due'])}',
                            style: _txt(11.5, color: b['late'] == true ? _ember : _mid)),
                      ]),
                    ),
                    Text(_ugx(_bn(b['owed'])), style: _txt(13, weight: FontWeight.w800, color: _ink)),
                  ]),
                ),
              ),
          _bHead('LATE CUSTOMERS'),
          if (late.isEmpty)
            Text('Nobody is late.', style: _txt(12.5, color: _mid))
          else
            for (final a in late)
              _Pressable(
                scale: 0.98,
                onTap: () async {
                  await showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    backgroundColor: Colors.transparent,
    elevation: 0,
                    builder: (_) => _LoanSheet(customerId: _bn(a['customerId']), name: '${a['name']}'),
                  );
                  await _load();
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _ember.withOpacity(0.3)),
                  ),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${a['name']}', style: _txt(13, weight: FontWeight.w700, color: _ink)),
                        Text('${a['phone'] ?? ''} · oldest bill ${_bn(a['oldestDays'])} days',
                            style: _txt(11.5, color: _mid)),
                      ]),
                    ),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text(_ugx(_bn(a['overdue'])), style: _txt(13, weight: FontWeight.w800, color: _ember)),
                      Text('of ${_shortUgx(_bn(a['owed']))}', style: _txt(10.5, color: _mid)),
                    ]),
                  ]),
                ),
              ),
          _bHead('THE BOOKS ADD UP'),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: _white,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(children: [
              row('All debits', _ugx(_bn(c['debit']))),
              row('All credits', _ugx(_bn(c['credit'])), good: c['balanced'] == true),
              row('Customers not paid, books / list', '${_shortUgx(_bn(c['receivableBooks']))} / ${_shortUgx(_bn(c['receivableList']))}',
                  good: _bn(c['receivableBooks']) == _bn(c['receivableList'])),
              row('To pay, books / bills', '${_shortUgx(_bn(c['payableBooks']))} / ${_shortUgx(_bn(c['payableList']))}',
                  good: _bn(c['payableBooks']) == _bn(c['payableList'])),
              const Divider(height: 14, color: _hairline),
              row('Cash', _ugx(_bn(c['cash']))),
              row('Mobile money', _ugx(_bn(c['mobile']))),
              row('Bank', _ugx(_bn(c['bank']))),
              row('Stock at cost', _ugx(_bn(c['stock']))),
            ]),
          ),
          const SizedBox(height: 8),
          Text('Reports, the journal and Excel are on the web panel under Debts & books.',
              style: _txt(11.5, color: _mid)),
        ],
      ),
    );
  }
}

/// Every supplier the shop owes.
class _SupplierList extends StatefulWidget {
  const _SupplierList({this.top = const []});
  final List<Widget> top;

  @override
  State<_SupplierList> createState() => _SupplierListState();
}

class _SupplierListState extends State<_SupplierList> {
  List<Map<String, dynamic>>? _rows;
  String? _error;
  String _show = 'owe';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/manager/books/report?type=creditors');
      if (mounted) setState(() {
        _rows = _bList(r['rows']).map((x) => (x as Map).cast<String, dynamic>()).toList();
        _error = null;
      });
    } on _ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _rows ?? const <Map<String, dynamic>>[];
    bool keep(Map<String, dynamic> r, String k) => switch (k) {
          'owe' => _bn(r['owed']) > 0,
          'late' => _bn(r['overdue']) > 0,
          _ => true,
        };
    final rows = all.where((r) => keep(r, _show)).toList();
    return RefreshIndicator(
      color: _lime,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          ...widget.top,
          _bChoice([
            ('owe', 'To pay ${all.where((r) => keep(r, 'owe')).length}'),
            ('late', 'Late ${all.where((r) => keep(r, 'late')).length}'),
            ('all', 'All ${all.length}'),
          ], _show, (v) => setState(() => _show = v)),
          const SizedBox(height: 10),
          if (_rows == null && _error == null)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: CircularProgressIndicator(color: _lime)),
            ),
          if (_error != null) Text(_error!, style: _txt(13, color: _ember)),
          if (_rows != null && rows.isEmpty)
            const _Empty(
              icon: Icons.local_shipping_outlined,
              title: 'All paid',
              line: 'Supplier bills are added under Buying on the panel.',
            ),
          for (final (i, r) in rows.indexed) _rise(_row(r), i),
        ],
      ),
    );
  }

  Widget _row(Map<String, dynamic> r) {
    final billed = _bn(r['billed']);
    final paid = _bn(r['paid']) + _bn(r['credits']);
    final (label, fg, bg) = _bStatus('${r['status']}');
    return _Pressable(
      scale: 0.98,
      onTap: () async {
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
    elevation: 0,
          builder: (_) => _SupplierSheet(name: '${r['supplier']}'),
        );
        await _load();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _bn(r['overdue']) > 0 ? _ember.withOpacity(0.3) : _hairline),
        ),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: _amberPale, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.local_shipping_rounded, size: 19, color: _amber),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text('${r['supplier']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _txt(13.5, weight: FontWeight.w700, color: _ink)),
                ),
                Text(_ugx(_bn(r['owed'])), style: _txt(13.5, weight: FontWeight.w800, color: _ink)),
              ]),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: billed > 0 ? (paid / billed).clamp(0.0, 1.0).toDouble() : 1,
                  minHeight: 5,
                  backgroundColor: _hairline,
                  color: _lime,
                ),
              ),
              const SizedBox(height: 5),
              Row(children: [
                Expanded(
                  child: Text(
                      [
                        'Paid ${_shortUgx(paid)} of ${_shortUgx(billed)}',
                        if (_bn(r['overdue']) > 0) '${_shortUgx(_bn(r['overdue']))} late'
                        else if (r['nextDue'] != null) 'due ${_bDay(r['nextDue'])}',
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _txt(11, color: _mid)),
                ),
                _bPill(label, fg, bg),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// One supplier: what is owed, the bills to pay (each payable here), and
/// the statement.
class _SupplierSheet extends StatefulWidget {
  const _SupplierSheet({required this.name});
  final String name;

  @override
  State<_SupplierSheet> createState() => _SupplierSheetState();
}

class _SupplierSheetState extends State<_SupplierSheet> {
  Map<String, dynamic>? _d;
  String? _error;
  int? _paying;
  final _amount = TextEditingController();
  final _ref = TextEditingController();
  String _how = 'bank';
  bool _busy = false;
  String? _formError;
  String? _done;
  bool _twice = false;
  bool _again = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _amount.dispose();
    _ref.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/manager/books/supplier?name=${Uri.encodeQueryComponent(widget.name)}');
      if (mounted) setState(() => _d = r);
    } on _ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  int get _n => _bn(_amount.text.replaceAll(RegExp(r'[^0-9]'), ''));

  Future<void> _pay(Map<String, dynamic> bill) async {
    setState(() {
      _busy = true;
      _formError = null;
    });
    try {
      await _apiPost('/api/manager/supplier-bills/${_bn(bill['billId'])}/pay', {
        'amount': _n,
        'method': _how,
        'ref': _how == 'cash' ? '' : _ref.text.trim(),
        'date': _bToday(),
        'again': _again,
      });
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _paying = null;
        _twice = false;
        _again = false;
        _done = 'Paid ${_ugx(_n)} on ${bill['ref']}.';
        _amount.clear();
        _ref.clear();
      });
      await _load();
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _formError = e.message;
        if (e.code == 'ah_paid_twice') _twice = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = (_d?['account'] as Map?)?.cast<String, dynamic>();
    final lines = _bList(_d?['lines']).map((x) => (x as Map).cast<String, dynamic>()).toList();
    final open = lines.where((l) => l['billId'] != null && _bn(l['left']) > 0).toList()
      ..sort((x, y) => '${x['due'] ?? x['date']}'.compareTo('${y['due'] ?? y['date']}'));
    final today = _bToday();
    Widget fig(String k, int v, Color c) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: _tile, borderRadius: BorderRadius.circular(14), border: Border.all(color: _hairline)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(k, style: _txt(10.5, color: _mid)),
              const SizedBox(height: 2),
              Text(_shortUgx(v), maxLines: 1, style: _txt(13.5, weight: FontWeight.w800, color: c)),
            ]),
          ),
        );

    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 4, 16, MediaQuery.paddingOf(context).bottom + 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: _amberPale, borderRadius: BorderRadius.circular(14)),
              child: const Icon(Icons.local_shipping_rounded, size: 21, color: _amber),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(widget.name, style: _title(18, weight: FontWeight.w800))),
            if (a != null) ...[
              () {
                final (l, fg, bg) = _bStatus('${a['status']}');
                return _bPill(l, fg, bg);
              }(),
            ],
          ]),
          const SizedBox(height: 12),
          if (_d == null && _error == null)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: CircularProgressIndicator(color: _lime)),
            ),
          if (_error != null) Text(_error!, style: _txt(13, color: _ember)),
          if (a != null)
            Row(children: [
              fig('To pay', _bn(a['owed']), _ink),
              const SizedBox(width: 6),
              fig('Late', _bn(a['overdue']), _bn(a['overdue']) > 0 ? _ember : _green),
              const SizedBox(width: 6),
              fig('Billed', _bn(a['billed']), _ink),
              const SizedBox(width: 6),
              fig('Paid', _bn(a['paid']) + _bn(a['credits']), _green),
            ]),
          if (_done != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: _greenPale, borderRadius: BorderRadius.circular(14)),
              child: Text(_done!, style: _txt(12.5, weight: FontWeight.w600, color: _green)),
            ),
          ],
          if (open.isNotEmpty) ...[
            _bHead('BILLS TO PAY', trailing: '${open.length}'),
            for (final b in open) _bill(b, today),
          ],
          if (lines.isNotEmpty) ...[
            _bHead('STATEMENT', trailing: 'newest first'),
            Container(
              decoration: BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(children: [
                for (var i = 0; i < lines.length && i < 20; i++)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(border: i > 0 ? const Border(top: BorderSide(color: _hairline)) : null),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${lines[i]['what']}', style: _txt(12.5, weight: FontWeight.w700, color: _ink)),
                          Text('${_bDay(lines[i]['date'])} · ${lines[i]['ref']}',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: _txt(10.5, color: _mid)),
                        ]),
                      ),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text(_bn(lines[i]['paid']) > 0 ? '-${_ugx(_bn(lines[i]['paid']))}' : '+${_ugx(_bn(lines[i]['billed']))}',
                            style: _txt(12.5, weight: FontWeight.w800, color: _bn(lines[i]['paid']) > 0 ? _green : _ink)),
                        Text('Owes ${_shortUgx(_bn(lines[i]['balance']))}', style: _txt(10, color: _light)),
                      ]),
                    ]),
                  ),
              ]),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _bill(Map<String, dynamic> b, String today) {
    final late = b['due'] != null && '${b['due']}'.compareTo(today) < 0;
    final open = _paying == _bn(b['billId']);
    final ok = !_busy && _n > 0 && _n <= _bn(b['left']) && (_how == 'cash' || _ref.text.trim().length >= 3);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: late ? _ember.withOpacity(0.35) : _hairline),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Bill ${b['ref']}', style: _txt(13, weight: FontWeight.w700, color: _ink)),
              Text(
                  '${_bDay(b['date'])}${b['due'] != null ? ' · ${late ? 'late since' : 'due'} ${_bDay(b['due'])}' : ''}',
                  style: _txt(11.5, color: late ? _ember : _mid)),
            ]),
          ),
          Text(_ugx(_bn(b['left'])), style: _txt(13.5, weight: FontWeight.w800, color: _ink)),
          const SizedBox(width: 8),
          if (!open)
            _Pressable(
              scale: 0.95,
              onTap: () => setState(() {
                _paying = _bn(b['billId']);
                _amount.text = _MoneyFormatter.show(_bn(b['left']));
                _formError = null;
                _done = null;
                _twice = false;
              }),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(color: _lime, borderRadius: BorderRadius.circular(18)),
                child: Text('Pay', style: _txt(12.5, weight: FontWeight.w800, color: _onLime)),
              ),
            ),
        ]),
        if (open) ...[
          const SizedBox(height: 10),
          _Field(
            controller: _amount,
            hint: 'Amount (UGX)',
            keyboardType: TextInputType.number,
            inputFormatters: [_MoneyFormatter()],
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          _bChoice(const [
            ('bank', 'Bank'),
            ('cheque', 'Cheque'),
            ('mtn_momo', 'MTN'),
            ('airtel_money', 'Airtel'),
            ('cash', 'Cash'),
          ], _how, (v) => setState(() => _how = v)),
          if (_how != 'cash') ...[
            const SizedBox(height: 8),
            _Field(
              controller: _ref,
              hint: _how == 'cheque' ? 'Cheque number' : _how == 'bank' ? 'Slip number' : 'Code in the SMS',
              capitalisation: TextCapitalization.characters,
              onChanged: (_) => setState(() {}),
            ),
          ],
          if (_n > _bn(b['left'])) ...[
            const SizedBox(height: 6),
            Text('Only ${_ugx(_bn(b['left']))} is left to pay on this bill.', style: _txt(12, color: _ember)),
          ],
          if (_formError != null) ...[
            const SizedBox(height: 8),
            Text(_formError!, style: _txt(12.5, color: _ember, height: 1.4)),
          ],
          if (_twice)
            _bTick('It is a second payment, not the same one again', _again,
                () => setState(() => _again = !_again)),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: _Pressable(
                scale: 0.98,
                onTap: () => setState(() => _paying = null),
                child: Container(
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: _tile, borderRadius: BorderRadius.circular(14), border: Border.all(color: _hairline)),
                  child: Text('Cancel', style: _txt(14, weight: FontWeight.w600, color: _inkSoft)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: _bButton('Pay ${_shortUgx(_n)}', ok ? () => _pay(b) : null, busy: _busy)),
          ]),
        ],
      ]),
    );
  }
}


// ═══════════════════════════════════════════════════════════════
//  OWNER APPROVAL — loans and big supplier payments waiting for a yes
// ═══════════════════════════════════════════════════════════════

/// Red alerts: the store did not give all of an order. Each shows
/// everything and stays until the manager deletes it.
class _StoreAlerts extends StatefulWidget {
  const _StoreAlerts();

  @override
  State<_StoreAlerts> createState() => _StoreAlertsState();
}

class _StoreAlertsState extends State<_StoreAlerts> with _Live<_StoreAlerts> {
  @override
  void onPulse() => _load();

  List<Map<String, dynamic>> _list = const [];
  int? _busy;
  bool _all = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/manager/store-alerts');
      if (!mounted) return;
      setState(() => _list = [
            for (final a in (r['alerts'] as List? ?? const []))
              (a as Map).cast<String, dynamic>(),
          ]);
    } on _ApiError {
      // Older plugin, or offline: what is on the screen stays.
    }
  }

  Future<void> _delete(int id) async {
    setState(() => _busy = id);
    try {
      await _apiPost('/api/manager/store-alerts/$id/delete', {});
      HapticFeedback.mediumImpact();
      if (mounted) {
        setState(() => _list = [
              for (final a in _list)
                if (_bn(a['id']) != id) a,
            ]);
      }
    } on _ApiError catch (e) {
      if (mounted) _toast(context, e.message, bad: true);
    }
    if (mounted) setState(() => _busy = null);
  }

  String _q(dynamic v) {
    final n = (v as num?) ?? 0;
    return n == n.roundToDouble() ? '${n.toInt()}' : '$n';
  }

  Widget _fact(String k, String v) => v.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text.rich(TextSpan(children: [
            TextSpan(text: '$k: ', style: _txt(13.5, color: _mid)),
            TextSpan(text: v, style: _txt(13.5, weight: FontWeight.w700, color: _ink)),
          ])),
        );

  @override
  Widget build(BuildContext context) {
    if (_list.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final a in _all ? _list : _list.take(3)) _card(a),
        if (!_all && _list.length > 3)
          _Pressable(
            onTap: () => setState(() => _all = true),
            child: Container(
              height: 46,
              margin: const EdgeInsets.only(bottom: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _ember),
              ),
              child: Text('Show ${_list.length - 3} more red alerts',
                  style: _txt(14, weight: FontWeight.w700, color: _ember)),
            ),
          ),
      ],
    );
  }

  Widget _card(Map<String, dynamic> a) {
    final id = _bn(a['id']);
    final items = [
      for (final i in (a['items'] as List? ?? const [])) (i as Map).cast<String, dynamic>(),
    ];
    final who = ['${a['customer'] ?? ''}', '${a['phone'] ?? ''}'].where((x) => x.isNotEmpty).join(' · ');
    final no = '${a['orderNo'] ?? ''}';
    final when = '${a['at'] ?? ''}';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _emberPale,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _ember, width: 2),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.error_rounded, size: 26, color: _ember),
          const SizedBox(width: 10),
          Expanded(
            child: Text('${no.isEmpty ? '' : '$no · '}${a['title'] ?? ''}',
                style: _title(16, color: _ember)),
          ),
        ]),
        if (who.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(who, style: _txt(13.5, color: _inkSoft)),
        ],
        const SizedBox(height: 10),
        for (final i in items)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${i['name']}', style: _txt(14, weight: FontWeight.w700, color: _ink)),
              const SizedBox(height: 4),
              Wrap(spacing: 14, runSpacing: 4, children: [
                Text('Ordered ${_q(i['ordered'])}', style: _txt(13, color: _mid)),
                Text('Given ${_q(i['given'])}', style: _txt(13, color: _mid)),
                if (((i['missing'] as num?) ?? 0) > 0)
                  Text('Not given ${_q(i['missing'])}',
                      style: _txt(13, weight: FontWeight.w800, color: _ember)),
              ]),
            ]),
          ),
        if (items.isEmpty) Text('${a['note'] ?? ''}', style: _txt(13.5, color: _ink)),
        _fact('Why', '${a['reason'] ?? ''}'),
        _fact('Store person', '${a['by'] ?? ''}'),
        _fact('When', _when(when)),
        if (_bn(a['moneyBack']) > 0) _fact('Give back to customer', _ugx(_bn(a['moneyBack']))),
        if (_bn(a['offLoan']) > 0) _fact('Taken off the credit', _ugx(_bn(a['offLoan']))),
        const SizedBox(height: 12),
        _Pressable(
          onTap: _busy == null ? () => _delete(id) : null,
          child: Container(
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: _ember, borderRadius: BorderRadius.circular(14)),
            child: Text(_busy == id ? 'Deleting…' : 'Delete this alert',
                style: _txt(15, weight: FontWeight.w800, color: _white)),
          ),
        ),
      ]),
    );
  }
}

/// On the home screen when something waits for this person to decide.
/// "Discount asked": a customer placed an order and asked for money off.
/// Only the manager answers. Give (the amount can be changed) or Refuse;
/// the customer gets a notification and an SMS either way.
class _DiscountsCard extends StatefulWidget {
  const _DiscountsCard();

  @override
  State<_DiscountsCard> createState() => _DiscountsCardState();
}

class _DiscountsCardState extends State<_DiscountsCard> with _Live<_DiscountsCard> {
  @override
  void onPulse() => _load();

  List<Map<String, dynamic>> _list = const [];
  int? _busy;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/manager/discounts');
      if (!mounted) return;
      setState(() => _list = [
            for (final d in (r['discounts'] as List? ?? const []))
              (d as Map).cast<String, dynamic>(),
          ]);
    } on _ApiError {
      // Older plugin, or offline: nothing to show.
    }
  }

  Future<void> _answer(Map<String, dynamic> d, bool yes) async {
    final amount = TextEditingController(text: _MoneyFormatter.show(_bn(d['asked'])));
    final note = TextEditingController();
    final go = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) {
          final v = _bn(amount.text.replaceAll(RegExp('[^0-9]'), ''));
          final total = _bn(d['total']);
          final ok = !yes || (v > 0 && v < total);
          return AlertDialog(
          scrollable: true,
        elevation: 0,
            backgroundColor: _white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: Text(yes ? 'Give a discount' : 'Refuse the discount',
                style: _title(18, weight: FontWeight.w800)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('${d['customer']} · ${d['orderNo']} · ${_ugx(total)}'
                    '${'${d['item'] ?? ''}'.isNotEmpty ? ' · On: ${d['item']}' : ''}',
                    style: _txt(13, color: _mid)),
                const SizedBox(height: 10),
                // The whole order; the item asked for is marked.
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 220),
                  child: Container(
                    decoration: BoxDecoration(
                        border: Border.all(color: _hairline),
                        borderRadius: BorderRadius.circular(14)),
                    child: SingleChildScrollView(
                      child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final it in (d['items'] as List? ?? const []))
                          Builder(builder: (_) {
                            final m = (it as Map).cast<String, dynamic>();
                            final on = _bn(d['itemId']) > 0
                                ? _bn(m['productId']) == _bn(d['itemId'])
                                : '${d['item'] ?? ''}'.isNotEmpty && '${d['item']}' == '${m['name']}';
                            final q = (m['qty'] as num?) ?? 0;
                            return Container(
                              color: on ? _amberPale : null,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              child: Row(children: [
                                Expanded(
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text('${m['name']}',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: _txt(13, weight: FontWeight.w700, color: _ink)),
                                    Text('${q == q.roundToDouble() ? q.toInt() : q} ${m['unit'] ?? ''}'
                                        '${_bn(m['price']) > 0 ? ' × ${_ugx(_bn(m['price']))}' : ''}',
                                        style: _txt(12, color: _mid)),
                                    if (on)
                                      Text('Discount asked: −${_ugx(_bn(d['asked']))}',
                                          style: _txt(12, weight: FontWeight.w800, color: _amber)),
                                  ]),
                                ),
                                Text(_ugx(_bn(m['total'])),
                                    style: _txt(13, weight: FontWeight.w800, color: _ink)),
                              ]),
                            );
                          }),
                      ],
                    ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (yes) ...[
                  _Field(
                    controller: amount,
                    hint: 'Amount off (UGX)',
                    keyboardType: TextInputType.number,
                    inputFormatters: [_MoneyFormatter()],
                    onChanged: (_) => set(() {}),
                  ),
                  const SizedBox(height: 6),
                  Text(ok ? 'They will pay ${_ugx(total - v)}.' : 'Must be less than ${_ugx(total)}.',
                      style: _txt(12.5, weight: FontWeight.w700, color: ok ? _green : _ember)),
                  const SizedBox(height: 10),
                ],
                _Field(controller: note, hint: 'Message to the customer (if you want)'),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => _Shut(c).pop(false),
                  child: Text('Back', style: _txt(14, weight: FontWeight.w700, color: _mid))),
              TextButton(
                  onPressed: ok ? () => _Shut(c).pop(true) : null,
                  child: Text(yes ? 'Give it' : 'Refuse',
                      style: _txt(14, weight: FontWeight.w800, color: yes ? _green : _ember))),
            ],
          );
        },
      ),
    );
    final give = _bn(amount.text.replaceAll(RegExp('[^0-9]'), ''));
    final msg = note.text.trim();
    _later(amount);
    _later(note);
    if (go != true || !mounted) return;
    setState(() => _busy = _bn(d['id']));
    try {
      await _apiPost('/api/manager/discounts/${d['id']}/${yes ? 'approve' : 'reject'}', {
        if (yes) 'amount': give,
        'note': msg,
      });
      HapticFeedback.mediumImpact();
      if (mounted) _toast(context, yes ? 'Discount given. The customer was told.' : 'Refused. The customer was told.');
    } on _ApiError catch (e) {
      if (mounted) _toast(context, e.message, bad: true);
    }
    if (!mounted) return;
    setState(() => _busy = null);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_list.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _bHead('DISCOUNT ASKED', trailing: '${_list.length} waiting'),
        for (final (i, d) in _list.indexed) _rise(_card(d), i),
      ]),
    );
  }

  Widget _card(Map<String, dynamic> d) {
    final items = [
      for (final it in (d['items'] as List? ?? const [])) (it as Map).cast<String, dynamic>(),
    ];
    final busy = _busy == _bn(d['id']);
    final total = _bn(d['total']);
    final asked = _bn(d['asked']);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(18),),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: const _Flat(colors: [Color(0xFFFCF2DF), Color(0xFFFCF2DF)]),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.local_offer_rounded, size: 20, color: Color(0xFF98560B)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${d['customer']}',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: _txt(14, weight: FontWeight.w800, color: _ink)),
              Text('${d['orderNo']} · ${items.length} ${items.length == 1 ? 'item' : 'items'} · ${_ugx(total)}',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: _txt(11.5, color: _mid)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('Asks', style: _txt(10.5, color: _mid)),
            Text('-${_ugx(asked)}', style: _txt(14.5, weight: FontWeight.w800, color: _amber)),
          ]),
        ]),
        // Asked on one item: say which, plainly.
        if ('${d['item'] ?? ''}'.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            decoration: BoxDecoration(color: _amberPale, borderRadius: BorderRadius.circular(14)),
            child: Text('Discount on: ${d['item']}',
                style: _txt(13, weight: FontWeight.w800, color: _amber)),
          ),
        ],
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(color: _tile, borderRadius: BorderRadius.circular(14)),
          child: Column(children: [
            for (final it in items.take(4))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(children: [
                  Expanded(
                    child: Text('${it['qty']} × ${it['name']}',
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: _txt(12, color: _inkSoft)),
                  ),
                  Text(_ugx(_bn(it['total'])), style: _txt(12, weight: FontWeight.w700, color: _ink)),
                ]),
              ),
            if (items.length > 4)
              Align(
                alignment: Alignment.centerLeft,
                child: Text('and ${items.length - 4} more', style: _txt(11.5, color: _mid)),
              ),
          ]),
        ),
        if ('${d['note'] ?? ''}'.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('"${d['note']}"', style: _txt(12.5, color: _inkSoft, height: 1.4)),
        ],
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: _Pressable(
              scale: 0.98,
              onTap: busy ? null : () => _answer(d, false),
              child: Container(
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: _emberPale, borderRadius: BorderRadius.circular(14)),
                child: Text('Refuse', style: _txt(14.5, weight: FontWeight.w700, color: _ember)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: _bButton('Give discount', busy ? null : () => _answer(d, true), busy: busy)),
        ]),
      ]),
    );
  }
}

class _ApprovalsCard extends StatefulWidget {
  const _ApprovalsCard();

  @override
  State<_ApprovalsCard> createState() => _ApprovalsCardState();
}

class _ApprovalsCardState extends State<_ApprovalsCard> with _Live<_ApprovalsCard> {
  @override
  void onPulse() => _load();

  List<Map<String, dynamic>> _rows = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/approvals?status=pending');
      if (mounted) {
        setState(() => _rows = _bList(r['approvals'])
            .map((x) => (x as Map).cast<String, dynamic>())
            .where((a) => a['canDecide'] == true)
            .toList());
      }
    } on _ApiError {/* an older shop: nothing to show */}
  }

  @override
  Widget build(BuildContext context) {
    if (_rows.isEmpty) return const SizedBox.shrink();
    final total = _rows.fold<int>(0, (n, a) => n + _bn(a['amount']));
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: _Pressable(
        scale: 0.99,
        onTap: () async {
          await showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            backgroundColor: Colors.transparent,
    elevation: 0,
            builder: (_) => const _ApprovalsSheet(),
          );
          await _load();
        },
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: _amberPale,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _amber.withOpacity(0.35)),
          ),
          child: Row(children: [
            Container(
              width: 42,
              height: 42,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: _amber, shape: BoxShape.circle),
              child: Text('${_rows.length}', style: _title(17, weight: FontWeight.w800, color: _white)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Waiting for your approval', style: _title(14.5, weight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(
                    '${_rows.take(2).map((a) => a['partyName']).join(', ')}${_rows.length > 2 ? ' and more' : ''} · ${_shortUgx(total)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _txt(12, color: _inkSoft)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: _amber),
          ]),
        ),
      ),
    );
  }
}

/// Everything waiting, with what the owner needs to decide each.
class _ApprovalsSheet extends StatefulWidget {
  const _ApprovalsSheet();

  @override
  State<_ApprovalsSheet> createState() => _ApprovalsSheetState();
}

class _ApprovalsSheetState extends State<_ApprovalsSheet> {
  List<Map<String, dynamic>>? _rows;
  String _show = 'pending';
  String? _error;
  String? _done;
  int _busy = 0;
  int _refusing = 0;
  final _why = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _why.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/approvals?status=$_show');
      if (mounted) {
        setState(() {
          _rows = _bList(r['approvals']).map((x) => (x as Map).cast<String, dynamic>()).toList();
          _error = null;
        });
      }
    } on _ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _decide(Map<String, dynamic> a, bool approve) async {
    setState(() {
      _busy = _bn(a['id']);
      _error = null;
    });
    try {
      final r = await _apiPost('/api/approvals/${a['id']}/decide', {'approve': approve, 'note': approve ? '' : _why.text.trim()});
      HapticFeedback.mediumImpact();
      final ap = (r['approval'] as Map?)?.cast<String, dynamic>() ?? {};
      if (!mounted) return;
      _why.clear();
      setState(() {
        _busy = 0;
        _refusing = 0;
        _done = approve
            ? 'Approved ${_ugx(_bn(a['amount']))} for ${a['partyName']}.${ap['receipt'] != null ? ' Receipt ${ap['receipt']}.' : ''}'
            : 'Refused. ${a['requestedBy']} has been told.';
      });
      await _load();
    } on _ApiError catch (e) {
      if (mounted) setState(() {
        _busy = 0;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 4, 16, MediaQuery.paddingOf(context).bottom + 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Owner approval', style: _title(20, weight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text('Credit only goes ahead when you say yes.', style: _txt(12.5, color: _mid)),
          const SizedBox(height: 12),
          _bChoice(const [('pending', 'Waiting'), ('approved', 'Approved'), ('rejected', 'Refused')], _show, (v) {
            setState(() {
              _show = v;
              _rows = null;
            });
            _load();
          }),
          if (_done != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: _greenPale, borderRadius: BorderRadius.circular(14)),
              child: Text(_done!, style: _txt(12.5, weight: FontWeight.w600, color: _green)),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(_error!, style: _txt(12.5, color: _ember, height: 1.4)),
          ],
          const SizedBox(height: 10),
          if (rows == null)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: CircularProgressIndicator(color: _lime)),
            )
          else if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(_show == 'pending' ? 'Nothing is waiting for you.' : 'Nothing here.',
                  textAlign: TextAlign.center, style: _txt(13, color: _mid)),
            )
          else
            for (final (i, a) in rows.indexed) _rise(_card(a), i),
        ]),
      ),
    );
  }

  Widget _card(Map<String, dynamic> a) {
    final cu = (a['customer'] as Map?)?.cast<String, dynamic>();
    final hist = _bList(a['history']).map((x) => (x as Map).cast<String, dynamic>()).toList();
    final over = cu != null && _bn(cu['after']) > _bn(cu['limit']);
    final pending = a['status'] == 'pending';
    final refusing = _refusing == _bn(a['id']);
    Widget fig(String k, String v, Color c) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: _txt(10.5, color: _mid)),
            Text(v, maxLines: 1, style: _txt(13, weight: FontWeight.w800, color: c)),
          ]),
        );
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: pending ? _amber.withOpacity(0.35) : _hairline),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Text('${a['partyName']}', style: _txt(14, weight: FontWeight.w800, color: _ink)),
          ),
          _bPill(a['kind'] == 'credit_sale' ? 'Credit' : 'Supplier', _blue, _bluePale),
        ]),
        const SizedBox(height: 4),
        Text(
            '${a['orderNo'] ?? ''}${a['orderNo'] != null ? ' · ' : ''}asked by ${a['requestedBy']} · ${_when('${a['requestedAt']}')}',
            style: _txt(11.5, color: _mid)),
        const SizedBox(height: 8),
        Text(_ugx(_bn(a['amount'])), style: _title(22, weight: FontWeight.w800)),
        if (_bn(a['paidNow']) > 0)
          Text('Order ${_ugx(_bn(a['total']))} · ${_ugx(_bn(a['paidNow']))} paid now', style: _txt(11.5, color: _inkSoft)),
        if (cu != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: _tile, borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              fig('Not paid', _shortUgx(_bn(cu['owed'])), _ink),
              fig('Limit', _shortUgx(_bn(cu['limit'])), _ink),
              fig('Late', _bn(cu['overdue']) > 0 ? _shortUgx(_bn(cu['overdue'])) : 'Nothing', _bn(cu['overdue']) > 0 ? _ember : _green),
              fig('After', _shortUgx(_bn(cu['after'])), over ? _ember : _ink),
            ]),
          ),
          if (over || _bn(cu['overdue']) > 0) ...[
            const SizedBox(height: 8),
            Text(
                [
                  if (over) 'Goes ${_ugx(_bn(cu['after']) - _bn(cu['limit']))} over the limit.',
                  if (_bn(cu['overdue']) > 0) '${_ugx(_bn(cu['overdue']))} already late.',
                ].join(' '),
                style: _txt(12, weight: FontWeight.w700, color: _ember)),
          ],
          const SizedBox(height: 8),
          Text('Paid in the last 90 days: ${_ugx(_bn(a['paidIn90']))}', style: _txt(11.5, weight: FontWeight.w600, color: _inkSoft)),
          for (final l in hist.take(4))
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Row(children: [
                Expanded(child: Text('${_bDay(l['date'])} · ${l['what']}', style: _txt(11, color: _mid))),
                Text(_bn(l['credit']) > 0 ? '-${_shortUgx(_bn(l['credit']))}' : '+${_shortUgx(_bn(l['debit']))}',
                    style: _txt(11, weight: FontWeight.w700, color: _bn(l['credit']) > 0 ? _green : _ink)),
              ]),
            ),
        ],
        if (!pending) ...[
          const SizedBox(height: 8),
          Text(
              '${a['status'] == 'approved' ? 'Approved' : a['status'] == 'rejected' ? 'Refused' : 'Paid another way'}${a['decidedBy'] != null ? ' by ${a['decidedBy']}' : ''}${a['note'] != null ? ': “${a['note']}”' : ''}',
              style: _txt(12, weight: FontWeight.w600, color: a['status'] == 'approved' ? _green : _ember)),
        ] else if (a['canDecide'] != true) ...[
          const SizedBox(height: 8),
          Text(a['mine'] == true ? 'You asked for this. The owner decides it.' : 'More than you can approve.',
              style: _txt(12, color: _mid)),
        ] else if (refusing) ...[
          const SizedBox(height: 10),
          _Field(controller: _why, hint: 'Why? Accounts reads this.', autofocus: true, onChanged: (_) => setState(() {})),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: _bButton('Back', () => setState(() => _refusing = 0), tint: _mid)),
            const SizedBox(width: 8),
            Expanded(child: _bButton('Refuse', _why.text.trim().length >= 3 ? () => _decide(a, false) : null, tint: _ember, busy: _busy == _bn(a['id']))),
          ]),
        ] else ...[
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _bButton('Refuse', () => setState(() => _refusing = _bn(a['id'])), tint: _ember)),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: _bButton('Approve', () => _decide(a, true), busy: _busy == _bn(a['id']))),
          ]),
        ],
      ]),
    );
  }
}

/// "App version 1.4.0 (12)": so the shop can tell who has an old app.
/// The shop screen writes it when the app opens.
class _VersionLine extends StatelessWidget {
  const _VersionLine();

  @override
  Widget build(BuildContext context) => FutureBuilder<SharedPreferences>(
        future: SharedPreferences.getInstance(),
        builder: (_, p) {
          final v = p.data?.getString('alhadeed.appVersion');
          return Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(v == null ? '' : 'App version $v',
                textAlign: TextAlign.center, style: _txt(12, color: _light)),
          );
        },
      );
}

// ═══════════════════════════════════════════════════════════════
//  LIVE: new orders show by themselves
//
//  Every 4 seconds, while the app is open on the screen, one small
//  question to the shop: did anything happen? When it did (a new
//  order, a payment), every list on the screen loads again, quietly.
// ═══════════════════════════════════════════════════════════════

class _Pulse extends ChangeNotifier with WidgetsBindingObserver {
  factory _Pulse() => _instance;
  _Pulse._();
  static final _Pulse _instance = _Pulse._();

  Timer? _timer;
  int? _last;
  bool _asking = false;
  bool _watching = false;

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    _start();
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) _stop();
  }

  void _start() {
    if (!_watching) {
      WidgetsBinding.instance.addObserver(this);
      _watching = true;
    }
    _timer ??= Timer.periodic(const Duration(seconds: 4), (_) => _ask());
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    if (_watching) {
      WidgetsBinding.instance.removeObserver(this);
      _watching = false;
    }
  }

  // The app in the background: stop asking. Back on screen: ask now.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (hasListeners) {
        _timer ??= Timer.periodic(const Duration(seconds: 4), (_) => _ask());
        _ask();
      }
    } else if (state == AppLifecycleState.paused) {
      _timer?.cancel();
      _timer = null;
    }
  }

  Future<void> _ask() async {
    if (_asking || !_Session().signedIn) return;
    _asking = true;
    try {
      final r = await _apiGet('/api/pulse');
      final at = (r['at'] as num?)?.toInt() ?? 0;
      final was = _last;
      _last = at;
      if (was != null && was != at) notifyListeners();
    } catch (_) {
      // Offline or an older shop: try again next time.
    } finally {
      _asking = false;
    }
  }
}

/// A screen with a list: loads again when the shop changes.
mixin _Live<T extends StatefulWidget> on State<T> {
  void onPulse();

  void _heard() {
    if (mounted) onPulse();
  }

  @override
  void initState() {
    super.initState();
    _Pulse().addListener(_heard);
  }

  @override
  void dispose() {
    _Pulse().removeListener(_heard);
    super.dispose();
  }
}

// ═══════════════════════════════════════════════════════════════
//  TODAY — the day's money in full, from the dashboard the home
//  screen already loaded. Opens when the money card is tapped.
// ═══════════════════════════════════════════════════════════════
class _TodaySheet extends StatelessWidget {
  const _TodaySheet(this.d);
  final Map<String, dynamic> d;

  @override
  Widget build(BuildContext context) {
    Widget line(IconData icon, String label, String value, Color tone,
            {String? sub}) =>
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _hairline),
          ),
          child: Row(children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: tone.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 19, color: tone),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: _txt(13.5, weight: FontWeight.w700, color: _ink)),
                  if (sub != null) Text(sub, style: _txt(11.5, color: _mid)),
                ],
              ),
            ),
            Text(value, style: _title(16, weight: FontWeight.w800, color: tone)),
          ]),
        );

    final recv = _bn(d['receivable']);
    final pay = _bn(d['payable']);
    final lateIn = _bn(d['overdueIn']);
    final lateOut = _bn(d['overdueOut']);

    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            18, 6, 18, MediaQuery.paddingOf(context).bottom + 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Today', style: _title(22, weight: FontWeight.w800)),
            const SizedBox(height: 12),
            // The day's sales, big, on the shop's green.
            Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              decoration: BoxDecoration(
                  color: _lime, borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Sales today',
                      style: _txt(12.5,
                          weight: FontWeight.w700,
                          color: _onLime.withOpacity(0.78))),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(_ugx(_bn(d['salesToday'])),
                        style:
                            _title(30, weight: FontWeight.w800, color: _onLime)),
                  ),
                  const SizedBox(height: 4),
                  Text('${d['ordersToday'] ?? 0} orders today',
                      style: _txt(12.5, color: _onLime.withOpacity(0.78))),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('MONEY COMING IN',
                style: _txt(11.5, weight: FontWeight.w800, color: _mid)),
            const SizedBox(height: 8),
            line(Icons.south_west_rounded, 'Owed to the shop', _ugx(recv),
                _green, sub: 'What customers still owe on credit'),
            if (lateIn > 0)
              line(Icons.error_outline_rounded, 'Late coming in', _ugx(lateIn),
                  _ember, sub: 'Credit past its pay-by day'),
            const SizedBox(height: 10),
            Text('MONEY GOING OUT',
                style: _txt(11.5, weight: FontWeight.w800, color: _mid)),
            const SizedBox(height: 8),
            line(Icons.north_east_rounded, 'The shop owes', _ugx(pay), _amber,
                sub: 'Suppliers and bills not yet paid'),
            if (lateOut > 0)
              line(Icons.error_outline_rounded, 'Late going out', _ugx(lateOut),
                  _ember, sub: 'Bills past their due day'),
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
