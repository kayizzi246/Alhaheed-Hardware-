// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

// ╔═══════════════════════════════════════════════════════════════╗
// ║  NAME THIS CUSTOM WIDGET:   AlHadeedShop                      ║
// ║  DEPENDENCY:                onesignal_flutter: ^5.2.0         ║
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
//     AlHadeedShop
//
// Spelling and capitals both matter. Then switch on "Width and Height
// (required)" — this widget already accepts them — and Save.
//
// The shelf: every product, searchable, tap one to add it.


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
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cached_network_image/cached_network_image.dart';

// ═══════════════════════════════════════════════════════════════
//  WHERE THE API LIVES
//
//  The one line to change when you deploy. Must match the value in
//  al_hadeed_cart.dart, al_hadeed_orders.dart,
//  al_hadeed_company.dart and al_hadeed_manager.dart.
//
//  On a real phone `localhost` means the phone itself, so while testing
//  use the computer's LAN address: http://192.168.1.14:4000
// ═══════════════════════════════════════════════════════════════
const String _apiBase = 'https://admin.alhadeed-ug.com';

// Everything from here down to the screen itself is repeated, identically,
// in all five screen files. That is deliberate: FlutterFlow generates
// `custom_code/widgets/index.dart` as a list of
// `export 'al_hadeed_shop.dart' show AlHadeedShop;` lines, so a widget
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
  const _Pressable(
      {required this.child, this.onTap, this.scale = 0.96, this.repeat = false});

  final Widget child;
  final VoidCallback? onTap;
  final double scale;
  /// Hold it down and it keeps going (the + and − of a count).
  final bool repeat;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;
  Timer? _again;

  void _set(bool v) {
    if (_down != v && mounted) setState(() => _down = v);
  }

  void _stop() {
    _again?.cancel();
    _again = null;
    _set(false);
  }

  @override
  void dispose() {
    _again?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _set(true),
        onTapUp: (_) => _set(false),
        onTapCancel: () => _set(false),
        onLongPressStart: widget.repeat && widget.onTap != null
            ? (_) {
                _set(true);
                _again?.cancel();
                _again = Timer.periodic(const Duration(milliseconds: 120), (_) {
                  // Reads the newest button each time: it stops by itself
                  // when the count reaches the end.
                  final go = widget.onTap;
                  if (!mounted || go == null || !widget.repeat) return _stop();
                  HapticFeedback.selectionClick();
                  go();
                });
              }
            : null,
        onLongPressEnd: widget.repeat ? (_) => _stop() : null,
        onLongPressCancel: widget.repeat ? _stop : null,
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

/// The small square on the product sheet, when there is no photograph
/// to put there: the category's colour and the first letter of its name.
// ═══════════════════════════════════════════════════════════════
//  SAVED (favourites), SHARE, APP VERSION
// ═══════════════════════════════════════════════════════════════

/// The products a customer saved with the heart. Kept on the phone.
class _Favs extends ChangeNotifier {
  factory _Favs() => _instance;
  _Favs._();
  static final _Favs _instance = _Favs._();

  static const _key = 'alhadeed.saved';
  final Set<int> ids = {};

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    ids
      ..clear()
      ..addAll((p.getStringList(_key) ?? const [])
          .map(int.tryParse)
          .whereType<int>());
    notifyListeners();
  }

  bool has(int id) => ids.contains(id);

  Future<void> toggle(int id) async {
    if (!ids.remove(id)) ids.add(id);
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_key, [for (final i in ids) '$i']);
  }
}

/// The heart: tap to save, tap again to take it off.
class _Heart extends StatelessWidget {
  const _Heart(this.id, {this.size = 34});
  final int id;
  final double size;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _Favs(),
        builder: (_, __) {
          final on = _Favs().has(id);
          return _Pressable(
            scale: 0.85,
            onTap: () {
              HapticFeedback.selectionClick();
              _Favs().toggle(id);
            },
            child: Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: _white.withOpacity(0.94),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE6ECE8)),
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                child: Icon(
                  on ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  key: ValueKey(on),
                  size: size * 0.55,
                  color: on ? _ember : _mid,
                ),
              ),
            ),
          );
        },
      );
}

/// Send a product to a friend: WhatsApp, SMS, anything on the phone.
Future<void> _shareProduct(Map<String, dynamic> p) async {
  final price = ((p['price'] as num?) ?? 0).toInt();
  var link = '';
  try {
    final r = await _apiGet('/api/app/version');
    link = '${r['url'] ?? ''}';
  } catch (_) {}
  final text = [
    '${p['name'] ?? ''}',
    if (price > 0) '${_ugx(price)} / ${p['unit'] ?? 'unit'}',
    '',
    'Al Hadeed Hardware. Order it on the Al Hadeed app.',
    if (link.isNotEmpty) link,
  ].join('\n');
  // WhatsApp opens with the message ready; the customer picks who.
  // No extra package needed.
  try {
    await launchURL('https://wa.me/?text=${Uri.encodeComponent(text)}');
  } catch (_) {}
}

/// The version of this app: _appVersion below. Raise it with every new
/// app you publish. Kept on the phone too, so every screen can show it.
String? _installed;
Future<String> _installedVersion() async {
  if (_installed != null) return _installed!;
  _installed = _appVersion;
  try {
    final p = await SharedPreferences.getInstance();
    await p.setString('alhadeed.appVersion', _appVersion);
  } catch (_) {}
  return _installed!;
}

/// "App version 1.4.0 (12)": so the shop can tell who has an old app.
class _VersionLine extends StatelessWidget {
  const _VersionLine();

  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
        future: _installedVersion().then((_) async =>
            (await SharedPreferences.getInstance()).getString('alhadeed.appVersion')),
        builder: (_, v) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(v.data == null ? '' : 'App version ${v.data}',
              textAlign: TextAlign.center, style: _txt(12, color: _light)),
        ),
      );
}

// ═══════════════════════════════════════════════════════════════
//  OFFERS: the pictures that slide on top of the shop
// ═══════════════════════════════════════════════════════════════

class _OffersSlider extends StatefulWidget {
  const _OffersSlider({required this.offers, required this.onOpen});
  final List<Map<String, dynamic>> offers;
  final void Function(int productId) onOpen;

  @override
  State<_OffersSlider> createState() => _OffersSliderState();
}

class _OffersSliderState extends State<_OffersSlider> {
  final _pages = PageController(viewportFraction: 0.92);
  Timer? _timer;
  int _at = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  /// Moves on by itself every 5 seconds; a swipe starts the count again.
  void _start() {
    _timer?.cancel();
    if (widget.offers.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_pages.hasClients) return;
      final next = (_at + 1) % widget.offers.length;
      _pages.animateToPage(next,
          duration: const Duration(milliseconds: 550), curve: Curves.easeOutCubic);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    final n = widget.offers.length;
    return Column(children: [
      SizedBox(
        height: (w * 0.92 - 8) / 2,
        child: NotificationListener<ScrollStartNotification>(
          onNotification: (e) {
            if (e.dragDetails != null) _start();
            return false;
          },
          child: PageView.builder(
            controller: _pages,
            itemCount: n,
            onPageChanged: (i) => setState(() => _at = i),
            itemBuilder: (_, i) => _offer(widget.offers[i]),
          ),
        ),
      ),
      if (n > 1) ...[
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < n; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == _at ? 20 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: i == _at ? _lime : const Color(0xFFC9D3CB),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ]),
      ],
    ]);
  }

  Widget _offer(Map<String, dynamic> b) {
    final title = '${b['title'] ?? ''}';
    final line = '${b['line'] ?? ''}';
    final pid = (b['productId'] as num?)?.toInt();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: _Pressable(
        scale: 0.98,
        onTap: pid == null ? null : () => widget.onOpen(pid),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(fit: StackFit.expand, children: [
            CachedNetworkImage(
              imageUrl: '${b['image']}',
              memCacheWidth: 1100,
              fit: BoxFit.cover,
              placeholder: (_, __) => const ColoredBox(color: _tile),
              errorWidget: (_, __, ___) => const ColoredBox(color: _tile),
            ),
            if (title.isNotEmpty || line.isNotEmpty)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 28, 16, 12),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x00000000), Color(0xB3000000)],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (title.isNotEmpty)
                        Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _title(19, weight: FontWeight.w800, color: _white)),
                      if (line.isNotEmpty)
                        Text(line,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _txt(13.5, weight: FontWeight.w600, color: _white)),
                    ],
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

