// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

// ╔═══════════════════════════════════════════════════════════════╗
// ║  NAME THIS CUSTOM WIDGET:   AlHadeedCompany                   ║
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
//     AlHadeedCompany
//
// Spelling and capitals both matter. Then switch on "Width and Height
// (required)" — this widget already accepts them — and Save.
//
// A company account: its people, its orders, its limit.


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
//  al_hadeed_orders.dart and al_hadeed_manager.dart.
//
//  On a real phone `localhost` means the phone itself, so while testing
//  use the computer's LAN address: http://192.168.1.14:4000
// ═══════════════════════════════════════════════════════════════
const String _apiBase = 'https://admin.alhadeed-ug.com';

// Everything from here down to the screen itself is repeated, identically,
// in all five screen files. That is deliberate: FlutterFlow generates
// `custom_code/widgets/index.dart` as a list of
// `export 'al_hadeed_company.dart' show AlHadeedCompany;` lines, so a widget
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
  /// Set when this phone was added by the customer: { name, phone }.
  Map? get member => user?['member'] as Map?;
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
//  SCREEN 4 OF 4 — THE COMPANY (and the account)
// ═══════════════════════════════════════════════════════════════

/// Two screens in one, chosen by who is signed in.
///
/// A **company owner** gets the staff register: who may order in the
/// company's name, what each of them may spend, and every order they
/// have placed. Adding, suspending and re-limiting are all sheets.
///
/// Everyone else — an individual customer, or a company's own staff —
/// gets their account: who they are, what their ceiling is, and the way
/// out. There is no point showing a buyer a register they cannot edit.
class AlHadeedCompany extends StatefulWidget {
  const AlHadeedCompany({super.key, this.width, this.height});

  /// FlutterFlow fills these in from the canvas when "Width and Height"
  /// is switched on. They are not something to wire up, but the
  /// constructor has to accept them or saving fails with:
  /// Parameter "width" not found.
  final double? width;
  final double? height;

  @override
  State<AlHadeedCompany> createState() => _AlHadeedCompanyState();
}

class _AlHadeedCompanyState extends State<AlHadeedCompany> {
  bool _sessionRead = false;
  List<Map<String, dynamic>> _staff = [];
  List<Map<String, dynamic>> _orders = [];
  Map<String, dynamic>? _company;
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
    if (!_Session().isCompanyOwner) {
      setState(() => _loading = false);
      return;
    }
    await _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final company = await _apiGet('/api/company');
      final staff = await _apiGet('/api/company/staff');
      final orders = await _apiGet('/api/company/orders');
      if (!mounted) return;
      setState(() {
        _company = company['company'] as Map<String, dynamic>?;
        _staff = (staff['staff'] as List).cast<Map<String, dynamic>>();
        _orders = (orders['orders'] as List).cast<Map<String, dynamic>>();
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

  Future<void> _openAddStaff() => showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
    elevation: 0,
        builder: (_) => const _StaffSheet(),
      ).then((added) {
        if (added == true) _load();
      });

  Future<void> _openStaff(Map<String, dynamic> member) =>
      showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
    elevation: 0,
        builder: (_) => _StaffSheet(member: member),
      ).then((changed) {
        if (changed == true) _load();
      });

  Future<void> _openSignIn() async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
    elevation: 0,
      builder: (_) => const _SignInSheet(),
    );
    if (ok == true && mounted) await _boot();
  }

  Future<void> _openProfile() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
    elevation: 0,
        builder: (_) => const _ProfileSheet(),
      ).then((_) {
        if (!_Session().signedIn && mounted) {
          Navigator.of(context).pushReplacement(PageRouteBuilder(
            pageBuilder: (_, __, ___) => const AlHadeedShop(),
            transitionDuration: Duration.zero,
          ));
        }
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
    final owner = _Session().isCompanyOwner;
    // The Rewards tab in the bottom bar opens this page.
    if (_Session().signedIn &&
        ModalRoute.of(context)?.settings.arguments == 'rewards') {
      return SizedBox(
        width: widget.width ?? mq.size.width,
        height: widget.height ?? mq.size.height,
        child: const _RewardsPage(tab: true),
      );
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
                  title: 'Account',
                  guide: 'account',
                  // This page shows the credit in its own card.
                  loan: false,
                  subtitle: owner
                      ? '${_Session().companyName} · Owner view'
                      : 'Your account',
                  trailing: _Pressable(
                    scale: 0.9,
                    onTap: _Session().signedIn ? _openProfile : _openSignIn,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: _liquid(circle: true, onDark: true),
                      child: const Icon(Icons.person_outline_rounded,
                          size: 19, color: _onLime),
                    ),
                  ),
                ),
                Expanded(child: owner ? _ownerBody(mq) : _accountBody()),
              ],
            ),
            bottomNavigationBar: const _BottomBar(current: 'company'),
          ),
        ),
      ),
    );
  }

  // --- The owner's register ---------------------------------------------

  Widget _ownerBody(MediaQueryData mq) {
    if (_loading) {
      return ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        children: [
          _Skeleton(mq.size.width - 28, 78, radius: 16),
          const SizedBox(height: 16),
          for (var i = 0; i < 4; i++) ...[
            _Skeleton(mq.size.width - 28, 72, radius: 16),
            const SizedBox(height: 10),
          ],
        ],
      );
    }

    if (_error != null) {
      return _Empty(
        icon: Icons.cloud_off_rounded,
        tone: _ember,
        title: "Couldn't load the company",
        line: _error!,
        action: 'Try again',
        onAction: _load,
      );
    }

    final active = _staff.where((s) => s['status'] == 'active').length;
    final spent = _orders.fold<int>(
        0, (n, o) => n + ((o['total'] as num?)?.toInt() ?? 0));

    return RefreshIndicator(
      color: _lime,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        children: [
          const _CreditCard(),
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: _LevelCard(),
          ),
          // What the owner opened the app to see.
          Row(
            children: [
              Expanded(
                  child: _stat('Staff who can order', '$active',
                      'of ${_staff.length}')),
              const SizedBox(width: 10),
              Expanded(
                  child: _stat('Orders in the company name',
                      '${_orders.length}', 'all time')),
            ],
          ),
          const SizedBox(height: 10),
          _stat('Spent through the company', _shortUgx(spent),
              _ugx(spent), wide: true),

          const SizedBox(height: 22),
          Row(
            children: [
              Text('COMPANY STAFF',
                  style:
                      _txt(11.5, weight: FontWeight.w700, color: _light)),
              const Spacer(),
              _Pressable(
                scale: 0.94,
                onTap: _openAddStaff,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 7),
                  decoration: _liquid(tint: _lime, radius: 14),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.add_rounded, size: 15, color: _onLime),
                      const SizedBox(width: 5),
                      Text('Add staff',
                          style: _txt(12.5,
                              weight: FontWeight.w700, color: _onLime)),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (_staff.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                'Nobody yet. Add a buyer.',
                style: _txt(13.5, color: _mid, height: 1.5),
              ),
            )
          else
            for (final member in _staff) _staffCard(member),

          const SizedBox(height: 22),
          Text('ALL COMPANY ORDERS',
              style: _txt(11.5, weight: FontWeight.w700, color: _light)),
          const SizedBox(height: 10),
          if (_orders.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text('No orders in the company name yet.',
                  style: _txt(13.5, color: _mid)),
            )
          else
            for (final (i, o) in _orders.indexed) _rise(_orderRow(o), i),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, String sub, {bool wide = false}) =>
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _txt(11.5, color: _mid, height: 1.3)),
            const SizedBox(height: 6),
            Text(value, style: _title(wide ? 22 : 20, weight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(sub, style: _txt(11.5, color: _light)),
          ],
        ),
      );

  Widget _staffCard(Map<String, dynamic> m) {
    final suspended = m['status'] != 'active';
    final limit = (m['spendingLimit'] as num?)?.toInt();

    return _Pressable(
      scale: 0.98,
      onTap: () => _openStaff(m),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: suspended ? _tile : _brandPale,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                (m['fullName'] as String? ?? '?')
                    .characters
                    .first
                    .toUpperCase(),
                style: _title(17,
                    weight: FontWeight.w800,
                    color: suspended ? _light : _brandDark),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m['fullName'] as String? ?? '',
                      style: _txt(14.5,
                          weight: FontWeight.w600,
                          color: suspended ? _mid : _ink)),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (m['staffRole'] != null) '${m['staffRole']}',
                      if (limit != null)
                        'limit ${_shortUgx(limit)}'
                      else
                        'no limit',
                    ].join(' · '),
                    style: _txt(12, color: _mid),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${m['orderCount'] ?? 0} orders · '
                    '${_shortUgx((m['totalSpent'] as num?)?.toInt() ?? 0)} spent',
                    style: _txt(11.5, color: _light),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _Chip(suspended ? 'Stopped' : 'Active',
                bg: suspended ? _emberPale : _greenPale,
                fg: suspended ? _ember : _green),
          ],
        ),
      ),
    );
  }

  Widget _orderRow(Map<String, dynamic> o) {
    final status = o['status'] as String? ?? '';
    final (bg, fg) = _statusColours(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('#${o['order_no'] ?? ''}',
                        style: _txt(14,
                            weight: FontWeight.w700, color: _ink)),
                    const SizedBox(width: 7),
                    _Chip(_statusLabel(status), bg: bg, fg: fg),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  '${o['ordered_by_name'] ?? ''} · '
                  '${_when(o['created_at'] as String?)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _txt(12, color: _mid),
                ),
              ],
            ),
          ),
          Text(_ugx((o['total'] as num?)?.toInt() ?? 0),
              style: _txt(14, weight: FontWeight.w800, color: _ink)),
        ],
      ),
    );
  }

  // --- Everyone else's account ------------------------------------------

  Widget _accountBody() {
    final s = _Session();
    if (!s.signedIn) {
      return _Empty(
        icon: Icons.lock_outline_rounded,
        title: 'Not signed in',
        line: 'Sign in to order.',
        action: 'Sign in',
        onAction: _openSignIn,
      );
    }
    return _CustomerHome(onProfile: _openProfile);
  }

  Widget _accountRow(String k, String v, {bool last = false}) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Row(
              children: [
                Expanded(child: Text(k, style: _txt(14, color: _inkSoft))),
                const SizedBox(width: 12),
                Text(v,
                    style: _txt(14, weight: FontWeight.w600, color: _ink)),
              ],
            ),
          ),
          if (!last)
            const Padding(
              padding: EdgeInsets.only(left: 14),
              child: Divider(height: 1, thickness: 1, color: _hairline),
            ),
        ],
      );
}

// ═══════════════════════════════════════════════════════════════
//  SHEET — ADD OR EDIT A STAFF MEMBER
// ═══════════════════════════════════════════════════════════════

/// One sheet for both jobs. With no `member` it adds; with one it edits
/// the role and the limit, and can suspend, reactivate or remove.
///
/// Pops `true` if anything changed, so the register behind it reloads.
class _StaffSheet extends StatefulWidget {
  const _StaffSheet({this.member});

  final Map<String, dynamic>? member;

  @override
  State<_StaffSheet> createState() => _StaffSheetState();
}