Widget _initialTile(Map<String, dynamic> product, Color colour) => ColoredBox(
      color: colour,
      child: Center(
        child: Text(
          (product['category_name'] as String? ?? '?')
              .characters
              .first
              .toUpperCase(),
          style: _title(24, weight: FontWeight.w800, color: _white),
        ),
      ),
    );

/// The photograph of a product, where there is one.
///
/// A shop that has not photographed its stock yet still gets a tidy
/// shelf: the fallback is the category's colour with its name on it,
/// which is what every tile looked like before any pictures existed.
///
/// That fallback is also the error state. On a dropped connection the
/// default is Flutter's broken-image glyph — a grey icon that says
/// "something is wrong with this app" when the truth is that the line
/// went away for a second. The coloured tile says nothing is wrong,
/// which is nearer the truth and much easier to look at on a wall of
/// twenty products.
class _ProductPicture extends StatelessWidget {
  const _ProductPicture(
      {required this.product, required this.colour, this.large = false});

  final Map<String, dynamic> product;
  final Color colour;

  /// The product sheet: the whole item shows, sharp, nothing cut off.
  final bool large;

  @override
  Widget build(BuildContext context) {
    // The small copy for the grid: quick on a slow line.
    final url = (product['picture_small'] as String?) ??
        (product['picture'] as String?);

    if (url == null || url.isEmpty) return _fallback();

    // Kept on the phone after the first look: the shelf opens
    // instantly next time, even on a slow line.
    return CachedNetworkImage(
      imageUrl: url,
      fit: large ? BoxFit.contain : BoxFit.cover,
      // The shelf is a grid of twenty; full-resolution decodes of all
      // of them is how a mid-range Android runs out of memory.
      memCacheWidth: large ? 1100 : 420,
      fadeInDuration: const Duration(milliseconds: 150),
      placeholder: (_, __) => _fallback(dim: true),
      errorWidget: (_, __, ___) => _fallback(),
    );
  }

  /// No photo yet: the category's own colour and a picture of what
  /// kind of thing it is, so the shelf still looks full and tidy.
  Widget _fallback({bool dim = false}) {
    final cat = '${product['category_name'] ?? ''}';
    return ColoredBox(
      color: _tile,
      child: dim
          ? const SizedBox.expand()
          : Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: large ? 76 : 48,
                  height: large ? 76 : 48,
                  decoration: BoxDecoration(
                    color: _white,
                    borderRadius: BorderRadius.circular(large ? 20 : 14),
                  ),
                  child: Icon(_categoryIcon(cat),
                      size: large ? 38 : 24, color: colour),
                ),
                if (cat.isNotEmpty && cat.toLowerCase() != 'uncategorized') ...[
                  const SizedBox(height: 6),
                  Text(cat,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _txt(11, weight: FontWeight.w600, color: _mid)),
                ],
              ]),
            ),
    );
  }
}

/// A picture for each kind of goods, guessed from the category's name.
IconData _categoryIcon(String name) {
  final n = name.toLowerCase();
  if (n.contains('pipe') || n.contains('plumb')) return Icons.plumbing_rounded;
  if (n.contains('mesh') || n.contains('wire')) return Icons.grid_4x4_rounded;
  if (n.contains('plate') || n.contains('sheet')) return Icons.crop_square_rounded;
  if (n.contains('angle')) return Icons.architecture_rounded;
  if (n.contains('flat') || n.contains('bar')) return Icons.horizontal_rule_rounded;
  if (n.contains('weld') || n.contains('rod')) return Icons.bolt_rounded;
  if (n.contains('cement') || n.contains('sand')) return Icons.foundation_rounded;
  if (n.contains('elect')) return Icons.electrical_services_rounded;
  if (n.contains('paint')) return Icons.format_paint_rounded;
  if (n.contains('nail') || n.contains('screw') || n.contains('bolt')) return Icons.hardware_rounded;
  if (n.contains('roof')) return Icons.roofing_rounded;
  if (n.contains('tool')) return Icons.handyman_rounded;
  return Icons.inventory_2_rounded;
}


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
          // A small phone: a short card, so the products have the room.
          final size = MediaQuery.sizeOf(context);
          final small = size.height < 700 || size.width < 350;
          return Padding(
            padding: EdgeInsets.only(top: small ? 4 : 10),
            child: Container(
              padding: small
                  ? const EdgeInsets.fromLTRB(14, 8, 8, 8)
                  : const EdgeInsets.fromLTRB(16, 14, 10, 14),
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
                              style: _title(small ? 19 : 22,
                                  weight: FontWeight.w800, color: _white)),
                        ),
                        if (!small)
                        Text('Limit ${_ugx(limit)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _txt(11.5,
                                weight: FontWeight.w600,
                                color: _white.withOpacity(0.8))),
                        if (atAccounts > 0)
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text('+ ${_ugx(atAccounts)} waiting at Accounts',
                                maxLines: 1,
                                style: _txt(11.5,
                                    weight: FontWeight.w700,
                                    color: _soonLight)),
                          ),
                        if (!small) const SizedBox(height: 8),
                        if (small)
                          const SizedBox.shrink()
                        else if (alarm)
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
                        SizedBox(height: small ? 2 : 6),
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
                              // Smaller if it must be: never cut.
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(line,
                                    maxLines: 1,
                                    style: _txt(11.5,
                                        weight: FontWeight.w700,
                                        color: alarm && store.waiting == 0
                                            ? _lateLight
                                            : _white.withOpacity(0.8))),
                              ),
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
                      width: small ? 64 : 74,
                      padding: EdgeInsets.symmetric(
                          horizontal: 8, vertical: small ? 14 : 10),
                      decoration: BoxDecoration(
                        color: _lime,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (!small)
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
                          if (!small) const SizedBox(height: 6),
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
      await _installedVersion(); // kept on the phone, so every screen can show it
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
//  PUSH NOTIFICATIONS (OneSignal)
//
//  Needs the dependency  onesignal_flutter: ^5.2.0  on this widget.
//  It asks the phone for permission, then keeps OneSignal told who is
//  signed in ("ah-<user id>"). The shop sends to that name: sales to
//  the manager, waiting work to each desk, order news to the customer.
//  The App ID comes from the shop's Settings.
// ═══════════════════════════════════════════════════════════════

bool _pushStarted = false;
String? _pushWho;

Future<void> _startPush() async {
  // Push needs a phone: the web preview has none.
  if (kIsWeb || _pushStarted) return;
  _pushStarted = true;

  String appId = '';
  try {
    final r = await _apiGet('/api/push/config');
    appId = r['appId']?.toString() ?? '';
  } on _ApiError {
    _pushStarted = false; // No connection now: try again next open.
    return;
  }
  if (appId.isEmpty) {
    _pushStarted = false; // Not set up in Settings yet.
    return;
  }

  try {
    OneSignal.initialize(appId);
    await OneSignal.Notifications.requestPermission(true);
  } catch (_) {
    return;
  }

  // Follow whoever signs in or out on this phone, from any screen.
  Future<void> follow() async {
    final prefs = await SharedPreferences.getInstance();
    String? who;
    final raw = prefs.getString('alhadeed.user');
    if (raw != null && prefs.getString('alhadeed.token') != null) {
      try {
        final id = (jsonDecode(raw) as Map)['id'];
        if (id != null) who = 'ah-$id';
      } catch (_) {}
    }
    if (who == _pushWho) return;
    _pushWho = who;
    if (who == null) {
      OneSignal.logout();
    } else {
      OneSignal.login(who);
    }
  }

  await follow();
  Timer.periodic(const Duration(seconds: 5), (_) => follow());
}

// ═══════════════════════════════════════════════════════════════
//  SCREEN 1 OF 4 — THE SHOP
// ═══════════════════════════════════════════════════════════════

/// The product list: search, filter by category, add to cart.
///
/// This is the app's front door. If nobody is signed in yet the sign-in
/// sheet comes up over it rather than on a separate page — there is no
/// second screen to build or navigate back from, and the catalogue is
/// already behind it when you finish.
class AlHadeedShop extends StatefulWidget {
  const AlHadeedShop({super.key, this.width, this.height});

  /// FlutterFlow fills these in from the canvas when "Width and Height"
  /// is switched on. They are not something to wire up, but the
  /// constructor has to accept them or saving fails with:
  /// Parameter "width" not found.
  final double? width;
  final double? height;

  @override
  State<AlHadeedShop> createState() => _AlHadeedShopState();
}

/// The small "Go to cart" button floating over the shop, just above the
/// bottom bar. It says how many items and the total, and is only as wide
/// as its words, so it hides as little of the shop as possible.
class _OrderNowBar extends StatelessWidget {
  const _OrderNowBar();

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _CartStore(),
        builder: (context, _) {
          final n = _CartStore().count;
          // Only once something is in the cart: before that there is
          // nothing to order.
          if (n == 0) return const SizedBox.shrink();
          return Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: _Pressable(
                scale: 0.97,
                onTap: () => Navigator.of(context).pushReplacement(
                    PageRouteBuilder(
                  pageBuilder: (_, __, ___) => const AlHadeedCart(),
                  transitionDuration: const Duration(milliseconds: 180),
                  transitionsBuilder: (_, a, __, c) =>
                      FadeTransition(opacity: a, child: c),
                )),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.only(left: 7, right: 12),
                  decoration: BoxDecoration(
                    color: _lime,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      height: 30,
                      constraints: const BoxConstraints(minWidth: 30),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: _white,
                          borderRadius: BorderRadius.circular(15)),
                      child: Text('$n', style: _title(14, color: _onLime)),
                    ),
                    const SizedBox(width: 9),
                    Text('Go to cart', style: _title(15, color: _onLime)),
                    const SizedBox(width: 14),
                    Text(_ugx(_CartStore().subtotal),
                        style: _title(14, color: _onLime)),
                    const SizedBox(width: 5),
                    const Icon(Icons.arrow_forward_rounded,
                        size: 18, color: _onLime),
                  ]),
                ),
              ),
            ),
          ).animate().slideY(begin: 0.6, duration: 220.ms, curve: _ease).fadeIn(duration: 160.ms);
        },
      );
}

/// The newest product list, by id. The product page reads its stock from
/// here, so it is right even while it is open.
final Map<int, Map<String, dynamic>> _freshProducts = {};
final ValueNotifier<int> _stockTick = ValueNotifier<int>(0);

class _AlHadeedShopState extends State<AlHadeedShop> with WidgetsBindingObserver {
  bool _sessionRead = false;
  // True while the full-page sign-in gate is up, so it is never shown twice.
  bool _gateShown = false;
  final _search = TextEditingController();

  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _categories = [];
  int? _categoryId;
  int? _subId;
  // The heart filter: only the saved products.
  bool _saved = false;
  // The offers that slide on top.
  List<Map<String, dynamic>> _offers = [];
  String _query = '';
  String? _error;
  bool _loading = true;

  void _favsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _Favs().addListener(_favsChanged);
    _searchFocus.addListener(_favsChanged);
    WidgetsBinding.instance.addObserver(this);
    _boot();
  }

  // ── Searching has the screen to itself ───────────────────────
  // With the keyboard up there is little room left. The header, the
  // groups and the bottom bar step aside, so the products found can be
  // seen; they come back when the search is closed.
  bool _keyboard = false;

  /// The search box is being typed in.
  bool get _typing => _searchFocus.hasFocus;

  /// Typing, or looking at what was found.
  bool get _searching => _typing || _query.trim().isNotEmpty;

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final up = View.of(context).viewInsets.bottom > 0;
    // The keyboard was closed with the phone's back button: the box would
    // still think it is being typed in.
    if (_keyboard && !up && _typing) _searchFocus.unfocus();
    _keyboard = up;
  }

  void _setQuery(String v) {
    setState(() => _query = v);
    // The best matches are at the top.
    if (_list.hasClients && _list.offset > 0) _list.jumpTo(0);
  }

  void _closeSearch() {
    _search.clear();
    _searchFocus.unfocus();
    _setQuery('');
  }

  // ── Stock stays right by itself ──────────────────────────────
  // Every 8 seconds while the shop is on the screen: did anything happen
  // in the shop? Only then the products load again, quietly, so "Out of
  // stock" and how many are left are always true.
  Timer? _watch;
  int? _pulse;
  bool _asking = false;

  void _startWatch() {
    _watch ??= Timer.periodic(const Duration(seconds: 8), (_) => _askPulse());
  }

  Future<void> _askPulse() async {
    if (_asking || !mounted || _loading) return;
    _asking = true;
    try {
      final r = await _apiGet('/api/pulse');
      final at = (r['at'] as num?)?.toInt() ?? 0;
      final was = _pulse;
      _pulse = at;
      if (was != null && was != at && mounted) await _load(quiet: true);
    } catch (_) {
      // Offline or an older shop: try again next time.
    } finally {
      _asking = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Back in the app: the shelf may have changed while away.
      _startWatch();
      if (!_loading && _products.isNotEmpty) _load(quiet: true);
    } else if (state == AppLifecycleState.paused) {
      _watch?.cancel();
      _watch = null;
    }
  }

  @override
  void dispose() {
    _watch?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _Favs().removeListener(_favsChanged);
    _search.dispose();
    _list.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    await _Session().load();
    if (!mounted) return;
    // Push notifications start here, for customers and staff alike:
    // this is the first screen the app opens.
    unawaited(_startPush());
    setState(() => _sessionRead = true);
    // Not signed in: the shop draws, then a full-page sign-in covers it
    // until they sign in. Staff are already signed in, so they skip it.
    if (!_Session().signedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _requireSignIn());
    }
    if (_Session().isStaff) return;
    await _CartStore().load();
    await _Favs().load();
    unawaited(_installedVersion());
    if (!mounted) return;
    // Nobody is asked who they are to look at a shelf. The catalogue is
    // public, so it loads whether or not anyone has signed in; the phone
    // number is wanted at the point of ordering and not before.
    await _load();
  }

  /// The full-page sign-in. It covers the shop and closes only once the
  /// person has signed in. If anything did close it without a sign-in,
  /// it opens again, so the shop is never left to a stranger.
  Future<void> _requireSignIn() async {
    if (_gateShown || !mounted || _Session().signedIn) return;
    _gateShown = true;
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => const _SignInSheet(gate: true),
    );
    _gateShown = false;
    if (!mounted) return;
    if (_Session().signedIn) {
      // Staff: the build swaps to the desk by itself. Customer: load their
      // cart, saved items, credit and the shop afresh.
      if (_Session().isStaff) {
        setState(() {});
      } else {
        await _CartStore().load();
        await _Favs().load();
        _LoanStore().load(force: true);
        await _load();
      }
    } else {
      _requireSignIn();
    }
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final products = await _apiGet('/api/products');
      final cats = await _apiGet('/api/products/categories');
      if (!mounted) return;
      setState(() {
        _products = (products['products'] as List).cast<Map<String, dynamic>>();
        _categories = (cats['categories'] as List).cast<Map<String, dynamic>>();
        _loading = false;
        _error = null;
      });
      _freshProducts
        ..clear()
        ..addAll({for (final p in _products) (p['id'] as num).toInt(): p});
      _stockTick.value++;
      _startWatch();
      await _CartStore().syncStock(_products);
      if (mounted) setState(() {});
      // The offers: nice to have, never in the way of the shop.
      try {
        final b = await _apiGet('/api/banners');
        if (mounted) {
          setState(() => _offers = ((b['banners'] as List?) ?? const [])
              .map((x) => (x as Map).cast<String, dynamic>())
              .toList());
        }
      } catch (_) {}
    } on _ApiError catch (e) {
      if (!mounted) return;
      if (e.unauthorised) {
        // A token that expired while the app was closed. Drop it and
        // carry on browsing: the catalogue needs no account anyway.
        await _Session().signOut();
        if (!mounted) return;
        await _load();
        return;
      }
      if (quiet) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (quiet || !mounted) return;
      setState(() {
        _error = 'No internet. Check it and try again.';
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _shown {
    final q = _query.trim().toLowerCase();
    final list = _products.where((p) {
      if (q.isEmpty) {
        if (_saved && !_Favs().has((p['id'] as num).toInt())) return false;
        // A sub-category narrows it; a main category takes in its sub-categories.
        if (_subId != null) return p['category_id'] == _subId;
        return _categoryId == null ||
            p['category_id'] == _categoryId ||
            p['category_parent'] == _categoryId;
      }
      // The groups are out of sight in a search: it looks in all of them.
      final name = (p['name'] as String? ?? '').toLowerCase();
      final code = (p['code'] as String? ?? '').toLowerCase();
      final cat = (p['category_name'] as String? ?? '').toLowerCase();
      return name.contains(q) || code.contains(q) || cat.contains(q);
    }).toList();
    // Things they can buy first; out of stock at the end (order kept).
    bool has(Map<String, dynamic> p) => ((p['stock_available'] as num?) ?? 0) > 0;
    return [...list.where(has), ...list.where((p) => !has(p))];
  }

  /// Looking needs no account; ordering does, and the cart asks for it.
  Future<void> _openSignIn() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
    elevation: 0,
        builder: (_) => const _SignInSheet(),
      ).then((_) {
        if (mounted) setState(() {});
      });

  Future<void> _openProduct(Map<String, dynamic> product) {
    // Or the keyboard jumps up again when the product is closed.
    _searchFocus.unfocus();
    return showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
    elevation: 0,
        builder: (_) => _ProductSheet(product: product),
      ).then((_) {
        if (mounted) setState(() {});
      });
  }

  Future<void> _openProfile() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
    elevation: 0,
        builder: (_) => const _ProfileSheet(),
      ).then((_) {
        // Signing out leaves the catalogue where it is. There is nothing
        // to hide behind an account.
        if (mounted) setState(() {});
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
        // The header runs under the status bar, so the clock and battery
        // need to be dark over it, also on the green.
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
                _hideable(ListenableBuilder(
                  listenable: _Session(),
                  builder: (_, __) => _Header(
                    title: 'Shop',
                    guide: 'shop',
                    subtitle: _Session().subtitle,
                    trailing: _Pressable(
                      scale: 0.9,
                      onTap:
                          _Session().signedIn ? _openProfile : _openSignIn,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: _liquid(circle: true, onDark: true),
                        child: const Icon(Icons.person_outline_rounded,
                            size: 19, color: _onLime),
                      ),
                    ),
                  ),
                )),
                Expanded(
                  child: Stack(children: [
                    _body(mq),
                    // Order now: always in reach, just above the bar.
                    if (!_typing)
                      const Positioned(
                          left: 16, right: 16, bottom: 10, child: _OrderNowBar()),
                  ]),
                ),
              ],
            ),
            bottomNavigationBar:
                _typing ? null : const _BottomBar(current: 'shop'),
          ),
        ),
      ),
    );
  }

  /// The green bar: hidden while scrolling down, back on scrolling up.
  bool _headShown = true;

  /// Going down the list the line on top is green. Scrolling up takes the
  /// green away again at once.
  bool _scrolled = false;

  /// Away from the top, the search and the groups are one thin line, so
  /// the screen is for the products.
  bool _thin = false;
  final _list = ScrollController();
  final _searchFocus = FocusNode();

  /// A small phone: everything on top is made smaller.
  bool get _small {
    final size = MediaQuery.sizeOf(context);
    return size.height < 700 || size.width < 350;
  }
  static const _turn = Duration(milliseconds: 320);

  bool _onScroll(ScrollUpdateNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    // In a search the box stays where it is.
    if (_searching) return false;
    final d = n.scrollDelta ?? 0;
    final at = n.metrics.pixels;
    // Bouncing back at the end of the list is not scrolling up.
    if (at > n.metrics.maxScrollExtent && at > 8) return false;
    // A short list has no need: making room would only make it jump.
    if (!_thin && n.metrics.maxScrollExtent < 420) return false;
    // On at 28, off at 8: resting near the edge never makes it flicker.
    final thin = _thin ? at > 8 : at > 28;
    final show = at <= 8
        ? true
        : d > 4
            ? false
            : d < -4
                ? !_small
                : _headShown;
    final green = thin && (d < -4 ? false : d > 4 ? true : _scrolled);
    if (show != _headShown || green != _scrolled || thin != _thin) {
      // The keyboard would cover the products.
      if (thin && !_thin) _searchFocus.unfocus();
      setState(() {
        _headShown = show;
        _scrolled = green;
        _thin = thin;
      });
    }
    return false;
  }

  /// A group with few products puts the list back at its top by itself,
  /// without a scroll: the bar goes back too.
  bool _onMetrics(ScrollMetricsNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    if (n.metrics.pixels <= 8 && (_thin || _scrolled || !_headShown)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          setState(() {
            _scrolled = false;
            _thin = false;
            _headShown = true;
          });
        }
      });
    }
    return false;
  }

  Widget _hideable(Widget child) {
    final top = MediaQuery.paddingOf(context).top;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: _headShown && !_searching ? 1 : 0),
      // Out of the way before the keyboard has come up.
      duration: Duration(milliseconds: _searching ? 140 : 300),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (_, t, c) => Column(mainAxisSize: MainAxisSize.min, children: [
        ClipRect(
          child: Align(
            alignment: Alignment.bottomCenter,
            heightFactor: t,
            child: Opacity(opacity: t.clamp(0.0, 1.0), child: c),
          ),
        ),
        AnimatedContainer(
          duration: _turn,
          curve: _ease,
          height: top * (1 - t),
          color: _searching
              ? _white
              : _scrolled
                  ? _lime
                  : _bg,
        ),
      ]),
    );
  }

  Widget _body(MediaQueryData mq) {
    if (_loading) return _loadingState(mq);
    if (_error != null) {
      return _Empty(
        icon: Icons.cloud_off_rounded,
        tone: _ember,
        title: "Couldn't load the products",
        line: _error!,
        action: 'Try again',
        onAction: _load,
      );
    }

    final shown = _shown;

    // The search box and the categories stay put at the top; only the
    // products scroll under them.
    return Column(
      children: [
        AnimatedContainer(
          duration: _turn,
          curve: _ease,
          color: _scrolled ? _lime : _bg,
          child: AnimatedCrossFade(
            duration: _searching ? const Duration(milliseconds: 140) : _turn,
            sizeCurve: _ease,
            alignment: Alignment.topCenter,
            crossFadeState:
                _thin ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            firstChild: _searchAndFilters(),
            secondChild: _thinLine(),
          ),
        ),
        Expanded(
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: _onMetrics,
            child: NotificationListener<ScrollUpdateNotification>(
              onNotification: _onScroll,
              child: _grid(shown),
            ),
          ),
        ),
      ],
    );
  }

  Widget _grid(List<Map<String, dynamic>> shown) {
    return RefreshIndicator(
      color: _lime,
      onRefresh: _load,
      child: CustomScrollView(
        controller: _list,
        // Moving the list puts the keyboard away.
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics()),
        slivers: [
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
          // Offers: only on the plain shop, not while searching or filtering.
          if (_offers.isNotEmpty && !_searching && _categoryId == null && !_saved)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _OffersSlider(
                  offers: _offers,
                  onOpen: (id) {
                    for (final p in _products) {
                      if ((p['id'] as num).toInt() == id) {
                        _openProduct(p);
                        return;
                      }
                    }
                  },
                ),
              ),
            ),
          if (shown.isEmpty && _saved && _query.trim().isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _Empty(
                icon: Icons.favorite_border_rounded,
                title: 'Nothing saved yet',
                line: 'Tap the heart on a product to keep it here.',
                action: 'See all products',
                onAction: () => setState(() => _saved = false),
              ),
            )
          else if (shown.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _Empty(
                icon: Icons.search_off_rounded,
                title: 'Nothing matches',
                line: _query.isEmpty
                    ? 'No products in this category yet.'
                    : 'No product matches "$_query".',
                action: _query.isEmpty ? 'Clear filters' : 'Clear the search',
                onAction: () {
                  _search.clear();
                  setState(() {
                    _query = '';
                    _categoryId = null;
                    _subId = null;
                  });
                },
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(10, 2, 10, 6),
              sliver: SliverGrid(
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.72,
                ),
                delegate: SliverChildBuilderDelegate(
                  (_, i) => _rise(_productTile(shown[i]), i % 6),
                  childCount: shown.length,
                ),
              ),
            ),
          // Room under it for the Order now bar.
          const SliverToBoxAdapter(child: _PoweredBy()),
        ],
      ),
    );
  }

  Widget _loadingState(MediaQueryData mq) => ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        children: [
          _Skeleton(mq.size.width - 28, 46, radius: 14),
          const SizedBox(height: 14),
          const Row(
            children: [
              _Skeleton(56, 32, radius: 16),
              SizedBox(width: 8),
              _Skeleton(78, 32, radius: 16),
              SizedBox(width: 8),
              _Skeleton(70, 32, radius: 16),
            ],
          ),
          const SizedBox(height: 18),
          for (var row = 0; row < 3; row++) ...[
            const Row(
              children: [
                Expanded(child: _Skeleton(0, 190, radius: 18)),
                SizedBox(width: 12),
                Expanded(child: _Skeleton(0, 190, radius: 18)),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ],
      );

  /// Another group from the thin line: its products from the first one.
  void _pick(VoidCallback change) {
    HapticFeedback.selectionClick();
    setState(change);
    if (_list.hasClients) _list.jumpTo(0);
  }

  /// The search and the groups in one line, while going down the list.
  Widget _thinLine() {
    final mains = _categories.where((c) => _parentOf(c) == 0).toList();
    // The chosen group comes first, so it can always be seen.
    final first = mains.where((c) => (c['id'] as num).toInt() == _categoryId);
    final rest = mains.where((c) => (c['id'] as num).toInt() != _categoryId);
    Widget group(Map<String, dynamic> c) {
      final id = (c['id'] as num).toInt();
      return _pill(_niceName(c['name'] as String? ?? ''), id == _categoryId && !_saved,
          () => _pick(() {
                _categoryId = id;
                _subId = null;
                _saved = false;
              }));
    }

    return SizedBox(
      height: 50,
      child: Row(children: [
        const SizedBox(width: 10),
        _Pressable(
          scale: 0.9,
          onTap: () {
            if (_list.hasClients) _list.jumpTo(0);
            setState(() {
              _thin = false;
              _scrolled = false;
              _headShown = true;
            });
            // The box must be back on the screen before it can be typed in.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _searchFocus.requestFocus();
            });
          },
          child: Container(
            width: 44,
            height: 38,
            decoration: BoxDecoration(
              // Dark while a search is on.
              color: _query.isEmpty ? _white : _onLime,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.search_rounded,
                size: 23, color: _query.isEmpty ? _ink : _lime),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(0, 6, 10, 6),
            children: [
              if (_saved)
                _pill('Saved ${_Favs().ids.length}', true,
                    () => _pick(() => _saved = false)),
              for (final c in first) group(c),
              for (final s in _subs)
                _pill(_niceName(s['name'] as String? ?? ''),
                    _subId == (s['id'] as num).toInt(), () {
                  final id = (s['id'] as num).toInt();
                  _pick(() => _subId = _subId == id ? null : id);
                }),
              _pill('All', _categoryId == null && !_saved, () => _pick(() {
                    _categoryId = null;
                    _subId = null;
                    _saved = false;
                  })),
              for (final c in rest) group(c),
            ],
          ),
        ),
      ]),
    );
  }

  Widget _pill(String label, bool on, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: _Pressable(
          scale: 0.94,
          onTap: onTap,
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: on ? _onLime : _white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(label,
                maxLines: 1,
                style: _txt(14,
                    weight: FontWeight.w700, color: on ? _lime : _ink)),
          ),
        ),
      );

  Widget _searchAndFilters() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            color: _white,
            margin: EdgeInsets.only(bottom: _searching ? 0 : _small ? 8 : 12),
            padding: _small
                ? const EdgeInsets.fromLTRB(12, 6, 12, 8)
                : const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: TextField(
              controller: _search,
              focusNode: _searchFocus,
              onChanged: _setQuery,
              textInputAction: TextInputAction.search,
              cursorColor: _brand,
              style: _txt(17.5, weight: FontWeight.w600, color: _ink),
              decoration: InputDecoration(
                hintText: 'Search cement, iron bars, paint…',
                hintStyle: _txt(16.5, color: _light),
                // In a search: the way back to the whole shop.
                prefixIcon: _searching
                    ? IconButton(
                        tooltip: 'Close search',
                        icon: const Icon(Icons.arrow_back_rounded,
                            size: 24, color: _ink),
                        onPressed: _closeSearch,
                      )
                    : const Padding(
                        padding: EdgeInsets.only(left: 14, right: 8),
                        child:
                            Icon(Icons.search_rounded, size: 24, color: _ink),
                      ),
                prefixIconConstraints:
                    BoxConstraints(minWidth: 48, minHeight: _small ? 42 : 48),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded,
                            size: 18, color: _mid),
                        onPressed: () {
                          // Empty, and ready for another word.
                          _search.clear();
                          _setQuery('');
                          _searchFocus.requestFocus();
                        },
                      ),
                filled: true,
                fillColor: _tile,
                contentPadding: EdgeInsets.symmetric(vertical: _small ? 10 : 15),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _lime, width: 2),
                ),
              ),
            ),
          ),
          if (!_searching) ...[
          SizedBox(
            // Room for the picture and one or two lines of name.
            height: _dot + 8 + _nameHeight,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              children: [
                _filterChip('All', null, 0),
                if (_saved || _Favs().ids.isNotEmpty) _savedChip(),
                // Main categories as chips; their sub-categories show as
                // picture tiles once one is chosen.
                for (final (i, c)
                    in _categories.where((c) => _parentOf(c) == 0).indexed)
                  _filterChip(
                      c['name'] as String, (c['id'] as num).toInt(), i + 1),
              ],
            ),
          ),
          if (_subs.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 104,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [for (final s in _subs) _subTile(s)],
              ),
            ),
          ],
          SizedBox(height: _small ? 4 : 12),
          ],
        ],
      );

  int _parentOf(Map<String, dynamic> c) => (c['parent'] as num?)?.toInt() ?? 0;

  /// The sub-categories of the chosen main category.
  List<Map<String, dynamic>> get _subs => _categoryId == null
      ? const []
      : _categories.where((c) => _parentOf(c) == _categoryId).toList();

  Widget _subTile(Map<String, dynamic> s) {
    final id = (s['id'] as num).toInt();
    final on = _subId == id;
    final pic = s['picture'] as String?;
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: _Pressable(
        scale: 0.95,
        onTap: () => setState(() => _subId = on ? null : id),
        child: SizedBox(
          width: 76,
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: _categoryColour(s['name'] as String?),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: on ? _lime : _hairline, width: on ? 2.5 : 1),
                ),
                child: pic != null
                    ? Image.network(pic, fit: BoxFit.cover, cacheWidth: 200,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink())
                    : Center(
                        child: Text(
                            (s['name'] as String? ?? '?').characters.first.toUpperCase(),
                            style: _title(22, weight: FontWeight.w800, color: _white)),
                      ),
              ),
              const SizedBox(height: 5),
              SizedBox(
                  height: 32,
                  child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topCenter,
                  child: Text(_twoLines(_niceName(s['name'] as String? ?? '')),
                  textAlign: TextAlign.center,
                  style: _menu(12.5,
                      weight: on ? FontWeight.w800 : FontWeight.w600,
                      color: on ? _brandDark : _inkSoft)))),
            ],
          ),
        ),
      ),
    );
  }

  /// Saved: the products with a heart.
  Widget _savedChip() => _tab(
        on: _saved,
        icon: Icons.favorite_rounded,
        iconColour: _ember,
        label: 'Saved ${_Favs().ids.length}',
        onTap: () => setState(() {
          _saved = !_saved;
          _categoryId = null;
          _subId = null;
        }),
      );

  Widget _filterChip(String label, int? id, int at) => _tab(
        at: at,
        on: _categoryId == id && !_saved,
        icon: id == null ? Icons.apps_rounded : _categoryIcon(label),
        iconColour: _brand,
        label: _niceName(label),
        onTap: () => setState(() {
          _categoryId = id;
          _subId = null;
          _saved = false;
        }),
      );

  /// One tab: a small picture box and the name. The chosen one turns
  /// dark with white words, so it is clear which group is showing.
  Widget _tab({
    int at = 1,
    required bool on,
    required IconData icon,
    required Color iconColour,
    required String label,
    required VoidCallback onTap,
  }) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: _Pressable(
          scale: 0.93,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: SizedBox(
            width: _tabWidth,
            child: Column(children: [
              // Each a little after the one before: the change runs along.
              AnimatedContainer(
                duration: Duration(milliseconds: 220 + at.clamp(0, 6) * 55),
                curve: Curves.easeOutBack,
                width: _dot,
                height: _dot,
                decoration: BoxDecoration(
                  color: on ? _lime : _white,
                  shape: BoxShape.circle,
                  border: Border.all(color: on ? _lime : _hairline, width: 1.5),
                ),
                child: Icon(icon,
                    size: _small ? 21 : 26, color: on ? _onLime : iconColour),
              ),
              const SizedBox(height: 6),
              // The whole name, always: two lines, smaller if it must be.
              SizedBox(
                height: _nameHeight,
                child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.topCenter,
                child: AnimatedDefaultTextStyle(
                  duration: _turn,
                  curve: _ease,
                  textAlign: TextAlign.center,
                  child: Text(_twoLines(label)),
                  style: _txt(12.5,
                      weight: on ? FontWeight.w800 : FontWeight.w600,
                      color: on ? _ink : _inkSoft)))),
            ]),
          ),
        ),
      );

  /// How big the round picture of a group is.
  double get _dot => _small ? 42 : 58;

  /// Whole tabs only: five fill the row, so no name is cut at the edge.
  double get _tabWidth {
    // The screen's own width: FlutterFlow hands the page an endless one,
    // and that cannot be shared out.
    final row = MediaQuery.sizeOf(context).width - 20;
    return row / (row / 80).round().clamp(4, 99) - 8;
  }

  /// Tall enough for two lines when any group's name needs them.
  double get _nameHeight {
    final two = _categories.any((c) =>
        _parentOf(c) == 0 &&
        _twoLines('${c['name'] ?? ''}').contains('\n'));
    return (two ? 38 : 19) * MediaQuery.textScalerOf(context).scale(1) * _ui;
  }

  /// A long name on two lines, cut at the space nearest its middle.
  String _twoLines(String name) {
    final s = name.trim();
    if (s.length <= 9 || !s.contains(' ')) return s;
    var best = -1;
    for (var i = 0; i < s.length; i++) {
      if (s[i] == ' ' &&
          (best < 0 ||
              (i - s.length / 2).abs() < (best - s.length / 2).abs())) {
        best = i;
      }
    }
    return '${s.substring(0, best)}\n${s.substring(best + 1)}';
  }

  /// "ANGLE LINE" reads as "Angle Line": easier on the eye.
  String _niceName(String s) => s == s.toUpperCase()
      ? s
          .toLowerCase()
          .split(' ')
          .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
          .join(' ')
      : s;

  Widget _productTile(Map<String, dynamic> p) {
    final priced = ((p['price'] as num?) ?? 0) > 0;
    // No price yet: shown, but nothing to add.
    final stock = priced ? (p['stock_available'] as num?) ?? 0 : 0;
    final inCart = _CartStore().quantityOf((p['id'] as num).toInt());
    // Nothing more to add once the cart holds all that is left.
    final full = stock <= 0 || inCart >= stock;
    final colour = _categoryColour(p['category_name'] as String?);

    return _Pressable(
      scale: 0.97,
      onTap: () => _openProduct(p),
      child: Container(
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(18),
        ),
        padding: const EdgeInsets.all(6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: _ProductPicture(product: p, colour: colour),
                  ),
                  // The round + : one tap adds one.
                  if (inCart == 0)
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: _Pressable(
                        scale: 0.85,
                        onTap: full
                            ? null
                            : () async {
                                await _CartStore().add(p, 1);
                                if (!mounted) return;
                                setState(() {});
                                HapticFeedback.mediumImpact();
                              },
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: full ? _white : _lime,
                            shape: BoxShape.circle,
                            border: Border.all(color: _white, width: 2.5),
                          ),
                          child: Icon(full ? Icons.block_rounded : Icons.add_rounded,
                              size: 24, color: full ? _light : _onLime),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 6,
                    top: 6,
                    child: _Heart((p['id'] as num).toInt()),
                  ),
                  if (!priced)
                    Positioned(
                      left: 6,
                      top: 6,
                      child: _Chip('No price',
                          bg: _white.withOpacity(0.92), fg: _blue),
                    )
                  else if (stock <= 0)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: _Chip('Out of stock',
                          bg: _white.withOpacity(0.92), fg: _ember),
                    )
                  else if (inCart > 0)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: _Chip('${_CartStore.text(inCart)} in cart',
                          bg: _white.withOpacity(0.92), fg: _brandDark),
                    )
                  else if (stock <= 5)
                    Positioned(
                      left: 8,
                      top: 8,
                      child: _Chip('Only $stock left',
                          bg: _white.withOpacity(0.92), fg: _amber),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(5, 8, 5, 3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // A long price gets smaller: it is never cut off.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: priced
                        ? Text.rich(TextSpan(children: [
                            TextSpan(
                                text: _ugx((p['price'] as num).toInt()),
                                style: _title(16, color: _ink)),
                            TextSpan(
                                text: ' / ${p['unit'] ?? 'unit'}',
                                style: _txt(12.5, color: _mid)),
                          ]))
                        : Text('Ask us the price',
                            style: _txt(13, weight: FontWeight.w700, color: _blue)),
                  ),
                  const SizedBox(height: 2),
                  // Always room for two lines, so the pictures and prices
                  // side by side stay level.
                  SizedBox(
                    height: (MediaQuery.textScalerOf(context).scale(
                                _txt(13.5).fontSize!) *
                            2.5)
                        .ceilToDouble(),
                    child: Text(p['name'] as String? ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _txt(13.5, color: _inkSoft, height: 1.25)),
                  ),
                  // In the cart: − 3 + under it.
                  if (inCart > 0) ...[
                    const SizedBox(height: 6),
                    _stepper(p, inCart, full),
                  ]
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// − 3 +  under a product that is in the cart.
  Widget _stepper(Map<String, dynamic> p, num inCart, bool full) {
    final id = (p['id'] as num).toInt();
    Widget btn(IconData icon, VoidCallback? onTap) => _Pressable(
          scale: 0.86,
          onTap: onTap,
          repeat: icon != Icons.delete_outline_rounded,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: onTap == null ? _tile : _lime,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 22, color: onTap == null ? _light : _onLime),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: _brandPale,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          // A half on its own (0.5) goes with the bin, like a single one.
          btn(inCart <= 1 ? Icons.delete_outline_rounded : Icons.remove_rounded, () async {
            await _CartStore().setQuantity(id, inCart <= 1 ? 0 : inCart - 1);
            if (!mounted) return;
            setState(() {});
            HapticFeedback.selectionClick();
          }),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () async {
                final n = await _typeQty(context, inCart,
                    max: p['stock_available'] as num?);
                if (n == null || n == inCart) return;
                await _CartStore().setQuantity(id, n);
                if (mounted) setState(() {});
              },
              child: Text(_CartStore.text(inCart),
                  textAlign: TextAlign.center,
                  style: _title(17, weight: FontWeight.w800, color: _brandDark)),
            ),
          ),
          btn(Icons.add_rounded, full
              ? null
              : () async {
                  await _CartStore().add(p, 1);
                  if (!mounted) return;
                  setState(() {});
                  HapticFeedback.mediumImpact();
                }),
        ],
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
//  SHEET — ONE PRODUCT, WITH THE QUANTITY STEPPER
// ═══════════════════════════════════════════════════════════════