class _StaffSheetState extends State<_StaffSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _name =
      TextEditingController(text: widget.member?['fullName'] as String? ?? '');
  late final _phone =
      TextEditingController(text: widget.member?['phone'] as String? ?? '');
  late final _role = TextEditingController(
      text: widget.member?['staffRole'] as String? ?? '');
  late final _limit = TextEditingController(
      text: (widget.member?['spendingLimit'] as num?)?.toInt().toString() ?? '');

  bool _busy = false;
  String? _error;

  bool get _editing => widget.member != null;
  int get _id => (widget.member?['id'] as num?)?.toInt() ?? 0;
  bool get _suspended => widget.member?['status'] != 'active';

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _role.dispose();
    _limit.dispose();
    super.dispose();
  }

  String? _validateName(String? v) =>
      (v == null || v.trim().length < 2) ? 'Enter their name.' : null;

  /// Ugandan numbers are 10 digits as people write them (0772 123 456),
  /// 9 without the leading zero, 12 with the country code. Nine is the
  /// shortest thing that could be real.
  String? _validatePhone(String? v) =>
      (v == null || v.replaceAll(RegExp(r'[^0-9]'), '').length < 9)
          ? 'They sign in with this number. It must be right.'
          : null;

  String? _validateRole(String? v) => (v == null || v.trim().length < 2)
      ? 'Buyer, Site Supervisor, Storekeeper…'
      : null;

  int? get _limitValue {
    final raw = _limit.text.replaceAll(RegExp(r'[^0-9]'), '');
    return raw.isEmpty ? null : int.tryParse(raw);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = _Shut(context);
    try {
      if (_editing) {
        await _apiSend('PATCH', '/api/company/staff/$_id', {
          'fullName': _name.text.trim(),
          'staffRole': _role.text.trim(),
          'spendingLimit': _limitValue,
        });
      } else {
        await _apiPost('/api/company/staff', {
          'fullName': _name.text.trim(),
          'phone': _phone.text.trim(),
          'staffRole': _role.text.trim(),
          'spendingLimit': _limitValue,
        });
      }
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

  Future<void> _toggleSuspend() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = _Shut(context);
    try {
      await _apiSend('PATCH', '/api/company/staff/$_id',
          {'status': _suspended ? 'active' : 'suspended'});
      if (!mounted) return;
      navigator.pop(true);
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _busy = false;
      });
    }
  }

  Future<void> _remove() async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
    elevation: 0,
      builder: (_) => _ConfirmSheet(
        icon: Icons.person_remove_outlined,
        title: 'Remove ${_name.text.trim()}?',
        line: 'They can no longer order. Old orders stay.',
        confirm: 'Remove',
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    final navigator = _Shut(context);
    try {
      await _apiSend('DELETE', '/api/company/staff/$_id', {});
      if (!mounted) return;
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
    final mq = MediaQuery.of(context);

    return _Sheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_editing ? 'Staff member' : 'Add a staff member',
                  style: _title(21)),
              const SizedBox(height: 4),
              Text(
                _editing
                    ? 'Change their limit, or stop them.'
                    : 'They order for the company, up to this limit.',
                style: _txt(13, color: _mid, height: 1.45),
              ),
              const SizedBox(height: 18),
              _Field(
                controller: _name,
                hint: 'Full name',
                capitalisation: TextCapitalization.words,
                validator: _validateName,
              ),
              const SizedBox(height: 10),
              if (!_editing) ...[
                _Field(
                  controller: _phone,
                  hint: 'Phone, e.g. 0772 123 456',
                  keyboardType: TextInputType.phone,
                  validator: _validatePhone,
                ),
                const SizedBox(height: 10),
              ],
              _Field(
                controller: _role,
                hint: 'Role: Buyer, Site Supervisor, Storekeeper',
                capitalisation: TextCapitalization.words,
                validator: _validateRole,
              ),
              const SizedBox(height: 10),
              _Field(
                controller: _limit,
                hint: 'Spending limit per order (empty = no limit)',
                keyboardType: TextInputType.number,
                inputFormatters: [_MoneyFormatter()],
                onChanged: (_) => setState(() {}),
              ),
              if (_limitValue != null) ...[
                const SizedBox(height: 6),
                Text(_ugx(_limitValue!),
                    style: _txt(12.5,
                        weight: FontWeight.w600, color: _brandDark)),
              ],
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
              const SizedBox(height: 20),
              _Pressable(
                scale: 0.98,
                onTap: _busy ? null : _submit,
                child: Container(
                  height: 52,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: _liquid(tint: _lime, radius: 14),
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: _onLime),
                        )
                      : Text(_editing ? 'Save changes' : 'Add staff member',
                          style: _txt(15,
                              weight: FontWeight.w600, color: _onLime)),
                ),
              ),
              if (_editing) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _Pressable(
                        scale: 0.98,
                        onTap: _busy ? null : _toggleSuspend,
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _suspended ? _greenPale : _brandPale,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(_suspended ? 'Turn on' : 'Stop',
                              style: _txt(14,
                                  weight: FontWeight.w600,
                                  color:
                                      _suspended ? _green : _brandDark)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Pressable(
                        scale: 0.98,
                        onTap: _busy ? null : _remove,
                        child: Container(
                          height: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _emberPale,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text('Remove',
                              style: _txt(14,
                                  weight: FontWeight.w600, color: _ember)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              SizedBox(height: mq.padding.bottom + 4),
            ],
          ),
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
            _row(
                'Account',
                switch (s.accountType) {
                  'company_owner' => 'Company owner',
                  'company_staff' => 'Company staff',
                  _ => 'Individual',
                }),
            if (s.isCompany) _row('Company', s.companyName),
            if (s.staffRole != null) _row('Role at the company', s.staffRole!),
            if (s.spendingLimit != null)
              _row('Spending limit per order', _ugx(s.spendingLimit!)),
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
            const SizedBox(height: 6),
            if (s.member == null) Center(
              child: TextButton(
                onPressed: () => _DeleteAccountSheet.open(context),
                child: Text('Delete account',
                    style: _txt(13.5, weight: FontWeight.w600, color: _mid)),
              ),
            ),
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

// ═══════════════════════════════════════════════════════════════
//  SHEET — DELETE ACCOUNT
// ═══════════════════════════════════════════════════════════════

/// Deleting the account, for good. The word is typed out, because this
/// is the one thing in the app that cannot be put right afterwards.
class _DeleteAccountSheet extends StatefulWidget {
  const _DeleteAccountSheet();

  static Future<void> open(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
    elevation: 0,
        builder: (_) => const _DeleteAccountSheet(),
      );

  @override
  State<_DeleteAccountSheet> createState() => _DeleteAccountSheetState();
}

class _DeleteAccountSheetState extends State<_DeleteAccountSheet> {
  final _word = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _word.dispose();
    super.dispose();
  }

  bool get _ready => !_busy && _word.text.trim().toUpperCase() == 'DELETE';

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = _Shut(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _apiPost('/api/account/delete', {'confirm': 'DELETE'});
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
      return;
    }

    // The phone forgets them too: the session, the cart, and the name,
    // number and address the cart keeps for next time.
    await _Session().signOut();
    await _CartStore().clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('alhadeed.details');

    HapticFeedback.mediumImpact();
    navigator.nav.pushAndRemoveUntil(
      PageRouteBuilder<void>(
        pageBuilder: (_, __, ___) => const AlHadeedShop(),
        transitionDuration: Duration.zero,
      ),
      (_) => false,
    );
    messenger.showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        content: Text('Your account has been deleted.'),
      ),
    );
  }

  Widget _point(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: _mid),
            const SizedBox(width: 10),
            Expanded(
                child: Text(text, style: _txt(13.5, height: 1.45))),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final owner = _Session().isCompanyOwner;

    return _Sheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Delete your account', style: _title(22)),
            const SizedBox(height: 6),
            Text('This cannot be undone.',
                style: _txt(13.5, weight: FontWeight.w600, color: _ember)),
            const SizedBox(height: 18),
            _point(Icons.person_off_outlined,
                'Your account, name, phone number, email and addresses are deleted now.'),
            _point(Icons.receipt_long_outlined,
                'Past orders and receipts stay in the shop\'s books, without your name. Payment screenshots stay with their receipts.'),
            _point(Icons.remove_shopping_cart_outlined,
                'Orders you have not paid for are cancelled. If you paid for one, collect it or get your money back first.'),
            if (owner)
              _point(Icons.group_off_outlined,
                  'The people on your company account become ordinary customers.'),
            const SizedBox(height: 6),
            Text('Type DELETE to confirm',
                style: _txt(13, weight: FontWeight.w600, color: _ink)),
            const SizedBox(height: 8),
            _Field(
              controller: _word,
              hint: 'Type it here',
              capitalisation: TextCapitalization.characters,
              onChanged: (_) => setState(() {}),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: _txt(13, color: _ember, height: 1.4)),
            ],
            const SizedBox(height: 18),
            _Pressable(
              scale: 0.98,
              onTap: _ready ? _delete : null,
              child: Opacity(
                opacity: _ready || _busy ? 1 : 0.45,
                child: Container(
                  height: 46,
                  width: double.infinity,
                  alignment: Alignment.center,
                  decoration: _liquid(tint: _ember, radius: 14),
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: _white))
                      : Text('Delete my account for good',
                          style: _txt(15,
                              weight: FontWeight.w600, color: _white)),
                ),
              ),
            ),
            Center(
              child: TextButton(
                onPressed: _busy ? null : () => _Shut(context).pop(),
                child: Text('Keep my account',
                    style: _txt(14, weight: FontWeight.w600, color: _inkSoft)),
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
//  SHEET — SIGN IN
//
//  Identical in al_hadeed_shop.dart, al_hadeed_cart.dart and
//  al_hadeed_company.dart.
// ═══════════════════════════════════════════════════════════════

/// One sign-in for everybody: a customer with an SMS code, or anybody
/// with a password. Whose account it turns out to be decides which side
/// of the app opens. Pops `true` once signed in.
class _SignInSheet extends StatefulWidget {
  const _SignInSheet({this.gate = false});

  /// A full-page sign-in the shop opens when nobody is signed in. It
  /// covers the whole page and closes only once the person signs in.
  final bool gate;

  @override
  State<_SignInSheet> createState() => _SignInSheetState();
}

class _SignInSheetState extends State<_SignInSheet>
    with SingleTickerProviderStateMixin {
  final _phone = TextEditingController();
  final _name = TextEditingController();
  final _code = TextEditingController();
  final _who = TextEditingController();
  final _password = TextEditingController();
  final _codeFocus = FocusNode();

  /// A short shake of the boxes when something was wrong.
  late final AnimationController _shake = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 360));
  late final Animation<double> _shakeX = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0, end: -9), weight: 1),
    TweenSequenceItem(tween: Tween(begin: -9, end: 7), weight: 2),
    TweenSequenceItem(tween: Tween(begin: 7, end: -4), weight: 2),
    TweenSequenceItem(tween: Tween(begin: -4, end: 0), weight: 1),
  ]).animate(_shake);

  bool _usePassword = false;
  bool _askName = false;
  bool _sent = false;
  bool _busy = false;
  bool _done = false;
  bool _hidden = true;
  String? _error;
  String? _devCode;

  /// How many codes were sent: restarts the 30-second wait.
  int _sends = 0;

  @override
  void initState() {
    super.initState();
    // The box being typed in is lit.
    _codeFocus.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    for (final c in [_phone, _name, _code, _who, _password]) {
      c.dispose();
    }
    _codeFocus.dispose();
    _shake.dispose();
    super.dispose();
  }

  bool get _still => MediaQuery.disableAnimationsOf(context);

  void _wrong(String message) {
    HapticFeedback.heavyImpact();
    if (!_still) _shake.forward(from: 0);
    setState(() {
      _busy = false;
      _error = message;
    });
    // Straight back to the boxes, to type the code again.
    if (_sent && !_usePassword) _codeFocus.requestFocus();
  }

  /// Send a new code to the same number.
  Future<void> _resend() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await _apiPost('/api/auth/otp/request', {
        'phone': _phone.text.trim(),
        if (_askName) 'fullName': _name.text.trim(),
      });
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _busy = false;
        _sends++;
        _code.clear();
        _devCode = r['devCode']?.toString();
      });
      _toast(context, 'New code sent');
    } on _ApiError catch (e) {
      if (mounted) _wrong(e.message);
    }
  }

  bool get _ready {
    if (_busy || _done) return false;
    if (_usePassword) {
      return _who.text.trim().length >= 3 && _password.text.isNotEmpty;
    }
    if (_sent) return _code.text.trim().length == 6;
    return _phone.text.replaceAll(RegExp(r'[^0-9]'), '').length >= 9 &&
        (!_askName || _name.text.trim().length >= 2);
  }

  /// A shop whose plugin is older than this app has only the staff door.
  Future<Map<String, dynamic>> _passwordSignIn() async {
    final body = {
      'identifier': _who.text.trim(),
      'password': _password.text,
    };
    try {
      return await _apiPost('/api/auth/login', body);
    } on _ApiError catch (e) {
      if (e.code != 'rest_no_route') rethrow;
      return _apiPost('/api/auth/staff/login', body);
    }
  }

  Future<void> _submit() async {
    if (_busy || _done) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = _Shut(context);
    try {
      if (!_usePassword && !_sent) {
        final r = await _apiPost('/api/auth/otp/request', {
          'phone': _phone.text.trim(),
          if (_askName) 'fullName': _name.text.trim(),
        });
        if (!mounted) return;
        HapticFeedback.lightImpact();
        setState(() {
          _sent = true;
          _busy = false;
          _sends++;
          // Only ever sent back by a shop still in test mode.
          _devCode = r['devCode']?.toString();
        });
        return;
      }

      final r = _usePassword
          ? await _passwordSignIn()
          : await _apiPost('/api/auth/otp/verify', {
              'phone': _phone.text.trim(),
              'code': _code.text.trim(),
              if (_askName) 'fullName': _name.text.trim(),
            });
      final token = r['token'] as String;
      final user = (r['user'] as Map).cast<String, dynamic>();
      await _Session().save(token, user);

      // The sign-in gives a company's id but not its name, which the
      // header shows. Cosmetic: a failure here leaves the sign-in alone.
      if (user['companyId'] != null) {
        try {
          final me = await _apiGet('/api/auth/me');
          final full = (me['user'] as Map).cast<String, dynamic>();
          final company = full['company'] as Map<String, dynamic>?;
          if (company != null) full['companyName'] = company['company_name'];
          await _Session().save(token, full);
        } on _ApiError {
          // Keep the session we already have.
        }
      }
      HapticFeedback.mediumImpact();
      // The button shows its tick for a moment, then the page goes.
      if (mounted) {
        FocusScope.of(context).unfocus();
        setState(() {
          _busy = false;
          _done = true;
        });
        await Future<void>.delayed(const Duration(milliseconds: 550));
      }
      navigator.pop(true);
    } on _ApiError catch (e) {
      if (!mounted) return;
      // A number the shop has not met: ask for a name, then carry on.
      if (e.code == 'ah_unknown_phone' && !_askName) {
        setState(() {
          _busy = false;
          _askName = true;
        });
        return;
      }
      // A wrong code is typed again from the start; a lost connection
      // keeps what was typed.
      if (_sent && !_usePassword && !e.transport) _code.clear();
      _wrong(e.message);
    }
  }

  void _otherNumber() => setState(() {
        _sent = false;
        _askName = false;
        _code.clear();
        _devCode = null;
        _error = null;
      });

  String get _head => _done
      ? 'Welcome'
      : _usePassword
          ? 'Welcome'
          : _sent
              ? 'Check your SMS'
              : _askName
                  ? 'Your name?'
                  : 'Welcome';

  String get _line => _done
      ? 'You are in.'
      : _usePassword
          ? 'Phone and password.'
          : _sent
              ? 'Code sent to ${_phone.text.trim()}'
              : _askName
                  ? 'You are new here. Type your name.'
                  : 'Type your phone. We send a code.';

  /// Each part rises in after the one before it.
  Widget _come(Widget w, int i) => _still
      ? w
      : w
          .animate()
          .fadeIn(delay: (180 + i * 55).ms, duration: 260.ms, curve: _ease)
          .moveY(
              begin: 14,
              end: 0,
              delay: (180 + i * 55).ms,
              duration: 340.ms,
              curve: _ease);

  /// One thing gives way to the next: the words, then the boxes.
  Widget _swap(Key key, Widget child) => AnimatedSize(
        duration: Duration(milliseconds: _still ? 1 : 240),
        curve: _ease,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: Duration(milliseconds: _still ? 1 : 260),
          reverseDuration: Duration(milliseconds: _still ? 1 : 110),
          switchInCurve: _ease,
          layoutBuilder: (cur, prev) => Stack(
            alignment: Alignment.topLeft,
            children: [...prev, if (cur != null) cur],
          ),
          transitionBuilder: (c, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(begin: const Offset(0.05, 0), end: Offset.zero)
                  .animate(a),
              child: c,
            ),
          ),
          child: SizedBox(key: key, width: double.infinity, child: child),
        ),
      );

  /// SMS code or password: the white tab slides to the chosen one.
  Widget _tabs() {
    Widget tab(String label, IconData icon, bool password) {
      final on = _usePassword == password;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _busy || _done || on
                ? null
                : () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _usePassword = password;
                      _error = null;
                    });
                  },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: on ? _brand : _mid),
                const SizedBox(width: 7),
                Text(label,
                    style: _txt(14,
                        weight: on ? FontWeight.w700 : FontWeight.w600,
                        color: on ? _ink : _mid)),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      height: 54,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
          color: _tile, borderRadius: BorderRadius.circular(18)),
      child: Stack(fit: StackFit.expand, children: [
        AnimatedAlign(
          duration: Duration(milliseconds: _still ? 1 : 240),
          curve: _ease,
          alignment:
              _usePassword ? Alignment.centerRight : Alignment.centerLeft,
          child: FractionallySizedBox(
            widthFactor: 0.5,
            child: Container(
              decoration: BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _hairline),
              ),
            ),
          ),
        ),
        Row(children: [
          tab('SMS code', Icons.sms_outlined, false),
          tab('Password', Icons.lock_outline_rounded, true),
        ]),
      ]),
    );
  }

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(left: 2, bottom: 7),
        child: Text(t, style: _txt(13, weight: FontWeight.w700, color: _ink)),
      );

  /// Six boxes, one number in each. One real text field lies over them,
  /// so pasting and the phone's own "from Messages" both still work.
  Widget _codeBoxes() {
    final t = _code.text;
    return SizedBox(
      height: 60,
      child: Stack(children: [
        Row(children: [
          for (var i = 0; i < 6; i++) ...[
            if (i > 0) SizedBox(width: i == 3 ? 14 : 7),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: _ease,
                height: 60,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i < t.length ? _brandPale : _white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _error != null
                        ? _ember
                        : i < t.length || (_codeFocus.hasFocus && i == t.length)
                            ? _lime
                            : const Color(0xFFC9D3CB),
                    width: _codeFocus.hasFocus && i == t.length ? 2 : 1.5,
                  ),
                ),
                child: AnimatedSwitcher(
                  duration: Duration(milliseconds: _still ? 1 : 170),
                  switchInCurve: Curves.easeOutBack,
                  transitionBuilder: (c, a) => ScaleTransition(
                    scale: Tween(begin: 0.6, end: 1.0).animate(a),
                    child: FadeTransition(opacity: a, child: c),
                  ),
                  child: Text(i < t.length ? t[i] : '',
                      key: ValueKey('$i${i < t.length ? t[i] : ''}'),
                      style: _title(24, color: _ink)),
                ),
              ),
            ),
          ],
        ]),
        Positioned.fill(
          child: TextField(
            controller: _code,
            focusNode: _codeFocus,
            autofocus: true,
            // Not switched off while sending: that would close the keyboard.
            readOnly: _busy || _done,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.oneTimeCode],
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],
            showCursor: false,
            style: const TextStyle(color: Color(0x00000000), fontSize: 16),
            decoration: const InputDecoration(
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              filled: false,
              counterText: '',
            ),
            onChanged: (v) {
              setState(() => _error = null);
              // The sixth number signs in by itself.
              if (v.length == 6) _submit();
            },
          ),
        ),
      ]),
    );
  }

  Widget _fields() {
    if (_usePassword) {
      return _swap(
        const ValueKey('password'),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label('Phone or email'),
          _Field(
            key: const ValueKey('who'),
            controller: _who,
            hint: '0772 123 456',
            keyboardType: TextInputType.emailAddress,
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: 14),
          _label('Password'),
          Stack(alignment: Alignment.centerRight, children: [
            _Field(
              key: const ValueKey('password'),
              controller: _password,
              hint: 'Your password',
              obscure: _hidden,
              onChanged: (_) => setState(() => _error = null),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: IconButton(
                tooltip: _hidden ? 'Show password' : 'Hide password',
                onPressed: () => setState(() => _hidden = !_hidden),
                icon: Icon(
                    _hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 22,
                    color: _mid),
              ),
            ),
          ]),
        ]),
      );
    }
    if (_sent) {
      return _swap(
        const ValueKey('code'),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _label('Type the 6 numbers'),
          _codeBoxes(),
          if (_devCode != null) ...[
            const SizedBox(height: 8),
            Text('Test mode: your code is $_devCode',
                style: _txt(12.5, color: _brandDark)),
          ],
        ]),
      );
    }
    return _swap(
      ValueKey(_askName ? 'name' : 'phone'),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _label('Phone number'),
        _Field(
          key: const ValueKey('phone'),
          controller: _phone,
          hint: '0772 123 456',
          keyboardType: TextInputType.phone,
          onChanged: (_) => setState(() {
            _askName = false;
            _error = null;
          }),
        ),
        if (_askName) ...[
          const SizedBox(height: 14),
          _label('Your name'),
          _Field(
            key: const ValueKey('name'),
            controller: _name,
            hint: 'First and last name',
            capitalisation: TextCapitalization.words,
            autofocus: true,
            onChanged: (_) => setState(() => _error = null),
          ),
        ],
      ]),
    );
  }

  Widget _button() {
    final on = _ready || _busy || _done;
    return _Pressable(
      scale: 0.98,
      onTap: _ready ? _submit : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: _ease,
        height: 56,
        width: double.infinity,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _done
              ? _lime
              : on
                  ? _lime
                  : _tile,
          borderRadius: BorderRadius.circular(14),
        ),
        child: AnimatedSwitcher(
          duration: Duration(milliseconds: _still ? 1 : 200),
          switchInCurve: _ease,
          transitionBuilder: (c, a) => FadeTransition(
            opacity: a,
            child: ScaleTransition(
                scale: Tween(begin: 0.85, end: 1.0).animate(a), child: c),
          ),
          child: _done
              ? const Icon(Icons.check_rounded,
                  key: ValueKey('done'), size: 30, color: _onLime)
              : _busy
                  ? const SizedBox(
                      key: ValueKey('busy'),
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.4, color: _onLime),
                    )
                  : Row(
                      key: ValueKey('go$_sent$_usePassword$on'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                            _usePassword || _sent ? 'Sign in' : 'Send me a code',
                            style: _txt(16.5,
                                weight: FontWeight.w700,
                                color: on ? _onLime : _light)),
                        const SizedBox(width: 8),
                        Icon(Icons.arrow_forward_rounded,
                            size: 20, color: on ? _onLime : _light),
                      ],
                    ),
        ),
      ),
    );
  }

  /// Another code after 30 seconds, or another number now.
  Widget _after() => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(children: [
          TweenAnimationBuilder<double>(
            key: ValueKey(_sends),
            tween: Tween(begin: 30, end: 0),
            duration: const Duration(seconds: 30),
            builder: (_, left, __) {
              final wait = left.ceil();
              final can = wait <= 0 && !_busy && !_done;
              return _Pressable(
                scale: 0.97,
                onTap: can ? _resend : null,
                child: SizedBox(
                  height: 46,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (wait > 0)
                        SizedBox(
                          width: 17,
                          height: 17,
                          child: CircularProgressIndicator(
                            value: left / 30,
                            strokeWidth: 2.4,
                            color: _lime,
                            backgroundColor: _hairline,
                          ),
                        )
                      else
                        const Icon(Icons.refresh_rounded,
                            size: 20, color: _brand),
                      const SizedBox(width: 8),
                      Text(
                          wait > 0
                              ? 'New code in ${wait}s'
                              : 'Send a new code',
                          style: _txt(14.5,
                              weight: FontWeight.w700,
                              color: wait > 0 ? _mid : _brandDark)),
                    ],
                  ),
                ),
              );
            },
          ),
          _Pressable(
            scale: 0.97,
            onTap: _busy || _done ? null : _otherNumber,
            child: SizedBox(
              height: 44,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.edit_rounded, size: 17, color: _brandDark),
                  const SizedBox(width: 7),
                  Text('Use a different number',
                      style: _txt(14,
                          weight: FontWeight.w700, color: _brandDark)),
                ],
              ),
            ),
          ),
        ]),
      );

  List<Widget> _form() => [
        _come(_tabs(), 0),
        const SizedBox(height: 22),
        _come(
            AnimatedBuilder(
              animation: _shakeX,
              builder: (_, c) =>
                  Transform.translate(offset: Offset(_shakeX.value, 0), child: c),
              child: _fields(),
            ),
            1),
        AnimatedSize(
          duration: Duration(milliseconds: _still ? 1 : 200),
          curve: _ease,
          alignment: Alignment.topCenter,
          child: _error == null
              ? const SizedBox(width: double.infinity)
              : Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 12),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                      color: _emberPale,
                      borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    const Icon(Icons.error_rounded, size: 19, color: _ember),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(_error!,
                          style: _txt(13.5,
                              weight: FontWeight.w600,
                              color: _ember,
                              height: 1.4)),
                    ),
                  ]),
                ),
        ),
        const SizedBox(height: 18),
        _come(_button(), 2),
        if (_sent && !_usePassword) _after(),
      ];

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);

    if (!widget.gate) {
      return _Sheet(
        child: Padding(
          padding:
              EdgeInsets.fromLTRB(20, 8, 20, mq.padding.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_head, style: _heading(26)),
              const SizedBox(height: 3),
              Text(_line, style: _txt(14, color: _mid)),
              const SizedBox(height: 18),
              ..._form(),
            ],
          ),
        ),
      );
    }

    // The full-page gate: the shop's mark and a hello on green, then
    // the form on a white sheet that slides up over it. While typing, the
    // mark steps aside so the form has room. The back button cannot get
    // round it.
    final typing = mq.viewInsets.bottom > 0;
    final sheet = Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            22, 26, 22, mq.viewInsets.bottom + mq.padding.bottom + 24),
        child: Center(
          child: ConstrainedBox(
            // A tablet: the form stays a comfortable width.
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: _form(),
            ),
          ),
        ),
      ),
    );
    return PopScope(
      canPop: false,
      child: Material(
        color: _lime,
        child: SizedBox(
          width: double.infinity,
          height: mq.size.height,
          child: Stack(children: [
            // Steel bars, sliding into place behind the hello.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 300,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: _still ? 1 : 0, end: 1),
                duration: const Duration(milliseconds: 1100),
                curve: _ease,
                builder: (_, v, __) => CustomPaint(painter: _BarsPainter(v)),
              ),
            ),
            Column(children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                    24, mq.padding.top + (typing ? 14 : 30), 24, typing ? 16 : 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedSize(
                      duration: Duration(milliseconds: _still ? 1 : 240),
                      curve: _ease,
                      alignment: Alignment.topLeft,
                      child: typing
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              padding: const EdgeInsets.only(bottom: 20),
                              child: const _OrderAnytime(),
                            ),
                    ),
                    _swap(
                      ValueKey(_head + _line),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_head,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _heading(typing ? 26 : 34, color: _onLime)),
                          const SizedBox(height: 4),
                          Text(_line,
                              style: _txt(15,
                                  color: _onLime.withOpacity(0.78))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _still
                    ? sheet
                    : sheet.animate().moveY(
                        begin: 90, end: 0, duration: 480.ms, curve: _ease),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

/// "Order Anytime", at the top of the sign-in page: a clock whose hands
/// run round the day, and the words rising in letter by letter. After
/// that a small wave passes through the words each time the clock turns.
class _OrderAnytime extends StatefulWidget {
  const _OrderAnytime();

  @override
  State<_OrderAnytime> createState() => _OrderAnytimeState();
}

class _OrderAnytimeState extends State<_OrderAnytime>
    with TickerProviderStateMixin {
  static const _words = 'Order Anytime';
  late final AnimationController _enter = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1000));
  late final AnimationController _turn = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 4200));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _enter.value = 1;
      _turn
        ..stop()
        ..value = 0;
    } else if (!_turn.isAnimating) {
      _enter.forward();
      _turn.repeat();
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _turn.dispose();
    super.dispose();
  }

  Widget _letter(int i, TextStyle style) {
    // Coming in: each letter a little after the last.
    final k = _ease.transform(
        ((_enter.value * 1.9) - 0.25 - i * 0.05).clamp(0.0, 1.0));
    // The wave: a small hop as it passes this letter.
    final w = ((_turn.value - 0.42 - i * 0.018) / 0.10).clamp(0.0, 1.0);
    final hop = _enter.isCompleted ? math.sin(w * math.pi) * 5 : 0.0;
    return Opacity(
      opacity: k,
      child: Transform.translate(
        offset: Offset(0, 18 * (1 - k) - hop),
        child: Text(_words[i], style: style),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = _heading(24, color: _onLime);
    return Semantics(
      label: _words,
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: Listenable.merge([_enter, _turn]),
            builder: (_, __) => FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                CustomPaint(
                  size: const Size.square(56),
                  painter: _ClockPainter(
                      _ease.transform((_enter.value * 1.6).clamp(0.0, 1.0)),
                      _turn.value),
                ),
                const SizedBox(width: 14),
                for (var i = 0; i < _words.length; i++) _letter(i, style),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// The clock: [show] brings it in, [turn] runs the hands once round.
class _ClockPainter extends CustomPainter {
  _ClockPainter(this.show, this.turn);
  final double show;
  final double turn;

  @override
  void paint(Canvas canvas, Size size) {
    if (show <= 0) return;
    final r = size.width / 2;
    canvas.translate(r, r);
    canvas.scale(0.7 + 0.3 * show);
    canvas.drawCircle(
        Offset.zero, r, Paint()..color = _onLime.withOpacity(show));
    // The hands turn for most of the time, then rest on ten past ten.
    final go = Curves.easeInOutCubic.transform((turn / 0.72).clamp(0.0, 1.0));
    Offset at(double angle, double far) =>
        Offset(math.sin(angle) * far, -math.cos(angle) * far);
    // Twelve small marks; the big hand lights each one as it goes by.
    const start = math.pi / 3;
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6;
      final past = (start + go * 2 * math.pi - a) % (2 * math.pi);
      final lit = go > 0 && go < 1 ? (1 - past / 1.6).clamp(0.0, 1.0) : 0.0;
      canvas.drawCircle(
          at(a, r * 0.78),
          i % 3 == 0 ? 1.9 : 1.3,
          Paint()
            ..color = Color.lerp(_white.withOpacity(0.45), _lime, lit)!
                .withOpacity((0.45 + 0.55 * lit) * show));
    }
    Paint hand(Color c, double w) => Paint()
      ..color = c.withOpacity(show)
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset.zero,
        at(-math.pi / 3 + go * 2 * math.pi, r * 0.36), hand(_white, 3.6));
    canvas.drawLine(Offset.zero,
        at(start + go * 4 * math.pi, r * 0.56), hand(_lime, 3));
    canvas.drawCircle(Offset.zero, 3, Paint()..color = _white.withOpacity(show));
  }

  @override
  bool shouldRepaint(_ClockPainter old) =>
      old.show != show || old.turn != turn;
}

/// Slanted steel bars at the top right. They slide in once and rest.
class _BarsPainter extends CustomPainter {
  _BarsPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.translate(size.width, 0);
    canvas.rotate(0.62);
    for (var i = 0; i < 5; i++) {
      // Each one a little after the last.
      final k = ((t * 1.6) - i * 0.15).clamp(0.0, 1.0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(-86 + i * 32.0, -260 + 190 * k, 18,
                170 + (i.isEven ? 34.0 : 0)),
            const Radius.circular(10)),
        Paint()
          ..color = (i == 2 ? _onLime : _white)
              .withOpacity((i == 2 ? 0.10 : 0.26) * k),
      );
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) => old.t != t;
}

// ═══════════════════════════════════════════════════════════════
//  MY CREDIT
//
//  For a customer the shop lets buy now and pay later: how much they
//  may owe, how much they owe, what is left, what is late, and every
//  line, like the shop's own notebook. Shows nothing for anyone else.
// ═══════════════════════════════════════════════════════════════

String _creditDay(String? iso) {
  if (iso == null || iso.length < 10) return '';
  const m = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final mo = int.tryParse(iso.substring(5, 7)) ?? 1;
  return '${int.tryParse(iso.substring(8, 10)) ?? ''} ${m[mo - 1]} ${iso.substring(0, 4)}';
}

int _ci(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

class _CreditCard extends StatefulWidget {
  const _CreditCard();

  @override
  State<_CreditCard> createState() => _CreditCardState();
}

class _CreditCardState extends State<_CreditCard> {
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/me/credit');
      if (mounted) setState(() => _data = r);
    } on _ApiError {
      // No credit, or an older shop: the card simply does not show.
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = (_data?['account'] as Map?)?.cast<String, dynamic>();
    if (a == null) return const SizedBox.shrink();
    final owed = _ci(a['owed']);
    final limit = _ci(a['limit']);
    final left = _ci(a['available']);
    final late = _ci(a['overdue']);
    final used = limit > 0 ? (owed / limit).clamp(0.0, 1.0) : 1.0;
    final barColour = late > 0 || used >= 1
        ? _lateDark
        : used >= 0.8
            ? _soonDark
            : _onLime;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: _Pressable(
        scale: 0.98,
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
    elevation: 0,
          builder: (_) => _CreditSheet(data: _data!),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: _lime,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                const Icon(Icons.account_balance_wallet_rounded,
                    size: 18, color: _onLime),
                const SizedBox(width: 7),
                Text('My credit',
                    style: _txt(13, weight: FontWeight.w700, color: _onLime)),
                const Spacer(),
                Text('See all',
                    style: _txt(12, weight: FontWeight.w700, color: _onLime)),
                const Icon(Icons.chevron_right_rounded,
                    size: 18, color: _onLime),
              ]),
              const SizedBox(height: 8),
              Text(owed < 0 ? 'Paid in advance' : 'Left to pay',
                  style: _txt(11.5, color: _onLime.withOpacity(0.78))),
              Text(owed < 0 ? "- ${_ugx(-owed)}" : _ugx(owed),
                  style: _title(25, weight: FontWeight.w800, color: _onLime)),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: used,
                  minHeight: 7,
                  backgroundColor: _white.withOpacity(0.55),
                  color: barColour,
                ),
              ),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: Text('${_ugx(left)} left to use',
                      style: _txt(12, weight: FontWeight.w700, color: _onLime)),
                ),
                Text('Limit ${_shortUgx(limit)}',
                    style: _txt(12, color: _onLime.withOpacity(0.78))),
              ]),
              if (late > 0 || a['blocked'] != null) ...[
                const SizedBox(height: 10),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: _white.withOpacity(0.92),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                      late > 0
                          ? '${_ugx(late)} is late. Please pay it to take more on credit.'
                          : '${a['blocked']}',
                      style: _txt(12, weight: FontWeight.w600, color: _ember)),
                ),
              ] else if (a['nextDue'] != null) ...[
                const SizedBox(height: 6),
                Text('Next bill due ${_creditDay('${a['nextDue']}')}',
                    style: _txt(11.5, color: _onLime.withOpacity(0.78))),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The whole account: figures, bills not paid, every line, how to pay.
class _CreditSheet extends StatelessWidget {
  const _CreditSheet({required this.data});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final a = (data['account'] as Map).cast<String, dynamic>();
    final bills = ((data['bills'] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .toList();
    final lines = ((data['statement'] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .toList();
    final today = DateTime.now().toIso8601String().substring(0, 10);

    Widget fig(String k, String v, {Color colour = _ink}) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: _tile,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(k, style: _txt(10.5, color: _mid)),
                const SizedBox(height: 2),
                Text(v,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _txt(13, weight: FontWeight.w800, color: colour)),
              ],
            ),
          ),
        );

    Widget heading(String t) => Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 6),
          child: Text(t,
              style: _txt(11, weight: FontWeight.w800, color: _light)),
        );

    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 4, 16, MediaQuery.paddingOf(context).bottom + 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(child: Text('My credit', style: _title(20, weight: FontWeight.w800))),
              _Pressable(
                scale: 0.95,
                onTap: () => _openDoc(context, 'statement', '', download: true, query: '&from=2020-01-01&to=${DateTime.now().toIso8601String().substring(0, 10)}'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(color: _lime, borderRadius: BorderRadius.circular(18)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.download_rounded, size: 16, color: _onLime),
                    const SizedBox(width: 5),
                    Text('Statement PDF', style: _txt(12, weight: FontWeight.w800, color: _onLime)),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 2),
            Text(
                'Buy now, pay within ${_ci(a['termsDays'])} days. '
                'Up to ${_ugx(_ci(a['limit']))}.',
                style: _txt(12.5, color: _mid)),
            const SizedBox(height: 12),
            Row(children: [
              fig(_ci(a['owed']) < 0 ? 'In advance' : 'Left to pay',
                  _ci(a['owed']) < 0 ? '- ${_shortUgx(-_ci(a['owed']))}' : _shortUgx(_ci(a['owed']))),
              const SizedBox(width: 6),
              fig('You can still take', _shortUgx(_ci(a['available'])),
                  colour: _green),
              const SizedBox(width: 6),
              fig('Late', _ci(a['overdue']) > 0 ? _shortUgx(_ci(a['overdue'])) : 'Nothing',
                  colour: _ci(a['overdue']) > 0 ? _ember : _green),
            ]),

            if (bills.isNotEmpty) ...[
              heading('BILLS NOT PAID'),
              for (final b in bills)
                Container(
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: _white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: '${b['due']}'.compareTo(today) < 0
                            ? _ember.withOpacity(0.4)
                            : _hairline),
                  ),
                  child: Row(children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_creditDay('${b['date']}'),
                              style: _txt(12.5,
                                  weight: FontWeight.w700, color: _ink)),
                          Text(
                              '${b['due']}'.compareTo(today) < 0
                                  ? 'Late since ${_creditDay('${b['due']}')}'
                                  : 'Pay by ${_creditDay('${b['due']}')}',
                              style: _txt(11.5,
                                  color: '${b['due']}'.compareTo(today) < 0
                                      ? _ember
                                      : _mid)),
                        ],
                      ),
                    ),
                    Text(_ugx(_ci(b['left'])),
                        style: _txt(13, weight: FontWeight.w800, color: _ink)),
                  ]),
                ),
            ],

            heading('EVERY LINE'),
            Container(
              decoration: BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(children: [
                for (var i = 0; i < lines.length; i++)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    decoration: BoxDecoration(
                      border: i == lines.length - 1
                          ? null
                          : const Border(bottom: BorderSide(color: _hairline)),
                    ),
                    child: Row(children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: _ci(lines[i]['credit']) > 0 ? _greenPale : _amberPale,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                            _ci(lines[i]['credit']) > 0
                                ? Icons.south_west_rounded
                                : Icons.north_east_rounded,
                            size: 15,
                            color: _ci(lines[i]['credit']) > 0 ? _green : _amber),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${lines[i]['what']}',
                                style: _txt(12.5,
                                    weight: FontWeight.w700, color: _ink)),
                            Text(
                                [
                                  _creditDay('${lines[i]['date']}'),
                                  if (lines[i]['orderNo'] != null) '${lines[i]['orderNo']}',
                                  if (lines[i]['ref'] != null) '${lines[i]['ref']}',
                                ].join(' · '),
                                style: _txt(11, color: _mid)),
                            if ('${lines[i]['orderedBy'] ?? ''}'.isNotEmpty)
                              Text('Ordered by ${lines[i]['orderedBy']}',
                                  style: _txt(11, weight: FontWeight.w700, color: _brandDark)),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                              _ci(lines[i]['credit']) > 0
                                  ? '− ${_ugx(_ci(lines[i]['credit']))}'
                                  : '+ ${_ugx(_ci(lines[i]['debit']))}',
                              style: _txt(12.5,
                                  weight: FontWeight.w800,
                                  color: _ci(lines[i]['credit']) > 0
                                      ? _green
                                      : _ink)),
                          Text('Owes ${_shortUgx(_ci(lines[i]['balance']))}',
                              style: _txt(10.5, color: _light)),
                        ],
                      ),
                      // A payment has its own receipt to download.
                      if (lines[i]['kind'] == 'payment' && lines[i]['ref'] != null)
                        IconButton(
                          tooltip: 'Receipt',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _openDoc(context, 'receipt', '${lines[i]['ref']}', download: true),
                          icon: const Icon(Icons.receipt_long_outlined, size: 18, color: _brand),
                        ),
                    ]),
                  ),
              ]),
            ),

            heading('HOW TO PAY'),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _brandPale,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                  'Tap Pay, or pay at Accounts.',
                  style: _txt(12.5, color: _inkSoft, height: 1.45)),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  THE CUSTOMER'S ACCOUNT PAGE