class _ProductSheet extends StatefulWidget {
  const _ProductSheet({required this.product});

  final Map<String, dynamic> product;

  @override
  State<_ProductSheet> createState() => _ProductSheetState();
}

class _ProductSheetState extends State<_ProductSheet> {
  num _qty = 1;

  /// The newest copy of this product (stock changes while it is open).
  Map<String, dynamic> get _p =>
      _freshProducts[(widget.product['id'] as num).toInt()] ?? widget.product;

  void _stockChanged() {
    if (!mounted) return;
    setState(() {
      // Never ask for more than is left now.
      if (_qty > _stock) _qty = _stock <= 0 ? 1 : _CartStore.q(_stock);
    });
  }

  @override
  void initState() {
    super.initState();
    _stockTick.addListener(_stockChanged);
  }

  @override
  void dispose() {
    _stockTick.removeListener(_stockChanged);
    super.dispose();
  }

  bool get _priced => _price > 0;
  num get _shelf => _priced
      ? _CartStore.q(_p['stock_available'] as num? ?? 0)
      : 0;

  /// How many more can go in the cart.
  num get _stock {
    final room = _shelf - _CartStore().quantityOf((widget.product['id'] as num).toInt());
    return room < 0 ? 0 : _CartStore.q(room);
  }
  int get _price => ((_p['price'] as num?) ?? 0).toInt();