//
//  Who they are, their credit (what they owe, the limit, what is late,
//  what to pay to buy more), what came in and went out this month, the
//  latest lines, their shopping, and their details.
// ═══════════════════════════════════════════════════════════════

class _CustomerHome extends StatefulWidget {
  const _CustomerHome({required this.onProfile});
  final VoidCallback onProfile;

  @override
  State<_CustomerHome> createState() => _CustomerHomeState();
}

class _CustomerHomeState extends State<_CustomerHome> {
  Map<String, dynamic>? _me;
  Map<String, dynamic>? _credit;
  List<Map<String, dynamic>> _orders = const [];
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    Map<String, dynamic>? me, credit;
    var orders = const <Map<String, dynamic>>[];
    try {
      me = ((await _apiGet('/api/auth/me'))['user'] as Map?)?.cast<String, dynamic>();
    } on _ApiError catch (e) {
      // Stopped or removed by the customer: this phone is out.
      if (e.unauthorised && _Session().member != null) {
        await _Session().signOut();
        await _CartStore().clear();
        if (mounted) _go(const AlHadeedShop());
        return;
      }
      /* else keep what the phone knows */
    }
    try {
      credit = await _apiGet('/api/me/credit');
    } on _ApiError {/* no credit, or an older shop */}
    try {
      orders = (((await _apiGet('/api/orders/mine'))['orders'] as List?) ?? const [])
          .map((x) => (x as Map).cast<String, dynamic>())
          .toList();
    } on _ApiError {/* shown as nothing yet */}
    if (!mounted) return;
    setState(() {
      _me = me;
      _credit = credit;
      _orders = orders;
      _loaded = true;
    });
  }

  void _openCredit() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
    elevation: 0,
        builder: (_) => _CreditSheet(data: _credit!),
      );

  Widget _box({required Widget child, EdgeInsets? padding, Color? color, Color? border}) =>
      Container(
        width: double.infinity,
        padding: padding ?? const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: color ?? _white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: border ?? _hairline),
        ),
        child: child,
      );

  /// A section name, big and heavy, with a green pill to see more.
  Widget _heading(String t, {String? action, VoidCallback? onAction}) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 22, 2, 10),
        child: Row(children: [
          Expanded(child: Text(_nice(t), style: _title(18, weight: FontWeight.w800))),
          if (action != null)
            _Pressable(
              scale: 0.94,
              onTap: onAction,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                    color: _brandPale, borderRadius: BorderRadius.circular(18)),
                child: Text(action,
                    style: _txt(12.5, weight: FontWeight.w800, color: _brand)),
              ),
            ),
        ]),
      );

  /// "MY SHOPPING" → "My shopping".
  String _nice(String t) =>
      t.isEmpty ? t : t[0] + t.substring(1).toLowerCase();

  /// A round tinted tile with an icon in it.
  Widget _tileIcon(IconData icon, Color tone, Color pale, {double size = 40}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: pale, borderRadius: BorderRadius.circular(size * 0.32)),
        child: Icon(icon, size: size * 0.5, color: tone),
      );

  /// A big round shortcut under the profile.
  Widget _quick(IconData icon, String label, VoidCallback onTap, {bool main = false}) => Expanded(
        child: _Pressable(
          scale: 0.94,
          onTap: onTap,
          child: Column(children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: main ? _lime : _white,
                shape: BoxShape.circle,
                border: main ? null : Border.all(color: _hairline),
              ),
              child: Icon(icon, size: 24, color: main ? _onLime : _brand),
            ),
            const SizedBox(height: 6),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _txt(12.5, weight: FontWeight.w700, color: _ink)),
          ]),
        ),
      );

  void _go(Widget page) => Navigator.of(context).pushReplacement(PageRouteBuilder(
        pageBuilder: (_, __, ___) => page,
        transitionDuration: const Duration(milliseconds: 180),
        transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
      ));

  bool _testing = false;

  /// Sends a test message to this phone, to see that messages work.
  Future<void> _testPush() async {
    if (_testing) return;
    setState(() => _testing = true);
    try {
      await _apiPost('/api/push/test', {});
      if (mounted) _toast(context, 'Sent. A message comes in a few seconds.');
    } on _ApiError catch (e) {
      if (mounted) _toast(context, e.message, bad: true);
    }
    if (mounted) setState(() => _testing = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = _Session();
    final me = _me ?? s.user ?? const {};
    final member = (_me == null ? s.member : _me!['member'] as Map?);
    final name = '${me['fullName'] ?? s.fullName}'.trim();
    final initials = name.isEmpty
        ? '?'
        : name.split(RegExp(r'\s+')).take(2).map((w) => w.characters.first.toUpperCase()).join();
    final a = (_credit?['account'] as Map?)?.cast<String, dynamic>();
    final lines = ((_credit?['statement'] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .toList();
    final live = _orders
        .where((o) => !const ['cancelled', 'rejected', 'refunded'].contains('${o['status']}'))
        .toList();
    final spent = live.fold<int>(0, (n, o) => n + _ci(o['total']));
    final open = live.where((o) => '${o['status']}' != 'released').length;

    return RefreshIndicator(
      color: _lime,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 24),
        children: [
          // ── Who they are ───────────────────────────────────────────
          _rise(
              _box(
                padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
                child: Row(children: [
                  // The initials in a green ring.
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: _lime, width: 2.5),
                    ),
                    child: Container(
                      width: 58,
                      height: 58,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(color: _lime, shape: BoxShape.circle),
                      child: Text(initials,
                          style: _title(21, weight: FontWeight.w800, color: _onLime)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name.isEmpty ? 'Customer' : name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _title(20, weight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Row(children: [
                          const Icon(Icons.phone_rounded, size: 14, color: _mid),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text('${me['phone'] ?? s.phone}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _txt(13, weight: FontWeight.w600, color: _inkSoft)),
                          ),
                        ]),
                        if (member != null) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                                color: _brandPale, borderRadius: BorderRadius.circular(18)),
                            child: Text('You: ${member['name']}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _txt(11.5, weight: FontWeight.w800, color: _brandDark)),
                          ),
                        ] else if ('${me['memberSince'] ?? ''}'.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                            decoration: BoxDecoration(
                                color: _brandPale, borderRadius: BorderRadius.circular(18)),
                            child: Text('Since ${_creditDay('${me['memberSince']}')}',
                                style: _txt(11, weight: FontWeight.w800, color: _brand)),
                          ),
                        ],
                      ],
                    ),
                  ),
                  _Pressable(
                    scale: 0.9,
                    onTap: widget.onProfile,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: const BoxDecoration(color: _tile, shape: BoxShape.circle),
                      child: const Icon(Icons.edit_rounded, size: 19, color: _ink),
                    ),
                  ),
                ]),
              ),
              0),

          // ── Shortcuts ─────────────────────────────────────────────
          const SizedBox(height: 16),
          _rise(
              Row(children: [
                if (a != null)
                  _quick(Icons.payments_rounded, 'Pay', () async {
                    if (await _openPayLoan(context)) _load();
                  }, main: true),
                _quick(Icons.receipt_long_rounded, 'Orders', () => _go(const AlHadeedOrders())),
                _quick(Icons.storefront_rounded, 'Shop', () => _go(const AlHadeedShop())),
              ]),
              1),

          // ── Level ──────────────────────────────────────────────────
          const _LevelCard(),

          // ── Points ─────────────────────────────────────────────────
          const SizedBox(height: 10),
          _box(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(children: [
              _link(Icons.card_giftcard_rounded, 'My points',
                  () => _openRewards(context)),
              if (member == null) ...[
                const Divider(height: 1, indent: 52, color: _hairline),
                _link(Icons.group_add_rounded, 'People who can order',
                    () => _PeopleSheet.open(context)),
              ],
            ]),
          ),

          if (!_loaded)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: _lime)),
            ),

          // ── Credit ─────────────────────────────────────────────────
          if (a != null) ..._creditPart(a, lines) else if (_loaded) ..._noLoan(),

          // ── Shopping ───────────────────────────────────────────────
          if (_loaded) ...[
            _heading('MY SHOPPING'),
            Row(children: [
              _figure('Orders', '${_orders.length}', Icons.receipt_long_rounded, _brand, _brandPale),
              const SizedBox(width: 8),
              _figure('Spent', _shortUgx(spent), Icons.payments_rounded, _blue, _bluePale),
              const SizedBox(width: 8),
              _figure('Open now', '$open', Icons.local_shipping_rounded, _amber, _amberPale),
            ]),
          ],

          // ── Details ────────────────────────────────────────────────
          _heading('MY DETAILS'),
          _box(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Column(children: [
              if (s.accountType != 'individual' && s.accountType.isNotEmpty)
              _detail(Icons.person_outline_rounded, 'Account', switch (s.accountType) {
                'company_owner' => 'Company owner',
                'company_staff' => 'Company buyer',
                _ => 'Individual',
              }),
              if (s.isCompany) _detail(Icons.business_rounded, 'Company', s.companyName),
              if (s.staffRole != null) _detail(Icons.badge_outlined, 'Role', s.staffRole!),
              if (s.spendingLimit != null)
              _detail(Icons.account_balance_wallet_outlined, 'Limit per order',
                  s.spendingLimit == null ? 'No limit' : _ugx(s.spendingLimit!)),
              if ('${me['email'] ?? ''}'.isNotEmpty && !'${me['email']}'.endsWith('.invalid'))
                _detail(Icons.mail_outline_rounded, 'Email', '${me['email']}'),
              _detail(Icons.storefront_outlined, 'Shop', 'Al Hadeed Hardware, Kampala', last: true),
            ]),
          ),
          if (s.accountType == 'company_staff') ...[
            const SizedBox(height: 10),
            _box(
              color: _bluePale,
              border: _bluePale,
              child: Text(
                  'Every order you place is in ${s.companyName}\'s name. The owner can see it.',
                  style: _txt(12.5, color: _inkSoft, height: 1.45)),
            ),
          ],

          // ── Help ───────────────────────────────────────────────────
          _heading('HELP'),
          _box(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(children: [
              _link(Icons.assignment_return_rounded, 'Return policy', tone: _green, pale: _greenPale,
                  () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        useSafeArea: true,
                        backgroundColor: Colors.transparent,
    elevation: 0,
                        builder: (c) => _Sheet(
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.paddingOf(c).bottom + 20),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                              Text('Return policy', style: _title(22)),
                              const SizedBox(height: 14),
                              for (final t in const [
                                'Bring goods back within 7 days.',
                                'Not used, not broken by you.',
                                'Show your order number.',
                                'The money comes off your credit.',
                                'To return: Orders, open the order, tap Return goods.',
                              ])
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    const Icon(Icons.check_circle_rounded, size: 20, color: _green),
                                    const SizedBox(width: 10),
                                    Expanded(child: Text(t, style: _txt(16, color: _ink, height: 1.35))),
                                  ]),
                                ),
                            ]),
                          ),
                        ),
                      )),
              const Divider(height: 1, indent: 52, color: _hairline),
              _link(Icons.privacy_tip_rounded, 'Privacy policy',
                  () => launchURL('https://alhadeed-ug.com/privacy'), tone: _blue, pale: _bluePale),
              const Divider(height: 1, indent: 52, color: _hairline),
              _link(Icons.notifications_active_rounded,
                  _testing ? 'Sending…' : 'Test notifications', _testPush,
                  tone: _amber, pale: _amberPale),
              const Divider(height: 1, indent: 52, color: _hairline),
              _link(Icons.manage_accounts_rounded, 'My account', widget.onProfile),
            ]),
          ),
          const SizedBox(height: 12),
          _box(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(children: [
              _link(Icons.logout_rounded, 'Sign out', () async {
                await _Session().signOut();
                await _CartStore().clear();
                // Out: the shop opens and asks who is there.
                if (mounted) _go(const AlHadeedShop());
              }, tone: _onLime, pale: _lime),
              if (member == null) ...[
                const Divider(height: 1, indent: 52, color: _hairline),
                _link(Icons.person_remove_rounded, 'Delete my account',
                    () => _DeleteAccountSheet.open(context),
                    colour: _ember, tone: _ember, pale: _emberPale),
              ],
            ]),
          ),
          const SizedBox(height: 14),
          Center(
            child: Text('Al Hadeed Hardware · Kampala',
                style: _txt(12, weight: FontWeight.w600, color: _light)),
          ),
        ],
      ),
    );
  }

  List<Widget> _creditPart(Map<String, dynamic> a, List<Map<String, dynamic>> lines) {
    final owed = _ci(a['owed']);
    final limit = _ci(a['limit']);
    final late = _ci(a['overdue']);
    final atAccounts = _ci(a['waiting']);
    final over = owed - limit;
    final used = limit > 0 ? owed / limit : 1.0;
    final status = '${a['status']}';
    final stopped = status == 'hold' || status == 'closed';
    // What to pay before anything more can go on credit.
    final payNow = [0, late, over].reduce((x, y) => x > y ? x : y);
    final (label, tone, pale) = stopped
        ? ('Stopped', _ember, _emberPale)
        : over > 0
            ? ('Over limit', _ember, _emberPale)
            : late > 0
                ? ('Late', _amber, _amberPale)
                : used >= 0.8
                    ? ('Near limit', _amber, _amberPale)
                    : ('Good', _green, _greenPale);

    final month = DateTime.now().toIso8601String().substring(0, 7);
    final thisMonth = lines.where((l) => '${l['date']}'.startsWith(month));
    final bought = thisMonth.fold<int>(0, (n, l) => n + _ci(l['debit']));
    final paid = thisMonth.fold<int>(0, (n, l) => n + _ci(l['credit']));

    // One line: what to do now, in its colour.
    final (IconData, Color, Color, String)? todo = stopped
        ? (Icons.block_rounded, _ember, _emberPale, 'Credit is stopped. Please see the shop.')
        : payNow > 0
            ? (Icons.priority_high_rounded, _ember, _emberPale,
                'Pay ${_ugx(payNow)} to take more.${late > 0 ? ' ${_ugx(late)} is late.' : ''}')
            : a['nextDue'] != null
                ? (Icons.event_rounded, _green, _greenPale,
                    'All good. Next bill is due ${_creditDay('${a['nextDue']}')}.')
                : null;


    // On the green card, the warning colours a step lighter.
    Color dark(Color c) => c == _ember
        ? _lateDark
        : c == _amber
            ? _soonDark
            : _onLime;
    Widget box(String k, String v, Color c) => Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
            decoration: BoxDecoration(
                color: _white.withOpacity(0.55), borderRadius: BorderRadius.circular(14)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(k, maxLines: 1, style: _txt(10.5, color: _onLime.withOpacity(0.78))),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(v, style: _txt(14.5, weight: FontWeight.w800, color: c)),
              ),
            ]),
          ),
        );

    return [
      _heading('MY CREDIT', action: 'See all', onAction: _openCredit),
      // One green card: what is not paid, against the limit. The same
      // number as the statement and the shop's books.
      _rise(
        _Pressable(
          scale: 0.99,
          onTap: _openCredit,
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            decoration: BoxDecoration(color: _lime, borderRadius: BorderRadius.circular(18)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                      color: _white, borderRadius: BorderRadius.circular(10)),
                  child: const Icon(Icons.account_balance_wallet_rounded, size: 18, color: _onLime),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(owed < 0 ? 'PAID IN ADVANCE' : 'NOT PAID',
                      style: _txt(11.5, weight: FontWeight.w800, color: _onLime)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                      color: dark(tone).withOpacity(0.16), borderRadius: BorderRadius.circular(18)),
                  child: Text(label, style: _txt(11.5, weight: FontWeight.w800, color: dark(tone))),
                ),
              ]),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(owed < 0 ? '- ${_ugx(-owed)}' : _ugx(owed),
                    style: _title(32, weight: FontWeight.w800, color: _onLime)),
              ),
              if (atAccounts > 0) ...[
                const SizedBox(height: 2),
                Text('+ ${_ugx(atAccounts)} waiting at Accounts',
                    style: _txt(12, weight: FontWeight.w700, color: _soonDark)),
              ],
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Stack(children: [
                  Container(height: 8, color: _white.withOpacity(0.55)),
                  FractionallySizedBox(
                    widthFactor: used.clamp(0.0, 1.0).toDouble(),
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: over > 0 ? dark(_ember) : (used >= 0.8 ? dark(_amber) : _onLime),
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                  ).animate().scaleX(
                      begin: 0, alignment: Alignment.centerLeft, duration: 700.ms, curve: _ease),
                ]),
              ),
              const SizedBox(height: 7),
              Row(children: [
                Text('${(used * 100).clamp(0, 999).round()}% used',
                    style: _txt(11.5, weight: FontWeight.w600, color: _onLime.withOpacity(0.78))),
                const Spacer(),
                Text('Limit ${_ugx(limit)}',
                    style: _txt(11.5, weight: FontWeight.w800, color: _onLime)),
              ]),
              const SizedBox(height: 14),
              Row(children: [
                box('Can still take', _shortUgx(_ci(a['available'])),
                    _ci(a['available']) > 0 ? _onLime : _onLime.withOpacity(0.78)),
                const SizedBox(width: 8),
                box('Late', late > 0 ? _shortUgx(late) : 'Nothing',
                    late > 0 ? dark(_ember) : _onLime),
                const SizedBox(width: 8),
                box('Pay within', '${_ci(a['termsDays'])} days', _onLime),
              ]),
              if (todo != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                      color: dark(todo.$2).withOpacity(0.14),
                      borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    Icon(todo.$1, size: 18, color: dark(todo.$2)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(todo.$4,
                            style: _txt(12.5, weight: FontWeight.w700, color: dark(todo.$2)))),
                  ]),
                ),
              ],
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: Text('This month: took ${_shortUgx(bought)} · paid ${_shortUgx(paid)}',
                      style: _txt(12, color: _onLime.withOpacity(0.78))),
                ),
                _Pressable(
                  scale: 0.94,
                  onTap: () async {
                    if (await _openPayLoan(context)) _load();
                  },
                  child: Container(
                    height: 38,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: _white, borderRadius: BorderRadius.circular(14)),
                    child: Text('Pay', style: _txt(14, weight: FontWeight.w800, color: _onLime)),
                  ),
                ),
              ]),
            ]),
          ),
        ),
        2,
      ),
      const SizedBox(height: 10),
      // The statement: pick the days, then Download or Print.
      const _StatementCard(),

      // The latest lines.
      _heading('LATEST', action: lines.length > 3 ? 'See all' : null, onAction: _openCredit),
      _box(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        child: lines.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Nothing yet.', style: _txt(13, color: _mid)),
              )
            : Column(children: [
                for (var i = 0; i < lines.length && i < 3; i++) ...[
                  if (i > 0) const Divider(height: 1, indent: 52, color: _hairline),
                  _line(lines[i]),
                ],
              ]),
      ),
    ];
  }

  /// No loan open yet: the same card, at zero, and how to get one.
  List<Widget> _noLoan() => [
        _heading('MY CREDIT'),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          decoration: BoxDecoration(
            color: _lime,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: _white.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.account_balance_wallet_rounded, size: 17, color: _onLime),
                ),
                const SizedBox(width: 9),
                Text('Credit account',
                    style: _txt(13, weight: FontWeight.w700, color: _onLime)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                      color: _white.withOpacity(0.55), borderRadius: BorderRadius.circular(18)),
                  child: Text('Not open',
                      style: _txt(11, weight: FontWeight.w800, color: _onLime)),
                ),
              ]),
              const SizedBox(height: 14),
              Text('Left to pay', style: _txt(12, color: _onLime.withOpacity(0.78))),
              const SizedBox(height: 2),
              Text(_ugx(0), style: _title(28, weight: FontWeight.w800, color: _onLime)),
              const SizedBox(height: 14),
              Container(
                height: 9,
                decoration: BoxDecoration(
                  color: _white.withOpacity(0.55),
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              const SizedBox(height: 14),
              Row(children: [
                _darkFigure('Limit', 'None', _onLime.withOpacity(0.78)),
                _darkFigure('Left to pay', _shortUgx(0), _onLime),
                _darkFigure('Paid', _shortUgx(0), _onLime),
              ]),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _alert(Icons.info_outline_rounded, _blue, _bluePale, 'No credit yet',
            'Want to pay later? Ask the shop.'),
      ];

  Widget _darkFigure(String k, String v, Color c) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(k, style: _txt(10.5, color: _onLime.withOpacity(0.78))),
            const SizedBox(height: 2),
            Text(v, style: _txt(14, weight: FontWeight.w800, color: c)),
          ],
        ),
      );

  Widget _alert(IconData icon, Color tone, Color bg, String title, String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: tone.withOpacity(0.25)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(color: tone, shape: BoxShape.circle),
            child: Icon(icon, size: 16, color: _white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _txt(13.5, weight: FontWeight.w800, color: tone)),
                const SizedBox(height: 2),
                Text(text, style: _txt(12, color: _inkSoft, height: 1.4)),
              ],
            ),
          ),
        ]),
      );

  Widget _flow(String k, String tag, int v, IconData icon, Color tone, Color pale) => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(color: pale, shape: BoxShape.circle),
                child: Icon(icon, size: 14, color: tone),
              ),
              const Spacer(),
              Text(tag, style: _txt(10.5, weight: FontWeight.w700, color: tone)),
            ]),
            const SizedBox(height: 8),
            Text(_shortUgx(v), style: _title(17, weight: FontWeight.w800)),
            Text(k, style: _txt(11.5, color: _mid)),
          ],
        ),
      );

  Widget _line(Map<String, dynamic> l) {
    final paid = _ci(l['credit']) > 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(children: [
        _tileIcon(paid ? Icons.south_west_rounded : Icons.north_east_rounded,
            paid ? _green : _amber, paid ? _greenPale : _amberPale, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${l['what']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _txt(14, weight: FontWeight.w800, color: _ink)),
              const SizedBox(height: 1),
              Text(
                  [
                    _creditDay('${l['date']}'),
                    if (l['orderNo'] != null) '${l['orderNo']}',
                  ].join(' · '),
                  style: _txt(11.5, color: _mid)),
              if ('${l['orderedBy'] ?? ''}'.isNotEmpty)
                Text('Ordered by ${l['orderedBy']}',
                    style: _txt(11.5, weight: FontWeight.w700, color: _brandDark)),
            ],
          ),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(paid ? '− ${_ugx(_ci(l['credit']))}' : '+ ${_ugx(_ci(l['debit']))}',
              style: _txt(14, weight: FontWeight.w800, color: paid ? _green : _ink)),
          const SizedBox(height: 1),
          Text('Owes ${_shortUgx(_ci(l['balance']))}', style: _txt(11, color: _light)),
        ]),
      ]),
    );
  }

  Widget _figure(String k, String v, IconData icon, Color tone, Color pale) => Expanded(
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
          decoration: BoxDecoration(
            color: _white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _tileIcon(icon, tone, pale, size: 36),
              const SizedBox(height: 10),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(v, style: _title(20, weight: FontWeight.w800)),
              ),
              const SizedBox(height: 1),
              Text(k,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _txt(12, weight: FontWeight.w600, color: _mid)),
            ],
          ),
        ),
      );

  Widget _detail(IconData icon, String k, String v, {bool last = false}) => Container(
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          border: last ? null : const Border(bottom: BorderSide(color: _hairline)),
        ),
        child: Row(children: [
          _tileIcon(icon, _inkSoft, _tile, size: 34),
          const SizedBox(width: 12),
          Text(k, style: _txt(13.5, weight: FontWeight.w600, color: _mid)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(v,
                textAlign: TextAlign.right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _txt(13.5, weight: FontWeight.w800, color: _ink)),
          ),
        ]),
      );

  Widget _link(IconData icon, String label, VoidCallback onTap,
          {Color colour = _ink, Color tone = _brand, Color pale = _brandPale}) =>
      _Pressable(
        scale: 0.98,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            _tileIcon(icon, tone, pale, size: 38),
            const SizedBox(width: 14),
            Expanded(
                child: Text(label, style: _txt(14.5, weight: FontWeight.w800, color: colour))),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                  color: pale == _lime ? _lime : _tile, shape: BoxShape.circle),
              child: Icon(Icons.chevron_right_rounded, size: 18,
                  color: pale == _lime
                      ? _onLime
                      : colour == _ink
                          ? _mid
                          : colour),
            ),
          ]),
        ),
      );
}

// ═══════════════════════════════════════════════════════════════
//  DOCUMENTS — order summary, receipts and the loan statement, as PDF
// ═══════════════════════════════════════════════════════════════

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
/// "My statement": choose the days, then Download or Print. The PDF looks
/// like the shop's paper statement (Date, Ref, Type, Detail, Debit,
/// Credit, Balance).
class _StatementCard extends StatefulWidget {
  const _StatementCard();

  @override
  State<_StatementCard> createState() => _StatementCardState();
}

class _StatementCardState extends State<_StatementCard> {
  String _span = 'month'; // today | month | all
  bool _busy = false;

  String _d(DateTime t) =>
      '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

  String get _query {
    final now = DateTime.now();
    final from = switch (_span) {
      'today' => _d(now),
      'month' => _d(DateTime(now.year, now.month, 1)),
      _ => '2020-01-01',
    };
    return '&from=$from&to=${_d(now)}';
  }

  Future<void> _go(bool download) async {
    if (_busy) return;
    setState(() => _busy = true);
    await _openDoc(context, 'statement', '', download: download, query: _query);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    Widget pick(String k, String label) => Expanded(
          child: _Pressable(
            scale: 0.96,
            onTap: () => setState(() => _span = k),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _span == k ? _white : _white.withOpacity(0),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(label,
                  style: _txt(13.5,
                      weight: _span == k ? FontWeight.w800 : FontWeight.w600,
                      color: _span == k ? _ink : _mid)),
            ),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _hairline),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
                color: _brandPale, borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.description_rounded, size: 19, color: _brand),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('My statement', style: _title(16)),
              Text('What you took and paid',
                  style: _txt(12.5, color: _mid)),
            ]),
          ),
        ]),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
              color: _tile,
              borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            pick('today', 'Today'),
            pick('month', 'This month'),
            pick('all', 'All'),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: _Pressable(
              scale: 0.97,
              onTap: () => _go(true),
              child: Container(
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: _lime, borderRadius: BorderRadius.circular(14)),
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4, color: _onLime))
                    : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Icon(Icons.download_rounded, size: 22, color: _onLime),
                        const SizedBox(width: 8),
                        Text('Download',
                            style: _txt(16, weight: FontWeight.w800, color: _onLime)),
                      ]),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _Pressable(
            scale: 0.95,
            onTap: () => _go(false),
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _lime, width: 1.5),
              ),
              child: Row(children: [
                const Icon(Icons.print_rounded, size: 20, color: _brandDark),
                const SizedBox(width: 6),
                Text('Print',
                    style: _txt(15, weight: FontWeight.w800, color: _brandDark)),
              ]),
            ),
          ),
        ]),
      ]),
    );
  }
}