  String _n(num v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';

  /// What a builder asks before buying: size, thickness, weight.
  List<(String, String)> get _details {
    final p = widget.product;
    final s = (p['size'] as Map?)?.cast<String, dynamic>() ?? const {};
    final w = s['width_ft'] as num?, l = s['length_ft'] as num?;
    return [
      if (w != null && l != null) ('Size', '${_n(w)} ft x ${_n(l)} ft'),
      if (s['thickness_mm'] != null)
        ('Thickness', '${_n(s['thickness_mm'] as num)} mm'),
      if (s['weight_kg'] != null)
        ('Weight of one', '${_n(s['weight_kg'] as num)} kg'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final mq = MediaQuery.of(context);
    final colour = _categoryColour(p['category_name'] as String?);
    final low = _shelf > 0 && _shelf <= 5;

    return _Sheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The photo, big: the whole item shows. Tap to see it full screen.
            _Pressable(
              scale: 0.99,
              onTap: '${p['picture'] ?? ''}'.isEmpty
                  ? null
                  : () => showDialog<void>(
                        context: context,
                        barrierColor: Colors.black,
                        builder: (c) => GestureDetector(
                          onTap: () => _Shut(c).pop(),
                          child: InteractiveViewer(
                            maxScale: 5,
                            child: Center(
                              child: CachedNetworkImage(
                                  imageUrl: '${p['picture']}',
                                  // Sharp when zoomed, but never the
                                  // full camera size: that fills the
                                  // phone's memory and closes the app.
                                  memCacheWidth: 1600,
                                  fit: BoxFit.contain),
                            ),
                          ),
                        ),
                      ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  height: '${p['picture'] ?? ''}'.isEmpty
                      ? 140
                      : (MediaQuery.sizeOf(context).width - 40)
                          .clamp(240.0, 380.0)
                          .toDouble(),
                  width: double.infinity,
                  color: _white,
                  child: _ProductPicture(
                      product: {...p, 'picture_small': p['picture']},
                      colour: colour,
                      large: true),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Text(p['name'] as String? ?? '',
                    style: _title(22, weight: FontWeight.w800)),
              ),
              const SizedBox(width: 8),
              _Heart((p['id'] as num).toInt(), size: 42),
              const SizedBox(width: 8),
              _Pressable(
                scale: 0.85,
                onTap: () => _shareProduct(p),
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _white,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFFE6ECE8)),
                  ),
                  child: const Icon(Icons.share_rounded, size: 21, color: _brand),
                ),
              ),
            ]),
            const SizedBox(height: 6),
            if (!_priced)
              const _Chip('Ask for the price', bg: _bluePale, fg: _blue)
            else if (_shelf <= 0)
              const _Chip('Out of stock', bg: _emberPale, fg: _ember)
            else
              _Chip(
                low
                    ? 'Only ${_CartStore.text(_shelf)} left'
                    : '${_CartStore.text(_shelf)} ${p['unit'] ?? 'unit'} in stock',
                bg: low ? _amberPale : _greenPale,
                fg: low ? _amber : _green,
              ),
            const SizedBox(height: 12),
            if (_priced) ...[
              Text(_ugx(_price), style: _title(24, weight: FontWeight.w800)),
              Text('per ${p['unit'] ?? 'unit'}', style: _txt(12.5, color: _mid)),
            ] else
              Text('No price yet. Call the shop.',
                  style: _txt(14, color: _inkSoft, height: 1.45)),
            const SizedBox(height: 12),
            // The details, one per line.
            if (_details.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: _tile,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(children: [
                for (final (k, v) in _details)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      Text(k, style: _txt(12.5, color: _mid)),
                      const Spacer(),
                      Text(v,
                          style: _txt(12.5,
                              weight: FontWeight.w600, color: _ink)),
                    ]),
                  ),
              ]),
            ),
            if ((p['description'] as String?)?.isNotEmpty == true) ...[
              const SizedBox(height: 12),
              Text(p['description'] as String,
                  style: _txt(13.5, color: _inkSoft, height: 1.5)),
            ],
            if (_stock > 0) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Text('How many',
                    style: _txt(14.5, weight: FontWeight.w600, color: _ink)),
                const Spacer(),
                _stepButton(Icons.remove_rounded,
                    // Down by one, but never under a half.
                    onTap: _qty > 0.5
                        ? () => setState(() => _qty = _qty > 1 ? _CartStore.q(_qty - 1) : 0.5)
                        : null),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () async {
                    final n = await _typeQty(context, _qty, max: _stock);
                    if (n != null && n > 0 && mounted) setState(() => _qty = n);
                  },
                  child: SizedBox(
                    width: 62,
                    child: Text(_CartStore.text(_qty),
                        textAlign: TextAlign.center,
                        style: _title(24, weight: FontWeight.w800)),
                  ),
                ),
                // Capped at what is actually on the shelf: the API
                // refuses an over-stock order anyway, and finding that
                // out at Accounts's desk is too late.
                _stepButton(Icons.add_rounded,
                    onTap: _qty + 1 <= _stock
                        ? () => setState(() => _qty = _CartStore.q(_qty + 1))
                        : null),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _tile,
                borderRadius: BorderRadius.circular(14),
              ),
              // The sum in full, so a half is plain to see:
              // 1.5 sheet × UGX 230,000 = UGX 345,000.
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total', style: _txt(13.5, color: _inkSoft)),
                        const SizedBox(height: 2),
                        Text(
                            '${_CartStore.text(_qty)} ${_p['unit'] ?? 'unit'} × ${_ugx(_price)}',
                            style: _txt(12.5, color: _mid)),
                      ],
                    ),
                  ),
                  Text(_ugx((_price * _qty).round()),
                      style: _title(17, weight: FontWeight.w800)),
                ],
              ),
            ),
            ],
            const SizedBox(height: 18),

            // One button: Add. It puts it in the cart and closes, so the
            // customer goes on shopping. The cart is one tap away.
            _Pressable(
              scale: 0.98,
              onTap: _stock <= 0 ? null : () => _order(straightToCart: false),
              child: Container(
                height: 54,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: _stock <= 0
                    ? BoxDecoration(
                        color: _tile,
                        borderRadius: BorderRadius.circular(14),
                      )
                    : _liquid(tint: _lime, radius: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                        _stock <= 0
                            ? Icons.block_rounded
                            : Icons.add_shopping_cart_rounded,
                        size: 21,
                        color: _stock <= 0 ? _light : _onLime),
                    const SizedBox(width: 8),
                    Text(
                      !_priced
                          ? 'No price yet'
                          : _shelf <= 0
                              ? 'Out of stock'
                              : _stock <= 0
                                  ? 'All in your cart'
                                  : 'Add',
                      style: _txt(16.5,
                          weight: FontWeight.w800,
                          color: _stock <= 0 ? _light : _onLime),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: mq.padding.bottom + 4),
          ],
        ),
      ),
    );
  }

  /// Put the line in the order and either go and confirm it, or stay on
  /// the shop for the next item.
  Future<void> _order({required bool straightToCart}) async {
    final navigator = _Shut(context);
    if (_qty > _stock) _qty = _CartStore.q(_stock);
    if (_qty <= 0) return;
    final added = await _CartStore().add(_p, _qty);
    if (added <= 0) return;
    _qty = added;
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    navigator.pop();

    if (straightToCart) {
      navigator.nav.pushReplacement(PageRouteBuilder(
        pageBuilder: (_, __, ___) => const AlHadeedCart(),
        transitionDuration: Duration.zero,
      ));
      return;
    }
    // No message: the number on the cart goes up.
  }

  Widget _stepButton(IconData icon, {VoidCallback? onTap}) => _Pressable(
        scale: 0.86,
        onTap: onTap,
        repeat: true,
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: onTap == null ? _tile : icon == Icons.add_rounded ? _lime : _white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: onTap == null ? _tile : const Color(0xFFC9D3CB), width: 1.2),
          ),
          child: Icon(icon, size: 28, color: onTap == null ? _light : icon == Icons.add_rounded ? _onLime : _ink),
        ),
      );
}