Future<void> _openDoc(BuildContext context, String type, String id,
    {bool download = false, String query = ''}) async {
  try {
    final r = await _apiGet(
        '/api/docs/link?type=$type&id=${Uri.encodeQueryComponent(id)}$query');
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
//  REWARDS — the customer's points: how many, their worth, how they
//  came and went. The same page in al_hadeed_loans.dart and
//  al_hadeed_company.dart.
// ═══════════════════════════════════════════════════════════════

/// Points from shillings: UGX 10,000 is 1 point, so 25,000 shows as 2.5.
String _points(int ugx) {
  final a = ugx.abs();
  // Two figures after the dot; more only when it would show as nothing.
  final p = (a / 10000).toStringAsFixed(a > 0 && a < 100 ? 4 : 2).split('.');
  final part = p[1].replaceFirst(RegExp(r'0+$'), '');
  return '${ugx < 0 ? '-' : ''}${_MoneyFormatter.show(int.parse(p[0]))}'
      '${part.isEmpty ? '' : '.$part'}';
}

Future<void> _openRewards(BuildContext context) =>
    Navigator.of(context).push(PageRouteBuilder<void>(
      pageBuilder: (_, __, ___) => const _RewardsPage(),
      transitionDuration: const Duration(milliseconds: 240),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      transitionsBuilder: (_, a, __, child) {
        final c = CurvedAnimation(parent: a, curve: _ease);
        return FadeTransition(
          opacity: c,
          child: SlideTransition(
            position: Tween(begin: const Offset(0.06, 0), end: Offset.zero)
                .animate(c),
            child: child,
          ),
        );
      },
    ));

class _RewardsPage extends StatefulWidget {
  const _RewardsPage({this.tab = false});

  /// Opened from the bottom bar: the bar stays, and there is no Back.
  final bool tab;

  @override
  State<_RewardsPage> createState() => _RewardsPageState();
}

class _RewardsPageState extends State<_RewardsPage> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await _LoanStore().load(force: true);
    if (mounted) setState(() => _loading = false);
  }

  int _n(Object? v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    return MediaQuery(
      data: mq.copyWith(
        textScaler:
            mq.textScaler.clamp(minScaleFactor: 0.9, maxScaleFactor: 1.2),
      ),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark
            .copyWith(statusBarColor: Colors.transparent),
        child: Scaffold(
          backgroundColor: _bg,
          bottomNavigationBar:
              widget.tab ? const _BottomBar(current: 'rewards') : null,
          body: Column(children: [
            Container(
              decoration: const BoxDecoration(
                color: _white,
                border: Border(bottom: BorderSide(color: _hairline)),
              ),
              padding: EdgeInsets.fromLTRB(12, mq.padding.top + 8, 16, 12),
              child: Row(children: [
                if (widget.tab)
                  const SizedBox(width: 4, height: 44)
                else ...[
                Semantics(
                  button: true,
                  label: 'Back',
                  child: _Pressable(
                    scale: 0.9,
                    onTap: () => _Shut(context).pop(),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: _liquid(circle: true, onDark: true),
                      child: const Icon(Icons.arrow_back_rounded,
                          size: 22, color: _ink),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ],
                Expanded(
                  child: Text('Rewards',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _heading(28)),
                ),
              ]),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: _LoanStore(),
                builder: (_, __) => _body(mq),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _body(MediaQueryData mq) {
    final r = (_LoanStore().data?['reward'] as Map?)?.cast<String, dynamic>();
    if (r == null && _loading) {
      return const Center(child: CircularProgressIndicator(color: _lime));
    }
    if (r == null) {
      return _Empty(
        icon: Icons.cloud_off_rounded,
        tone: _ember,
        title: 'Your points did not load',
        line: 'Check your internet.',
        action: 'Try again',
        onAction: () {
          setState(() => _loading = true);
          _load();
        },
      );
    }
    final bal = _n(r['balance']);
    final lines = [
      for (final x in (r['history'] as List? ?? const []))
        (x as Map).cast<String, dynamic>(),
    ];
    return RefreshIndicator(
      color: _lime,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        padding: EdgeInsets.fromLTRB(16, 16, 16, mq.padding.bottom + 24),
        children: [
          _rise(_card(bal)),
          const SizedBox(height: 22),
          Text('How it works', style: _title(18)),
          const SizedBox(height: 10),
          _rise(
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: BoxDecoration(
                    color: _white, borderRadius: BorderRadius.circular(18)),
                child: Column(children: [
                  _step(Icons.shopping_cart_rounded, 'Buy', 'You get points when the shop approves your order.'),
                  const Divider(height: 1, color: _hairline),
                  _step(Icons.savings_rounded, 'Save', '1 point is UGX 10,000.'),
                  const Divider(height: 1, color: _hairline),
                  _step(Icons.local_offer_rounded, 'Pay less', 'Use your points in the Cart.'),
                ]),
              ),
              1),
          const SizedBox(height: 22),
          Text('History', style: _title(18)),
          const SizedBox(height: 10),
          if (lines.isEmpty)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                  color: _white, borderRadius: BorderRadius.circular(18)),
              child: Text('No points yet. Buy something to start.',
                  style: _txt(13.5, color: _mid)),
            ),
          for (final (i, l) in lines.indexed) _rise(_line(l), i + 2),
        ],
      ),
    );
  }

  Widget _card(int bal) => Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: _lime, borderRadius: BorderRadius.circular(18)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _white.withOpacity(0.55),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.card_giftcard_rounded,
                  size: 25, color: _onLime),
            ),
            const SizedBox(width: 12),
            Text('Your points',
                style: _txt(14.5, weight: FontWeight.w700, color: _onLime)),
          ]),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(_points(bal), style: _title(32, color: _onLime)),
          ),
          const SizedBox(height: 2),
          Text('Worth ${_ugx(bal)}',
              style: _txt(15, weight: FontWeight.w700, color: _onLime)),
        ]),
      );

  Widget _step(IconData icon, String head, String line) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: _brandPale, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, size: 21, color: _brand),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(head,
                      style: _txt(14.5, weight: FontWeight.w800, color: _ink)),
                  Text(line, style: _txt(13, color: _mid)),
                ]),
          ),
        ]),
      );

  Widget _line(Map<String, dynamic> l) {
    final amount = _n(l['amount']);
    final plus = amount >= 0;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: _white, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
              color: plus ? _greenPale : _amberPale, shape: BoxShape.circle),
          child: Icon(plus ? Icons.add_rounded : Icons.remove_rounded,
              size: 21, color: plus ? _green : _amber),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    l['kind'] == 'used'
                        ? 'Points used'
                        : l['kind'] == 'back'
                            ? 'Points given back'
                        : plus
                            ? 'Points earned'
                            : 'Points taken back',
                    style: _txt(14, weight: FontWeight.w700, color: _ink)),
                Text('${l['note'] ?? ''} · ${_loanDay('${l['date'] ?? ''}')}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _txt(12.5, color: _mid)),
              ]),
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${plus ? '+' : ''}${_points(amount)}',
              style: _title(17, color: plus ? _green : _ink)),
          Text(_ugx(amount.abs()), style: _txt(12, color: _mid)),
        ]),
      ]),
    );
  }
}

String _loanDay(Object? stamp) {
  final s = '${stamp ?? ''}';
  if (s.length < 10) return '';
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final m = int.tryParse(s.substring(5, 7)) ?? 1;
  final d = int.tryParse(s.substring(8, 10)) ?? 1;
  return '$d ${months[m - 1]} ${s.substring(0, 4)}';
}

// ═══════════════════════════════════════════════════════════════
//  PEOPLE WHO CAN ORDER ON A CUSTOMER'S ACCOUNT
//
//  One account, many phones. Each person has a name and a number, gets
//  an SMS, and signs in with that number. What they order goes on the
//  customer's account, with their name on it.
// ═══════════════════════════════════════════════════════════════

/// +256772123456 the way people write it: 0772 123 456.
String _localPhone(Object? raw) {
  final p = '${raw ?? ''}'.replaceAll(' ', '');
  if (!RegExp(r'^\+256\d{9}$').hasMatch(p)) return p;
  return '0${p.substring(4, 7)} ${p.substring(7, 10)} ${p.substring(10)}';
}

class _PeoplePart extends StatefulWidget {
  const _PeoplePart({required this.path, this.onCount});

  /// '/api/me/people' for the customer, '/api/customers/12/people' for
  /// the manager.
  final String path;
  final ValueChanged<int>? onCount;