// ═══════════════════════════════════════════════════════════════
//  SHEET — WHO AM I (and sign out)
// ═══════════════════════════════════════════════════════════════

/// The web pages Google Play asks every app to link to.
const String _panelBase = 'https://alhadeed-ug.com';

/// Who is signed in, in full: contact, account, and what they have
/// bought from the shop.
class _ProfileSheet extends StatefulWidget {
  const _ProfileSheet();

  @override
  State<_ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<_ProfileSheet> {
  Map<String, dynamic>? _me;
  List<Map<String, dynamic>>? _orders;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final me = await _apiGet('/api/auth/me');
      final o = await _apiGet('/api/orders/mine');
      if (!mounted) return;
      setState(() {
        _me = (me['user'] as Map?)?.cast<String, dynamic>();
        _orders = ((o['orders'] as List?) ?? const [])
            .map((x) => (x as Map).cast<String, dynamic>())
            .toList();
      });
    } on _ApiError {
      if (mounted) setState(() => _orders = const []);
    }
  }

  String _day(String? iso) {
    if (iso == null || iso.length < 10) return '';
    const m = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final mo = int.tryParse(iso.substring(5, 7)) ?? 1;
    return '${int.tryParse(iso.substring(8, 10)) ?? ''} ${m[mo - 1]} ${iso.substring(0, 4)}';
  }

  @override
  Widget build(BuildContext context) {
    final s = _Session();
    final mq = MediaQuery.of(context);
    final me = _me ?? s.user ?? const {};
    final name = '${me['fullName'] ?? s.fullName}';
    final orders = _orders;
    final live = (orders ?? const [])
        .where((o) => !const ['cancelled', 'rejected', 'refunded']
            .contains('${o['status']}'))
        .toList();
    final spent = live.fold<int>(
        0, (n, o) => n + ((o['total'] as num?)?.toInt() ?? 0));
    final open = live.where((o) => '${o['status']}' != 'released').length;
    final last = (orders != null && orders.isNotEmpty) ? orders.first : null;

    Widget stat(String label, String value) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: _tile,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: _txt(11, color: _mid)),
                const SizedBox(height: 2),
                Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _title(14.5, weight: FontWeight.w800)),
              ],
            ),
          ),
        );

    return _Sheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Who it is.
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _brandPale,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _lime.withOpacity(0.6)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                        color: _lime, shape: BoxShape.circle),
                    child: Text(
                      name.trim().isEmpty
                          ? '?'
                          : name
                              .trim()
                              .split(RegExp(r'\s+'))
                              .take(2)
                              .map((w) => w.characters.first.toUpperCase())
                              .join(),
                      style: _title(18, weight: FontWeight.w800, color: _onLime),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: _title(17)),
                        const SizedBox(height: 2),
                        Text(
                            switch (s.accountType) {
                              'company_owner' => 'Company owner',
                              'company_staff' => 'Company buyer',
                              _ => 'Customer',
                            },
                            style: _txt(12.5,
                                weight: FontWeight.w600, color: _brandDark)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // What they have bought.
            if (orders == null)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: _lime)),
              )
            else
              Row(children: [
                stat('Orders', '${orders.length}'),
                const SizedBox(width: 8),
                stat('Spent', _shortUgx(spent)),
                const SizedBox(width: 8),
                stat('Open now', '$open'),
              ]),
            if (last != null) ...[
              const SizedBox(height: 8),
              Text(
                  'Last order ${last['order_no'] ?? ''} on ${_day('${last['created_at']}')} · '
                  '${_statusLabel('${last['status']}')}',
                  style: _txt(12, color: _mid)),
            ],
            const SizedBox(height: 14),

            // The details, one per line.
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(children: [
                _row(Icons.phone_iphone_rounded, 'Phone',
                    '${me['phone'] ?? s.phone}'),
                if ((me['email'] as String?)?.isNotEmpty == true &&
                    !'${me['email']}'.endsWith('.invalid'))
                  _row(Icons.mail_outline_rounded, 'Email', '${me['email']}'),
                if (s.isCompany)
                  _row(Icons.business_rounded, 'Company', s.companyName),
                if (s.staffRole != null)
                  _row(Icons.badge_outlined, 'Role at the company', s.staffRole!),
                if (s.spendingLimit != null)
                  _row(Icons.account_balance_wallet_outlined,
                      'Limit per order', _ugx(s.spendingLimit!)),
                if ((me['memberSince'] as String?)?.isNotEmpty == true)
                  _row(Icons.event_available_rounded, 'With us since',
                      _day('${me['memberSince']}')),
              ]),
            ),
            const SizedBox(height: 10),
            // What Google Play asks every app to offer.
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(children: [
                _link(Icons.privacy_tip_outlined, 'Privacy policy',
                    '$_panelBase/privacy'),
                const Divider(height: 1, color: _hairline),
                _link(Icons.person_remove_outlined, 'Delete my account',
                    '$_panelBase/delete-account'),
              ]),
            ),
            const SizedBox(height: 16),
            _Pressable(
              scale: 0.98,
              onTap: () {
                final navigator = _Shut(context);
                navigator.pop();
                navigator.nav.pushReplacement(PageRouteBuilder(
                  pageBuilder: (_, __, ___) => const AlHadeedOrders(),
                  transitionDuration: Duration.zero,
                ));
              },
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: _liquid(tint: _lime, radius: 14),
                child: Text('See my orders',
                    style: _txt(14.5, weight: FontWeight.w600, color: _onLime)),
              ),
            ),
            const SizedBox(height: 8),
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
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _emberPale,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text('Sign out',
                    style: _txt(14.5, weight: FontWeight.w600, color: _ember)),
              ),
            ),
            const _VersionLine(),
            SizedBox(height: mq.padding.bottom + 4),
          ],
        ),
      ),
    );
  }

  Widget _link(IconData icon, String label, String url) => _Pressable(
        scale: 0.98,
        onTap: () => launchURL(url),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(children: [
            Icon(icon, size: 18, color: _brand),
            const SizedBox(width: 10),
            Expanded(
                child: Text(label,
                    style: _txt(13.5, weight: FontWeight.w600, color: _ink))),
            const Icon(Icons.open_in_new_rounded, size: 16, color: _light),
          ]),
        ),
      );

  Widget _row(IconData icon, String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Icon(icon, size: 17, color: _mid),
            const SizedBox(width: 10),
            Text(k, style: _txt(13, color: _mid)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(v.isEmpty ? '-' : v,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _txt(13, weight: FontWeight.w600, color: _ink)),
            ),
          ],
        ),
      );
}

/// "Powered by Pearlsoft Solutions" under the last product. Tap: WhatsApp.
class _PoweredBy extends StatelessWidget {
  const _PoweredBy();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        child: Center(
          child: _Pressable(
            scale: 0.96,
            onTap: () => launchURL('https://wa.me/256704892253'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: _white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE6ECE8)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Text('Powered by ', style: _txt(11.5, color: _light)),
                Text('Pearlsoft Solutions',
                    style: _txt(11.5, weight: FontWeight.w700, color: _ink)),
                const SizedBox(width: 6),
                const Icon(Icons.chat_rounded, size: 14, color: Color(0xFF25D366)),
              ]),
            ),
          ),
        ),
      );
}

/// Tap the number to type how many, not only + and −. A half is fine:
/// steel is sold by the half sheet and the half length (1.5, 2.5).
Future<num?> _typeQty(BuildContext context, num now, {num? max}) async {
  final box = TextEditingController(text: _CartStore.text(now));
  box.selection = TextSelection(baseOffset: 0, extentOffset: box.text.length);
  num? read() => num.tryParse(box.text.trim().replaceAll(',', '.'));
  final got = await showDialog<num>(
    context: context,
    builder: (ctx) {
      void done() {
        final n = read();
        if (n == null || n < 0) return;
        final v = _CartStore.q(n);
        _Shut(ctx).pop(max != null && v > max ? _CartStore.q(max) : v);
      }

      // ½ more or ½ less, for people who do not type a dot.
      void half(num by) {
        final v = _CartStore.q((read() ?? 0) + by);
        if (v < 0 || (max != null && v > max)) return;
        box.text = _CartStore.text(v);
        box.selection = TextSelection.collapsed(offset: box.text.length);
      }

      Widget chip(String label, num by) => Expanded(
            child: _Pressable(
              scale: 0.94,
              onTap: () => half(by),
              child: Container(
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _brandPale,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(label,
                    style: _txt(15, weight: FontWeight.w800, color: _brandDark)),
              ),
            ),
          );

      return AlertDialog(
          scrollable: true,
        backgroundColor: _white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('How many?', style: _title(20)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
            controller: box,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d?')),
              LengthLimitingTextInputFormatter(7),
            ],
            textAlign: TextAlign.center,
            style: _title(30),
            onSubmitted: (_) => done(),
            decoration: InputDecoration(
              filled: true,
              fillColor: _tile,
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none),
            ),
          ),
          const SizedBox(height: 10),
          Row(children: [
            chip('− ½', -0.5),
            const SizedBox(width: 8),
            chip('+ ½', 0.5),
          ]),
          const SizedBox(height: 8),
          Text('Half? Type 1.5', style: _txt(13, color: _mid)),
          if (max != null) ...[
            const SizedBox(height: 4),
            Text('Most: ${_CartStore.text(max)}', style: _txt(13, color: _mid)),
          ],
        ]),
        actions: [
          TextButton(
            onPressed: () => _Shut(ctx).pop(),
            child: Text('Cancel', style: _txt(15, color: _mid)),
          ),
          TextButton(
            onPressed: done,
            child: Text('OK',
                style: _txt(15, weight: FontWeight.w800, color: _brand)),
          ),
        ],
      );
    },
  );
  // Closed: free the box after the dialog has gone.
  Future.delayed(const Duration(milliseconds: 500), box.dispose);
  return got;
}