  @override
  State<_PeoplePart> createState() => _PeoplePartState();
}

class _PeoplePartState extends State<_PeoplePart> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  List<Map<String, dynamic>>? _people;
  String? _error;
  String? _done;
  int? _open;
  bool _busy = false;
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _take(Map<String, dynamic> r) {
    _people = ((r['people'] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .toList();
    widget.onCount?.call(_people!.length);
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet(widget.path);
      if (mounted) setState(() => _take(r));
    } on _ApiError catch (e) {
      if (mounted) {
        setState(() => _error = e.code == 'rest_no_route'
            ? 'This needs the new website update.'
            : e.message);
      }
    }
  }

  bool get _ok =>
      !_busy &&
      _name.text.trim().length >= 2 &&
      _phone.text.replaceAll(RegExp(r'\D'), '').length >= 9;

  Future<void> _add() async {
    if (!_ok) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
      _done = null;
    });
    final who = _name.text.trim();
    try {
      final r = await _apiPost(
          widget.path, {'name': who, 'phone': _phone.text.trim()});
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _adding = false;
        _take(r);
        _name.clear();
        _phone.clear();
        _done = r['smsSent'] == true
            ? '$who can order now. SMS sent.'
            : '$who can order now. The SMS did not go. Tell them to sign in with their number.';
      });
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  Future<void> _set(Map<String, dynamic> p, String status) async {
    if (_busy) return;
    if (status == 'removed') {
      final sure = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          elevation: 0,
          title: Text('Remove ${p['name']}?', style: _title(18)),
          content: Text(
              'They cannot order here any more. Old orders keep their name.',
              style: _txt(14, height: 1.45)),
          actions: [
            TextButton(
                onPressed: () => _Shut(c).pop(false),
                child: Text('Keep',
                    style: _txt(14, weight: FontWeight.w600))),
            TextButton(
                onPressed: () => _Shut(c).pop(true),
                child: Text('Remove',
                    style: _txt(14, weight: FontWeight.w700, color: _ember))),
          ],
        ),
      );
      if (sure != true || !mounted) return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _done = null;
    });
    try {
      final r = await _apiPost('${widget.path}/${p['id']}', {'status': status});
      if (!mounted) return;
      setState(() {
        _busy = false;
        _open = null;
        _take(r);
        _done = switch (status) {
          'active' => '${p['name']} can order again.',
          'stopped' => '${p['name']} is stopped.',
          _ => '${p['name']} is removed.',
        };
      });
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  Widget _button(String label, IconData icon, VoidCallback? onTap,
          {Color bg = _lime, Color fg = _onLime, double height = 50, bool wait = false}) =>
      _Pressable(
        scale: 0.98,
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null && !wait ? 0.45 : 1,
          child: Container(
            height: height,
            alignment: Alignment.center,
            decoration:
                BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
            child: wait
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4, color: fg))
                : Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(icon, size: 20, color: fg),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _txt(15, weight: FontWeight.w800, color: fg)),
                    ),
                  ]),
          ),
        ),
      );

  Widget _note(String text, Color fg, Color bg, IconData icon) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text,
                  style: _txt(13.5, weight: FontWeight.w700, color: fg, height: 1.35))),
        ]),
      );

  Widget _person(Map<String, dynamic> p) {
    final stopped = p['status'] == 'stopped';
    final id = (p['id'] as num).toInt();
    final open = _open == id;
    final name = '${p['name']}';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: open ? _lime : _hairline, width: open ? 1.6 : 1),
      ),
      child: Column(children: [
        _Pressable(
          scale: 0.99,
          onTap: () => setState(() => _open = open ? null : id),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                    color: stopped ? _tile : _brandPale, shape: BoxShape.circle),
                child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                    style: _title(17, color: stopped ? _mid : _brandDark)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _txt(15,
                          weight: FontWeight.w800, color: stopped ? _mid : _ink)),
                  Text(_localPhone(p['phone']),
                      style: _txt(13, weight: FontWeight.w600, color: _inkSoft)),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                    color: stopped ? _emberPale : _greenPale,
                    borderRadius: BorderRadius.circular(18)),
                child: Text(stopped ? 'Stopped' : 'Can order',
                    style: _txt(11.5,
                        weight: FontWeight.w800, color: stopped ? _ember : _green)),
              ),
              Icon(open ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                  size: 24, color: _light),
            ]),
          ),
        ),
        if (open)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Row(children: [
              Expanded(
                child: stopped
                    ? _button('Allow', Icons.check_circle_rounded,
                        _busy ? null : () => _set(p, 'active'), height: 44)
                    : _button('Stop', Icons.pause_circle_rounded,
                        _busy ? null : () => _set(p, 'stopped'),
                        bg: _amberPale, fg: _amber, height: 44),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _button('Remove', Icons.delete_outline_rounded,
                    _busy ? null : () => _set(p, 'removed'),
                    bg: _emberPale, fg: _ember, height: 44),
              ),
            ]),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final people = _people;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_done != null)
        _note(_done!, _green, _greenPale, Icons.check_circle_rounded),
      if (_error != null) _note(_error!, _ember, _emberPale, Icons.error_rounded),
      if (people == null && _error == null)
        const Padding(
          padding: EdgeInsets.all(22),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: _lime)),
        ),
      if (people != null) ...[
        if (people.isEmpty && !_adding)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text('Nobody added yet.',
                textAlign: TextAlign.center, style: _txt(14, color: _mid)),
          ),
        for (final p in people) _person(p),
        const SizedBox(height: 4),
        if (!_adding)
          _button('Add a person', Icons.person_add_alt_1_rounded,
              () => setState(() {
                    _adding = true;
                    _done = null;
                    _error = null;
                  }))
        else ...[
          _Field(
            key: const ValueKey('person-name'),
            controller: _name,
            hint: 'Name',
            autofocus: true,
            capitalisation: TextCapitalization.words,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          _Field(
            key: const ValueKey('person-phone'),
            controller: _phone,
            hint: 'Phone, like 0772 123 456',
            keyboardType: TextInputType.phone,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          _button('Add and send SMS', Icons.sms_rounded, _ok ? _add : null, wait: _busy),
          TextButton(
            onPressed: _busy ? null : () => setState(() => _adding = false),
            child: Text('Cancel',
                style: _txt(14, weight: FontWeight.w700, color: _mid)),
          ),
        ],
      ],
    ]);
  }
}

/// The customer's own list, from their Account page.
class _PeopleSheet extends StatelessWidget {
  const _PeopleSheet();

  static Future<void> open(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        builder: (_) => const _PeopleSheet(),
      );

  @override
  Widget build(BuildContext context) => _Sheet(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              18, 6, 18, MediaQuery.paddingOf(context).bottom + 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('People who can order', style: _title(22, weight: FontWeight.w900)),
              const SizedBox(height: 4),
              Text(
                  'They sign in with their own phone number. Their orders go on your account.',
                  style: _txt(13.5, color: _inkSoft, height: 1.4)),
              const SizedBox(height: 14),
              const _PeoplePart(path: '/api/me/people'),
            ],
          ),
        ),
      );
}
