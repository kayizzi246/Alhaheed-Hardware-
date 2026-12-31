// Automatic FlutterFlow imports
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/custom_code/widgets/index.dart'; // Imports other custom widgets
import '/flutter_flow/custom_functions.dart'; // Imports custom functions
import 'package:flutter/material.dart' hide RepeatMode;
// Begin custom widget code
// DO NOT REMOVE OR MODIFY THE CODE ABOVE!

// ╔═══════════════════════════════════════════════════════════════╗
// ║  NAME THIS CUSTOM WIDGET:   AlHadeedStaff                     ║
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
//     AlHadeedStaff
//
// Spelling and capitals both matter. Then switch on "Width and Height
// (required)" — this widget already accepts them — and Save.
//
// DEPENDENCY: this widget needs the camera package. In the widget's
// right panel, under Dependencies, add:   image_picker: ^1.1.2
// Without it the build fails with "Couldn't resolve the package
// 'image_picker'". Also switch on Settings → Permissions → Camera.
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
import 'package:image_picker/image_picker.dart';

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
    (Icons.move_to_inbox_rounded, 'Approve stock', 'The store counted new stock. Type the EFRIS number and the invoice from Venus, then approve.'),
    (Icons.payments_rounded, 'Orders', 'Tap an order. Take cash, Mobile Money or card, or put it on credit.'),
    (Icons.inventory_2_rounded, 'Then the store', 'Then the order goes to the store. The store gives out the goods.'),
    (Icons.account_balance_wallet_rounded, 'Credit', 'In Credit, check payments customers sent and take credit payments.'),
  ]),
  'store': ('Store', [
    (Icons.move_to_inbox_rounded, 'Approve stock', 'New stock came? Count it. If less or damaged, say so in Remarks. Then approve.'),
    (Icons.notifications_active_rounded, 'A new order', 'You get a message when Accounts finishes an order. Open it.'),
    (Icons.outbox_rounded, 'Give out', 'Tap Give. Choose how many go now.'),
    (Icons.photo_camera_rounded, 'Take a photo', 'Take a photo of the goods on the truck. Then it is done.'),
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
  const _Sheet({required this.child, this.foot});

  final Widget child;

  /// Stays at the bottom while the rest scrolls.
  final Widget? foot;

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
        child: foot != null ? _withFoot(mq) : SingleChildScrollView(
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

  Widget _withFoot(MediaQueryData mq) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(top: 10, bottom: 8),
              decoration: BoxDecoration(
                color: _hairline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Flexible(child: SingleChildScrollView(child: child)),
          Container(
            // A small phone with the keyboard open: the foot scrolls too.
            constraints: BoxConstraints(
                maxHeight: math.max(
                    60.0,
                    mq.size.height -
                        mq.viewInsets.bottom -
                        mq.viewPadding.top -
                        30)),
            decoration: const BoxDecoration(
              color: _white,
              border: Border(top: BorderSide(color: _hairline)),
            ),
            child: SingleChildScrollView(child: foot!),
          ),
        ],
      );
}

// ═══════════════════════════════════════════════════════════════
//  THE STAFF SIDE
// ═══════════════════════════════════════════════════════════════

/// What staff see instead of the shop.
///
/// The customer screens hand over to this the moment the session belongs
/// to a desk. It replaces them rather than being opened on top, so there
/// is no shop underneath to go back to; the only way out is signing out.
/// Each desk gets its own bar. The server checks the desk on every
/// request as well — this decides what is drawn, not what is allowed.
class AlHadeedStaff extends StatefulWidget {
  const AlHadeedStaff({super.key, this.width, this.height});

  /// FlutterFlow fills these in from the canvas when "Width and Height"
  /// is switched on.
  final double? width;
  final double? height;

  @override
  State<AlHadeedStaff> createState() => _AlHadeedStaffState();
}

typedef _TabSpec = (String, IconData, IconData, Widget);

class _AlHadeedStaffState extends State<AlHadeedStaff> {
  int _tab = 0;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _Session().load().then((_) {
      if (mounted) setState(() => _ready = true);
    });
  }

  Future<void> _signOut() async {
    final navigator = _Shut(context);
    await _Session().signOut();
    await _CartStore().clear();
    if (!mounted) return;
    navigator.nav.pushReplacement(PageRouteBuilder(
      pageBuilder: (_, __, ___) => const AlHadeedShop(),
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
    ));
  }

  List<_TabSpec> get _tabs {
    final desk = _Session().role;
    final out = _signOut;
    final account = (
      'Account',
      Icons.person_outline_rounded,
      Icons.person_rounded,
      _AccountTab(onSignOut: _signOut),
    );
    _ListTab orders(String title, String path, String empty,
            {String? action, bool deliver = false, bool deletable = false}) =>
        _ListTab(
          title: title,
          path: path,
          listKey: 'orders',
          empty: empty,
          onExpired: out,
          row: (o, reload) => _OrderCard(o, action: action, done: reload),
          // Only orders with no money on them.
          deletePath: deletable ? '/api/manager/orders/delete' : null,
          canDelete: (o) =>
              const ['pending_payment', 'cancelled', 'rejected'].contains('${o['status']}') &&
              _int(o['paid_amount']) == 0 &&
              o['wants_credit'] != true,
          deleteWhat: 'orders',
          deleteNote: 'Orders with no money on them go. Paid orders and credit stay, so the books add up.',
        );
    _ListTab requests() => _ListTab(
          title: 'Expenses',
          path: '/api/expenses?status=all',
          listKey: 'expenses',
          empty: 'No expenses yet',
          onExpired: out,
          row: (e, reload) => _RequestCard(e, desk: desk, done: reload),
          add: 'Add expense',
          addSheet: (_) => const _RequestSheet(),
          deletePath: '/api/manager/expenses/delete',
          canDelete: (e) =>
              '${e['status']}' != 'paid' &&
              !const ['salary', 'advance'].contains('${e['kind']}'),
          deleteWhat: 'expenses',
          deleteNote: 'Only expenses not paid out. Paid ones, salaries and advances stay.',
        );

    return switch (desk) {
      'store' => [
          // One page to give out goods: find by number, or tap one waiting.
          (
            'Give out',
            Icons.outbox_outlined,
            Icons.outbox_rounded,
            _FindOrderTab(onExpired: out)
          ),
          (
            'Given',
            Icons.task_alt_outlined,
            Icons.task_alt_rounded,
            _ListTab(
              title: 'Given',
              path: '/api/orders/queue/done',
              listKey: 'orders',
              empty: 'Nothing given yet',
              onExpired: out,
              newestFirst: true,
              row: (o, _) => _GivenRow(o),
            )
          ),
          (
            'Expenses',
            Icons.playlist_add_rounded,
            Icons.playlist_add_check_rounded,
            requests()
          ),
          account,
        ],
      // Cashier and Accounts are one desk: take the money, and that is
      // the check. The order goes straight to the store.
      'cashier' || 'accounts' => [
          (
            'Orders',
            Icons.payments_outlined,
            Icons.payments_rounded,
            _ListTab(
              title: 'Orders',
              path: '/api/cashier/queue',
              listKey: 'orders',
              empty: 'Nobody is waiting',
              onExpired: out,
              // Payments customers sent, to check, then returns waiting.
              banner: const Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [_StockInBox(), _PayChecks(), _ReturnsBox()]),
              row: (o, reload) => _OrderCard(o, action: 'pay', done: reload),
            )
          ),
          (
            'All orders',
            Icons.receipt_long_outlined,
            Icons.receipt_long_rounded,
            orders('All orders', '/api/orders?limit=100', 'No orders yet')
          ),
          (
            'New sale',
            Icons.point_of_sale_outlined,
            Icons.point_of_sale_rounded,
            const _NewSaleTab()
          ),
          (
            'Receipts',
            Icons.receipt_outlined,
            Icons.receipt_rounded,
            _ListTab(
              title: 'Receipts today',
              path: '/api/cashier/receipts',
              listKey: 'receipts',
              empty: 'No receipts yet today',
              onExpired: out,
              row: (r, _) => _PlainCard(
                title: '${r['receipt_no']} · ${r['order_no'] ?? ''}',
                line: [
                  r['company_name'] ?? r['customer_name'],
                  _method(r['method']),
                  r['transaction_ref'],
                  _shortTime(r['created_at']?.toString()),
                ],
                amount: _int(r['amount_paid']),
                onTap: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  builder: (_) => _ReceiptSheet(r),
                ),
              ),
            )
          ),
          (
            'Credit',
            Icons.account_balance_wallet_outlined,
            Icons.account_balance_wallet_rounded,
            const _LoansTab()
          ),
          (
            'Cash book',
            Icons.menu_book_outlined,
            Icons.menu_book_rounded,
            _ListTab(
              title: 'Cash book today',
              path: '/api/accounts/cash-book',
              listKey: 'entries',
              empty: 'Nothing in the book today',
              onExpired: out,
              summary: (d) => [
                ('At start', _ugx(_int(d['opening']))),
                ('At end', _ugx(_int(d['closing']))),
              ],
              row: (e, _) => _PlainCard(
                title: e['details']?.toString() ?? '',
                line: [
                  _method(e['method']),
                  _shortTime(e['created_at']?.toString()),
                ],
                amount: _int(e['cash_in']) > 0
                    ? _int(e['cash_in'])
                    : -_int(e['cash_out']),
              ),
            )
          ),
          (
            'Expenses',
            Icons.request_quote_outlined,
            Icons.request_quote_rounded,
            requests()
          ),
          account,
        ],
      _ => [
          (
            'Home',
            Icons.dashboard_outlined,
            Icons.dashboard_rounded,
            const AlHadeedManager()
          ),
          (
            'Orders',
            Icons.receipt_long_outlined,
            Icons.receipt_long_rounded,
            orders('All orders', '/api/orders?limit=100', 'No orders yet',
                deletable: true)
          ),
          (
            'Stock',
            Icons.inventory_2_outlined,
            Icons.inventory_2_rounded,
            _StockTab(onExpired: out)
          ),
          (
            'Customers',
            Icons.groups_outlined,
            Icons.groups_rounded,
            _CustomersTab(onExpired: out)
          ),
          (
            'Workers',
            Icons.badge_outlined,
            Icons.badge_rounded,
            _WorkersTab(onExpired: out)
          ),
          (
            'Expenses',
            Icons.request_quote_outlined,
            Icons.request_quote_rounded,
            requests()
          ),
          account,
        ],
    };
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    _ui = (mq.size.width / 390).clamp(0.86, 1.08);
    if (!_ready || !_Session().signedIn) return Container(color: _bg);

    final tabs = _tabs;
    final at = _tab.clamp(0, tabs.length - 1);

    return PopScope(
      // The phone's back button goes to the first tab, then nowhere: the
      // shop is not behind this.
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did && _tab != 0) setState(() => _tab = 0);
      },
      child: MediaQuery(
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
              // Keyed, so each tab asks the shop afresh when opened.
              body: KeyedSubtree(key: ValueKey(at), child: tabs[at].$4),
              bottomNavigationBar: _bar(tabs, at, mq),
            ),
          ),
        ),
      ),
    );
  }

  /// The same bar as the customers' side, so the whole app matches. A
  /// phone has room for five: with more pages than that, the first four
  /// stay and the rest open from More. A tablet shows them all.
  Widget _bar(List<_TabSpec> tabs, int at, MediaQueryData mq) {
    final all = tabs.length <= 5 || mq.size.width >= 700;
    final shown = all ? tabs.length : 4;
    return Container(
      decoration: const BoxDecoration(
        color: _white,
        border: Border(top: BorderSide(color: _hairline)),
      ),
      padding: EdgeInsets.fromLTRB(6, 8, 6, mq.padding.bottom + 8),
      child: Row(
        children: [
          for (var i = 0; i < shown; i++)
            _barItem(tabs[i].$1, i == at ? tabs[i].$3 : tabs[i].$2, i == at,
                i == at ? null : () => setState(() => _tab = i)),
          if (!all)
            _barItem('More', Icons.menu_rounded, at >= shown,
                () => _openMore(tabs, at, shown)),
        ],
      ),
    );
  }

  Widget _barItem(String label, IconData icon, bool on, VoidCallback? onTap) =>
      Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: _Pressable(
            scale: 0.92,
            onTap: onTap,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: _ease,
                  width: on ? 56 : 40,
                  height: 30,
                  decoration: BoxDecoration(
                    color: on ? _lime : _white.withOpacity(0),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(icon, size: 22, color: on ? _brand : _mid),
                ),
                const SizedBox(height: 4),
                // Shrinks to fit: never wraps or gets cut on a narrow phone.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label,
                        maxLines: 1,
                        style: _menu(11.5,
                            weight: on ? FontWeight.w700 : FontWeight.w500,
                            color: on ? _brand : _mid)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  /// The pages that do not fit on the bar.
  Future<void> _openMore(List<_TabSpec> tabs, int at, int from) async {
    final to = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (c) => _Sheet(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              12, 4, 12, MediaQuery.paddingOf(c).bottom + 14),
          child: Column(
            children: [
              for (var i = from; i < tabs.length; i++)
                _Pressable(
                  scale: 0.98,
                  onTap: () => _Shut(c).pop(i),
                  child: Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: i == at ? _brandPale : _tile,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(children: [
                      Icon(i == at ? tabs[i].$3 : tabs[i].$2,
                          size: 23, color: i == at ? _brand : _mid),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(tabs[i].$1,
                            style: _txt(15,
                                weight: FontWeight.w700,
                                color: i == at ? _brand : _ink)),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          size: 22, color: _light),
                    ]),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (to != null && to != _tab && mounted) setState(() => _tab = to);
  }
}

/// The store gives out goods; it never sees money.
bool get _seesMoney => _Session().role != 'store';

int _int(Object? v) =>
    v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0;

/// Quantities can be part units: half a length, half a sheet.
double _num(Object? v) =>
    v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0;

/// "2", "2.5": no trailing zeros.
String _qtyText(num n) {
  final r = (n * 100).round() / 100;
  return r == r.roundToDouble() ? r.toInt().toString() : r.toString();
}

/// Half steps for an item sold in halves, whole steps otherwise.
double _step(Map<String, dynamic> item) =>
    _num(item['quantity']) % 1 == 0 && _num(item['qty_released']) % 1 == 0 ? 1 : 0.5;

String _method(Object? m) => switch (m?.toString()) {
      'mobile_money' => 'Mobile Money',
      'mtn_momo' => 'MTN Mobile Money',
      'airtel_money' => 'Airtel Money',
      'bank' => 'Bank transfer',
      'cheque' => 'Cheque',
      'cash' => 'Cash',
      'card' => 'Card',
      null || '' => '',
      final other => other,
    };

String _deskName(String role) => switch (role) {
      'store' => 'Store Manager',
      'cashier' => 'Accounts',
      'accounts' => 'Accounts',
      _ => 'Manager',
    };

// ═══════════════════════════════════════════════════════════════
//  SELECT ALL AND DELETE — the manager only, and only what has no money.
// ═══════════════════════════════════════════════════════════════

/// Asks, deletes, and says what happened. True when anything went.
Future<bool> _bulkDelete(BuildContext context, String path, List<int> ids,
    String what, String note) async {
  if (ids.isEmpty) return false;
  final sure = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (c) => AlertDialog(
        elevation: 0,
      backgroundColor: _white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text('Delete ${ids.length} $what?', style: _title(18)),
      content: Text(note, style: _txt(14, height: 1.45)),
      actions: [
        TextButton(
            onPressed: () => _Shut(c).pop(false),
            child: Text('Keep them', style: _txt(14, weight: FontWeight.w700, color: _mid))),
        TextButton(
            onPressed: () => _Shut(c).pop(true),
            child: Text('Delete ${ids.length}',
                style: _txt(14, weight: FontWeight.w800, color: _ember))),
      ],
    ),
  );
  if (sure != true || !context.mounted) return false;
  try {
    final r = await _apiPost(path, {'ids': ids});
    HapticFeedback.mediumImpact();
    final kept = _int(r['kept']);
    if (context.mounted) {
      _toast(context,
          '${_int(r['deleted'])} deleted.${kept > 0 ? ' ${r['why'] ?? '$kept kept'}.' : ''}');
    }
    return true;
  } on _ApiError catch (e) {
    if (context.mounted) _toast(context, e.message, bad: true);
    return false;
  }
}

/// The bar over a list while choosing: Select all, how many, Delete.
Widget _pickBar({
  required int chosen,
  required bool allOn,
  required VoidCallback onAll,
  required VoidCallback? onDelete,
  required VoidCallback onDone,
}) =>
    Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
      decoration: BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFC9D3CB), width: 1.5),
      ),
      child: Row(children: [
        Expanded(child: _Pressable(
          scale: 0.96,
          onTap: onAll,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(children: [
              Icon(allOn ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                  size: 24, color: allOn ? _brand : _light),
              const SizedBox(width: 6),
              Flexible(
                child: Text('Select all',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _txt(14.5, weight: FontWeight.w700, color: _ink)),
              ),
            ]),
          ),
        )),
        _Pressable(
          scale: 0.95,
          onTap: onDone,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Text('Done', style: _txt(14, weight: FontWeight.w700, color: _mid)),
          ),
        ),
        _Pressable(
          scale: 0.95,
          onTap: onDelete,
          child: Opacity(
            opacity: onDelete == null ? 0.45 : 1,
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: _ember, borderRadius: BorderRadius.circular(14)),
              child: Text(chosen > 0 ? 'Delete $chosen' : 'Delete',
                  style: _txt(14, weight: FontWeight.w800, color: _white)),
            ),
          ),
        ),
      ]),
    );

/// A row while choosing: a tick box at its left; tapping it ticks.
Widget _pickRow({required Widget child, required bool on, required bool can, required VoidCallback onTap}) =>
    !can
        ? Opacity(opacity: 0.5, child: IgnorePointer(child: child))
        : Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
            _Pressable(
              scale: 0.9,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.only(right: 8, bottom: 8),
                child: Icon(on ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                    size: 26, color: on ? _brand : _light),
              ),
            ),
            Expanded(child: GestureDetector(onTap: onTap, behavior: HitTestBehavior.opaque, child: IgnorePointer(child: child))),
          ]);

/// The small "Select" button beside a list's title.
Widget _selectButton(VoidCallback onTap) => _Pressable(
      scale: 0.95,
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFC9D3CB), width: 1.5),
        ),
        child: Text('Select', style: _txt(13.5, weight: FontWeight.w700, color: _ink)),
      ),
    );

/// One tab: a header, what the shop answered, and every state between.
class _ListTab extends StatefulWidget {
  const _ListTab({
    required this.title,
    required this.path,
    required this.listKey,
    required this.empty,
    required this.row,
    required this.onExpired,
    this.summary,
    this.add,
    this.addSheet,
    this.deletePath,
    this.canDelete,
    this.banner,
    this.deleteWhat = 'items',
    this.newestFirst = false,
    this.deleteNote = 'This cannot be undone. History keeps who deleted them.',
  });

  /// Shown under the title, e.g. returns waiting.
  final Widget? banner;

  /// The newest at the top.
  final bool newestFirst;

  /// Where Select all and Delete send the ids. The manager only.
  final String? deletePath;
  final bool Function(Map<String, dynamic>)? canDelete;
  final String deleteWhat;
  final String deleteNote;

  final String title;
  final String path;
  final String listKey;
  final String empty;
  final Widget Function(Map<String, dynamic>, Future<void> Function()) row;
  final Future<void> Function() onExpired;
  final List<(String, String)> Function(Map<String, dynamic>)? summary;
  final String? add;
  final WidgetBuilder? addSheet;

  @override
  State<_ListTab> createState() => _ListTabState();
}

class _ListTabState extends State<_ListTab> with _Live<_ListTab> {
  @override
  void onPulse() => _load();

  Map<String, dynamic>? _data;
  String? _error;
  bool _picking = false;
  final Set<int> _sel = {};

  bool get _mayDelete =>
      widget.deletePath != null && _Session().role == 'manager';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet(widget.path);
      if (!mounted) return;
      setState(() {
        _data = r;
        _error = null;
      });
    } on _ApiError catch (e) {
      if (!mounted) return;
      if (e.unauthorised) {
        await widget.onExpired();
        return;
      }
      setState(() => _error = e.message);
    }
  }

  Future<void> _add() async {
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
    elevation: 0,
      builder: widget.addSheet!,
    );
    if (done == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final rows = ((_data?[widget.listKey] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .toList();
    if (widget.newestFirst) {
      rows.sort((a, b) => '${b['created_at'] ?? ''}'.compareTo('${a['created_at'] ?? ''}'));
    }

    return Column(
      children: [
        _Header(
          title: widget.title,
          guide: _Session().role == 'manager' ? null : _Session().role,
          subtitle:
              '${_deskName(_Session().role)} · ${_Session().fullName}',
          trailing: _Pressable(
            scale: 0.9,
            onTap: _load,
            child: Container(
              width: 38,
              height: 38,
              decoration: _liquid(circle: true, onDark: true),
              child:
                  const Icon(Icons.refresh_rounded, size: 19, color: _onLime),
            ),
          ),
        ),
        Expanded(
          // A failure is never drawn as an empty list: "nobody is waiting"
          // on a dropped connection would be a lie.
          child: _data == null && _error != null
              ? _Empty(
                  icon: Icons.cloud_off_rounded,
                  tone: _ember,
                  title: 'This could not be loaded',
                  line: _error!,
                  action: 'Try again',
                  onAction: _load,
                )
              : _data == null
                  ? const Center(
                      child: CircularProgressIndicator(color: _lime))
                  : RefreshIndicator(
                      color: _lime,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics()),
                        padding: const EdgeInsets.fromLTRB(12, 14, 12, 20),
                        children: [
                          Row(
                            children: [
                              // The name is in the header now: here, how many.
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: _Chip('${rows.length}', bg: _tile, fg: _inkSoft),
                                ),
                              ),
                              if (_mayDelete && !_picking && rows.isNotEmpty) ...[
                                _selectButton(() => setState(() => _picking = true)),
                                const SizedBox(width: 8),
                              ],
                              if (widget.add != null)
                                _SmallButton(widget.add!, _add),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (widget.banner != null) widget.banner!,
                          if (_picking)
                            Builder(builder: (context) {
                              final ok = rows
                                  .where((r) => widget.canDelete?.call(r) ?? true)
                                  .map((r) => _int(r['id']))
                                  .toList();
                              final allOn = ok.isNotEmpty && ok.every(_sel.contains);
                              return _pickBar(
                                chosen: _sel.length,
                                allOn: allOn,
                                onAll: () => setState(() => allOn ? _sel.clear() : _sel.addAll(ok)),
                                onDone: () => setState(() {
                                  _picking = false;
                                  _sel.clear();
                                }),
                                onDelete: _sel.isEmpty
                                    ? null
                                    : () async {
                                        final went = await _bulkDelete(context, widget.deletePath!,
                                            _sel.toList(), widget.deleteWhat, widget.deleteNote);
                                        if (went && mounted) {
                                          setState(() {
                                            _sel.clear();
                                            _picking = false;
                                          });
                                          await _load();
                                        }
                                      },
                              );
                            }),
                          if (_error != null) ...[
                            Text('Not up to date: $_error',
                                style: _txt(12.5, color: _ember)),
                            const SizedBox(height: 10),
                          ],
                          if (widget.summary != null)
                            for (final (k, v) in widget.summary!(_data!))
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(children: [
                                  Text(k, style: _txt(13.5, color: _mid)),
                                  const Spacer(),
                                  Text(v, style: _title(15)),
                                ]),
                              ),
                          if (rows.isEmpty)
                            _Empty(
                              icon: Icons.inbox_outlined,
                              title: widget.empty,
                              line: 'Pull down to check again.',
                            ),
                          for (final (i, r) in rows.indexed)
                            _rise(
                                _picking
                                    ? _pickRow(
                                        child: widget.row(r, _load),
                                        on: _sel.contains(_int(r['id'])),
                                        can: widget.canDelete?.call(r) ?? true,
                                        onTap: () => setState(() {
                                          final id = _int(r['id']);
                                          if (!_sel.remove(id)) _sel.add(id);
                                        }))
                                    : widget.row(r, _load),
                                i),
                        ],
                      ),
                    ),
        ),
      ],
    );
  }
}

BoxDecoration _cardBox() => BoxDecoration(
      color: _white,
      borderRadius: BorderRadius.circular(18),
    );

class _SmallButton extends StatelessWidget {
  const _SmallButton(this.label, this.onTap);
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _Pressable(
        scale: 0.95,
        onTap: onTap,
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: _liquid(tint: _lime, radius: 14),
          child: Text(label,
              style: _txt(13, weight: FontWeight.w700, color: _onLime)),
        ),
      );
}

/// A picture for a big button, from its first word, so the button can be
/// found without reading it. Null: no picture.
IconData? _bigIcon(String label) {
  final w = label.trim().toLowerCase();
  bool starts(List<String> words) => words.any((x) => w.startsWith(x));
  if (starts(['take the photo', 'photo'])) return Icons.photo_camera_rounded;
  if (starts(['issue', 'give out', 'deliver'])) return Icons.outbox_rounded;
  if (starts(['approve', 'yes', 'ok', 'received', 'confirm', 'done', 'save'])) {
    return Icons.check_circle_rounded;
  }
  if (starts(['take', 'pay', 'receive', 'put '])) return Icons.payments_rounded;
  if (starts(['refuse', 'no ', 'no,', 'send back', 'reject', 'cancel', 'decline'])) {
    return Icons.cancel_rounded;
  }
  if (starts(['delete', 'remove'])) return Icons.delete_outline_rounded;
  if (starts(['call'])) return Icons.call_rounded;
  return null;
}

/// The wide button at the foot of a sheet.
class _BigButton extends StatelessWidget {
  const _BigButton(this.label, this.onTap,
      {this.busy = false, this.tint = _lime, this.soft = false});
  final String label;
  final VoidCallback? onTap;
  final bool busy;
  final Color tint;

  /// For the choice that is not the main one: pale, so two buttons side
  /// by side never shout at once.
  final bool soft;

  @override
  Widget build(BuildContext context) => _Pressable(
        scale: 0.98,
        onTap: busy ? null : onTap,
        child: Opacity(
          opacity: onTap == null && !busy ? 0.45 : 1,
          child: Container(
            height: 54,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: soft
                ? BoxDecoration(
                    color: _emberPale,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: tint.withOpacity(0.22)),
                  )
                : _liquid(tint: tint, radius: 14),
            child: busy
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.4, color: soft ? tint : tint == _lime ? _onLime : _white))
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_bigIcon(label) != null) ...[
                        Icon(_bigIcon(label),
                            size: 22,
                            color: soft ? tint : tint == _lime ? _onLime : _white),
                        const SizedBox(width: 8),
                      ],
                      Flexible(
                        child: Text(label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _txt(16.5,
                                weight: FontWeight.w800,
                                color: soft ? tint : tint == _lime ? _onLime : _white)),
                      ),
                    ],
                  ),
          ),
        ),
      );
}

class _PlainCard extends StatelessWidget {
  const _PlainCard(
      {required this.title, required this.line, required this.amount, this.onTap});
  final String title;
  final List<Object?> line;
  final int amount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => onTap == null
      ? _box()
      : _Pressable(scale: 0.98, onTap: onTap, child: _box());

  Widget _box() => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: _cardBox(),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: _txt(14, weight: FontWeight.w700)),
                  const SizedBox(height: 3),
                  Text(
                      line
                          .where((x) => x != null && x.toString().isNotEmpty)
                          .join(' · '),
                      style: _txt(12, color: _mid)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(amount < 0 ? '-${_ugx(-amount)}' : _ugx(amount),
                style: _title(14.5, color: amount < 0 ? _ember : _ink)),
            if (onTap != null) ...[
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded, size: 22, color: _ink),
            ],
          ],
        ),
      );
}

/// One receipt with every item on it. The PDF is one tap away.
class _ReceiptSheet extends StatefulWidget {
  const _ReceiptSheet(this.row);
  final Map<String, dynamic> row;

  @override
  State<_ReceiptSheet> createState() => _ReceiptSheetState();
}

class _ReceiptSheetState extends State<_ReceiptSheet> {
  Map<String, dynamic>? _r;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final no = Uri.encodeComponent('${widget.row['receipt_no']}');
      final r = await _apiGet('/api/cashier/receipts/$no');
      if (mounted) setState(() => _r = (r['receipt'] as Map).cast<String, dynamic>());
    } on _ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _pdf() async {
    setState(() => _busy = true);
    try {
      // Goods taken on credit are not a payment: their paper is the order.
      final credit = widget.row['method'] == 'credit';
      final id = credit ? '${widget.row['order_id']}' : '${widget.row['receipt_no']}';
      final r = await _apiGet(
          '/api/docs/link?type=${credit ? 'order' : 'receipt'}&id=${Uri.encodeQueryComponent(id)}');
      await launchURL('${r['url']}&download=1');
    } on _ApiError catch (e) {
      if (mounted) _toast(context, e.message, bad: true);
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _line(String k, String v, {bool big = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 9),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(k, style: big ? _title(16) : _txt(13.5, color: _mid)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(v,
                textAlign: TextAlign.right,
                style: big
                    ? _title(17, weight: FontWeight.w800)
                    : _txt(13.5, weight: FontWeight.w700, color: _ink)),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final r = _r;
    final items = ((r?['items'] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .toList();
    final sum = items.fold<int>(0, (a, i) => a + _int(i['line_total']));
    final total = _int(r?['total']);
    final credit = r?['method'] == 'credit';
    return _Sheet(
      foot: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 12, 20, MediaQuery.paddingOf(context).bottom + 14),
        child: _Pressable(
          scale: 0.98,
          onTap: _busy || r == null ? null : _pdf,
          child: Container(
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: _lime, borderRadius: BorderRadius.circular(14)),
            child: Text(_busy ? 'Opening…' : 'Download PDF',
                style: _txt(15.5, weight: FontWeight.w800, color: _onLime)),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Receipt ${widget.row['receipt_no']}', style: _title(20)),
          const SizedBox(height: 14),
          if (_error != null) ...[
            Text(_error!, style: _txt(14, weight: FontWeight.w600, color: _ember)),
            TextButton(
                onPressed: _load,
                child: Text('Try again',
                    style: _txt(14.5, weight: FontWeight.w800, color: _ink))),
          ] else if (r == null)
            const Padding(
              padding: EdgeInsets.all(30),
              child: Center(child: CircularProgressIndicator(color: _lime)),
            )
          else ...[
            _line('Order', '${r['orderNo']}'),
            _line('Customer', '${r['customer'] ?? ''}'),
            _line('When', _when(r['dateTime']?.toString())),
            _line('Paid by', credit ? 'On credit' : _method(r['method'])),
            if ('${r['transactionRef'] ?? ''}'.isNotEmpty)
              _line('Transaction ID', '${r['transactionRef']}'),
            _line('Taken by', '${r['cashier'] ?? ''}'),
            const Divider(height: 18, color: _hairline),
            Text('Items (${items.length})', style: _title(15)),
            const SizedBox(height: 10),
            for (final i in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${i['product_name'] ?? ''}',
                          style: _txt(14, weight: FontWeight.w700, color: _ink)),
                      const SizedBox(height: 2),
                      Text(
                          '${_qtyText(_num(i['quantity']))} ${i['unit'] ?? ''} × ${_ugx(_int(i['unit_price']))}',
                          style: _txt(12.5, color: _mid)),
                    ]),
                  ),
                  const SizedBox(width: 12),
                  Text(_ugx(_int(i['line_total'])),
                      style: _txt(14, weight: FontWeight.w700, color: _ink)),
                ]),
              ),
            const Divider(height: 18, color: _hairline),
            if (total != sum)
              _line(total < sum ? 'Discount' : 'Delivery and other',
                  '${total < sum ? '− ' : ''}${_ugx((total - sum).abs())}'),
            _line('Total', _ugx(total), big: true),
            _line(credit ? 'Paid now' : 'Paid', _ugx(_int(r['amountPaid']))),
            if (_int(r['change']) > 0) _line('Change', _ugx(_int(r['change']))),
            if (credit) _line('On credit', _ugx(_int(r['onLoan']))),
          ],
        ]),
      ),
    );
  }
}

/// One order the store gave out: a short line, tap to see it.
class _GivenRow extends StatelessWidget {
  const _GivenRow(this.order);
  final Map<String, dynamic> order;

  @override
  Widget build(BuildContext context) {
    // A fractional order (e.g. 0.5 pc given out) must not round down to
    // "0 items": keep the half.
    final itemsN = _num(order['item_count']);
    final items = _qtyText(itemsN);
    final oneItem = itemsN == 1;
    return _Pressable(
      scale: 0.98,
      onTap: () => showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        builder: (_) => _OrderSheet(order: order),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
        decoration: _cardBox(),
        child: Row(children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: _greenPale, shape: BoxShape.circle),
            child: const Icon(Icons.check_rounded, size: 20, color: _green),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${order['order_no']}', style: _title(15.5)),
              Text(
                  [
                    '${order['company_name'] ?? order['ordered_by_name'] ?? ''}',
                    if (order['placed_by'] is Map) 'by ${(order['placed_by'] as Map)['name']}',
                    '$items ${oneItem ? 'item' : 'items'}',
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _txt(13, color: _inkSoft)),
            ]),
          ),
          Text(_when(order['created_at']?.toString()), style: _txt(12, color: _mid)),
          const Icon(Icons.chevron_right_rounded, size: 22, color: _light),
        ]),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard(this.order, {this.action, required this.done});
  final Map<String, dynamic> order;

  /// 'pay' | 'verify' | 'release', or null to only look.
  final String? action;
  final Future<void> Function() done;

  Future<void> _open(BuildContext context) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
    elevation: 0,
      // The store delivers by quantity, part now and part later.
      builder: (_) => action == 'release'
          ? _DeliverSheet(orderNo: '${order['order_no']}')
          : _OrderSheet(order: order, action: action),
    );
    if (changed == true) await done();
  }

  @override
  Widget build(BuildContext context) {
    final items = _num(order['item_count']);
    return _Pressable(
      scale: 0.98,
      onTap: () => _open(context),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: _cardBox(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Text('${order['order_no']}',
                  style: _title(16, weight: FontWeight.w800)),
              // Quick action: call the customer without opening the order.
              if ('${order['ordered_by_phone'] ?? ''}'.isNotEmpty) ...[
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => launchURL('tel:${order['ordered_by_phone']}'),
                  child: Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: _greenPale, borderRadius: BorderRadius.circular(10)),
                    child: const Icon(Icons.call_rounded, size: 18, color: _green),
                  ),
                ),
              ],
              const Spacer(),
              if (_seesMoney)
                Text(_ugx(_int(order['total'])),
                    style: _title(16, weight: FontWeight.w800)),
            ]),
            const SizedBox(height: 5),
            Text(
                '${order['company_name'] ?? order['ordered_by_name'] ?? ''}',
                style: _txt(13.5, weight: FontWeight.w600)),
            if (_orderedBy(order).isNotEmpty)
              Text('Ordered by ${_orderedBy(order)}',
                  style: _txt(13, weight: FontWeight.w700, color: _brandDark)),
            // What they ordered, without opening it.
            if ('${order['item_names'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text('${order['item_names']}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _txt(13, color: _inkSoft)),
            ],
            const SizedBox(height: 4),
            // The marks go to a second line when there is no room.
            Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text(
                    [
                      '${_qtyText(items)} ${items == 1 ? 'item' : 'items'}',
                      _when(order['created_at']?.toString()),
                      if (order['fulfilment'] == 'delivery') 'delivery',
                    ].join(' · '),
                    style: _txt(12, color: _mid)),
              // Asked for a discount: the order still goes on; the manager answers.
              if (order['discount'] is Map) ...[
                switch ((order['discount'] as Map)['status']) {
                  'pending' => const _Chip('Discount asked', bg: _amberPale, fg: _amber),
                  'approved' => _Chip('${_shortUgx(_int((order['discount'] as Map)['given']))} off', bg: _greenPale, fg: _green),
                  _ => const _Chip('No discount', bg: _tile, fg: _mid),
                },
              ],
              if (order['credit_approval'] is Map &&
                  (order['credit_approval'] as Map)['status'] != 'approved') ...[
                (order['credit_approval'] as Map)['status'] == 'pending'
                    ? const _Chip('Waiting for the owner', bg: _bluePale, fg: _blue)
                    : const _Chip('Credit refused', bg: _emberPale, fg: _ember),
              ],
              // Late or over the limit: still here, Accounts fills it in.
              if (_seesMoney && _int(order['credit_pay_first']) > 0)
                _Chip('${_shortUgx(_int(order['credit_pay_first']))} late',
                    bg: _emberPale, fg: _ember)
              else if (_seesMoney && _int(order['credit_over']) > 0)
                const _Chip('Above limit', bg: _emberPale, fg: _ember),
              if (action == null)
                // Coloured by what the status means: cancelled in red,
                // waiting for money in amber, done in green.
                _Chip('${order['status_label'] ?? ''}',
                    bg: _statusColours('${order['status']}').$1,
                    fg: _statusColours('${order['status']}').$2),
            ]),
            // Says what to do, so nobody has to guess the card opens.
            if (action != null) ...[
              const SizedBox(height: 10),
              Container(
                height: 42,
                decoration: BoxDecoration(
                  color: _lime,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(
                      switch (action) {
                        'pay' => Icons.payments_rounded,
                        'verify' => Icons.fact_check_rounded,
                        'release' => Icons.outbox_rounded,
                        _ => Icons.open_in_new_rounded,
                      },
                      size: 20,
                      color: _onLime),
                  const SizedBox(width: 8),
                  Text(
                      switch (action) {
                        'pay' => 'Show Order',
                        'verify' => 'Check Payment',
                        'release' => 'Give Out',
                        _ => 'Open',
                      },
                      style: _txt(15, weight: FontWeight.w800, color: _onLime)),
                ]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Asks for the right number when one was typed wrong. Null: no change.
Future<String?> _askNumber(BuildContext context,
    {required String title,
    required String note,
    required String hint,
    required String old,
    required int min}) async {
  final box = TextEditingController(text: old);
  final to = await showDialog<String>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => AlertDialog(
        scrollable: true,
        elevation: 0,
        backgroundColor: _white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(title, style: _title(18)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(note, style: _txt(13, color: _mid)),
            const SizedBox(height: 10),
            _Field(
              controller: box,
              hint: hint,
              capitalisation: TextCapitalization.characters,
              autofocus: true,
              onChanged: (_) => set(() {}),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => _Shut(c).pop(),
              child: Text('Back',
                  style: _txt(14, weight: FontWeight.w700, color: _mid))),
          TextButton(
              onPressed: box.text.trim().length < min || box.text.trim() == old
                  ? null
                  : () => _Shut(c).pop(box.text.trim()),
              child: Text('Save',
                  style: _txt(14, weight: FontWeight.w800, color: _green))),
        ],
      ),
    ),
  );
  _later(box);
  return to;
}

/// One order in full, and the one thing this desk does to it.
class _OrderSheet extends StatefulWidget {
  const _OrderSheet({required this.order, this.action});
  final Map<String, dynamic> order;
  final String? action;

  @override
  State<_OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends State<_OrderSheet> {
  final _text = TextEditingController();
  Map<String, dynamic>? _full;
  String _how = 'cash';
  bool _busy = false;
  bool _rejecting = false;
  String? _error;
  final Set<int> _picked = {};

  // On loan: the customer's account, and what is paid now.
  Map<String, dynamic>? _loan;
  final _part = TextEditingController();
  final _partRef = TextEditingController();
  String _partHow = 'cash';

  // The invoice number from Venus: without it, no approval.
  final _ecn = TextEditingController();
  bool get _ecnOk => _ecn.text.trim().length >= 3;

  Widget _ecnField() => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Invoice number from Venus',
              style: _txt(13, weight: FontWeight.w800, color: _ink)),
          const SizedBox(height: 6),
          _Field(
            controller: _ecn,
            hint: 'Type the invoice number',
            capitalisation: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
          ),
          if (!_ecnOk) ...[
            const SizedBox(height: 4),
            Text('Needed. You cannot finish the order without it.',
                style: _txt(12, color: _amber, weight: FontWeight.w600)),
          ],
        ]),
      );

  int get _id => _int(widget.order['id']);

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _text.dispose();
    _part.dispose();
    _partRef.dispose();
    _ecn.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/orders/$_id');
      if (!mounted) return;
      setState(() {
        _full = (r['order'] as Map).cast<String, dynamic>();
        _error = null;
      });
      final cid = _int(_full?['customer_id']);
      if (widget.action == 'pay' && cid > 0) {
        try {
          final c = await _apiGet('/api/credit/$cid');
          final a = (c['account'] as Map?)?.cast<String, dynamic>();
          if (mounted && a != null && a['status'] != 'none') {
            setState(() {
              _loan = a;
              if (_full?['wants_credit'] == true) _how = 'credit';
            });
          }
        } on _ApiError {/* no loan: cash, MoMo or card only */}
      }
    } on _ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _send(String path, Map<String, dynamic> body) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = _Shut(context);
    try {
      await _apiPost(path, body);
      HapticFeedback.mediumImpact();
      navigator.pop(true);
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  List<Map<String, dynamic>> get _items =>
      ((_full?['items'] as List?) ?? const [])
          .map((x) => (x as Map).cast<String, dynamic>())
          .toList();

  bool get _notApproved => const ['pending_payment', 'rejected']
      .contains('${(_full ?? widget.order)['status']}');

  /// Cancel, in every place an order opens. Accounts: until it is approved.
  /// The manager: until the goods start to leave.
  List<Widget> _cancelPart() {
    final o = _full;
    final role = _Session().role;
    final boss = role == 'manager';
    if (o == null || !(boss || role == 'accounts' || role == 'cashier')) return const [];
    if (const ['released', 'cancelled', 'refunded'].contains('${o['status']}')) return const [];
    String? no;
    if (_items.any((i) => _num(i['qty_released']) > 0)) {
      no = 'Some goods are given out. This order cannot be cancelled.';
    } else if (!boss && !_notApproved) {
      no = 'Already approved. Only the manager can cancel it.';
    }
    return [
      const SizedBox(height: 10),
      if (no == null)
        _cancelButton()
      else
        Text(no,
            textAlign: TextAlign.center,
            style: _txt(13, weight: FontWeight.w600, color: _mid)),
    ];
  }

  /// The customer is told why.
  Widget _cancelButton() => _Pressable(
        scale: 0.98,
        onTap: _busy ? null : _cancelOrder,
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _emberPale,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text('Cancel order',
              style: _txt(14.5, weight: FontWeight.w800, color: _ember)),
        ),
      );

  /// The invoice number was typed wrong: put the right one. Money and
  /// goods stay as they are; History keeps the old number.
  Future<void> _fixEcn() async {
    final to = await _askNumber(context,
        title: 'Correct the invoice number',
        note: 'Type the right invoice number. The manager sees the change.',
        hint: 'Invoice number from Venus',
        old: '${_full?['ecn'] ?? ''}',
        min: 3);
    if (to == null || !mounted) return;
    try {
      final r = await _apiPost('/api/cashier/orders/$_id/ecn', {'ecn': to});
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      setState(() => _full = (r['order'] as Map).cast<String, dynamic>());
      _toast(context, 'Invoice number corrected.');
    } on _ApiError catch (e) {
      if (!mounted) return;
      _toast(
          context,
          e.code == 'rest_no_route'
              ? 'The website needs its new update first.'
              : e.message,
          bad: true);
    }
  }

  Future<void> _cancelOrder() async {
    final why = TextEditingController();
    // Approved already: the money or the credit goes back too.
    final approved = !_notApproved;
    final least = approved ? 5 : 3;
    final reason = await showDialog<String>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          scrollable: true,
          elevation: 0,
          backgroundColor: _white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text('Cancel this order?',
              style: _title(18, weight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(approved
                      ? 'This order is approved. Money paid must go back to the customer. Credit is taken off.'
                      : 'The customer is told why.',
                  style: _txt(13, color: _mid)),
              const SizedBox(height: 10),
              _Field(
                controller: why,
                hint: 'Why? The customer reads this.',
                maxLines: 2,
                autofocus: true,
                onChanged: (_) => set(() {}),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => _Shut(c).pop(),
                child: Text('Back',
                    style: _txt(14, weight: FontWeight.w700, color: _mid))),
            TextButton(
                onPressed: why.text.trim().length < least
                    ? null
                    : () => _Shut(c).pop(why.text.trim()),
                child: Text('Cancel order',
                    style: _txt(14,
                        weight: FontWeight.w800,
                        color: why.text.trim().length < least ? _light : _ember))),
          ],
        ),
      ),
    );
    Future.delayed(const Duration(milliseconds: 400), why.dispose);
    if (reason == null || !mounted) return;
    await _send('/api/orders/$_id/cancel', {'reason': reason});
  }

  /// "Change quantity": stands out when paying failed
  /// because the shelf is short.
  Widget _changeQtyButton() {
    if (_full == null || _items.isEmpty) return const SizedBox.shrink();
    final short = (_error ?? '').startsWith('Not enough');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _Pressable(
        scale: 0.98,
        onTap: _busy ? null : _changeQty,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: short ? _amberPale : _tile,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: short ? _amber : _hairline),
          ),
          child: Row(children: [
            Icon(Icons.edit_note_rounded, size: 22, color: short ? _amber : _inkSoft),
            const SizedBox(width: 10),
            Expanded(
              child: Text(short ? 'Not enough stock. Change quantity' : 'Change quantity',
                  style: _txt(14, weight: FontWeight.w800, color: short ? _amber : _ink)),
            ),
            Icon(Icons.chevron_right_rounded, size: 22, color: short ? _amber : _light),
          ]),
        ),
      ),
    );
  }

  /// Accounts gives less of an item (0 takes it off), or more when the
  /// customer wants more, before taking the money. Never more than the
  /// shop has. The customer gets an SMS with the new price.
  Future<void> _changeQty() async {
    final was = {for (final i in _items) _int(i['id']): _num(i['quantity'])};
    final now = Map<int, double>.of(was);
    // As high as the stock goes. A shop not updated yet does not say how
    // many are free: there only a half goes up, to the next whole one.
    double top(Map<String, dynamic> i) {
      final had = was[_int(i['id'])] ?? 0;
      final free = i['stock_free'];
      final most = free == null
          ? ((had * 100).round() / 100).ceilToDouble()
          : _num(free);
      return most > had ? most : had;
    }

    final boxes = {
      for (final e in was.entries)
        e.key: TextEditingController(text: _qtyText(e.value)),
    };
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => _Sheet(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Change quantity', style: _title(20)),
                const SizedBox(height: 4),
                Text('Give more or less. 0 takes the item off. The customer gets an SMS.',
                    style: _txt(13, color: _mid, height: 1.4)),
                const SizedBox(height: 12),
                for (final i in _items)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${i['product_name']}',
                              style: _txt(14, weight: FontWeight.w700, color: _ink)),
                          Text(
                              'Ordered ${_qtyText(was[_int(i['id'])] ?? 0)}'
                              '${i['stock_free'] == null ? '' : ' · ${_qtyText(_num(i['stock_free']))} in stock'}',
                              style: _txt(13, color: _mid)),
                        ]),
                      ),
                      const SizedBox(width: 8),
                      _Pressable(
                        scale: 0.85,
                        onTap: () => set(() {
                          final id = _int(i['id']);
                          now[id] = ((now[id] ?? 0) - _step(i)).clamp(0.0, top(i));
                          boxes[id]!.text = _qtyText(now[id]!);
                        }),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(Icons.remove_circle_outline_rounded, size: 32, color: _mid),
                        ),
                      ),
                      // Tap the number to type it: quicker than many taps.
                      SizedBox(
                        width: 62,
                        child: TextField(
                          controller: boxes[_int(i['id'])],
                          textAlign: TextAlign.center,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
                          cursorColor: _brand,
                          style: _title(18, weight: FontWeight.w800),
                          decoration: InputDecoration(
                            isDense: true,
                            filled: true,
                            fillColor: _white,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: Color(0xFFC9D3CB), width: 1.5),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(color: _lime, width: 2),
                            ),
                          ),
                          onTap: () {
                            final box = boxes[_int(i['id'])]!;
                            box.selection = TextSelection(baseOffset: 0, extentOffset: box.text.length);
                          },
                          onChanged: (t) => set(() {
                            final id = _int(i['id']);
                            final said = double.tryParse(t);
                            // An empty box is not 0: it changes nothing yet.
                            if (said == null) {
                              now[id] = was[id] ?? 0;
                              return;
                            }
                            now[id] = said.clamp(0.0, top(i));
                            if (said > top(i)) {
                              final most = _qtyText(top(i));
                              boxes[id]!.value = TextEditingValue(
                                  text: most,
                                  selection: TextSelection.collapsed(offset: most.length));
                            }
                          }),
                        ),
                      ),
                      Builder(builder: (_) {
                        final id = _int(i['id']);
                        final full = (now[id] ?? 0) >= top(i);
                        // Pale when it cannot go higher.
                        return _Pressable(
                          scale: 0.85,
                          onTap: full
                              ? null
                              : () => set(() {
                                    now[id] = ((now[id] ?? 0) + _step(i)).clamp(0.0, top(i));
                                    boxes[id]!.text = _qtyText(now[id]!);
                                  }),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(Icons.add_circle_outline_rounded,
                                size: 32, color: full ? _hairline : _brand),
                          ),
                        );
                      }),
                    ]),
                  ),
                const SizedBox(height: 12),
                _BigButton(
                  'Save',
                  now.entries.any((e) => (e.value - (was[e.key] ?? 0)).abs() > 0.001) &&
                          now.values.any((v) => v > 0)
                      ? () => _Shut(c).pop(true)
                      : null,
                  tint: _lime,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    Future.delayed(const Duration(milliseconds: 400), () {
      for (final b in boxes.values) {
        b.dispose();
      }
    });
    if (ok != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _apiPost('/api/cashier/orders/$_id/quantities', {
        'lines': [
          for (final e in now.entries)
            if ((e.value - (was[e.key] ?? 0)).abs() > 0.001) {'id': e.key, 'quantity': e.value},
        ],
      });
      HapticFeedback.mediumImpact();
      if (mounted) _toast(context, 'Changed. The customer got an SMS.');
    } on _ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    await _load();
  }

  List<Widget> _actions() {
    final again = (_) => setState(() {});
    switch (widget.action) {
      case 'release':
        final all = _full != null &&
            _items.isNotEmpty &&
            _items.every((i) => _picked.contains(_int(i['id'])));
        return [
          _Field(
            controller: _text,
            hint: 'Who is collecting? (optional)',
            capitalisation: TextCapitalization.words,
          ),
          const SizedBox(height: 12),
          _BigButton(
            all ? 'Give out the goods' : 'Tick every item first',
            all
                ? () => _send('/api/store/orders/$_id/release',
                    {'collectedBy': _text.text.trim()})
                : null,
            busy: _busy,
            tint: _lime,
          ),
        ];
      case 'pay':
        if (_how == 'credit' && _loan != null) return [_changeQtyButton(), ..._loanPay()];
        final needsRef = _how != 'cash';
        final ok = _full != null &&
            (!needsRef || _text.text.trim().length >= 4);
        return [
          _changeQtyButton(),
          Row(children: [
            for (final m in [
              'cash',
              'mobile_money',
              'card',
              if (_loan != null) 'credit',
            ]) ...[
              Expanded(
                child: _Pressable(
                  scale: 0.96,
                  onTap: () => setState(() => _how = m),
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _how == m ? _lime : _tile,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(m == 'mobile_money' ? 'MoMo' : _bMethod(m),
                        maxLines: 1,
                        style: _txt(12.5,
                            weight: FontWeight.w700,
                            color: _how == m ? _onLime : _inkSoft)),
                  ),
                ),
              ),
              if (m != (_loan != null ? 'credit' : 'card')) const SizedBox(width: 8),
            ],
          ]),
          if (needsRef) ...[
            const SizedBox(height: 10),
            _Field(
              controller: _text,
              hint: _how == 'mobile_money' ? 'Code in the SMS' : 'Slip number',
              capitalisation: TextCapitalization.characters,
              onChanged: again,
            ),
          ],
          _ecnField(),
          const SizedBox(height: 12),
          _BigButton(
            _ecnOk
                ? 'Approve ${_ugx(_int(widget.order['total']))}'
                : 'Type the invoice number first',
            ok && _ecnOk
                ? () => _send('/api/cashier/orders/$_id/payment', {
                      'method': _how,
                      'amountPaid': _int(_full!['total']),
                      'transactionRef': needsRef ? _text.text.trim() : null,
                      'ecn': _ecn.text.trim(),
                    })
                : null,
            busy: _busy,
          ),
        ];
      case 'verify':
        if (_rejecting) {
          return [
            _Field(
              controller: _text,
              hint: 'Why is it going back? Accounts reads this.',
              maxLines: 2,
              autofocus: true,
              onChanged: again,
            ),
            const SizedBox(height: 12),
            _BigButton(
              'Send back to Accounts',
              _text.text.trim().length >= 3
                  ? () => _send('/api/accounts/orders/$_id/verify',
                      {'approve': false, 'remarks': _text.text.trim()})
                  : null,
              busy: _busy,
              tint: _ember,
            ),
            TextButton(
              onPressed: () => setState(() => _rejecting = false),
              child: Text('Back', style: _txt(13.5, color: _mid)),
            ),
          ];
        }
        return [
          _BigButton(
            'Money is in, OK',
            _full == null
                ? null
                : () => _send('/api/accounts/orders/$_id/verify',
                    {'approve': true}),
            busy: _busy,
            tint: _lime,
          ),
          Center(
            child: TextButton(
              onPressed: _busy ? null : () => setState(() => _rejecting = true),
              child: Text('Something is wrong with it',
                  style: _txt(13.5, weight: FontWeight.w600, color: _ember)),
            ),
          ),
        ];
    }
    // The manager gives a discount on any order from today.
    final o = _full ?? widget.order;
    final now = DateTime.now();
    final today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final mayGive = _Session().role == 'manager' &&
        '${o['created_at'] ?? ''}'.startsWith(today) &&
        (o['discount'] is! Map || (o['discount'] as Map)['status'] != 'approved') &&
        !const ['cancelled', 'refunded'].contains('${o['status']}');
    if (mayGive) {
      return [
        if (_error != null) ...[
          Text(_error!, style: _txt(13, color: _ember)),
          const SizedBox(height: 8),
        ],
        _BigButton('Give a discount', _giveDiscount, busy: _busy, tint: _lime),
      ];
    }
    return const [];
  }

  Future<void> _giveDiscount() async {
    final amount = TextEditingController();
    final give = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          scrollable: true,
        elevation: 0,
          backgroundColor: _white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text('How much off?', style: _title(18)),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Order: ${_ugx(_int((_full ?? widget.order)['total']))}', style: _txt(13.5, color: _mid)),
            const SizedBox(height: 10),
            _Field(controller: amount, hint: 'UGX', keyboardType: TextInputType.number, autofocus: true, inputFormatters: [_MoneyFormatter()], onChanged: (_) => set(() {})),
          ]),
          actions: [
            TextButton(
                onPressed: () => _Shut(c).pop(),
                child: Text('Cancel', style: _txt(14, weight: FontWeight.w700, color: _mid))),
            TextButton(
                onPressed: _digits(amount) > 0 ? () => _Shut(c).pop(_digits(amount)) : null,
                child: Text('Give', style: _txt(14, weight: FontWeight.w800, color: _green))),
          ],
        ),
      ),
    );
    _later(amount);
    if (give == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await _apiPost('/api/manager/orders/$_id/discount', {'amount': give});
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      _toast(context, r['offLoan'] == true
          ? '${_ugx(give)} off. Taken off the credit.'
          : '${_ugx(give)} off. Now ${_ugx(_int((r['order'] as Map?)?['total']))}.');
      setState(() => _busy = false);
      await _load();
    } on _ApiError catch (e) {
      if (mounted) setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  /// Paying on loan: what they owe, what is paid now, and what is left
  /// on the loan. It can be finished late or above the limit; only an
  /// order the owner refused, or stopped credit, asks the owner.
  List<Widget> _loanPay() {
    final a = _loan!;
    final total = _int(_full?['total'] ?? widget.order['total']);
    final part = _int(_part.text.replaceAll(RegExp(r'[^0-9]'), '')).clamp(0, total);
    final onLoan = total - part;
    final owed = _int(a['owed']);
    final limit = _int(a['limit']);
    final after = owed + onLoan;
    final late = _int(a['overdue']);
    final blocked = a['status'] == 'hold'
        ? 'The credit is stopped for this customer.'
        : a['status'] == 'closed'
            ? 'This credit account is closed.'
            : late > 0
                ? '${_ugx(late)} is late. They must pay that first.'
                : after > limit
                    ? 'Then the credit is ${_ugx(after)}. The credit limit is ${_ugx(limit)}. Take more money now, or ask the manager.'
                    : null;
    final refOk = part == 0 || _partHow == 'cash' || _partRef.text.trim().length >= 3;
    // The owner's answer, if this loan was asked for already.
    final ap = (_full?['credit_approval'] as Map?)?.cast<String, dynamic>();
    // Accounts finishes it, also late or above the limit, from the app or
    // at the counter, unless the owner already refused it.
    final free = a['status'] == 'active' && ap?['status'] != 'rejected';
    final waiting = !free && ap?['status'] == 'pending';
    final boss = _Session().role == 'manager';
    Widget fig(String k, String v, Color c) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, style: _txt(11, color: _mid)),
            Text(v, maxLines: 1, style: _txt(13.5, weight: FontWeight.w800, color: c)),
          ]),
        );
    return [
      Row(children: [
        for (final m in const ['cash', 'mobile_money', 'bank', 'card', 'credit']) ...[
          Expanded(
            child: _Pressable(
              scale: 0.96,
              onTap: () => setState(() => _how = m),
              child: Container(
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _how == m ? _lime : _tile,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(m == 'mobile_money' ? 'MoMo' : _bMethod(m),
                    maxLines: 1,
                    style: _txt(12.5, weight: FontWeight.w700, color: _how == m ? _onLime : _inkSoft)),
              ),
            ),
          ),
          if (m != 'credit') const SizedBox(width: 8),
        ],
      ]),
      if (blocked != null && !waiting) ...[
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: _emberPale, borderRadius: BorderRadius.circular(14)),
          child: Text(
              free
                  ? '${late > 0 ? '${_ugx(late)} is late.' : 'Above limit by ${_ugx(after - limit)}.'} You can still finish it.'
                  : boss
                      ? blocked
                      : '$blocked The owner can still approve it.',
              style: _txt(12.5, weight: FontWeight.w600, color: _ember)),
        ),
      ],
      if (waiting) ...[
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: _bluePale, borderRadius: BorderRadius.circular(14)),
          child: Text('Waiting for the owner to approve this credit. The goods stay in the shop until then.',
              style: _txt(12.5, weight: FontWeight.w600, color: _blue)),
        ),
      ],
      if (ap?['status'] == 'rejected') ...[
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: _emberPale, borderRadius: BorderRadius.circular(14)),
          child: Text('The owner refused this credit${'${ap?['note'] ?? ''}'.isNotEmpty ? ': “${ap!['note']}”' : '.'} Take the money another way.',
              style: _txt(12.5, weight: FontWeight.w600, color: _ember)),
        ),
      ],
      if (!waiting) _ecnField(),
      const SizedBox(height: 12),
      _BigButton(
        waiting
            ? 'Waiting for the owner'
            : !boss && !free
                ? 'Ask the owner: ${_shortUgx(onLoan)} on credit'
                : part > 0
                    ? 'Take ${_shortUgx(part)}, ${_shortUgx(onLoan)} on credit'
                    : 'Put ${_shortUgx(total)} on credit',
        _full != null && !waiting && (blocked == null || !boss || free) && refOk && _ecnOk && ap?['status'] != 'rejected'
            ? () => _send('/api/cashier/orders/$_id/payment', {
                  'ecn': _ecn.text.trim(),
                  'method': 'credit',
                  'paidNow': part,
                  'paidMethod': _partHow,
                  'paidRef': _partHow == 'cash' ? '' : _partRef.text.trim(),
                })
            : null,
        busy: _busy,
      ),
    ];
  }

  String _act(String a) => switch (a) {
        'placed' => 'Order placed',
        'counter_sale' => 'Sale started at the counter',
        'payment_received' => 'Paid at Accounts',
        'verified' => 'Payment checked',
        'rejected' => 'Payment sent back',
        'part_released' => 'Part given out',
        'released' => 'Goods given out',
        'cancelled' => 'Cancelled',
        'looked_up' => 'Opened at the store',
        'ecn_changed' => 'Invoice number corrected',
        'quantity_changed' => 'Quantity changed',
        _ => a.replaceAll('_', ' '),
      };

  Widget _card(String title, List<Widget> children, {Widget? trailing}) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        decoration: BoxDecoration(
          color: _white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Text(title.toUpperCase(),
                  style: _txt(11, weight: FontWeight.w800, color: _light)),
              const Spacer(),
              if (trailing != null) trailing,
            ]),
            const SizedBox(height: 6),
            ...children,
          ],
        ),
      );

  Widget _kv(IconData icon, String k, Object? v, {VoidCallback? onTap, Color? color}) =>
      v == null || '$v'.isEmpty
          ? const SizedBox.shrink()
          : _Pressable(
              scale: onTap == null ? 1 : 0.98,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 16, color: _mid),
                    const SizedBox(width: 8),
                    SizedBox(
                        width: 92,
                        child: Text(k, style: _txt(12.5, color: _mid))),
                    Expanded(
                      child: Text('$v',
                          style: _txt(12.5,
                              weight: FontWeight.w600,
                              color: color ?? _ink)),
                    ),
                    if (onTap != null)
                      const Icon(Icons.call_rounded, size: 16, color: _brand),
                  ],
                ),
              ),
            );

  void _showProof(String url) => showDialog<void>(
        context: context,
        builder: (c) => Dialog(
          insetPadding: const EdgeInsets.all(16),
          backgroundColor: Colors.black,
          child: Stack(children: [
            InteractiveViewer(
              child: Image.network(url,
                  headers: _headers(), cacheWidth: 1600, fit: BoxFit.contain),
            ),
            Positioned(
              right: 6,
              top: 6,
              child: IconButton(
                onPressed: () => _Shut(c).pop(),
                icon: const Icon(Icons.close_rounded, color: _white),
              ),
            ),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final o = _full ?? widget.order;
    final payment = (_full?['payment'] as Map?)?.cast<String, dynamic>();
    final events = ((_full?['events'] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .where((e) => e['action'] != 'looked_up')
        .toList();
    final picking = widget.action == 'release';
    final status = '${o['status'] ?? ''}';
    final (sbg, sfg) = _statusColours(status);
    final phone = '${o['ordered_by_phone'] ?? ''}';
    final verified = _int(payment?['verified']);

    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 4, 16, MediaQuery.paddingOf(context).bottom + 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The order at a glance.
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: sbg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Text('${o['order_no']}',
                        style: _title(21, weight: FontWeight.w800)),
                    const Spacer(),
                    _Chip('${o['status_label'] ?? _statusLabel(status)}',
                        bg: _white, fg: sfg),
                  ]),
                  if (_seesMoney) ...[
                    const SizedBox(height: 6),
                    Text(_ugx(_int(o['total'])),
                        style: _title(24, weight: FontWeight.w800)),
                  ],
                  const SizedBox(height: 4),
                  Text(
                      [
                        _when(o['created_at']?.toString()),
                        '${_qtyText(_num(o['item_count']))} ${_num(o['item_count']) == 1 ? 'item' : 'items'}',
                        o['fulfilment'] == 'delivery' ? 'We deliver' : 'Collect',
                        if ('${o['source'] ?? ''}' == 'counter') 'At the counter'
                        else if ('${o['source'] ?? ''}'.isNotEmpty) 'On the app',
                      ].where((x) => x.isNotEmpty).join(' · '),
                      style: _txt(12, color: _inkSoft)),
                ],
              ),
            ),
            const SizedBox(height: 10),

            _card('Customer', [
              _kv(Icons.person_outline_rounded, 'Name',
                  o['company_name'] ?? o['ordered_by_name']),
              _kv(Icons.how_to_reg_rounded, 'Ordered by',
                  o['placed_by'] is Map ? (o['placed_by'] as Map)['name'] : null,
                  color: _brandDark),
              _kv(Icons.phone_iphone_rounded, 'Phone', phone,
                  onTap: phone.isEmpty ? null : () => launchURL('tel:$phone')),
              _kv(Icons.location_on_outlined, 'Deliver to', o['delivery_address']),
              if (o['collector'] is Map) ...[
                _kv(Icons.two_wheeler_rounded, 'Delivery man',
                    '${(o['collector'] as Map)['name']} · ${(o['collector'] as Map)['phone']}'),
                _kv(Icons.pin_rounded, 'Vehicle',
                    '${(o['collector'] as Map)['vehicle']} · ${(o['collector'] as Map)['plate']}',
                    color: _brandDark),
              ],
              _kv(Icons.sticky_note_2_outlined, 'Note', o['notes']),
              if ('${o['short_reason'] ?? ''}'.isNotEmpty)
                _kv(Icons.info_outline_rounded, 'Store did not have it all. Why',
                    o['short_reason'], color: _ember),
              if ('${o['cancel_reason'] ?? ''}'.isNotEmpty)
                _kv(Icons.block_rounded, 'Why cancelled', o['cancel_reason'],
                    color: _ember),
            ]),

            if (_full == null && _error == null)
              const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator(color: _lime)),
              ),

            if (_items.isNotEmpty)
              _card(
                picking ? 'Tick each item as it goes' : 'Items',
                [
                  // The store reads the order as a table: item, then how many.
                  if (!_seesMoney)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(children: [
                        if (picking) const SizedBox(width: 32),
                        Expanded(child: Text('ITEM', style: _txt(11.5, weight: FontWeight.w800, color: _mid))),
                        Text('QTY', style: _txt(11.5, weight: FontWeight.w800, color: _mid)),
                      ]),
                    ),
                  for (final i in _items)
                    _Pressable(
                      scale: picking ? 0.99 : 1,
                      onTap: picking
                          ? () => setState(() {
                                final id = _int(i['id']);
                                if (!_picked.remove(id)) _picked.add(id);
                              })
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(children: [
                          if (picking) ...[
                            Icon(
                                _picked.contains(_int(i['id']))
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                size: 22,
                                color: _picked.contains(_int(i['id']))
                                    ? _green
                                    : _light),
                            const SizedBox(width: 10),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${i['product_name']}',
                                    style: _txt(13.5,
                                        weight: FontWeight.w600, color: _ink)),
                                if (_seesMoney || _num(i['qty_released']) > 0)
                                  Text(
                                      [
                                        if (_seesMoney)
                                          '${_qtyText(_num(i['quantity']))} ${i['unit'] ?? ''} × ${_ugx(_int(i['unit_price']))}',
                                        if (_num(i['qty_released']) > 0)
                                          '${_qtyText(_num(i['qty_released']))} given out',
                                      ].join(' · '),
                                      style: _txt(11.5, color: _mid)),
                              ],
                            ),
                          ),
                          if (_seesMoney)
                            Text(_ugx(_int(i['line_total'])),
                                style: _txt(13, weight: FontWeight.w700, color: _ink))
                          else
                            Text('${_qtyText(_num(i['quantity']))} ${i['unit'] ?? ''}'.trim(),
                                style: _txt(15, weight: FontWeight.w800, color: _ink)),
                        ]),
                      ),
                    ),
                  if (_seesMoney) ...[
                  const Divider(height: 14, color: _hairline),
                  if (_int(o['delivery_fee']) > 0)
                    Row(children: [
                      Text('Delivery', style: _txt(12.5, color: _mid)),
                      const Spacer(),
                      Text(_ugx(_int(o['delivery_fee'])),
                          style: _txt(12.5, weight: FontWeight.w600)),
                    ]),
                  Row(children: [
                    Text('Total', style: _title(14)),
                    const Spacer(),
                    Text(_ugx(_int(o['total'])),
                        style: _title(15, weight: FontWeight.w800)),
                  ]),
                  ],
                ],
              ),

            if (payment != null)
              _card(
                'Payment',
                [
                  _kv(Icons.receipt_long_outlined, 'Receipt', payment['receipt_no']),
                  _kv(Icons.payments_outlined, 'Paid by', _method(payment['method'])),
                  _kv(Icons.tag_rounded, 'Transaction ID', payment['transaction_ref']),
                  // Typed wrong? Corrected here, after the order is approved.
                  if (!const ['pending_payment', 'rejected'].contains(status))
                    Row(children: [
                      Expanded(
                        child: _kv(Icons.numbers_rounded, 'Invoice number',
                            '${o['ecn'] ?? ''}'.isEmpty ? 'None' : o['ecn']),
                      ),
                      _Pressable(
                        scale: 0.95,
                        onTap: _fixEcn,
                        child: const _Chip('Correct', bg: _brandPale, fg: _brandDark),
                      ),
                    ]),
                  _kv(Icons.account_balance_wallet_outlined, 'Amount',
                      _ugx(_int(payment['amount_paid']))),
                  _kv(Icons.person_outline_rounded, 'Taken by', payment['cashier_name']),
                  _kv(Icons.schedule_rounded, 'Paid at',
                      _when(payment['created_at']?.toString())),
                  if (verified != 0)
                    _kv(Icons.fact_check_outlined, 'Checked by',
                        payment['verifier_name']),
                  if ('${payment['verify_remarks'] ?? ''}'.isNotEmpty)
                    _kv(Icons.comment_outlined, 'Remark', payment['verify_remarks']),
                  if (payment['has_proof'] == true) ...[
                    const SizedBox(height: 8),
                    _Pressable(
                      scale: 0.98,
                      onTap: () => _showProof(
                          '$_apiBase/api/payments/${payment['id']}/proof'),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Stack(children: [
                          SizedBox(
                            height: 150,
                            width: double.infinity,
                            child: Image.network(
                              '$_apiBase/api/payments/${payment['id']}/proof',
                              headers: _headers(),
                              cacheWidth: 1100,
                              fit: BoxFit.cover,
                              alignment: Alignment.topCenter,
                              errorBuilder: (_, __, ___) => Center(
                                child: Text(
                                    'The payment screenshot could not be shown.',
                                    style: _txt(12.5, color: _mid)),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 8,
                            bottom: 8,
                            child: _Chip('Tap to see it all',
                                bg: _white.withOpacity(0.92), fg: _ink),
                          ),
                        ]),
                      ),
                    ),
                  ],
                ],
                trailing: _Chip(
                  verified == 1
                      ? 'Checked'
                      : verified == -1
                          ? 'Sent back'
                          : 'Not checked yet',
                  bg: verified == 1
                      ? _greenPale
                      : verified == -1
                          ? _emberPale
                          : _amberPale,
                  fg: verified == 1
                      ? _green
                      : verified == -1
                          ? _ember
                          : _amber,
                ),
              ),

            if (events.isNotEmpty)
              _card('History', [
                for (var n = 0; n < events.length; n++)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(children: [
                        Container(
                          width: 10,
                          height: 10,
                          margin: const EdgeInsets.only(top: 3),
                          decoration: BoxDecoration(
                            color: n == events.length - 1 ? _lime : _hairline,
                            shape: BoxShape.circle,
                          ),
                        ),
                        if (n < events.length - 1)
                          Container(width: 2, height: 30, color: _hairline),
                      ]),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_act('${events[n]['action']}'),
                                  style: _txt(12.5,
                                      weight: FontWeight.w700, color: _ink)),
                              Text(
                                  [
                                    _when(events[n]['created_at']?.toString()),
                                    if ('${events[n]['handler_name'] ?? ''}'.isNotEmpty)
                                      '${events[n]['handler_name']}',
                                  ].join(' · '),
                                  style: _txt(11.5, color: _mid)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
              ]),

            if (_error != null) ...[
              Text(_error!, style: _txt(13, color: _ember, height: 1.4)),
              if (_full == null)
                TextButton(
                    onPressed: _load,
                    child: Text('Try again',
                        style: _txt(13.5, color: _brandDark))),
            ],
            const SizedBox(height: 6),
            ..._actions(),
            ..._cancelPart(),
          ],
        ),
      ),
    );
  }
}

/// A request for money or for stock: raised at a desk, decided by the
/// manager, paid out by Accounts.
class _RequestCard extends StatefulWidget {
  const _RequestCard(this.request, {required this.desk, required this.done});
  final Map<String, dynamic> request;
  final String desk;
  final Future<void> Function() done;

  @override
  State<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<_RequestCard> {
  bool _busy = false;

  Future<void> _send(String step, Map<String, dynamic> body) async {
    setState(() => _busy = true);
    try {
      await _apiPost('/api/expenses/${_int(widget.request['id'])}/$step', body);
      await widget.done();
    } on _ApiError catch (e) {
      if (mounted) _toast(context, e.message, bad: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pay() async {
    final body = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
    elevation: 0,
      builder: (_) => _PaySheet(widget.request),
    );
    if (body != null) await _send('pay', body);
  }

  Future<void> _decline() async {
    final why = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
    elevation: 0,
      builder: (_) => const _ReasonSheet(),
    );
    if (why != null) await _send('decide', {'approve': false, 'note': why});
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.request;
    final status = '${e['status']}';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: _cardBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(
                child: Text('${e['details']}',
                    style: _txt(14.5, weight: FontWeight.w700))),
            const SizedBox(width: 10),
            Text(_ugx(_int(e['amount'])), style: _title(15)),
          ]),
          const SizedBox(height: 4),
          Text(
              '${e['ref']} · ${e['kind_label']} · ${e['raised_by'] ?? ''} · '
              '${_when(e['created_at']?.toString())}',
              style: _txt(12, color: _mid)),
          if (_paymentLine(e).isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(_paymentLine(e),
                style: _txt(12.5, weight: FontWeight.w600, color: _inkSoft)),
          ],
          if ('${e['decision_note'] ?? ''}'.isNotEmpty)
            Text('“${e['decision_note']}”', style: _txt(12, color: _mid)),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: _Chip('${e['status_label']}',
                bg: status == 'declined'
                    ? _emberPale
                    : status == 'paid'
                        ? _greenPale
                        : _amberPale,
                fg: status == 'declined'
                    ? _ember
                    : status == 'paid'
                        ? _green
                        : _amber),
          ),
          if (widget.desk == 'manager' && status == 'raised') ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                  child: _BigButton('Decline', _decline,
                      busy: _busy, tint: _ember, soft: true)),
              const SizedBox(width: 10),
              Expanded(
                  child: _BigButton(
                      'Approve', () => _send('decide', {'approve': true}),
                      busy: _busy, tint: _lime)),
            ]),
          ],
          if (widget.desk == 'cashier' && status == 'approved') ...[
            const SizedBox(height: 12),
            _BigButton('Pay out', _pay, busy: _busy),
          ],
        ],
      ),
    );
  }
}

/// "MTN Mobile Money to Kayizzi Badru, 0772 123 456, ID 1234"
String _paymentLine(Map<String, dynamic> e) {
  final how = _method(e['method']);
  final who = '${e['payee'] ?? ''}';
  return [
    if (how.isNotEmpty && who.isNotEmpty)
      '$how to $who'
    else if (how.isNotEmpty || who.isNotEmpty)
      how.isNotEmpty ? how : 'To $who',
    if ('${e['pay_number'] ?? ''}'.isNotEmpty) '${e['pay_number']}',
    if ('${e['pay_ref'] ?? ''}'.isNotEmpty) 'Code ${e['pay_ref']}',
  ].join(', ');
}

/// What the form holds about a payment, shared by adding and paying out.
class _Payment {
  String method = 'cash';
  final payee = TextEditingController();
  final number = TextEditingController();
  final ref = TextEditingController();

  bool get hasNumber =>
      const ['mtn_momo', 'airtel_money', 'bank'].contains(method);
  bool get hasRef => method != 'cash';
  bool get proofMissing => hasRef && ref.text.trim().length < 3;

  /// Only what the chosen method has: a number typed before switching to
  /// cash is not sent.
  Map<String, dynamic> get body => {
        'method': method,
        'payee': payee.text.trim(),
        'payNumber': hasNumber ? number.text.trim() : '',
        'payRef': hasRef ? ref.text.trim() : '',
      };

  void dispose() {
    payee.dispose();
    number.dispose();
    ref.dispose();
  }
}

class _PaymentFields extends StatelessWidget {
  const _PaymentFields(this.p, {required this.paid, required this.changed});
  final _Payment p;

  /// Money has gone, so the proof is asked for as well.
  final bool paid;
  final VoidCallback changed;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Payment method',
              style: _txt(13, weight: FontWeight.w600, color: _inkSoft)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final m in const [
              'cash',
              'mtn_momo',
              'airtel_money',
              'bank',
              'cheque',
              'card',
            ])
              _Pressable(
                scale: 0.96,
                onTap: () {
                  p.method = m;
                  changed();
                },
                child: Container(
                  constraints: const BoxConstraints(minHeight: 40),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: p.method == m ? _lime : _tile,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: p.method == m ? _lime : _hairline),
                  ),
                  child: Text(_method(m),
                      style: _txt(13,
                          weight: FontWeight.w600,
                          color: p.method == m ? _onLime : _inkSoft)),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          _Field(
            controller: p.payee,
            hint: 'Who is being paid? Their name',
            capitalisation: TextCapitalization.words,
            onChanged: (_) => changed(),
          ),
          if (p.hasNumber) ...[
            const SizedBox(height: 10),
            _Field(
              key: ValueKey('number ${p.method}'),
              controller: p.number,
              hint: p.method == 'bank'
                  ? 'Bank and account number'
                  : 'Their ${_method(p.method)} number',
              keyboardType: p.method == 'bank'
                  ? TextInputType.text
                  : TextInputType.phone,
              onChanged: (_) => changed(),
            ),
          ],
          if (paid && p.hasRef) ...[
            const SizedBox(height: 10),
            _Field(
              controller: p.ref,
              hint: p.method == 'cheque' ? 'Cheque number' : 'Transaction ID',
              capitalisation: TextCapitalization.characters,
              onChanged: (_) => changed(),
            ),
          ],
        ],
      );
}

/// Paying out an approved expense. Pops what to send.
class _PaySheet extends StatefulWidget {
  const _PaySheet(this.request);
  final Map<String, dynamic> request;

  @override
  State<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends State<_PaySheet> {
  final _p = _Payment();

  @override
  void initState() {
    super.initState();
    final e = widget.request;
    final m = '${e['method'] ?? ''}';
    if (const ['mtn_momo', 'airtel_money', 'bank', 'cheque', 'card']
        .contains(m)) {
      _p.method = m;
    }
    _p.payee.text = '${e['payee'] ?? ''}';
    _p.number.text = '${e['pay_number'] ?? ''}';
  }

  @override
  void dispose() {
    _p.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Sheet(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Pay out ${widget.request['ref']}', style: _title(20)),
              const SizedBox(height: 4),
              Text('${widget.request['details']}',
                  style: _txt(13.5, color: _mid)),
              const SizedBox(height: 16),
              _PaymentFields(_p, paid: true, changed: () => setState(() {})),
              const SizedBox(height: 16),
              _BigButton(
                'Pay ${_ugx(_int(widget.request['amount']))}',
                _p.proofMissing
                    ? null
                    : () => _Shut(context).pop(_p.body),
                tint: _lime,
              ),
            ],
          ),
        ),
      );
}

class _ReasonSheet extends StatefulWidget {
  const _ReasonSheet();

  @override
  State<_ReasonSheet> createState() => _ReasonSheetState();
}

class _ReasonSheetState extends State<_ReasonSheet> {
  final _why = TextEditingController();

  @override
  void dispose() {
    _why.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Sheet(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Why do you say no?', style: _title(20)),
              const SizedBox(height: 12),
              _Field(
                controller: _why,
                hint: 'Whoever asked will read this',
                autofocus: true,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 14),
              _BigButton(
                'Decline',
                _why.text.trim().length >= 3
                    ? () => _Shut(context).pop(_why.text.trim())
                    : null,
                tint: _ember,
              ),
            ],
          ),
        ),
      );
}

class _RequestSheet extends StatefulWidget {
  const _RequestSheet();

  @override
  State<_RequestSheet> createState() => _RequestSheetState();
}

class _RequestSheetState extends State<_RequestSheet> {
  final _details = TextEditingController();
  final _amount = TextEditingController();
  late String _kind = _Session().role == 'store' ? 'stock_use' : 'expense';
  // The manager is the approval, so theirs is recorded as it is saved.
  final bool _boss = _Session().role == 'manager';
  bool _paid = true;
  final _p = _Payment();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _p.dispose();
    _details.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = _Shut(context);
    try {
      await _apiPost('/api/expenses', {
        'kind': _kind,
        'details': _details.text.trim(),
        'amount': _int(_amount.text.replaceAll(RegExp(r'[^0-9]'), '')),
        ..._p.body,
        if (_boss) 'settle': _paid ? 'paid' : 'approve',
      });
      navigator.pop(true);
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ok = _details.text.trim().length >= 3 &&
        _int(_amount.text.replaceAll(RegExp(r'[^0-9]'), '')) > 0 &&
        !(_boss && _paid && _p.proofMissing);
    return _Sheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Add expense', style: _title(20)),
            const SizedBox(height: 4),
            Text(
                _boss
                    ? 'It is approved as you save it.'
                    : 'The manager approves it before anything is paid.',
                style: _txt(13, color: _mid)),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (k, label) in const [
                ('expense', 'Shop expense'),
                ('stock_use', 'Items for the shop'),
                ('float', 'Till float'),
                ('advance', 'Advance'),
              ])
                _Pressable(
                  scale: 0.96,
                  onTap: () => setState(() => _kind = k),
                  child: _Chip(label,
                      bg: _kind == k ? _lime : _tile,
                      fg: _kind == k ? _onLime : _inkSoft),
                ),
            ]),
            const SizedBox(height: 12),
            _Field(
              controller: _details,
              hint: 'What is it for?',
              capitalisation: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            _Field(
              controller: _amount,
              hint: 'Amount in UGX',
              keyboardType: TextInputType.number,
              inputFormatters: [_MoneyFormatter()],
              onChanged: (_) => setState(() {}),
            ),
            if (_boss) ...[
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final (paid, label) in const [
                  (true, 'Already paid'),
                  (false, 'Accounts pays'),
                ])
                  _Pressable(
                    scale: 0.96,
                    onTap: () => setState(() => _paid = paid),
                    child: _Chip(label,
                        bg: _paid == paid ? _lime : _tile,
                        fg: _paid == paid ? _onLime : _inkSoft),
                  ),
              ]),
            ],
            const SizedBox(height: 14),
            _PaymentFields(_p,
                paid: _boss && _paid, changed: () => setState(() {})),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: _txt(13, color: _ember)),
            ],
            const SizedBox(height: 14),
            _BigButton(_boss ? 'Add expense' : 'Send to the manager',
                ok ? _submit : null,
                busy: _busy),
          ],
        ),
      ),
    );
  }
}

/// The manager's stock: what is on the shelf, what it is worth, what
/// needs ordering, and a sheet to receive, count or write off.
class _StockTab extends StatefulWidget {
  const _StockTab({required this.onExpired});
  final Future<void> Function() onExpired;

  @override
  State<_StockTab> createState() => _StockTabState();
}

class _StockTabState extends State<_StockTab> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _picking = false;
  final Set<int> _sel = {};
  String _show = 'all';
  String _sort = 'name';
  String? _cat;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/manager/products');
      if (!mounted) return;
      setState(() {
        _data = r;
        _error = null;
      });
    } on _ApiError catch (e) {
      if (!mounted) return;
      if (e.unauthorised) {
        await widget.onExpired();
        return;
      }
      setState(() => _error = e.message);
    }
  }

  Future<void> _open(Widget sheet) async {
    final done = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
    elevation: 0,
      builder: (_) => sheet,
    );
    if (done != null) {
      await _load();
      if (mounted) _toast(context, done);
    }
  }

  List<String> get _suppliers => ((_data?['suppliers'] as List?) ?? const [])
      .map((x) => '$x')
      .toList();

  /// Which filter a product falls under.
  bool _in(Map<String, dynamic> p, String k) => switch (k) {
        'low' => '${p['state']}' == 'low' || '${p['state']}' == 'out',
        'out' => '${p['state']}' == 'out',
        'noprice' => _int(p['price']) <= 0,
        'nocost' => _int(p['cost']) <= 0,
        'selling' => _num(p['sold_30']) > 0,
        _ => true,
      };

  @override
  Widget build(BuildContext context) {
    final all = ((_data?['products'] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .toList();
    final q = _search.text.trim().toLowerCase();
    final cats = {
      for (final p in all)
        if ('${p['category_name'] ?? ''}'.isNotEmpty) '${p['category_name']}'
    }.toList()
      ..sort();
    final rows = all.where((p) {
      if (!_in(p, _show)) return false;
      if (_cat != null && '${p['category_name']}' != _cat) return false;
      if (q.isEmpty) return true;
      return '${p['name']} ${p['code']} ${p['category_name'] ?? ''} ${p['supplier'] ?? ''}'
          .toLowerCase()
          .contains(q);
    }).toList()
      ..sort((a, b) => switch (_sort) {
            'most' => _num(b['stock_available']).compareTo(_num(a['stock_available'])),
            'value' => _int(b['stock_value']).compareTo(_int(a['stock_value'])),
            'least' => _num(a['stock_available']).compareTo(_num(b['stock_available'])),
            'selling' => _num(b['sold_30']).compareTo(_num(a['sold_30'])),
            _ => '${a['name']}'.toLowerCase().compareTo('${b['name']}'.toLowerCase()),
          });
    final s = (_data?['summary'] as Map?)?.cast<String, dynamic>();
    final count = {
      for (final k in ['all', 'low', 'out', 'noprice', 'nocost', 'selling'])
        k: all.where((p) => _in(p, k)).length,
    };
    final shownValue = rows.fold<int>(0, (n, p) => n + _int(p['stock_value']));

    Widget mini(String label, String value) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: _txt(11, color: _onLime.withOpacity(0.78))),
              const SizedBox(height: 2),
              Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _title(14.5, weight: FontWeight.w800, color: _onLime)),
            ],
          ),
        );

    return Column(
      children: [
        _Header(
          title: 'Stock',
          subtitle: '${_deskName(_Session().role)} · ${_Session().fullName}',
          trailing: _Pressable(
            scale: 0.9,
            onTap: () => _open(_ProductSheet(suppliers: _suppliers)),
            child: Container(
              width: 38,
              height: 38,
              decoration: _liquid(circle: true, onDark: true),
              child: const Icon(Icons.add_rounded, size: 21, color: _onLime),
            ),
          ),
        ),
        Expanded(
          child: _data == null && _error != null
              ? _Empty(
                  icon: Icons.cloud_off_rounded,
                  tone: _ember,
                  title: 'This could not be loaded',
                  line: _error!,
                  action: 'Try again',
                  onAction: _load,
                )
              : _data == null
                  ? const Center(
                      child: CircularProgressIndicator(color: _lime))
                  : RefreshIndicator(
                      color: _lime,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics()),
                        padding: const EdgeInsets.fromLTRB(12, 14, 12, 20),
                        children: [
                          Row(children: [
                            Text('Stock',
                                style: _title(20, weight: FontWeight.w800)),
                            const Spacer(),
                            if (!_picking && rows.isNotEmpty) ...[
                              _selectButton(() => setState(() => _picking = true)),
                              const SizedBox(width: 8),
                            ],
                            Text('${all.length} items',
                                style: _txt(12.5, color: _mid)),
                          ]),
                          const SizedBox(height: 10),

                          // The money in the shop.
                          Container(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                            decoration: BoxDecoration(
                              color: _lime,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Stock value at buy price',
                                    style: _txt(12,
                                        weight: FontWeight.w600,
                                        color: _onLime.withOpacity(0.78))),
                                const SizedBox(height: 2),
                                Text(_ugx(_int(s?['stockValue'])),
                                    style: _title(24,
                                        weight: FontWeight.w800,
                                        color: _onLime)),
                                const SizedBox(height: 12),
                                Container(
                                  height: 1,
                                  color: _white.withOpacity(0.55),
                                ),
                                const SizedBox(height: 10),
                                Row(children: [
                                  mini('Sells for',
                                      _shortUgx(_int(s?['retailValue']))),
                                  mini('Profit on shelf',
                                      _shortUgx(_int(s?['profitInStock']))),
                                  mini('Buy again', '${count['low']}'),
                                ]),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),

                          // See what sells, what sits, and what to buy.
                          _Pressable(
                            scale: 0.98,
                            onTap: () => showModalBottomSheet<void>(
                              context: context,
                              isScrollControlled: true,
                              useSafeArea: true,
                              backgroundColor: Colors.transparent,
                              elevation: 0,
                              builder: (_) => _StockInsights(all),
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 13),
                              decoration: BoxDecoration(
                                color: _lime,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Row(children: [
                                const Icon(Icons.insights_rounded,
                                    size: 20, color: _onLime),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text('See what sells and what to buy',
                                      style: _txt(14,
                                          weight: FontWeight.w800,
                                          color: _onLime)),
                                ),
                                Icon(Icons.chevron_right_rounded,
                                    size: 22, color: _onLime.withOpacity(0.78)),
                              ]),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Search and sort.
                          Row(children: [
                            Expanded(
                              child: _Field(
                                controller: _search,
                                hint: 'Search name, code, supplier',
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: 8),
                            PopupMenuButton<String>(
                              elevation: 0,
                              initialValue: _sort,
                              onSelected: (v) => setState(() => _sort = v),
                              color: _white,
                              itemBuilder: (_) => [
                                for (final (k, label) in const [
                                  ('name', 'A to Z'),
                                  ('least', 'Least left first'),
                                  ('most', 'Most left first'),
                                  ('value', 'Most value first'),
                                  ('selling', 'Best selling first'),
                                ])
                                  PopupMenuItem(
                                    value: k,
                                    child: Text(label,
                                        style: _txt(13.5,
                                            weight: _sort == k
                                                ? FontWeight.w700
                                                : FontWeight.w400,
                                            color: _ink)),
                                  ),
                              ],
                              child: Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: _tile,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(Icons.sort_rounded,
                                    size: 20, color: _inkSoft),
                              ),
                            ),
                          ]),
                          const SizedBox(height: 10),

                          // Filters, each with its count.
                          SizedBox(
                            height: 34,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              children: [
                                for (final (k, label, tone) in [
                                  ('all', 'All', _lime),
                                  ('low', 'Buy again', _amber),
                                  ('out', 'Out', _ember),
                                  ('noprice', 'No price', _blue),
                                  ('nocost', 'No buy price', _blue),
                                  ('selling', 'Selling', _lime),
                                ])
                                  Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: _Pressable(
                                      scale: 0.95,
                                      onTap: () => setState(() => _show = k),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: _show == k ? tone : _white,
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          border: Border.all(
                                              color: _show == k
                                                  ? tone
                                                  : _hairline),
                                        ),
                                        child: Text('$label  ${count[k]}',
                                            style: _txt(12.5,
                                                weight: FontWeight.w700,
                                                color: _show == k
                                                    ? (tone == _lime
                                                        ? _onLime
                                                        : _white)
                                                    : _inkSoft)),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (cats.length > 1) ...[
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 30,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                children: [
                                  for (final c in [null, ...cats])
                                    Padding(
                                      padding: const EdgeInsets.only(right: 6),
                                      child: _Pressable(
                                        scale: 0.95,
                                        onTap: () => setState(() => _cat = c),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 11),
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                            color: _cat == c
                                                ? _brandPale
                                                : _tile,
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                                color: _cat == c
                                                    ? _lime
                                                    : _hairline),
                                          ),
                                          child: Text(c ?? 'Every category',
                                              style: _txt(12,
                                                  weight: FontWeight.w600,
                                                  color: _cat == c
                                                      ? _brandDark
                                                      : _mid)),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Text(
                              '${rows.length} shown · worth ${_ugx(shownValue)}',
                              style: _txt(12, color: _mid)),
                          const SizedBox(height: 8),
                          if (_error != null) ...[
                            Text('Not up to date: $_error',
                                style: _txt(12.5, color: _ember)),
                            const SizedBox(height: 10),
                          ],
                          if (rows.isEmpty)
                            const _Empty(
                              icon: Icons.inventory_2_outlined,
                              title: 'Nothing here',
                              line: 'Try another search or filter.',
                            ),
                          if (_picking)
                            Builder(builder: (context) {
                              final ids = rows.map((p) => _int(p['id'])).toList();
                              final allOn = ids.isNotEmpty && ids.every(_sel.contains);
                              return _pickBar(
                                chosen: _sel.length,
                                allOn: allOn,
                                onAll: () => setState(() => allOn ? _sel.clear() : _sel.addAll(ids)),
                                onDone: () => setState(() {
                                  _picking = false;
                                  _sel.clear();
                                }),
                                onDelete: _sel.isEmpty
                                    ? null
                                    : () async {
                                        final went = await _bulkDelete(
                                            context,
                                            '/api/manager/products/delete',
                                            _sel.toList(),
                                            'products',
                                            'They come off sale and out of the app. Past orders keep their name and price.');
                                        if (went && mounted) {
                                          setState(() {
                                            _sel.clear();
                                            _picking = false;
                                          });
                                          await _load();
                                        }
                                      },
                              );
                            }),
                          for (final (i, p) in rows.indexed)
                            _rise(
                                _picking
                                    ? _pickRow(
                                        child: _StockRow(p),
                                        on: _sel.contains(_int(p['id'])),
                                        can: true,
                                        onTap: () => setState(() {
                                          final id = _int(p['id']);
                                          if (!_sel.remove(id)) _sel.add(id);
                                        }))
                                    : _Pressable(
                                        scale: 0.98,
                                        onTap: () => _open(
                                            _MoveSheet(p, suppliers: _suppliers)),
                                        child: _StockRow(p),
                                      ),
                                i),
                        ],
                      ),
                    ),
        ),
      ],
    );
  }
}

/// Stock insights: what sells best, what is sitting on the shelf, and
/// what to buy again — worked out from the product list the shop already
/// loaded, so it needs nothing new from the server.
class _StockInsights extends StatelessWidget {
  const _StockInsights(this.products);
  final List<Map<String, dynamic>> products;

  @override
  Widget build(BuildContext context) {
    final best = [
      for (final p in products)
        if (_num(p['sold_30']) > 0) p
    ]..sort((a, b) => _num(b['sold_30']).compareTo(_num(a['sold_30'])));
    // On the shelf, worth something, but nothing sold in 30 days.
    final slow = [
      for (final p in products)
        if (_num(p['stock_available']) > 0 &&
            _int(p['stock_value']) > 0 &&
            _num(p['sold_30']) <= 0)
          p
    ]..sort((a, b) => _int(b['stock_value']).compareTo(_int(a['stock_value'])));
    final buy = [
      for (final p in products)
        if ('${p['state']}' == 'low' || '${p['state']}' == 'out') p
    ]..sort((a, b) => _num(a['stock_available']).compareTo(_num(b['stock_available'])));

    num _suggest(Map<String, dynamic> p) {
      final want = _num(p['reorder_qty']);
      if (want > 0) return want;
      final level = _num(p['reorder_level']);
      final have = _num(p['stock_available']);
      final gap = level * 2 - have;
      return gap > 0 ? gap : (level > 0 ? level : 1);
    }

    Widget section(String title, IconData icon, Color tone, Color pale,
            List<Widget> rows, String empty) =>
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const SizedBox(height: 16),
          Row(children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: pale, borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, size: 19, color: tone),
            ),
            const SizedBox(width: 10),
            Text(title, style: _title(17)),
          ]),
          const SizedBox(height: 8),
          if (rows.isEmpty)
            Text(empty, style: _txt(13, color: _mid))
          else
            ...rows,
        ]);

    Widget row(String name, String right, Color rightColor, {String? sub}) =>
        Container(
          margin: const EdgeInsets.only(bottom: 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: _cardBox(),
          child: Row(children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _txt(13.5, weight: FontWeight.w700, color: _ink)),
                  if (sub != null)
                    Text(sub, style: _txt(11.5, color: _mid)),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(right,
                style: _txt(13.5, weight: FontWeight.w800, color: rightColor)),
          ]),
        );

    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            18, 6, 18, MediaQuery.paddingOf(context).bottom + 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Stock insights', style: _title(22, weight: FontWeight.w800)),
            Text('From what has sold in the last 30 days.',
                style: _txt(13, color: _mid)),
            section(
              'Best sellers',
              Icons.local_fire_department_rounded,
              _ember,
              _emberPale,
              [
                for (final p in best.take(8))
                  row('${p['name']}',
                      'Sold ${_qtyText(_num(p['sold_30']))}', _ink,
                      sub:
                          '${_qtyText(_num(p['stock_available']))} ${p['unit'] ?? ''} left'),
              ],
              'Nothing sold in 30 days yet.',
            ),
            section(
              'To buy again',
              Icons.add_shopping_cart_rounded,
              _amber,
              _amberPale,
              [
                for (final p in buy.take(10))
                  row('${p['name']}',
                      'Buy ${_qtyText(_suggest(p))}', _amber,
                      sub:
                          '${'${p['state']}' == 'out' ? 'Out of stock' : '${_qtyText(_num(p['stock_available']))} left'}'),
              ],
              'Nothing to buy again.',
            ),
            section(
              'Sitting on the shelf',
              Icons.hourglass_bottom_rounded,
              _blue,
              _bluePale,
              [
                for (final p in slow.take(8))
                  row('${p['name']}',
                      _shortUgx(_int(p['stock_value'])), _blue,
                      sub:
                          '${_qtyText(_num(p['stock_available']))} ${p['unit'] ?? ''} · not sold in 30 days'),
              ],
              'Everything on the shelf is selling.',
            ),
          ],
        ),
      ),
    );
  }
}

(Color, Color) _stockColours(String state) => switch (state) {
      'out' => (_emberPale, _ember),
      'low' => (_amberPale, _amber),
      'ok' => (_greenPale, _green),
      _ => (_tile, _mid),
    };

/// One product in the stock list: how many, how it sells, what it is
/// worth, and where it came from.
class _StockRow extends StatelessWidget {
  const _StockRow(this.p);
  final Map<String, dynamic> p;

  @override
  Widget build(BuildContext context) {
    final state = '${p['state']}';
    final (bg, fg) = _stockColours(state);
    final unit = '${p['unit'] ?? ''}';
    final left = _num(p['stock_available']);
    final level = _num(p['reorder_level']);
    // Full at twice the reorder level, or at what is there if no level.
    final full = level > 0 ? level * 2 : (left > 0 ? left : 1);
    final fill = (left / full).clamp(0.0, 1.0);
    final price = _int(p['price']);
    final cost = _int(p['cost']);
    final days = p['days_left'];
    final last = (p['last_buy'] as Map?)?.cast<String, dynamic>();

    Widget fact(String k, String v, {Color color = _ink}) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(k, style: _txt(10.5, color: _light)),
              const SizedBox(height: 1),
              Text(v,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _txt(12, weight: FontWeight.w700, color: color)),
            ],
          ),
        );

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
      decoration: _cardBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${p['name']}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _txt(13.5, weight: FontWeight.w700, color: _ink)),
                    const SizedBox(height: 2),
                    Text(
                        [p['code'], p['category_name']]
                            .where((x) => x != null && '$x'.isNotEmpty)
                            .join(' · '),
                        style: _txt(11.5, color: _mid)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${_qtyText(left)} $unit',
                      style: _title(16, weight: FontWeight.w800, color: fg)),
                  const SizedBox(height: 3),
                  _Chip('${p['status_label']}', bg: bg, fg: fg),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          // How full the shelf is.
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: fill,
              minHeight: 5,
              backgroundColor: _hairline,
              color: fg,
            ),
          ),
          const SizedBox(height: 8),
          Row(children: [
            fact('Sells at', price > 0 ? _shortUgx(price) : 'No price',
                color: price > 0 ? _ink : _blue),
            fact('Buys at', cost > 0 ? _shortUgx(cost) : 'Not set',
                color: cost > 0 ? _ink : _blue),
            fact('Margin', p['margin'] != null ? '${p['margin']}%' : '-',
                color: (_num(p['margin']) < 0) ? _ember : _green),
            fact('Worth', _shortUgx(_int(p['stock_value']))),
          ]),
          if (last != null || days != null || _num(p['sold_30']) > 0) ...[
            const SizedBox(height: 7),
            Text(
                [
                  if (_num(p['sold_30']) > 0)
                    'Sold ${_qtyText(_num(p['sold_30']))} in 30 days',
                  if (days != null) '${_int(days)} days left',
                  if (last != null && '${last['supplier']}'.isNotEmpty)
                    'from ${last['supplier']}',
                ].join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _txt(11.5, color: _mid)),
          ],
        ],
      ),
    );
  }
}

/// One product: its figures, and stock in or out. Pops a message.
class _MoveSheet extends StatefulWidget {
  const _MoveSheet(this.p, {required this.suppliers});
  final Map<String, dynamic> p;
  final List<String> suppliers;

  @override
  State<_MoveSheet> createState() => _MoveSheetState();
}

class _MoveSheetState extends State<_MoveSheet> {
  String _kind = 'count';
  final _qty = TextEditingController();
  late final _cost = TextEditingController(
      text: _int(widget.p['cost']) > 0 ? _MoneyFormatter.show(_int(widget.p['cost'])) : '');
  final _note = TextEditingController();
  late final _supplier = TextEditingController(
      text: '${widget.p['supplier'] ?? ''}');
  final _fdn = TextEditingController();
  DateTime _day = DateTime.now();
  bool _busy = false;
  String? _error;

  // Counting the shelf is a stock-take on the web panel, where the
  // manager approves it before the book changes.
  static const _kinds = [
    ('count', 'Count it', 0),
    ('received', 'Goods arrived', 1),
    ('damaged', 'Damaged or lost', -1),
    ('own_use', 'Used by the shop', -1),
    ('returned', 'Customer return', 1),
    ('correction', 'Correction', 0),
  ];

  @override
  void dispose() {
    _qty.dispose();
    _cost.dispose();
    _note.dispose();
    _supplier.dispose();
    _fdn.dispose();
    super.dispose();
  }

  String get _dayText =>
      '${_day.year}-${_day.month.toString().padLeft(2, '0')}-${_day.day.toString().padLeft(2, '0')}';

  /// A purchase only counts with its paperwork.
  bool get _paperwork =>
      _kind != 'received' ||
      (_supplier.text.trim().isNotEmpty &&
          _fdn.text.trim().isNotEmpty &&
          _int(_cost.text.replaceAll(RegExp(r'[^0-9]'), '')) > 0);

  double get _now => _num(widget.p['stock_available']);
  double get _n => double.tryParse(_qty.text.trim()) ?? 0;
  double get _after {
    final sign = _kinds.firstWhere((k) => k.$1 == _kind).$3;
    if (_kind == 'count') return _n;
    if (_kind == 'correction') return _now + _n;
    return _now + sign * _n;
  }

  bool get _needsNote => const ['damaged', 'own_use', 'correction'].contains(_kind);

  bool get _ok =>
      !_busy &&
      _paperwork &&
      _qty.text.trim().isNotEmpty &&
      _after >= 0 &&
      (_kind == 'count'
          ? _n >= 0
          : _kind == 'correction'
              ? _n != 0
              : _n > 0) &&
      (!_needsNote || _note.text.trim().length >= 3);

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = _Shut(context);
    try {
      await _apiPost('/api/manager/products/${_int(widget.p['id'])}/stock', {
        'kind': _kind,
        'qty': _n,
        'note': _note.text.trim(),
        'date': _dayText,
        if (_kind == 'received') ...{
          'unitCost': _int(_cost.text.replaceAll(RegExp(r'[^0-9]'), '')),
          'supplier': _supplier.text.trim(),
          'ref': _fdn.text.trim(),
        },
      });
      HapticFeedback.mediumImpact();
      navigator.pop('${widget.p['name']}: ${_qtyText(_after)} ${widget.p['unit']} in stock');
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final unit = '${p['unit'] ?? ''}';
    final facts = [
      ('In stock', p['tracked'] == true ? '${_qtyText(_now)} $unit' : 'Not counted'),
      ('Sale price', _ugx(_int(p['price']))),
      ('Buy price', _int(p['cost']) > 0 ? _ugx(_int(p['cost'])) : 'Not set'),
      if (p['margin'] != null) ('Margin', '${p['margin']}%'),
      if (_int(p['reorder_level']) > 0)
        ('Reorder at', '${_int(p['reorder_level'])} $unit'),
      if (_int(p['sold_30']) > 0) ('Sold, 30 days', '${_int(p['sold_30'])} $unit'),
    ];
    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 8, 20, MediaQuery.paddingOf(context).bottom + 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(child: Text('${p['name']}', style: _title(20))),
              TextButton(
                onPressed: () async {
                  final navigator = _Shut(context);
                  final done = await showModalBottomSheet<String>(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    backgroundColor: Colors.transparent,
    elevation: 0,
                    builder: (_) =>
                        _ProductSheet(product: p, suppliers: widget.suppliers),
                  );
                  if (done != null) navigator.pop(done);
                },
                child: Text('Edit',
                    style: _txt(14, weight: FontWeight.w700, color: _brandDark)),
              ),
            ]),
            Text('${p['code']}', style: _txt(12.5, color: _mid)),
            const SizedBox(height: 14),
            Wrap(spacing: 18, runSpacing: 10, children: [
              for (final (k, v) in facts)
                SizedBox(
                  width: 140,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(k, style: _txt(12, color: _mid)),
                      Text(v, style: _txt(14, weight: FontWeight.w700, color: _ink)),
                    ],
                  ),
                ),
            ]),
            const SizedBox(height: 18),
            Text('What happened?',
                style: _txt(13, weight: FontWeight.w600, color: _inkSoft)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (k, label, _) in _kinds)
                _Pressable(
                  scale: 0.96,
                  onTap: () => setState(() {
                    _kind = k;
                    _error = null;
                  }),
                  child: _Chip(label,
                      bg: _kind == k ? _lime : _tile,
                      fg: _kind == k ? _onLime : _inkSoft),
                ),
            ]),
            const SizedBox(height: 14),
            _Field(
              controller: _qty,
              hint: _kind == 'count'
                  ? 'How many $unit are on the shelf?'
                  : _kind == 'correction'
                      ? '$unit to add, or minus to take off'
                      : 'How many $unit?',
              keyboardType: const TextInputType.numberWithOptions(signed: true),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            _Pressable(
              scale: 0.98,
              onTap: () async {
                final picked = await _pickDay(
                  context,
                  initial: _day,
                  first: DateTime(2020),
                  last: DateTime.now(),
                  title: _kind == 'received' ? 'Delivery date' : 'Date',
                );
                if (picked != null && mounted) setState(() => _day = picked);
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: _tile,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(children: [
                  Text(_kind == 'received' ? 'Delivery date' : 'Date',
                      style: _txt(14, color: _mid)),
                  const Spacer(),
                  Text(_dayText,
                      style: _txt(14.5, weight: FontWeight.w600, color: _ink)),
                  const SizedBox(width: 8),
                  const Icon(Icons.calendar_today_rounded,
                      size: 16, color: _mid),
                ]),
              ),
            ),
            if (_kind == 'received') ...[
              const SizedBox(height: 10),
              _Field(
                controller: _cost,
                hint: 'Buy price for one (UGX)',
                keyboardType: TextInputType.number,
                inputFormatters: [_MoneyFormatter()],
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              _Field(
                controller: _supplier,
                hint: 'Supplier',
                capitalisation: TextCapitalization.words,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 10),
              _Field(
                controller: _fdn,
                hint: 'Delivery note (FDN) number',
                capitalisation: TextCapitalization.characters,
                onChanged: (_) => setState(() {}),
              ),
            ],
            const SizedBox(height: 10),
            _Field(
              controller: _note,
              hint: _needsNote ? 'What happened? (needed)' : 'Note (optional)',
              capitalisation: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
            ),
            if (_qty.text.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: _after < 0 ? _emberPale : _tile,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(children: [
                  Text('Stock after this', style: _txt(13, color: _mid)),
                  const Spacer(),
                  Text(
                      _after < 0
                          ? 'Cannot go below zero'
                          : '${_qtyText(_now)} → ${_qtyText(_after)} $unit',
                      style: _title(15, color: _after < 0 ? _ember : _ink)),
                ]),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: _txt(13, color: _ember, height: 1.4)),
            ],
            const SizedBox(height: 14),
            _BigButton('Save to the stock book', _ok ? _save : null,
                busy: _busy),
          ],
        ),
      ),
    );
  }
}

/// Adding a product, or editing one. Pops a message.
class _ProductSheet extends StatefulWidget {
  const _ProductSheet({this.product, required this.suppliers});
  final Map<String, dynamic>? product;
  final List<String> suppliers;

  @override
  State<_ProductSheet> createState() => _ProductSheetState();
}

class _ProductSheetState extends State<_ProductSheet> {
  late final Map<String, dynamic>? _p = widget.product;
  late final _name = TextEditingController(text: '${_p?['name'] ?? ''}');
  late final _code = TextEditingController(text: '${_p?['code'] ?? ''}');
  late final _unit = TextEditingController(text: '${_p?['unit'] ?? 'pc'}');
  late final _price = TextEditingController(
      text: _p == null ? '' : _MoneyFormatter.show(_int(_p!['price'])));
  late final _cost = TextEditingController(
      text: _int(_p?['cost']) > 0 ? _MoneyFormatter.show(_int(_p!['cost'])) : '');
  final _stock = TextEditingController();
  late final _reorder = TextEditingController(
      text: _int(_p?['reorder_level']) > 0 ? '${_int(_p!['reorder_level'])}' : '');
  late final _orderQty = TextEditingController(
      text: _int(_p?['reorder_qty']) > 0 ? '${_int(_p!['reorder_qty'])}' : '');
  late final _category =
      TextEditingController(text: '${_p?['category_name'] ?? ''}');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _name, _code, _unit, _price, _cost, _stock, _reorder, _orderQty, _category
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  int _num(TextEditingController c) =>
      _int(c.text.replaceAll(RegExp(r'[^0-9]'), ''));

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = _Shut(context);
    try {
      await _apiPost(
          _p == null
              ? '/api/manager/products'
              : '/api/manager/products/${_int(_p!['id'])}',
          {
            'name': _name.text.trim(),
            'code': _code.text.trim(),
            'unit': _unit.text.trim(),
            'category': _category.text.trim(),
            'price': _num(_price),
            'cost': _num(_cost),
            'reorderLevel': _num(_reorder),
            'reorderQty': _num(_orderQty),
            if (_p == null) 'stockAvailable': _num(_stock),
          });
      HapticFeedback.mediumImpact();
      navigator.pop(_p == null
          ? '${_name.text.trim()} added'
          : '${_name.text.trim()} saved');
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  /// Asked first, because it takes the product out of the app.
  Future<void> _delete() async {
    final navigator = _Shut(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        elevation: 0,
        title: Text('Delete ${_p!['name']}?', style: _title(18)),
        content: Text(
            'It comes off sale and out of the app. Past orders keep its name '
            'and price. To sell it again later, take it off sale on the web panel.',
            style: _txt(14, height: 1.45)),
        actions: [
          TextButton(
              onPressed: () => _Shut(c).pop(false),
              child: Text('Keep it', style: _txt(14, weight: FontWeight.w600))),
          TextButton(
              onPressed: () => _Shut(c).pop(true),
              child: Text('Delete',
                  style: _txt(14, weight: FontWeight.w700, color: _ember))),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _apiPost('/api/manager/products/delete', {
        'ids': [_int(_p!['id'])],
      });
      HapticFeedback.mediumImpact();
      navigator.pop('${_p!['name']} deleted');
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final price = _num(_price), cost = _num(_cost);
    final ok = !_busy && _name.text.trim().length >= 2 && price > 0;
    Widget pair(Widget a, Widget b) => Row(children: [
          Expanded(child: a),
          const SizedBox(width: 10),
          Expanded(child: b),
        ]);
    Widget label(String t) => Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Text(t,
              style: _txt(12.5, weight: FontWeight.w700, color: _mid)),
        );
    final changed = (String _) => setState(() {});

    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 8, 20, MediaQuery.paddingOf(context).bottom + 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_p == null ? 'Add a product' : 'Edit product',
                style: _title(20)),
            label('NAME'),
            _Field(
                controller: _name,
                hint: 'Hima Cement 50kg',
                capitalisation: TextCapitalization.words,
                onChanged: changed),
            const SizedBox(height: 10),
            pair(
              _Field(controller: _code, hint: 'Code (made if empty)'),
              _Field(controller: _unit, hint: 'Sold by: bag, kg, pc'),
            ),
            const SizedBox(height: 10),
            _Field(
                controller: _category,
                hint: 'Category',
                capitalisation: TextCapitalization.words),
            label('PRICES (UGX)'),
            pair(
              _Field(
                  controller: _cost,
                  hint: 'Buy price',
                  keyboardType: TextInputType.number,
                  inputFormatters: [_MoneyFormatter()],
                  onChanged: changed),
              _Field(
                  controller: _price,
                  hint: 'Sale price',
                  keyboardType: TextInputType.number,
                  inputFormatters: [_MoneyFormatter()],
                  onChanged: changed),
            ),
            if (price > 0 && cost > 0) ...[
              const SizedBox(height: 8),
              Text(
                  price >= cost
                      ? 'Profit ${_ugx(price - cost)} each, '
                          '${((price - cost) / price * 100).toStringAsFixed(1)}% margin'
                      : 'Sold below cost',
                  style: _txt(12.5,
                      weight: FontWeight.w600,
                      color: price >= cost ? _green : _ember)),
            ],
            label('STOCK'),
            if (_p == null) ...[
              _Field(
                  controller: _stock,
                  hint: 'Opening stock: how many now',
                  keyboardType: TextInputType.number),
              const SizedBox(height: 10),
            ],
            pair(
              _Field(
                  controller: _reorder,
                  hint: 'Reorder level',
                  keyboardType: TextInputType.number),
              _Field(
                  controller: _orderQty,
                  hint: 'Order quantity',
                  keyboardType: TextInputType.number),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: _txt(13, color: _ember, height: 1.4)),
            ],
            const SizedBox(height: 16),
            _BigButton(_p == null ? 'Add product' : 'Save', ok ? _save : null,
                busy: _busy),
            if (_p != null)
              Center(
                child: TextButton(
                  onPressed: _busy ? null : _delete,
                  child: Text('Delete product',
                      style: _txt(14, weight: FontWeight.w600, color: _ember)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  MANAGER — WORKERS AND SALARIES
//
//  Everyone the shop pays, their advances, and the month's payroll.
//  Approved salaries become expenses for Accounts to pay out, so
//  they land in the cash book like any other money going out.
// ═══════════════════════════════════════════════════════════════

const _payMethods = [
  ('cash', 'Cash'),
  ('mtn_momo', 'MTN'),
  ('airtel_money', 'Airtel'),
  ('bank', 'Bank'),
];

String _monthName(String period) {
  const months = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July',
    'August', 'September', 'October', 'November', 'December',
  ];
  final p = period.split('-');
  if (p.length != 2) return period;
  final m = int.tryParse(p[1]) ?? 1;
  return '${months[(m - 1).clamp(0, 11)]} ${p[0]}';
}

String _shiftMonth(String period, int by) {
  final p = period.split('-');
  var y = int.tryParse(p[0]) ?? DateTime.now().year;
  var m = (int.tryParse(p.length > 1 ? p[1] : '') ?? 1) + by;
  while (m < 1) {
    m += 12;
    y--;
  }
  while (m > 12) {
    m -= 12;
    y++;
  }
  return '$y-${m.toString().padLeft(2, '0')}';
}

String _thisMonth() {
  final n = DateTime.now();
  return '${n.year}-${n.month.toString().padLeft(2, '0')}';
}

/// A row of chips where exactly one is chosen.
Widget _pickOne(List<(String, String)> options, String value,
        ValueChanged<String> onPick) =>
    Wrap(spacing: 8, runSpacing: 8, children: [
      for (final (k, label) in options)
        _Pressable(
          scale: 0.96,
          onTap: () => onPick(k),
          child: _Chip(label,
              bg: value == k ? _lime : _tile,
              fg: value == k ? _onLime : _inkSoft),
        ),
    ]);

Widget _sheetLabel(String t) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Text(t, style: _txt(12.5, weight: FontWeight.w700, color: _mid)),
    );

Widget _pair(Widget a, Widget b) => Row(children: [
      Expanded(child: a),
      const SizedBox(width: 10),
      Expanded(child: b),
    ]);

int _digits(TextEditingController c) =>
    _int(c.text.replaceAll(RegExp(r'[^0-9]'), ''));

class _WorkersTab extends StatefulWidget {
  const _WorkersTab({required this.onExpired});
  final Future<void> Function() onExpired;

  @override
  State<_WorkersTab> createState() => _WorkersTabState();
}

class _WorkersTabState extends State<_WorkersTab> {
  bool _picking = false;
  final Set<int> _sel = {};
  Map<String, dynamic>? _data;
  Map<String, dynamic>? _pay;
  String? _error;
  String _view = 'workers';
  String _period = _thisMonth();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/manager/workers');
      final p = await _apiGet('/api/manager/payroll?period=$_period');
      if (!mounted) return;
      setState(() {
        _data = r;
        _pay = p;
        _error = null;
      });
    } on _ApiError catch (e) {
      if (!mounted) return;
      if (e.unauthorised) {
        await widget.onExpired();
        return;
      }
      setState(() => _error = e.code == 'rest_no_route'
          ? 'Workers need the new website update (1.10.0).'
          : e.message);
    }
  }

  Future<void> _month(int by) async {
    setState(() {
      _period = _shiftMonth(_period, by);
      _pay = null;
    });
    await _load();
  }

  Future<void> _open(Widget sheet) async {
    final done = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
    elevation: 0,
      builder: (_) => sheet,
    );
    if (done == null) return;
    // The worker sheet hands over to the advance sheet this way, so
    // the two never sit stacked on top of each other.
    if (done.startsWith('advance:')) {
      final id = _int(done.substring(8));
      final w = _workers.where((x) => _int(x['id']) == id).firstOrNull;
      if (w != null) await _open(_AdvanceSheet(w));
      return;
    }
    await _load();
    if (mounted) _toast(context, done);
  }

  List<Map<String, dynamic>> get _workers =>
      ((_data?['workers'] as List?) ?? const [])
          .map((x) => (x as Map).cast<String, dynamic>())
          .toList();

  Future<void> _draft() async {
    setState(() => _busy = true);
    try {
      final r = await _apiPost('/api/manager/payroll/start', {'period': _period});
      if (!mounted) return;
      setState(() {
        _pay = r;
        _busy = false;
      });
      _toast(context, '${_int(r['made'])} payslips made. Check them, then approve.');
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast(context, e.message, bad: true);
    }
  }

  Future<void> _approve(int count, int total) async {
    final how = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        elevation: 0,
        title: Text('Approve ${_monthName(_period)}?', style: _title(18)),
        content: Text(
            '$count payslips, ${_ugx(total)} in all. Approved payslips cannot '
            'be changed.\n\nAccounts can pay them from '
            'Expenses. Or say you paid them all in cash.',
            style: _txt(14, height: 1.45)),
        actions: [
          TextButton(
              onPressed: () => _Shut(c).pop(),
              child: Text('Not yet', style: _txt(14, weight: FontWeight.w600))),
          TextButton(
              onPressed: () => _Shut(c).pop('cash'),
              child: Text('I paid in cash',
                  style: _txt(14, weight: FontWeight.w600, color: _brandDark))),
          TextButton(
              onPressed: () => _Shut(c).pop('approve'),
              child: Text('Accounts pays',
                  style: _txt(14, weight: FontWeight.w700, color: _brand))),
        ],
      ),
    );
    if (how == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final r = await _apiPost('/api/manager/payroll/approve',
          {'period': _period, 'settle': how});
      if (!mounted) return;
      setState(() {
        _pay = r;
        _busy = false;
      });
      await _load();
      if (!mounted) return;
      _toast(
          context,
          how == 'cash'
              ? 'Salaries saved as paid in cash.'
              : 'Salaries approved. They are in Expenses for Accounts.');
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _toast(context, e.message, bad: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = (_data?['summary'] as Map?)?.cast<String, dynamic>();
    final desks = ((_data?['desks'] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .toList();

    return Column(
      children: [
        _Header(
          title: 'Workers',
          subtitle: '${_deskName(_Session().role)} · ${_Session().fullName}',
          trailing: _Pressable(
            scale: 0.9,
            onTap: () => _open(_WorkerSheet(desks: desks)),
            child: Container(
              width: 38,
              height: 38,
              decoration: _liquid(circle: true, onDark: true),
              child: const Icon(Icons.person_add_alt_rounded,
                  size: 19, color: _onLime),
            ),
          ),
        ),
        Expanded(
          child: _data == null && _error != null
              ? _Empty(
                  icon: Icons.cloud_off_rounded,
                  tone: _ember,
                  title: 'This could not be loaded',
                  line: _error!,
                  action: 'Try again',
                  onAction: _load,
                )
              : _data == null
                  ? const Center(
                      child: CircularProgressIndicator(color: _lime))
                  : RefreshIndicator(
                      color: _lime,
                      onRefresh: _load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics()),
                        padding: const EdgeInsets.fromLTRB(12, 14, 12, 20),
                        children: [
                          Text('Workers & pay',
                              style: _title(20, weight: FontWeight.w800)),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: _lime,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Monthly wage bill',
                                    style: _txt(12.5,
                                        weight: FontWeight.w600,
                                        color: _onLime.withOpacity(0.78))),
                                const SizedBox(height: 4),
                                Text(_ugx(_int(s?['wageBill'])),
                                    style: _title(26,
                                        weight: FontWeight.w800,
                                        color: _onLime)),
                                const SizedBox(height: 10),
                                Text(
                                    '${_int(s?['active'])} working'
                                    ' · ${_int(s?['advancesOwed']) == 0 ? 'no advances to pay back' : '${_shortUgx(_int(s?['advancesOwed']))} in advances not paid back'}',
                                    style: _txt(12.5,
                                        color: _onLime.withOpacity(0.78))),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          _pickOne(
                            const [
                              ('workers', 'Workers'),
                              ('payroll', 'Payroll'),
                            ],
                            _view,
                            (v) => setState(() => _view = v),
                          ),
                          const SizedBox(height: 14),
                          if (_error != null) ...[
                            Text('Not up to date: $_error',
                                style: _txt(12.5, color: _ember)),
                            const SizedBox(height: 10),
                          ],
                          if (_view == 'workers')
                            ..._workerList(desks)
                          else
                            ..._payroll(),
                        ],
                      ),
                    ),
        ),
      ],
    );
  }

  List<Widget> _workerList(List<Map<String, dynamic>> desks) {
    final all = _workers;
    if (all.isEmpty) {
      return [
        _Empty(
          icon: Icons.badge_outlined,
          title: 'Nobody on the payroll yet',
          line: 'Add everyone the shop pays: desk staff, loaders, the '
              'driver, the guard.',
          action: 'Add a worker',
          onAction: () => _open(_WorkerSheet(desks: desks)),
        ),
      ];
    }
    final ids = all.map((w) => _int(w['id'])).toList();
    final allOn = ids.isNotEmpty && ids.every(_sel.contains);
    return [
      if (!_picking)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            _selectButton(() => setState(() => _picking = true)),
          ]),
        )
      else
        _pickBar(
          chosen: _sel.length,
          allOn: allOn,
          onAll: () => setState(() => allOn ? _sel.clear() : _sel.addAll(ids)),
          onDone: () => setState(() {
            _picking = false;
            _sel.clear();
          }),
          onDelete: _sel.isEmpty
              ? null
              : () async {
                  final went = await _bulkDelete(context, '/api/manager/workers/delete',
                      _sel.toList(), 'workers',
                      'They come off the payroll. Salaries and advances already paid stay in the books under their name.');
                  if (went && mounted) {
                    setState(() {
                      _sel.clear();
                      _picking = false;
                    });
                    await _load();
                  }
                },
        ),
      for (final w in all)
        _picking
            ? _pickRow(
                child: _workerCard(w),
                on: _sel.contains(_int(w['id'])),
                can: true,
                onTap: () => setState(() {
                  final id = _int(w['id']);
                  if (!_sel.remove(id)) _sel.add(id);
                }))
            : _Pressable(
                scale: 0.98,
                onTap: () => _open(_WorkerSheet(worker: w, desks: desks)),
                child: _workerCard(w),
              ),
    ];
  }

  Widget _workerCard(Map<String, dynamic> w) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(18),
            decoration: _cardBox(),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${w['fullName']}',
                          style:
                              _txt(14, weight: FontWeight.w700, color: _ink)),
                      const SizedBox(height: 3),
                      Text(
                          [
                            w['job'] ?? 'Worker',
                            '${_ugx(_int(w['basePay']))} ${w['payBasis'] == 'daily' ? 'a day' : 'a month'}',
                            _method(w['payMethod']),
                          ].join(' · '),
                          style: _txt(12.5, color: _mid)),
                      if (_int(w['advanceOwed']) > 0) ...[
                        const SizedBox(height: 4),
                        Text('Advance not paid back: ${_ugx(_int(w['advanceOwed']))}',
                            style: _txt(12.5,
                                weight: FontWeight.w600, color: _amber)),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                w['status'] == 'active'
                    ? const _Chip('Working', bg: _greenPale, fg: _green)
                    : const _Chip('Left', bg: _tile, fg: _mid),
              ],
            ),
          );

  List<Widget> _payroll() {
    final slips = ((_pay?['slips'] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .toList();
    final missing = ((_pay?['missing'] as List?) ?? const []).length;
    final t = (_pay?['totals'] as Map?)?.cast<String, dynamic>();
    final drafts = slips.where((x) => x['status'] == 'draft').toList();
    final draftTotal = drafts.fold<int>(0, (n, x) => n + _int(x['net']));

    return [
      Row(
        children: [
          IconButton(
            onPressed: _busy ? null : () => _month(-1),
            icon: const Icon(Icons.chevron_left_rounded, color: _ink),
            tooltip: 'Month before',
          ),
          Expanded(
            child: Text(_monthName(_period),
                textAlign: TextAlign.center,
                style: _title(16, weight: FontWeight.w700)),
          ),
          IconButton(
            onPressed: _busy ? null : () => _month(1),
            icon: const Icon(Icons.chevron_right_rounded, color: _ink),
            tooltip: 'Month after',
          ),
        ],
      ),
      const SizedBox(height: 8),
      if (_pay == null)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator(color: _lime)),
        )
      else ...[
        if (slips.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: _cardBox(),
            child: Row(
              children: [
                for (final (label, v) in [
                  ('Gross', _int(t?['gross'])),
                  ('Taken off', _int(t?['deductions']) + _int(t?['advances'])),
                  ('Net pay', _int(t?['net'])),
                ])
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: _txt(12, color: _mid)),
                        const SizedBox(height: 2),
                        Text(_shortUgx(v),
                            style: _title(15,
                                weight: FontWeight.w800,
                                color: label == 'Net pay' ? _brandDark : _ink)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 12),
        if (missing > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _BigButton(
                slips.isEmpty
                    ? 'Draft $missing payslips'
                    : 'Add $missing missing payslips',
                _draft,
                busy: _busy),
          ),
        if (drafts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _BigButton('Approve ${drafts.length} · ${_shortUgx(draftTotal)}',
                () => _approve(drafts.length, draftTotal),
                busy: _busy),
          ),
        if (slips.isEmpty && missing == 0)
          const _Empty(
            icon: Icons.payments_outlined,
            title: 'Nobody to pay',
            line: 'Add workers first. The payslips are made from them.',
          ),
        for (final x in slips)
          _Pressable(
            scale: 0.98,
            onTap: x['status'] == 'draft'
                ? () => _open(_SlipSheet(x,
                    owed: _int(_workers
                        .where((w) => _int(w['id']) == _int(x['workerId']))
                        .firstOrNull?['advanceOwed'])))
                : null,
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(18),
              decoration: _cardBox(),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${x['workerName']}',
                            style: _txt(14,
                                weight: FontWeight.w700, color: _ink)),
                        const SizedBox(height: 3),
                        Text(
                            [
                              if (x['payBasis'] == 'daily')
                                '${_int(x['daysWorked'])} days',
                              'gross ${_shortUgx(_int(x['gross']))}',
                              if (_int(x['deductions']) +
                                      _int(x['advanceRecovered']) >
                                  0)
                                'less ${_shortUgx(_int(x['deductions']) + _int(x['advanceRecovered']))}',
                            ].join(' · '),
                            style: _txt(12.5, color: _mid)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(_ugx(_int(x['net'])),
                          style: _txt(14, weight: FontWeight.w800, color: _ink)),
                      const SizedBox(height: 4),
                      switch ('${x['status']}') {
                        'paid' => const _Chip('Paid', bg: _greenPale, fg: _green),
                        'approved' =>
                          const _Chip('With Accounts', bg: _bluePale, fg: _blue),
                        _ => const _Chip('Draft', bg: _amberPale, fg: _amber),
                      },
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    ];
  }
}

class _WorkerSheet extends StatefulWidget {
  const _WorkerSheet({this.worker, required this.desks});
  final Map<String, dynamic>? worker;
  final List<Map<String, dynamic>> desks;

  @override
  State<_WorkerSheet> createState() => _WorkerSheetState();
}

class _WorkerSheetState extends State<_WorkerSheet> {
  late final Map<String, dynamic>? _w = widget.worker;
  late final _name = TextEditingController(text: '${_w?['fullName'] ?? ''}');
  late final _job = TextEditingController(text: '${_w?['job'] ?? ''}');
  late final _phone = TextEditingController(text: '${_w?['phone'] ?? ''}');
  late final _idNo = TextEditingController(text: '${_w?['idNumber'] ?? ''}');
  late final _pay = TextEditingController(
      text: _int(_w?['basePay']) > 0 ? _MoneyFormatter.show(_int(_w!['basePay'])) : '');
  late final _allow = TextEditingController(
      text: _int(_w?['allowance']) > 0 ? _MoneyFormatter.show(_int(_w!['allowance'])) : '');
  late final _number = TextEditingController(text: '${_w?['payNumber'] ?? ''}');
  late final _kin = TextEditingController(text: '${_w?['kinName'] ?? ''}');
  late final _kinPhone =
      TextEditingController(text: '${_w?['kinPhone'] ?? ''}');
  late String _basis = '${_w?['payBasis'] ?? 'monthly'}';
  late String _method = '${_w?['payMethod'] ?? 'cash'}';
  late String _status = '${_w?['status'] ?? 'active'}';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _name, _job, _phone, _idNo, _pay, _allow, _number, _kin, _kinPhone
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = _Shut(context);
    try {
      await _apiPost(
          _w == null
              ? '/api/manager/workers'
              : '/api/manager/workers/${_int(_w!['id'])}',
          {
            'fullName': _name.text.trim(),
            'job': _job.text.trim(),
            'phone': _phone.text.trim(),
            'idNumber': _idNo.text.trim(),
            'payBasis': _basis,
            'basePay': _digits(_pay),
            'allowance': _digits(_allow),
            'payMethod': _method,
            'payNumber': _method == 'cash' ? '' : _number.text.trim(),
            'kinName': _kin.text.trim(),
            'kinPhone': _kinPhone.text.trim(),
            'status': _status,
          });
      HapticFeedback.mediumImpact();
      navigator.pop(_w == null
          ? '${_name.text.trim()} added to the payroll'
          : '${_name.text.trim()} saved');
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  Future<void> _delete() async {
    final navigator = _Shut(context);
    final owes = _int(_w!['advanceOwed']);
    final sure = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        elevation: 0,
        title: Text('Delete ${_w!['fullName']}?', style: _title(18)),
        content: Text(
            'They come off the payroll. Salaries and advances already paid '
            'stay in the books under their name.'
            '${owes > 0 ? '\n\nAdvance not paid back: ${_ugx(owes)}. Deleting writes it off.' : ''}'
            '\n\nIf they have simply left, mark them as Left instead.',
            style: _txt(14, height: 1.45)),
        actions: [
          TextButton(
              onPressed: () => _Shut(c).pop(false),
              child: Text('Keep them', style: _txt(14, weight: FontWeight.w600))),
          TextButton(
              onPressed: () => _Shut(c).pop(true),
              child: Text('Delete',
                  style: _txt(14, weight: FontWeight.w700, color: _ember))),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _apiPost('/api/manager/workers/delete', {
        'ids': [_int(_w!['id'])],
      });
      HapticFeedback.mediumImpact();
      navigator.pop('${_w!['fullName']} deleted');
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final daily = _basis == 'daily';
    final pay = _digits(_pay);
    final monthly = (daily ? pay * 26 : pay) + _digits(_allow);
    final ok = !_busy && _name.text.trim().length >= 2 && pay > 0;
    final changed = (String _) => setState(() {});

    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 8, 20, MediaQuery.paddingOf(context).bottom + 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_w == null ? 'Add a worker' : '${_w!['fullName']}',
                style: _title(20)),
            if (_w != null && _int(_w!['advanceOwed']) > 0) ...[
              const SizedBox(height: 4),
              Text('Advance not paid back: ${_ugx(_int(_w!['advanceOwed']))}',
                  style: _txt(13, weight: FontWeight.w600, color: _amber)),
            ],
            _sheetLabel('THE PERSON'),
            _Field(
                controller: _name,
                hint: 'Full name',
                capitalisation: TextCapitalization.words,
                onChanged: changed),
            const SizedBox(height: 10),
            _pair(
              _Field(
                  controller: _job,
                  hint: 'Job: loader, driver',
                  capitalisation: TextCapitalization.sentences),
              _Field(
                  controller: _phone,
                  hint: 'Phone',
                  keyboardType: TextInputType.phone),
            ),
            const SizedBox(height: 10),
            _Field(controller: _idNo, hint: 'National ID number'),
            _sheetLabel('PAY'),
            _pickOne(const [('monthly', 'Monthly salary'), ('daily', 'By the day')],
                _basis, (v) => setState(() => _basis = v)),
            const SizedBox(height: 10),
            _pair(
              _Field(
                  controller: _pay,
                  hint: daily ? 'Pay a day' : 'Monthly salary',
                  keyboardType: TextInputType.number,
                  inputFormatters: [_MoneyFormatter()],
                  onChanged: changed),
              _Field(
                  controller: _allow,
                  hint: 'Allowance a month',
                  keyboardType: TextInputType.number,
                  inputFormatters: [_MoneyFormatter()],
                  onChanged: changed),
            ),
            if (pay > 0) ...[
              const SizedBox(height: 8),
              Text(
                  'About ${_ugx(monthly)} a month${daily ? ' at 26 days' : ''}',
                  style: _txt(12.5, weight: FontWeight.w600, color: _green)),
            ],
            _sheetLabel('PAID BY'),
            _pickOne(_payMethods, _method, (v) => setState(() => _method = v)),
            if (_method != 'cash') ...[
              const SizedBox(height: 10),
              _Field(
                  controller: _number,
                  hint: _method == 'bank' ? 'Account number' : 'Mobile money number',
                  keyboardType: _method == 'bank'
                      ? TextInputType.text
                      : TextInputType.phone),
            ],
            _sheetLabel('NEXT OF KIN'),
            _pair(
              _Field(
                  controller: _kin,
                  hint: 'Name',
                  capitalisation: TextCapitalization.words),
              _Field(
                  controller: _kinPhone,
                  hint: 'Phone',
                  keyboardType: TextInputType.phone),
            ),
            if (_w != null) ...[
              _sheetLabel('STATUS'),
              _pickOne(const [('active', 'Working'), ('left', 'Has left')],
                  _status, (v) => setState(() => _status = v)),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: _txt(13, color: _ember, height: 1.4)),
            ],
            const SizedBox(height: 16),
            _BigButton(_w == null ? 'Add worker' : 'Save', ok ? _save : null,
                busy: _busy),
            if (_w != null && _w!['status'] == 'active') ...[
              const SizedBox(height: 10),
              _Pressable(
                scale: 0.98,
                onTap: _busy
                    ? null
                    : () => _Shut(context).pop('advance:${_int(_w!['id'])}'),
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _tile,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text('Give an advance',
                      style: _txt(14.5,
                          weight: FontWeight.w600, color: _inkSoft)),
                ),
              ),
            ],
            if (_w != null)
              Center(
                child: TextButton(
                  onPressed: _busy ? null : _delete,
                  child: Text('Delete worker',
                      style: _txt(14, weight: FontWeight.w600, color: _ember)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AdvanceSheet extends StatefulWidget {
  const _AdvanceSheet(this.worker);
  final Map<String, dynamic> worker;

  @override
  State<_AdvanceSheet> createState() => _AdvanceSheetState();
}

class _AdvanceSheetState extends State<_AdvanceSheet> {
  final _amount = TextEditingController();
  final _why = TextEditingController();
  final _ref = TextEditingController();
  late String _method = '${widget.worker['payMethod'] ?? 'cash'}';
  String _settle = 'paid';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_amount, _why, _ref]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _go() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = _Shut(context);
    try {
      await _apiPost('/api/manager/workers/${_int(widget.worker['id'])}/advance', {
        'amount': _digits(_amount),
        'details': _why.text.trim(),
        'method': _method,
        'payRef': _ref.text.trim(),
        'settle': _settle,
      });
      HapticFeedback.mediumImpact();
      navigator.pop(_settle == 'paid'
          ? 'Advance saved. It comes off the next payslip.'
          : 'Advance sent to Accounts to pay out.');
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final needRef = _settle == 'paid' && _method != 'cash';
    final ok = !_busy &&
        _digits(_amount) > 0 &&
        (!needRef || _ref.text.trim().length >= 3);
    final changed = (String _) => setState(() {});
    final owes = _int(widget.worker['advanceOwed']);

    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 8, 20, MediaQuery.paddingOf(context).bottom + 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Advance to ${widget.worker['fullName']}', style: _title(20)),
            const SizedBox(height: 4),
            Text(
                owes > 0
                    ? 'Advance not paid back: ${_ugx(owes)}. This is added to it.'
                    : 'Taken back from the next payslips.',
                style: _txt(13, color: owes > 0 ? _amber : _mid)),
            _sheetLabel('HOW MUCH'),
            _pair(
              _Field(
                  controller: _amount,
                  hint: 'Amount (UGX)',
                  keyboardType: TextInputType.number,
                  inputFormatters: [_MoneyFormatter()],
                  autofocus: true,
                  onChanged: changed),
              _Field(controller: _why, hint: 'What for'),
            ),
            _sheetLabel('THE MONEY'),
            _pickOne(const [('paid', 'I have given it'), ('approve', 'Accounts pays it')],
                _settle, (v) => setState(() => _settle = v)),
            const SizedBox(height: 10),
            _pickOne(_payMethods, _method, (v) => setState(() => _method = v)),
            if (needRef) ...[
              const SizedBox(height: 10),
              _Field(
                  controller: _ref,
                  hint: _method == 'bank' ? 'Slip number' : 'Code in the SMS',
                  onChanged: changed),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: _txt(13, color: _ember, height: 1.4)),
            ],
            const SizedBox(height: 16),
            _BigButton(
                _settle == 'paid' ? 'Save the advance' : 'Send to Accounts',
                ok ? _go : null,
                busy: _busy),
          ],
        ),
      ),
    );
  }
}

class _SlipSheet extends StatefulWidget {
  const _SlipSheet(this.slip, {required this.owed});
  final Map<String, dynamic> slip;
  final int owed;

  @override
  State<_SlipSheet> createState() => _SlipSheetState();
}

class _SlipSheetState extends State<_SlipSheet> {
  late final Map<String, dynamic> _s = widget.slip;
  late final bool _daily = _s['payBasis'] == 'daily';
  late final _days = TextEditingController(text: '${_int(_s['daysWorked'])}');
  late final _base = TextEditingController(
      text: _MoneyFormatter.show(_int(_daily ? _s['rate'] : _s['basePay'])));
  TextEditingController _c(String k) => TextEditingController(
      text: _int(_s[k]) > 0 ? _MoneyFormatter.show(_int(_s[k])) : '');
  late final _allow = _c('allowance');
  late final _over = _c('overtime');
  late final _bonus = _c('bonus');
  late final _deduct = _c('deductions');
  late final _back = _c('advanceRecovered');
  late final _why =
      TextEditingController(text: '${_s['deductionNote'] ?? ''}');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_days, _base, _allow, _over, _bonus, _deduct, _back, _why]) {
      c.dispose();
    }
    super.dispose();
  }

  int get _gross =>
      (_daily ? _digits(_base) * _digits(_days) : _digits(_base)) +
      _digits(_allow) +
      _digits(_over) +
      _digits(_bonus);
  int get _net => _gross - _digits(_deduct) - _digits(_back);

  Future<void> _send(String path, Map<String, dynamic> body, String done) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = _Shut(context);
    try {
      await _apiPost(path, body);
      HapticFeedback.mediumImpact();
      navigator.pop(done);
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final changed = (String _) => setState(() {});
    final id = _int(_s['id']);
    final net = _net;

    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            20, 8, 20, MediaQuery.paddingOf(context).bottom + 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${_s['workerName']}', style: _title(20)),
            const SizedBox(height: 4),
            Text('Payslip for ${_s['month'] ?? _monthName('${_s['period']}')}',
                style: _txt(13, color: _mid)),
            _sheetLabel('PAY (UGX)'),
            if (_daily)
              _pair(
                _Field(
                    controller: _days,
                    hint: 'Days worked',
                    keyboardType: TextInputType.number,
                    onChanged: changed),
                _Field(
                    controller: _base,
                    hint: 'Pay a day',
                    keyboardType: TextInputType.number,
                    inputFormatters: [_MoneyFormatter()],
                    onChanged: changed),
              )
            else
              _Field(
                  controller: _base,
                  hint: 'Salary',
                  keyboardType: TextInputType.number,
                  inputFormatters: [_MoneyFormatter()],
                  onChanged: changed),
            const SizedBox(height: 10),
            _pair(
              _Field(
                  controller: _allow,
                  hint: 'Allowance',
                  keyboardType: TextInputType.number,
                  inputFormatters: [_MoneyFormatter()],
                  onChanged: changed),
              _Field(
                  controller: _over,
                  hint: 'Overtime',
                  keyboardType: TextInputType.number,
                  inputFormatters: [_MoneyFormatter()],
                  onChanged: changed),
            ),
            const SizedBox(height: 10),
            _Field(
                controller: _bonus,
                hint: 'Bonus',
                keyboardType: TextInputType.number,
                inputFormatters: [_MoneyFormatter()],
                onChanged: changed),
            _sheetLabel('TAKEN OFF (UGX)'),
            _pair(
              _Field(
                  controller: _deduct,
                  hint: 'Deductions',
                  keyboardType: TextInputType.number,
                  inputFormatters: [_MoneyFormatter()],
                  onChanged: changed),
              _Field(
                  controller: _back,
                  hint: 'Advance back',
                  keyboardType: TextInputType.number,
                  inputFormatters: [_MoneyFormatter()],
                  onChanged: changed),
            ),
            const SizedBox(height: 10),
            _Field(controller: _why, hint: 'Why the deduction'),
            const SizedBox(height: 6),
            Text(
                widget.owed > 0
                    ? 'Advance not paid back: ${_ugx(widget.owed)}.'
                    : 'No advance to pay back.',
                style: _txt(12.5, color: _mid)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _tile,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Text('Net pay', style: _txt(13.5, color: _inkSoft)),
                  const Spacer(),
                  Text(_ugx(net),
                      style: _title(17,
                          weight: FontWeight.w800,
                          color: net < 0 ? _ember : _ink)),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: _txt(13, color: _ember, height: 1.4)),
            ],
            const SizedBox(height: 16),
            _BigButton(
                'Save payslip',
                net >= 0 && !_busy
                    ? () => _send(
                        '/api/manager/payroll/slips/$id',
                        {
                          'daysWorked': _digits(_days),
                          if (_daily) 'rate': _digits(_base) else 'basePay': _digits(_base),
                          'allowance': _digits(_allow),
                          'overtime': _digits(_over),
                          'bonus': _digits(_bonus),
                          'deductions': _digits(_deduct),
                          'advanceRecovered': _digits(_back),
                          'deductionNote': _why.text.trim(),
                        },
                        'Payslip saved: ${_ugx(net)}')
                    : null,
                busy: _busy),
            Center(
              child: TextButton(
                onPressed: _busy
                    ? null
                    : () => _send('/api/manager/payroll/slips/$id/delete', {},
                        '${_s['workerName']} taken off this payroll'),
                child: Text('Take off this payroll',
                    style: _txt(14, weight: FontWeight.w600, color: _ember)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The web pages Google Play asks every app to link to.
const String _panelBase = 'https://alhadeed-ug.com';

/// The signed-in staff member: who they are, what their desk does, and
/// the shop's privacy policy.
class _AccountTab extends StatefulWidget {
  const _AccountTab({required this.onSignOut});
  final Future<void> Function() onSignOut;

  @override
  State<_AccountTab> createState() => _AccountTabState();
}

class _AccountTabState extends State<_AccountTab> {
  Map<String, dynamic>? _me;

  @override
  void initState() {
    super.initState();
    _apiGet('/api/auth/me').then((r) {
      if (mounted) {
        setState(() => _me = (r['user'] as Map?)?.cast<String, dynamic>());
      }
    }).catchError((_) {});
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

  /// What each desk does, in a few plain words.
  List<String> _jobs(String role) => switch (role) {
        'cashier' || 'accounts' => [
            'Take the money, or put the order on credit',
            'Give the receipt. The order then goes to the store',
            'Take credit payments and keep the cash book',
          ],
        'store' => [
            'Find the order by its number',
            'Give out the goods, all or part',
            'Ask for items the shop uses',
          ],
        _ => [
            'See sales, stock and orders',
            'Approve expenses and salaries',
            'Change stock, prices and staff',
          ],
      };

  Widget _row(IconData icon, String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(children: [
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
        ]),
      );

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

  BoxDecoration get _box => BoxDecoration(
        color: _white,
        borderRadius: BorderRadius.circular(14),
      );

  @override
  Widget build(BuildContext context) {
    final s = _Session();
    final me = _me ?? s.user ?? const {};
    final name = '${me['fullName'] ?? s.fullName}';
    final email = '${me['email'] ?? ''}';
    final initials = name.trim().isEmpty
        ? '?'
        : name
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((w) => w.characters.first.toUpperCase())
            .join();

    return Column(
      children: [
        _Header(title: 'Account', subtitle: '${_deskName(s.role)} · ${s.fullName}'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            children: [
              // Who it is.
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _brandPale,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _lime.withOpacity(0.6)),
                ),
                child: Row(children: [
                  Container(
                    width: 54,
                    height: 54,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                        color: _lime, shape: BoxShape.circle),
                    child: Text(initials,
                        style: _title(19,
                            weight: FontWeight.w800, color: _onLime)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name, style: _title(17)),
                        const SizedBox(height: 4),
                        _Chip(_deskName(s.role), bg: _white, fg: _brandDark),
                      ],
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 12),

              // The details.
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                decoration: _box,
                child: Column(children: [
                  _row(Icons.phone_iphone_rounded, 'Phone',
                      '${me['phone'] ?? s.phone}'),
                  if (email.isNotEmpty && !email.endsWith('.invalid'))
                    _row(Icons.mail_outline_rounded, 'Email', email),
                  _row(Icons.badge_outlined, 'Desk', _deskName(s.role)),
                  if ('${me['memberSince'] ?? ''}'.isNotEmpty)
                    _row(Icons.event_available_rounded, 'Working since',
                        _day('${me['memberSince']}')),
                  _row(Icons.verified_user_outlined, 'Account',
                      '${me['status'] ?? 'active'}' == 'active'
                          ? 'Active'
                          : 'Stopped'),
                ]),
              ),
              const SizedBox(height: 12),

              // What this desk does.
              Container(
                padding: const EdgeInsets.all(18),
                decoration: _box,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your work', style: _title(14.5)),
                    const SizedBox(height: 8),
                    for (final j in _jobs(s.role))
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(children: [
                          const Icon(Icons.check_circle_rounded,
                              size: 16, color: _green),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(j,
                                  style: _txt(13, color: _inkSoft))),
                        ]),
                      ),
                    const SizedBox(height: 6),
                    Text('Everything you do is saved with your name.',
                        style: _txt(12, color: _mid)),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Help and the shop's rules.
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: _box,
                child: Column(children: [
                  _link(Icons.privacy_tip_outlined, 'Privacy policy',
                      '$_panelBase/privacy'),
                  const Divider(height: 1, color: _hairline),
                  _link(Icons.desktop_windows_outlined, 'Open the web panel',
                      _panelBase),
                  const Divider(height: 1, color: _hairline),
                  // Sends a message to this phone, to see that alerts work.
                  _Pressable(
                    scale: 0.98,
                    onTap: () async {
                      try {
                        await _apiPost('/api/push/test', {});
                        if (context.mounted) {
                          _toast(context, 'Sent. A message comes in a few seconds.');
                        }
                      } on _ApiError catch (e) {
                        if (context.mounted) _toast(context, e.message, bad: true);
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Row(children: [
                        const Icon(Icons.notifications_active_rounded, size: 18, color: _brand),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text('Test notifications',
                                style: _txt(13.5, weight: FontWeight.w600, color: _ink))),
                        const Icon(Icons.chevron_right_rounded, size: 18, color: _light),
                      ]),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 8),
              Text(
                  'The manager opens and closes staff accounts. '
                  'To change your details or close your account, ask the manager.',
                  style: _txt(12, color: _mid, height: 1.45)),
              const SizedBox(height: 16),
              _BigButton('Sign out', widget.onSignOut,
                  tint: _ember, soft: true),
              const SizedBox(height: 8),
              Text('Signing out returns this phone to the shop.',
                  textAlign: TextAlign.center, style: _txt(12, color: _mid)),
              const _VersionLine(),
            ],
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  STORE — FIND AN ORDER, DELIVER WHAT IS DUE
//
//  Scan the QR on the customer's receipt (or type the number). The
//  order comes up with what was sold, what has already gone and what is
//  still to deliver. The store sets how many go now and confirms; only
//  that comes off the stock book, and the manager sees every delivery.
// ═══════════════════════════════════════════════════════════════

class _FindOrderTab extends StatefulWidget {
  const _FindOrderTab({required this.onExpired});
  final Future<void> Function() onExpired;

  @override
  State<_FindOrderTab> createState() => _FindOrderTabState();
}

class _FindOrderTabState extends State<_FindOrderTab> {
  final _no = TextEditingController();
  Map<String, dynamic>? _order;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _no.dispose();
    super.dispose();
  }

  Future<void> _find([String? code]) async {
    final raw = (code ?? _no.text).trim();
    if (raw.isEmpty) return;
    _no.text = raw;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r =
          await _apiGet('/api/store/lookup?no=${Uri.encodeComponent(raw)}');
      if (!mounted) return;
      setState(() {
        _order = (r['order'] as Map).cast<String, dynamic>();
        _busy = false;
      });
    } on _ApiError catch (e) {
      if (!mounted) return;
      if (e.unauthorised) {
        await widget.onExpired();
        return;
      }
      setState(() {
        _order = null;
        _error = e.message;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          _Header(
            title: 'Give out',
            guide: 'store',
              subtitle:
                  '${_deskName(_Session().role)} · ${_Session().fullName}'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
              children: [
                // First: find an order by its number.
                Row(children: [
                  Expanded(
                    child: _Field(
                      controller: _no,
                      hint: 'Order number, e.g. ORD-115',
                      capitalisation: TextCapitalization.characters,
                    ),
                  ),
                  const SizedBox(width: 10),
                  _SmallButton('Find', () => _find()),
                ]),
                if (_order != null && !_busy)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => setState(() {
                        _order = null;
                        _error = null;
                        _no.clear();
                      }),
                      child: Text('Back to the list',
                          style: _txt(14, weight: FontWeight.w700, color: _brand)),
                    ),
                  ),
                if (_busy)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                        child: CircularProgressIndicator(color: _lime)),
                  ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Text(_error!, style: _txt(13.5, color: _ember, height: 1.4)),
                ],
                if (_order != null && !_busy) ...[
                  const SizedBox(height: 16),
                  _Delivery(
                    order: _order!,
                    onDone: (msg) async {
                      _toast(context, msg);
                      await _find();
                    },
                  ),
                ],
                // The orders waiting to be given out, right here: no
                // need to know the number or open another tab.
                if (_order == null) ...[
                  const SizedBox(height: 18),
                  const _StockInBox(),
                  const _StoreQueue(),
                  const SizedBox(height: 8),
                  const _ReturnsBox(),
                ],
              ],
            ),
          ),
        ],
      );
}

// ═══════════════════════════════════════════════════════════════
//  APPROVE STOCK: the manager lists new stock, the store counts it,
//  Accounts types the EFRIS number, the Venus invoice and remarks.
//  Then the stock goes up.
// ═══════════════════════════════════════════════════════════════

class _StockInBox extends StatefulWidget {
  const _StockInBox();

  @override
  State<_StockInBox> createState() => _StockInBoxState();
}

class _StockInBoxState extends State<_StockInBox> with _Live<_StockInBox> {
  @override
  void onPulse() => _load();

  List<Map<String, dynamic>> _list = const [];
  // Approved already: Accounts can correct the invoice on these.
  List<Map<String, dynamic>> _past = const [];
  bool get _store => _Session().role == 'store';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet(_store ? '/api/store/stock-in' : '/api/accounts/stock-in');
      if (!mounted) return;
      setState(() {
          _list = [
            for (final x in (r['lists'] as List? ?? const [])) (x as Map).cast<String, dynamic>(),
          ];
          _past = [
            for (final x in (r['done'] as List? ?? const [])) (x as Map).cast<String, dynamic>(),
          ];
        });
    } on _ApiError {
      // Older website, or offline: nothing to show.
    }
  }

  Future<void> _open(Map<String, dynamic> l) async {
    final msg = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => _StockInSheet(list: l, store: _store),
    );
    if (msg != null && mounted) {
      _toast(context, msg);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_list.isEmpty) return _past.isEmpty ? const SizedBox.shrink() : _fixRow();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(child: Text('Approve stock', style: _title(19))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: _lime, borderRadius: BorderRadius.circular(18)),
            child: Text('${_list.length}', style: _txt(14, weight: FontWeight.w800, color: _onLime)),
          ),
        ]),
        const SizedBox(height: 10),
        for (final (i, l) in _list.indexed)
          _rise(
              _Pressable(
                scale: 0.98,
                onTap: () => _open(l),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  decoration: BoxDecoration(
                    color: _white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: _lime, width: 2),
                  ),
                  child: Row(children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: _brandPale, borderRadius: BorderRadius.circular(14)),
                      child: const Icon(Icons.move_to_inbox_rounded, color: _brand, size: 24),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${l['number']}', style: _title(18)),
                        Text(
                            [
                              '${_int(l['count'])} items',
                              if (!_store) _ugx(_int(l['total'])),
                              _when(l['createdAt']?.toString()),
                            ].join(' · '),
                            style: _txt(13.5, color: _mid)),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded, size: 28, color: _brand),
                  ]),
                ),
              ),
              i),
        if (_past.isNotEmpty) _fixRow(),
      ]),
    );
  }

  /// A small line: the way to an invoice that was typed wrong.
  Widget _fixRow() => _Pressable(
        scale: 0.98,
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          builder: (_) => _InvoicesSheet(_past),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 12),
          child: Row(children: [
            const Icon(Icons.edit_note_rounded, size: 20, color: _brand),
            const SizedBox(width: 6),
            Expanded(
              child: Text('Correct a stock invoice',
                  style: _txt(13.5, weight: FontWeight.w700, color: _brand)),
            ),
            const Icon(Icons.chevron_right_rounded, size: 20, color: _light),
          ]),
        ),
      );
}

/// Stock already approved, newest first, each with its Venus invoice and
/// a way to correct it. Only the number changes, never the stock.
class _InvoicesSheet extends StatefulWidget {
  const _InvoicesSheet(this.lists);
  final List<Map<String, dynamic>> lists;

  @override
  State<_InvoicesSheet> createState() => _InvoicesSheetState();
}

class _InvoicesSheetState extends State<_InvoicesSheet> {
  late final List<Map<String, dynamic>> _lists = [...widget.lists];
  bool _busy = false;
  // Said here: a message at the foot of the page is behind this sheet.
  String? _said;
  bool _bad = false;

  Future<void> _fix(int i) async {
    final l = _lists[i];
    final to = await _askNumber(context,
        title: 'Correct ${l['number']}',
        note: 'Type the right invoice. The stock does not change.',
        hint: 'Invoice from Venus',
        old: '${l['invoice'] ?? ''}',
        min: 2);
    if (to == null || !mounted) return;
    setState(() {
      _busy = true;
      _said = null;
    });
    try {
      final r = await _apiPost('/api/accounts/stock-in/${l['id']}/invoice', {'invoice': to});
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _bad = false;
        _said = '${l['number']}: invoice corrected.';
        _lists[i] = (r['list'] as Map).cast<String, dynamic>();
      });
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _bad = true;
        _said = e.code == 'rest_no_route'
            ? 'The website needs its new update first.'
            : e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) => _Sheet(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              18, 6, 18, MediaQuery.paddingOf(context).bottom + 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Stock invoices', style: _title(21)),
            const SizedBox(height: 4),
            Text('Typed wrong? Put the right number.', style: _txt(13, color: _mid)),
            if (_said != null) ...[
              const SizedBox(height: 10),
              Text(_said!,
                  style: _txt(13.5, weight: FontWeight.w700, color: _bad ? _ember : _green)),
            ],
            const SizedBox(height: 12),
            for (final (i, l) in _lists.indexed)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: _tile, borderRadius: BorderRadius.circular(14)),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Invoice ${'${l['invoice'] ?? ''}'.isEmpty ? 'none' : l['invoice']}',
                          style: _txt(14.5, weight: FontWeight.w800, color: _ink)),
                      Text(
                          [
                            '${l['number']}',
                            if ('${l['efris'] ?? ''}'.isNotEmpty) 'EFRIS ${l['efris']}',
                            _ugx(_int(l['total'])),
                            _when(l['accountsAt']?.toString()),
                          ].where((x) => x.isNotEmpty).join(' · '),
                          style: _txt(12, color: _mid)),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  _Pressable(
                    scale: 0.95,
                    onTap: _busy ? null : () => _fix(i),
                    child: const _Chip('Correct', bg: _brandPale, fg: _brandDark),
                  ),
                ]),
              ),
          ]),
        ),
      );
}

/// Store: count each item, put remarks (less, damaged), approve.
/// Accounts: see the list, type the EFRIS number, the Venus invoice and
/// remarks, approve.
class _StockInSheet extends StatefulWidget {
  const _StockInSheet({required this.list, required this.store});
  final Map<String, dynamic> list;
  final bool store;

  @override
  State<_StockInSheet> createState() => _StockInSheetState();
}

class _StockInSheetState extends State<_StockInSheet> {
  late final List<Map<String, dynamic>> _items = [
    for (final x in (widget.list['items'] as List? ?? const [])) (x as Map).cast<String, dynamic>(),
  ];
  late final Map<int, TextEditingController> _got = {
    for (final i in _items) _int(i['productId']): TextEditingController(text: _qtyText(_num(i['qty']))),
  };
  late final Map<int, TextEditingController> _why = {
    for (final i in _items) _int(i['productId']): TextEditingController(),
  };
  final _invoice = TextEditingController();
  final _efris = TextEditingController();
  final _remarks = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _efris.dispose();
    _remarks.dispose();
    for (final c in [..._got.values, ..._why.values]) {
      c.dispose();
    }
    _invoice.dispose();
    super.dispose();
  }

  double _counted(Map<String, dynamic> i) {
    final t = _got[_int(i['productId'])]!.text.trim();
    return t.isEmpty ? 0 : _num(t);
  }

  bool get _ok {
    if (_busy) return false;
    if (!widget.store) {
      return _efris.text.trim().length >= 3 &&
          _invoice.text.trim().length >= 2 &&
          _remarks.text.trim().length >= 2;
    }
    for (final i in _items) {
      final c = _counted(i);
      if (c < 0 || c > _num(i['qty']) + 0.001) return false;
    }
    return true;
  }

  Future<void> _approve() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final id = widget.list['id'];
    try {
      if (widget.store) {
        await _apiPost('/api/store/stock-in/$id/approve', {
          'items': [
            for (final i in _items)
              {
                'productId': i['productId'],
                'received': _counted(i),
                'note': _why[_int(i['productId'])]!.text.trim(),
              }
          ],
        });
      } else {
        await _apiPost('/api/accounts/stock-in/$id/approve', {
          'efris': _efris.text.trim(),
          'invoice': _invoice.text.trim(),
          'note': _remarks.text.trim(),
        });
      }
      HapticFeedback.mediumImpact();
      if (mounted) {
        _Shut(context).pop(widget.store
            ? 'Approved. It goes to Accounts now.'
            : 'Approved. The stock is updated.');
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

  /// Who supplied it, and what the manager said about it.
  List<Widget> _words(Map<String, dynamic> i) => [
        if ('${i['supplier'] ?? ''}'.isNotEmpty)
          Text('Supplier: ${i['supplier']}', style: _txt(12.5, color: _inkSoft)),
        if ('${i['remark'] ?? ''}'.isNotEmpty)
          Text('Remarks: ${i['remark']}', style: _txt(12.5, color: _inkSoft)),
      ];

  /// Ready words for the remarks: one tap, no typing. A second tap
  /// takes the word out again.
  Widget _quick(TextEditingController c, List<String> words) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Wrap(spacing: 8, runSpacing: 8, children: [
          for (final w in words)
            _Pressable(
              scale: 0.95,
              onTap: () => setState(() => c.text = c.text.trim() == w ? '' : w),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  color: c.text.trim() == w ? _lime : _white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: c.text.trim() == w ? _lime : _hairline, width: 1.5),
                ),
                child: Text(w, style: _txt(13, weight: FontWeight.w700, color: _ink)),
              ),
            ),
        ]),
      );

  Widget _line(Map<String, dynamic> i) {
    final id = _int(i['productId']);
    final sent = _num(i['qty']);
    final unit = '${i['unit'] ?? 'pc'}';
    if (!widget.store) {
      final less = _num(i['less']);
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: less > 0 ? _amberPale : _white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${i['name']}', style: _txt(14.5, weight: FontWeight.w800, color: _ink)),
              Text('Sent ${_qtyText(sent)} · Got ${_qtyText(_num(i['received']))} $unit × ${_ugx(_int(i['cost']))}',
                  style: _txt(12.5, color: _mid)),
              Text('Sell ${_ugx(_int(i['price']))}', style: _txt(12.5, color: _mid)),
              ..._words(i),
              if ('${i['note'] ?? ''}'.isNotEmpty)
                Text('Store: ${i['note']}', style: _txt(12.5, weight: FontWeight.w800, color: _amber)),
            ]),
          ),
          Text(_ugx(_int(i['total'])), style: _txt(14, weight: FontWeight.w800, color: _ink)),
        ]),
      );
    }
    final c = _counted(i);
    final less = sent - c;
    final over = c > sent + 0.001;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: less > 0.001 || over ? _amberPale : _white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _hairline),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${i['name']}', style: _txt(15, weight: FontWeight.w800, color: _ink)),
        const SizedBox(height: 2),
        Text('List says: ${_qtyText(sent)} $unit', style: _txt(13, color: _mid)),
        ..._words(i),
        const SizedBox(height: 8),
        Row(children: [
          Text('Came: ', style: _txt(14, weight: FontWeight.w700, color: _ink)),
          const SizedBox(width: 6),
          SizedBox(
            width: 110,
            child: _Field(
              controller: _got[id]!,
              hint: '0',
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: 8),
          Text(unit, style: _txt(14, color: _mid)),
        ]),
        if (over)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('More than the list. Ask the manager.',
                style: _txt(13, weight: FontWeight.w800, color: _ember)),
          )
        else if (less > 0.001)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('Less by ${_qtyText(less)} $unit',
                style: _txt(14, weight: FontWeight.w800, color: _amber)),
          ),
        const SizedBox(height: 12),
        Text('Remarks', style: _txt(13.5, weight: FontWeight.w800, color: _ink)),
        const SizedBox(height: 6),
        _Field(
          controller: _why[id]!,
          hint: 'Example: 2 damaged',
          maxLength: 200,
          capitalisation: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
        ),
        _quick(_why[id]!, const ['Less', 'Damaged', 'Wrong item']),
        if (RegExp(r'damage|broken|\bless\b', caseSensitive: false).hasMatch(_why[id]!.text))
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('In "Came", count only the good ones.',
                style: _txt(13, weight: FontWeight.w700, color: _amber)),
          ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => _Sheet(
        foot: _foot(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Approve stock ${widget.list['number']}', style: _title(21, weight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
                widget.store
                    ? 'Count what came. Less or damaged? Say it in Remarks.'
                    : 'Counted by ${widget.list['storeBy'] ?? 'the store'}.',
                style: _txt(13.5, color: _mid, height: 1.4)),
            if ('${widget.list['note'] ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Note: ${widget.list['note']}', style: _txt(13, color: _inkSoft)),
            ],
            const SizedBox(height: 14),
            for (final i in _items) _line(i),
          ]),
        ),
      );

  /// The total, the numbers, the remarks and the button: always in
  /// sight, however long the list is.
  Widget _foot(BuildContext context) => Padding(
          padding: EdgeInsets.fromLTRB(
              20, 12, 20, MediaQuery.paddingOf(context).bottom + 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (!widget.store) ...[
              // The keyboard is open: its room is for the boxes.
              if (MediaQuery.viewInsetsOf(context).bottom < 1) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(color: _tile, borderRadius: BorderRadius.circular(14)),
                child: Row(children: [
                  Expanded(child: Text('Total', style: _txt(15, weight: FontWeight.w800, color: _ink))),
                  Text(_ugx(_int(widget.list['total'])), style: _title(18)),
                ]),
              ),
              const SizedBox(height: 10),
              ],
              Row(children: [
                Expanded(child: _number('EFRIS number', _efris)),
                const SizedBox(width: 10),
                Expanded(child: _number('Venus invoice', _invoice)),
              ]),
              const SizedBox(height: 10),
              Text('Remarks', style: _txt(13.5, weight: FontWeight.w800, color: _ink)),
              const SizedBox(height: 6),
              _Field(
                controller: _remarks,
                hint: 'Example: All good',
                maxLength: 500,
                capitalisation: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
              ),
              _quick(_remarks, const ['All good', 'Less', 'Damaged']),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: _txt(13.5, weight: FontWeight.w700, color: _ember)),
            ],
            if (!widget.store || _error != null) const SizedBox(height: 12),
            _BigButton('Approve stock', _ok ? _approve : null, busy: _busy),
          ]),
        );

  /// A box for one number, with its name over it.
  Widget _number(String label, TextEditingController c) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _txt(13.5, weight: FontWeight.w800, color: _ink)),
          const SizedBox(height: 6),
          _Field(
            controller: c,
            hint: 'Number',
            maxLength: 64,
            capitalisation: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
          ),
        ],
      );
}

/// Orders the store must give out, newest first. Tap one to open it.
class _StoreQueue extends StatefulWidget {
  const _StoreQueue();

  @override
  State<_StoreQueue> createState() => _StoreQueueState();
}

class _StoreQueueState extends State<_StoreQueue> with _Live<_StoreQueue> {
  @override
  void onPulse() => _load();

  List<Map<String, dynamic>>? _list;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/store/queue');
      if (!mounted) return;
      setState(() {
        _list = [
          for (final x in (r['orders'] as List? ?? const []))
            (x as Map).cast<String, dynamic>(),
        ];
        _error = null;
      });
    } on _ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _open(Map<String, dynamic> o) async {
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
    elevation: 0,
      builder: (_) => _DeliverSheet(orderNo: '${o['order_no']}'),
    );
    if (done == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final list = _list;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(child: Text('To give out', style: _title(19))),
        if (list != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
                color: list.isEmpty ? _greenPale : _lime,
                borderRadius: BorderRadius.circular(18)),
            child: Text('${list.length}',
                style: _txt(14, weight: FontWeight.w800, color: _onLime)),
          ),
        const SizedBox(width: 6),
        _Pressable(
          scale: 0.9,
          onTap: _load,
          child: const Padding(
            padding: EdgeInsets.all(6),
            child: Icon(Icons.refresh_rounded, size: 22, color: _mid),
          ),
        ),
      ]),
      const SizedBox(height: 10),
      if (list == null && _error == null)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator(color: _lime)),
        )
      else if (_error != null)
        Text(_error!, style: _txt(14, color: _ember))
      else if (list!.isEmpty)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: _white, borderRadius: BorderRadius.circular(18)),
          child: Row(children: [
            const Icon(Icons.check_circle_rounded, color: _green, size: 26),
            const SizedBox(width: 10),
            Expanded(child: Text('Nothing to give out now.', style: _txt(15, color: _ink))),
          ]),
        )
      else
        for (final (i, o) in list.indexed)
          _rise(
              _Pressable(
                scale: 0.98,
                onTap: () => _open(o),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                        color: o['store_received'] == null ? _lime : _hairline,
                        width: o['store_received'] == null ? 2 : 1),
                  ),
                  child: Row(children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                          color: _brandPale, borderRadius: BorderRadius.circular(14)),
                      child: const Icon(Icons.inventory_2_rounded, color: _brand, size: 21),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Text('${o['order_no']}', style: _title(17)),
                          if (o['store_received'] == null) ...[
                            const SizedBox(width: 6),
                            const _Chip('New', bg: _lime, fg: _onLime),
                          ],
                        ]),
                        Text(
                            [
                              '${o['company_name'] ?? o['ordered_by_name'] ?? ''}',
                              '${_qtyText(_num(o['item_count']))} ${_num(o['item_count']) == 1 ? 'item' : 'items'}',
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _txt(13.5, weight: FontWeight.w600, color: _inkSoft)),
                        if (_orderedBy(o).isNotEmpty)
              Text('Ordered by ${_orderedBy(o)}',
                  style: _txt(12.5, weight: FontWeight.w700, color: _brandDark)),
                        if ('${o['item_names'] ?? ''}'.isNotEmpty)
                          Text('${o['item_names']}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: _txt(13, color: _mid)),
                      ]),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: _lime, borderRadius: BorderRadius.circular(14)),
                      child: Text('Give', style: _txt(14, weight: FontWeight.w800, color: _onLime)),
                    ),
                  ]),
                ),
              ),
              i),
    ]);
  }
}

/// One order at the store: what was sold, what has gone, what is due,
/// and how many go now.
class _Delivery extends StatefulWidget {
  const _Delivery({required this.order, required this.onDone});
  final Map<String, dynamic> order;
  final Future<void> Function(String message) onDone;

  @override
  State<_Delivery> createState() => _DeliveryState();
}

class _DeliveryState extends State<_Delivery> {
  final Map<int, double> _now = {};
  final _who = TextEditingController();
  bool _busy = false;
  String? _error;

  List<Map<String, dynamic>> get _items =>
      ((widget.order['items'] as List?) ?? const [])
          .map((x) => (x as Map).cast<String, dynamic>())
          .toList();

  @override
  void initState() {
    super.initState();
    for (final i in _items) {
      _now[_int(i['id'])] = _num(i['qty_to_deliver']);
    }
    // Opening the order is seeing it: no extra button to tap.
    if (widget.order['canRelease'] == true && !_received) {
      Future.microtask(_markReceived);
    }
  }

  @override
  void dispose() {
    _who.dispose();
    super.dispose();
  }

  double get _going => _now.values.fold(0.0, (a, b) => a + b);

  // Step 1: the store says it has the order.
  bool _gotIt = false;
  bool get _received => widget.order['store_received'] != null || _gotIt;

  Future<void> _markReceived() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _apiPost(
          '/api/store/orders/${_int(widget.order['id'])}/received', {});
      HapticFeedback.mediumImpact();
      if (mounted) {
        setState(() {
          _busy = false;
          _gotIt = true;
        });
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

  // Step 2: release, with a photo of the goods on the truck.
  Future<void> _confirm() async {
    final names = {for (final i in _items) _int(i['id']): '${i['product_name']}'};
    final lines = {
      for (final e in _now.entries)
        if (e.value > 0) '${e.key}': e.value,
    };
    final going = [
      for (final e in _now.entries)
        if (e.value > 0) '${_qtyText(e.value)} ${names[e.key] ?? ''}',
    ].join(', ');
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
    elevation: 0,
      builder: (_) => _ReleaseSheet(
        orderId: _int(widget.order['id']),
        orderNo: '${widget.order['order_no']}',
        lines: lines,
        collectedBy: _who.text.trim(),
        going: going,
      ),
    );
    if (done == true) {
      await widget.onDone('Given. The manager has been told.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final can = o['canRelease'] == true;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Text('${o['order_no']}',
                style: _title(20, weight: FontWeight.w800)),
            const Spacer(),
            if (_seesMoney) Text(_ugx(_int(o['total'])), style: _title(16)),
          ]),
          const SizedBox(height: 4),
          Text('${o['company_name'] ?? o['ordered_by_name'] ?? ''}',
              style: _txt(13.5, weight: FontWeight.w600)),
          if (_orderedBy(o).isNotEmpty)
              Text('Ordered by ${_orderedBy(o)}',
                  style: _txt(13, weight: FontWeight.w700, color: _brandDark)),
          if (o['collector'] is Map) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _bluePale,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(children: [
                const Icon(Icons.two_wheeler_rounded, size: 22, color: _blue),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Give only to: ${(o['collector'] as Map)['name']}',
                          style: _txt(13.5, weight: FontWeight.w800, color: _ink)),
                      Text(
                          '${(o['collector'] as Map)['vehicle']} ${(o['collector'] as Map)['plate']} · ${(o['collector'] as Map)['phone']}',
                          style: _txt(12.5, weight: FontWeight.w600, color: _blue)),
                    ],
                  ),
                ),
              ]),
            ),
          ],
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: can ? _greenPale : _emberPale,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text('${o['advice'] ?? ''}',
                style: _txt(13.5,
                    weight: FontWeight.w600, color: can ? _green : _ember)),
          ),
          const SizedBox(height: 12),
          // The order as a table: each item and how many.
          Container(
            decoration: BoxDecoration(
              color: _white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _hairline),
            ),
            child: Column(children: [
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                decoration: const BoxDecoration(
                  color: _tile,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
                ),
                child: Row(children: [
                  Expanded(child: Text('ITEM', style: _txt(12, weight: FontWeight.w800, color: _mid))),
                  SizedBox(
                    width: 84,
                    child: Text('QTY', textAlign: TextAlign.right, style: _txt(12, weight: FontWeight.w800, color: _mid)),
                  ),
                ]),
              ),
              for (final (n, i) in _items.indexed)
                Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  decoration: BoxDecoration(
                    border: n == 0 ? null : const Border(top: BorderSide(color: _hairline)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(
                        child: Text('${i['product_name']}',
                            style: _txt(14, weight: FontWeight.w700, color: _ink)),
                      ),
                      SizedBox(
                        width: 84,
                        child: Text('${_qtyText(_num(i['quantity']))} ${i['unit'] ?? ''}'.trim(),
                            textAlign: TextAlign.right,
                            style: _txt(15, weight: FontWeight.w800, color: _ink)),
                      ),
                    ]),
                    // Part given already: what is left to give.
                    if (_num(i['qty_released']) > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                            'Given ${_qtyText(_num(i['qty_released']))} · Left ${_qtyText(_num(i['qty_to_deliver']))}',
                            style: _txt(12, color: _mid)),
                      ),
                    if (can && _received && _num(i['qty_to_deliver']) > 0)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(children: [
                          Text('Give now', style: _txt(12.5, weight: FontWeight.w700, color: _inkSoft)),
                          const Spacer(),
                          _Pressable(
                            scale: 0.85,
                            onTap: () => setState(() {
                              final id = _int(i['id']);
                              _now[id] = ((_now[id] ?? 0) - _step(i)).clamp(0.0, _num(i['qty_to_deliver']));
                            }),
                            child: const Icon(Icons.remove_circle_outline_rounded, size: 26, color: _mid),
                          ),
                          SizedBox(
                            width: 44,
                            child: Text(_qtyText(_now[_int(i['id'])] ?? 0),
                                textAlign: TextAlign.center,
                                style: _title(16, weight: FontWeight.w800)),
                          ),
                          _Pressable(
                            scale: 0.85,
                            onTap: () => setState(() {
                              final id = _int(i['id']);
                              _now[id] = ((_now[id] ?? 0) + _step(i)).clamp(0.0, _num(i['qty_to_deliver']));
                            }),
                            child: const Icon(Icons.add_circle_outline_rounded, size: 26, color: _brand),
                          ),
                        ]),
                      ),
                  ]),
                ),
            ]),
          ),
          if (can && !_received) ...[
            const SizedBox(height: 8),
            if (_error != null) ...[
              Text(_error!, style: _txt(13, color: _ember, height: 1.4)),
              const SizedBox(height: 8),
            ],
            _error != null
                ? _BigButton('Try again', _markReceived, busy: _busy, tint: _lime)
                : const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator(color: _lime)),
                  ),
          ],
          if (can && _received) ...[
            const SizedBox(height: 8),
            _Field(
              controller: _who,
              hint: 'Who is collecting? (optional)',
              capitalisation: TextCapitalization.words,
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: _txt(13, color: _ember, height: 1.4)),
            ],
            const SizedBox(height: 12),
            _BigButton(
              _going == 0
                  ? 'Choose what goes now'
                  : 'Give out',
              _going == 0 ? null : _confirm,
              busy: _busy,
              tint: _lime,
            ),
            // Not on the shelf: give less, or close the order.
            Center(
              child: TextButton.icon(
                onPressed: _busy ? null : _short,
                icon: const Icon(Icons.remove_shopping_cart_rounded, size: 20, color: _ember),
                label: Text(
                    _items.any((i) => _num(i['qty_released']) > 0)
                        ? 'No more to give. Close order'
                        : 'We do not have it all',
                    style: _txt(15, weight: FontWeight.w800, color: _ember)),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _short() async {
    final done = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => _ShortSheet(order: widget.order),
    );
    if (done != null && mounted) await widget.onDone(done);
  }
}

/// The store does not have it all: how many it CAN give of each item.
/// All 0 closes the order. Accounts and the manager are told to check
/// the stock; Accounts gives back the money.
class _ShortSheet extends StatefulWidget {
  const _ShortSheet({required this.order});
  final Map<String, dynamic> order;

  @override
  State<_ShortSheet> createState() => _ShortSheetState();
}

class _ShortSheetState extends State<_ShortSheet> {
  final Map<int, double> _have = {};
  final _why = TextEditingController();
  bool _busy = false;
  String? _error;

  List<Map<String, dynamic>> get _items =>
      ((widget.order['items'] as List?) ?? const [])
          .map((x) => (x as Map).cast<String, dynamic>())
          .where((i) => _num(i['qty_to_deliver']) > 0)
          .toList();

  @override
  void initState() {
    super.initState();
    for (final i in _items) {
      // Some went already: the rest is not there, so it starts at 0.
      _have[_int(i['id'])] = _some ? 0 : _num(i['qty_to_deliver']);
    }
  }

  /// Some of the order was given before.
  bool get _some => ((widget.order['items'] as List?) ?? const [])
      .any((i) => _num((i as Map)['qty_released']) > 0);

  @override
  void dispose() {
    _why.dispose();
    super.dispose();
  }

  bool get _none => _have.values.every((v) => v <= 0);
  bool get _changed =>
      _items.any((i) => (_have[_int(i['id'])] ?? 0) < _num(i['qty_to_deliver']));

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _apiPost('/api/store/orders/${_int(widget.order['id'])}/short', {
        'have': {for (final e in _have.entries) '${e.key}': e.value},
        'reason': _why.text.trim(),
      });
      HapticFeedback.mediumImpact();
      if (mounted) {
        _Shut(context).pop(_none
            ? 'Order closed. Accounts and the manager are told.'
            : 'Done. Accounts and the manager are told.');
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

  @override
  Widget build(BuildContext context) => _Sheet(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              20, 4, 20, MediaQuery.paddingOf(context).bottom + 20),
          child: SingleChildScrollView(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(_some ? 'How many more do you have?' : 'How many do you have?', style: _title(22)),
              const SizedBox(height: 4),
              Text('Put 0 if there is none.', style: _txt(14, color: _mid)),
              const SizedBox(height: 14),
              for (final i in _items) _row(i),
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                            for (final k in _have.keys.toList()) {
                              _have[k] = 0;
                            }
                          }),
                  child: Text('None at all (close order)',
                      style: _txt(14.5, weight: FontWeight.w700, color: _ember)),
                ),
              ),
              const SizedBox(height: 6),
              _Field(
                controller: _why,
                hint: 'Why? e.g. not on the shelf',
                onChanged: (_) => setState(() {}),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: _txt(13, color: _ember, height: 1.4)),
              ],
              const SizedBox(height: 14),
              _BigButton(
                _none ? 'Close order' : 'Save',
                _changed && _why.text.trim().length >= 3 ? _send : null,
                busy: _busy,
                tint: _ember,
              ),
              const SizedBox(height: 6),
              Text('Accounts and the manager will check the stock.',
                  textAlign: TextAlign.center, style: _txt(12.5, color: _mid)),
            ]),
          ),
        ),
      );

  Widget _row(Map<String, dynamic> i) {
    final id = _int(i['id']);
    final most = _num(i['qty_to_deliver']);
    final n = _have[id] ?? most;
    final st = _step(i);
    Widget b(IconData icon, VoidCallback? tap) => GestureDetector(
          onTap: tap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  tap();
                },
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tap == null ? _tile : icon == Icons.add_rounded ? _lime : _white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFC9D3CB)),
            ),
            child: Icon(icon, size: 24, color: tap == null ? _light : _ink),
          ),
        );
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: n < most ? _amberPale : _tile,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${i['product_name']}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _txt(15, weight: FontWeight.w700, color: _ink)),
            Text('${_some ? 'Left' : 'Ordered'}: ${_qtyText(most)}', style: _txt(12.5, color: _mid)),
          ]),
        ),
        b(Icons.remove_rounded,
            n > 0 ? () => setState(() => _have[id] = n - st < 0 ? 0 : n - st) : null),
        SizedBox(
          width: 48,
          child: Text(_qtyText(n), textAlign: TextAlign.center, style: _title(20)),
        ),
        b(Icons.add_rounded,
            n < most ? () => setState(() => _have[id] = n + st > most ? most : n + st) : null),
      ]),
    );
  }
}

/// Releasing goods: a photo of them loaded on the truck is required, and
/// a comment is optional ("2 damaged", "1 out of stock"). The manager is
/// told, with both. Pops true once released.
class _ReleaseSheet extends StatefulWidget {
  const _ReleaseSheet(
      {required this.orderId,
      required this.orderNo,
      required this.lines,
      required this.collectedBy,
      required this.going});
  final int orderId;
  final String orderNo;
  final Map<String, double> lines;
  final String collectedBy;
  final String going;

  @override
  State<_ReleaseSheet> createState() => _ReleaseSheetState();
}

class _ReleaseSheetState extends State<_ReleaseSheet> {
  Uint8List? _photo;
  String _photoName = 'truck.jpg';
  final _comment = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _take() async {
    try {
      final x = await ImagePicker().pickImage(
          source: ImageSource.camera, maxWidth: 1600, imageQuality: 70);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photo = bytes;
        _photoName = x.name.isEmpty ? 'truck.jpg' : x.name;
        _error = null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'The camera did not open. Try again.');
    }
  }

  Future<void> _release() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final req = http.MultipartRequest('POST',
          Uri.parse(_apiBase).resolve('/api/store/orders/${widget.orderId}/release'))
        ..headers.addAll(_headers())
        ..fields['lines'] = jsonEncode(widget.lines)
        ..fields['collectedBy'] = widget.collectedBy
        ..fields['comment'] = _comment.text.trim()
        ..files.add(http.MultipartFile.fromBytes('photo', _photo!,
            filename: _photoName));
      final res = await http.Response.fromStream(
          await req.send().timeout(const Duration(seconds: 60)));
      _unwrap(res);
      HapticFeedback.mediumImpact();
      if (mounted) _Shut(context).pop(true);
    } on _ApiError catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Cannot reach the shop. Check your internet.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => _Sheet(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              20, 4, 20, MediaQuery.paddingOf(context).bottom + 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Give out ${widget.orderNo}', style: _title(22)),
              const SizedBox(height: 4),
              Text(widget.going, style: _txt(13.5, color: _mid, height: 1.4)),
              const SizedBox(height: 16),
              Text('1. Photo of the goods on the truck',
                  style: _txt(14, weight: FontWeight.w800, color: _ink)),
              const SizedBox(height: 8),
              _Pressable(
                scale: 0.98,
                onTap: _busy ? null : _take,
                child: Container(
                  height: _photo == null ? 150 : 220,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: _brandPale,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: _photo == null
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.photo_camera_rounded,
                                size: 40, color: _brand),
                            const SizedBox(height: 8),
                            Text('Take photo',
                                style: _txt(16,
                                    weight: FontWeight.w800, color: _brandDark)),
                            Text('Needed before you issue',
                                style: _txt(12.5, color: _mid)),
                          ],
                        )
                      : Stack(fit: StackFit.expand, children: [
                          Image.memory(_photo!, cacheWidth: 1100, fit: BoxFit.cover),
                          Positioned(
                            right: 10,
                            bottom: 10,
                            child: _Chip('Take again',
                                bg: _white.withOpacity(0.92), fg: _ink),
                          ),
                        ]),
                ),
              ),
              const SizedBox(height: 16),
              Text('2. Comment (if any)',
                  style: _txt(14, weight: FontWeight.w800, color: _ink)),
              const SizedBox(height: 8),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final t in const [
                  'All complete',
                  '1 damaged',
                  '2 damaged',
                  'Out of stock',
                  'Part given, rest later',
                ])
                  _Pressable(
                    scale: 0.95,
                    onTap: () => setState(() => _comment.text = t),
                    child: _Chip(t,
                        bg: _comment.text == t ? _lime : _tile,
                        fg: _comment.text == t ? _onLime : _inkSoft),
                  ),
              ]),
              const SizedBox(height: 8),
              _Field(
                controller: _comment,
                hint: 'Or type it: what was damaged, missing…',
                maxLines: 2,
                capitalisation: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: _txt(13, color: _ember, height: 1.4)),
              ],
              const SizedBox(height: 16),
              _BigButton(
                _photo == null ? 'Take the photo first' : 'Done',
                _photo == null ? null : _release,
                busy: _busy,
                tint: _lime,
              ),
              const SizedBox(height: 6),
              Text('The manager gets the photo and your comment.',
                  textAlign: TextAlign.center,
                  style: _txt(12, color: _mid)),
            ],
          ),
        ),
      );
}

// ═══════════════════════════════════════════════════════════════
//  RETURNS — the store receives (with a photo), Accounts approves.
// ═══════════════════════════════════════════════════════════════

/// "2 returns waiting": shows only when something is waiting for this desk.
class _ReturnsBox extends StatefulWidget {
  const _ReturnsBox();

  @override
  State<_ReturnsBox> createState() => _ReturnsBoxState();
}

class _ReturnsBoxState extends State<_ReturnsBox> with _Live<_ReturnsBox> {
  @override
  void onPulse() => _load();

  List<Map<String, dynamic>> _list = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/returns');
      if (!mounted) return;
      setState(() => _list = [
            for (final x in (r['returns'] as List? ?? const []))
              (x as Map).cast<String, dynamic>(),
          ]);
    } on _ApiError {
      // Older website, or not this desk's: show nothing.
    }
  }

  Future<void> _open(Map<String, dynamic> r) async {
    final done = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      backgroundColor: Colors.transparent,
    elevation: 0,
      builder: (_) => _ReturnSheet(r),
    );
    if (done == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_list.isEmpty) return const SizedBox.shrink();
    final store = _Session().role == 'store';
    // Three at a time, so the list never hides the rest of the page.
    final shown = _all ? _list : _list.take(3).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Text(store ? 'Returns to take in' : 'Returns to approve',
                style: _title(17)),
          ),
          _Chip('${_list.length}', bg: _amberPale, fg: _amber),
        ]),
        const SizedBox(height: 8),
        for (final r in shown)
          _Pressable(
            scale: 0.98,
            onTap: () => _open(r),
            child: Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: _amberPale,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(children: [
                const Icon(Icons.assignment_return_rounded, size: 24, color: _amber),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${r['orderNo']} · ${r['customer']}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _txt(15, weight: FontWeight.w800, color: _ink)),
                    Text(
                        [
                          for (final i in (r['items'] as List? ?? const []))
                            '${_qtyText(_num((i as Map)['qty']))} ${i['name']}',
                        ].join(', '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _txt(13, color: _inkSoft)),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded, color: _amber),
              ]),
            ),
          ),
        if (_list.length > 3)
          _Pressable(
            scale: 0.97,
            onTap: () => setState(() => _all = !_all),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(_all ? 'Show less' : 'Show ${_list.length - 3} more',
                  textAlign: TextAlign.center,
                  style: _txt(14, weight: FontWeight.w800, color: _amber)),
            ),
          ),
      ]),
    );
  }

  bool _all = false;
}

/// One return: the store receives it with a photo; Accounts approves.
class _ReturnSheet extends StatefulWidget {
  const _ReturnSheet(this.r);
  final Map<String, dynamic> r;

  @override
  State<_ReturnSheet> createState() => _ReturnSheetState();
}

class _ReturnSheetState extends State<_ReturnSheet> {
  Uint8List? _photo;
  /// How many of each item really came back (the store counts).
  late final Map<String, double> _got = {
    for (final i in (widget.r['items'] as List? ?? const []))
      '${(i as Map)['id']}': _num(i['qty']),
  };
  String _photoName = 'return.jpg';
  final _note = TextEditingController();
  final _why = TextEditingController();
  bool _refusing = false;
  bool _busy = false;
  String? _error;

  Map<String, dynamic> get r => widget.r;
  bool get _store => '${r['status']}' == 'asked';

  @override
  void dispose() {
    _note.dispose();
    _why.dispose();
    super.dispose();
  }

  Future<void> _take() async {
    try {
      final x = await ImagePicker().pickImage(
          source: ImageSource.camera, maxWidth: 1600, imageQuality: 70);
      if (x == null) return;
      final bytes = await x.readAsBytes();
      if (!mounted) return;
      setState(() {
        _photo = bytes;
        _photoName = x.name.isEmpty ? 'return.jpg' : x.name;
        _error = null;
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'The camera did not open. Try again.');
    }
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await job();
      HapticFeedback.mediumImpact();
      if (mounted) _Shut(context).pop(true);
    } on _ApiError catch (e) {
      if (mounted) setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (_) {
      if (mounted) setState(() {
        _busy = false;
        _error = 'Cannot reach the shop. Check your internet.';
      });
    }
  }

  Future<void> _receive() => _run(() async {
        final req = http.MultipartRequest('POST',
            Uri.parse(_apiBase).resolve('/api/returns/${r['id']}/receive'))
          ..headers.addAll(_headers())
          ..fields['note'] = _note.text.trim()
          ..fields['got'] = jsonEncode(_got)
          ..files.add(http.MultipartFile.fromBytes('photo', _photo!, filename: _photoName));
        _unwrap(await http.Response.fromStream(
            await req.send().timeout(const Duration(seconds: 60))));
      });

  Future<void> _approve() =>
      _run(() => _apiPost('/api/returns/${r['id']}/approve', {}));

  Future<void> _refuse() => _run(
      () => _apiPost('/api/returns/${r['id']}/refuse', {'reason': _why.text.trim()}));

  /// One item: − count +. Starts at what the customer said.
  Widget _gotRow(Map<String, dynamic> i) {
    final id = '${i['id']}';
    final asked = _num(i['qty']);
    final n = _got[id] ?? asked;
    // Whole items go by 1; metres and kilos can go by a half.
    final st = asked % 1 == 0 ? 1.0 : 0.5;
    Widget b(IconData icon, VoidCallback? tap) => GestureDetector(
          onTap: tap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  tap();
                },
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tap == null ? _tile : icon == Icons.add_rounded ? _lime : _white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFC9D3CB)),
            ),
            child: Icon(icon, size: 24, color: tap == null ? _light : _ink),
          ),
        );
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
      decoration: BoxDecoration(
        color: n < asked ? _amberPale : _greenPale,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${i['name']}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: _txt(15, weight: FontWeight.w700, color: _ink)),
            Text('Asked: ${_qtyText(asked)} ${i['unit'] ?? ''}',
                style: _txt(12.5, color: _mid)),
          ]),
        ),
        b(Icons.remove_rounded,
            n > 0 ? () => setState(() => _got[id] = n - st < 0 ? 0 : n - st) : null),
        SizedBox(
          width: 48,
          child: Text(_qtyText(n), textAlign: TextAlign.center, style: _title(20)),
        ),
        b(Icons.add_rounded,
            n < asked ? () => setState(() => _got[id] = n + st > asked ? asked : n + st) : null),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => _Sheet(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, MediaQuery.paddingOf(context).bottom + 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text('Return ${r['orderNo']}', style: _title(22))),
              GestureDetector(
                onTap: () => _Shut(context).pop(),
                child: const Icon(Icons.close_rounded, size: 26, color: _mid),
              ),
            ]),
            Text('${r['customer']}', style: _txt(14, color: _mid)),
            const SizedBox(height: 14),
            for (final i in (r['items'] as List? ?? const []))
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('${_qtyText(_num((i as Map)['qty']))} ${i['unit'] ?? ''} · ${i['name']}',
                    style: _txt(15, weight: FontWeight.w700, color: _ink)),
              ),
            if (r['amount'] != null) ...[
              const SizedBox(height: 4),
              Text('Off the credit: ${_ugx(_int(r['amount']))}',
                  style: _txt(15, weight: FontWeight.w800, color: _brandDark)),
            ],
            const SizedBox(height: 8),
            Text('Why: ${r['reason']}', style: _txt(14, color: _inkSoft)),
            if ('${r['storeNote'] ?? ''}'.isNotEmpty)
              Text('Store: ${r['storeNote']}', style: _txt(14, color: _amber)),
            if (!_store && r['hasPhoto'] == true) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.network('$_apiBase/api/returns/${r['id']}/photo',
                    headers: _headers(), height: 200, cacheWidth: 1100, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink()),
              ),
            ],
            const SizedBox(height: 16),
            if (_refusing) ...[
              _Field(controller: _why, hint: 'Why? The customer reads this', onChanged: (_) => setState(() {})),
              const SizedBox(height: 12),
              _BigButton('Refuse', _why.text.trim().length >= 3 ? _refuse : null, busy: _busy, tint: _ember),
              TextButton(
                onPressed: () => setState(() => _refusing = false),
                child: Text('Back', style: _txt(14, color: _mid)),
              ),
            ] else if (_store) ...[
              Text('How many came back?', style: _txt(15, weight: FontWeight.w800, color: _ink)),
              const SizedBox(height: 8),
              for (final i in (r['items'] as List? ?? const []))
                _gotRow((i as Map).cast<String, dynamic>()),
              const SizedBox(height: 12),
              Text('1. Photo of the goods', style: _txt(15, weight: FontWeight.w800, color: _ink)),
              const SizedBox(height: 8),
              _Pressable(
                scale: 0.98,
                onTap: _busy ? null : _take,
                child: Container(
                  height: _photo == null ? 140 : 220,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(color: _brandPale, borderRadius: BorderRadius.circular(18)),
                  child: _photo == null
                      ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Icon(Icons.photo_camera_rounded, size: 40, color: _brand),
                          const SizedBox(height: 6),
                          Text('Take photo', style: _txt(16, weight: FontWeight.w800, color: _brandDark)),
                        ])
                      : Image.memory(_photo!, cacheWidth: 1100, fit: BoxFit.cover, width: double.infinity),
                ),
              ),
              const SizedBox(height: 12),
              Text('2. Note (if any)', style: _txt(15, weight: FontWeight.w800, color: _ink)),
              const SizedBox(height: 8),
              _Field(controller: _note, hint: 'e.g. 1 is broken'),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(_error!, style: _txt(13, color: _ember)),
              ],
              const SizedBox(height: 14),
              _BigButton(_photo == null ? 'Take the photo first' : 'Received',
                  _photo == null ? null : _receive, busy: _busy, tint: _lime),
            ] else ...[
              if (_error != null) ...[
                Text(_error!, style: _txt(13, color: _ember)),
                const SizedBox(height: 10),
              ],
              _BigButton('Approve: off the credit', _approve, busy: _busy, tint: _lime),
              const SizedBox(height: 6),
              Text('The goods go back into stock.',
                  textAlign: TextAlign.center, style: _txt(12.5, color: _mid)),
            ],
            if (!_refusing)
              Center(
                child: TextButton(
                  onPressed: _busy ? null : () => setState(() => _refusing = true),
                  child: Text('Refuse', style: _txt(14, weight: FontWeight.w700, color: _ember)),
                ),
              ),
          ]),
        ),
      );
}

/// The To release list opens the same delivery view, by number.
class _DeliverSheet extends StatefulWidget {
  const _DeliverSheet({required this.orderNo});
  final String orderNo;

  @override
  State<_DeliverSheet> createState() => _DeliverSheetState();
}

class _DeliverSheetState extends State<_DeliverSheet> {
  Map<String, dynamic>? _order;
  String? _error;

  @override
  void initState() {
    super.initState();
    _apiGet('/api/store/lookup?no=${Uri.encodeComponent(widget.orderNo)}')
        .then((r) {
      if (mounted) setState(() => _order = (r['order'] as Map).cast<String, dynamic>());
    }).catchError((e) {
      if (mounted) setState(() => _error = '$e');
    });
  }

  @override
  Widget build(BuildContext context) => _Sheet(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              16, 8, 16, MediaQuery.paddingOf(context).bottom + 20),
          child: _order == null
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: _error != null
                      ? Text(_error!, style: _txt(13.5, color: _ember))
                      : const Center(
                          child: CircularProgressIndicator(color: _lime)),
                )
              : _Delivery(
                  order: _order!,
                  onDone: (msg) async {
                    // Say what happened, on the screen behind.
                    _toast(context, msg);
                    _Shut(context).pop(true);
                  },
                ),
        ),
      );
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
          _PayChecks(key: ValueKey(_tick), onDone: _load, tabs: true),
          const SizedBox(height: 12),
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

/// "Payments": a customer says they sent money for their credit (Mobile
/// Money, bank, or someone bringing cash). Each has its own number
/// (PD-00012). Accounts looks for the money, types how much really came,
/// and taps Received (it comes off the credit, with a receipt), or taps
/// Not found (the customer gets an SMS saying why).
///
/// With [tabs], two lists: Not approved (still to check) and Approved.
class _PayChecks extends StatefulWidget {
  const _PayChecks({super.key, this.onDone, this.tabs = false});

  /// Called after one is dealt with, so the list around it can refresh.
  final VoidCallback? onDone;

  /// Show the Not approved / Approved choice (the Payments tab).
  final bool tabs;

  @override
  State<_PayChecks> createState() => _PayChecksState();
}

class _PayChecksState extends State<_PayChecks> with _Live<_PayChecks> {
  @override
  void onPulse() => _load();

  List<Map<String, dynamic>> _list = const [];
  String _show = 'pending'; // pending | confirmed
  int _waiting = 0;
  bool _loaded = false;
  int? _busy;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/credit/notices?status=$_show');
      if (!mounted) return;
      setState(() {
        _loaded = true;
        _waiting = _bn(r['pending']);
        _list = [
          for (final n in (r['notices'] as List? ?? const [])) (n as Map).cast<String, dynamic>(),
        ];
      });
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() => _loaded = true);
      if (widget.tabs) _toast(context, e.message, bad: true);
    }
  }

  void _pick(String s) {
    if (s == _show) return;
    setState(() {
      _show = s;
      _list = const [];
      _loaded = false;
    });
    _load();
  }

  Future<void> _received(Map<String, dynamic> n) async {
    final amount = TextEditingController(text: _MoneyFormatter.show(_bn(n['amount'])));
    int typed() => int.tryParse(amount.text.replaceAll(RegExp('[^0-9]'), '')) ?? 0;
    final ok = await showDialog<String>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          scrollable: true,
          elevation: 0,
          backgroundColor: _white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text('Did the money come?', style: _title(18, weight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  n['how'] == 'someone'
                      ? '${n['number']} · ${n['payer']} brings cash. The customer said ${_ugx(_bn(n['amount']))}.'
                      : '${n['number']} · Check your ${n['how'] == 'bank' ? 'bank' : 'phone'}. Code ${n['ref']}. The customer said ${_ugx(_bn(n['amount']))}.',
                  style: _txt(14, color: _inkSoft, height: 1.45)),
              const SizedBox(height: 14),
              Text('Money received (UGX)', style: _txt(13, weight: FontWeight.w700, color: _ink)),
              const SizedBox(height: 6),
              _Field(
                controller: amount,
                hint: 'Type the amount that came',
                keyboardType: TextInputType.number,
                inputFormatters: [_MoneyFormatter()],
                onChanged: (_) => set(() {}),
              ),
              if (typed() > 0 && typed() != _bn(n['amount']))
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('Not the same as the customer said.',
                      style: _txt(12.5, weight: FontWeight.w700, color: _ember)),
                ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => _Shut(c).pop('later'),
                child: Text('Not yet', style: _txt(14, weight: FontWeight.w700, color: _mid))),
            // No money came -- a mistake, or the same payment told twice.
            TextButton(
                onPressed: () => _Shut(c).pop('none'),
                child: Text('No money', style: _txt(14, weight: FontWeight.w800, color: _ember))),
            TextButton(
                onPressed: typed() < 1 ? null : () => _Shut(c).pop('yes'),
                child: Text('Yes, it came', style: _txt(14, weight: FontWeight.w800, color: _green))),
          ],
        ),
      ),
    );
    final got = typed();
    _later(amount);
    if (!mounted) return;
    // "No money" opens the reason box, so the customer is told why nothing
    // was taken off (for example a payment sent twice by mistake).
    if (ok == 'none') {
      await _notFound(n);
      return;
    }
    if (ok != 'yes') return;
    setState(() => _busy = _bn(n['id']));
    try {
      final r = await _apiPost('/api/credit/notices/${n['id']}/confirm', {'amount': got});
      HapticFeedback.mediumImpact();
      if (mounted) _toast(context, '${_ugx(got)} taken off the credit. Receipt ${r['receiptNo']}.');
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

  Widget _choice(String key, String label, int? count) {
    final on = _show == key;
    return Expanded(
      child: _Pressable(
        scale: 0.97,
        onTap: () => _pick(key),
        child: AnimatedContainer(
          duration: 180.ms,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? _lime : _white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(count != null && count > 0 ? '$label ($count)' : label,
              style: _txt(14, weight: FontWeight.w800, color: on ? _onLime : _ink)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.tabs) {
      if (_list.isEmpty) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _bHead('PAYMENTS TO CHECK', trailing: '${_list.length} waiting'),
          for (final (i, n) in _list.indexed) _rise(_card(n), i),
        ]),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        _choice('pending', 'Not approved', _waiting),
        const SizedBox(width: 8),
        _choice('confirmed', 'Approved', null),
      ]),
      const SizedBox(height: 12),
      if (!_loaded)
        const Padding(
          padding: EdgeInsets.all(30),
          child: Center(child: CircularProgressIndicator(color: _lime)),
        )
      else if (_list.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 40),
          child: Text(_show == 'pending' ? 'No payments to check' : 'No approved payments yet',
              textAlign: TextAlign.center, style: _txt(14, color: _mid)),
        )
      else
        for (final (i, n) in _list.indexed) _rise(_card(n), i),
    ]);
  }

  Widget _card(Map<String, dynamic> n) {
    final someone = n['how'] == 'someone';
    final busy = _busy == _bn(n['id']);
    final done = n['status'] == 'confirmed';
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
                      ? 'Cash · ${n['payer']}${'${n['payerPhone'] ?? ''}'.isNotEmpty ? ' · ${n['payerPhone']}' : ''}${'${n['payerPlate'] ?? ''}'.isNotEmpty ? ' · Car ${n['payerPlate']}' : ''}'
                      : '${n['howLabel']} · ${n['ref']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _txt(11.5, color: _mid)),
            ]),
          ),
          Text(_ugx(_bn(n['amount'])), style: _txt(14, weight: FontWeight.w800, color: _ink)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          _Chip('No. ${n['number'] ?? n['id']}', bg: _tile, fg: _ink),
          const Spacer(),
          if (done)
            Text(
                [
                  if ('${n['receipt'] ?? ''}'.isNotEmpty) 'Receipt ${n['receipt']}',
                  if ('${n['decidedBy'] ?? ''}'.isNotEmpty) 'by ${n['decidedBy']}',
                ].join(' · '),
                style: _txt(11.5, weight: FontWeight.w700, color: _green)),
        ]),
        if (!done) ...[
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
        ],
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
              // Call the customer straight from their profile.
              if ('${a?['phone'] ?? ''}'.isNotEmpty)
                _Pressable(
                  scale: 0.9,
                  onTap: () => launchURL('tel:${a!['phone']}'),
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: _greenPale, borderRadius: BorderRadius.circular(14)),
                    child: const Icon(Icons.call_rounded, size: 21, color: _green),
                  ),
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
              // The buyer's reward, if the shop gives rewards and they have some.
              Builder(builder: (_) {
                final rw = (_d?['reward'] as Map?)?.cast<String, dynamic>();
                final bal = rw == null ? 0 : _bn(rw['balance']);
                if (bal <= 0) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                        color: _brandPale, borderRadius: BorderRadius.circular(14)),
                    child: Row(children: [
                      const Icon(Icons.card_giftcard_rounded, size: 20, color: _brand),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('Points: ${_points(bal)}',
                            style: _txt(13, weight: FontWeight.w700, color: _brandDark)),
                      ),
                      Text(_ugx(bal),
                          style: _title(15, weight: FontWeight.w800, color: _brandDark)),
                    ]),
                  ),
                );
              }),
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


/// The cashier's Loans tab: everyone who owes, and taking a payment.
class _LoansTab extends StatelessWidget {
  const _LoansTab();

  @override
  Widget build(BuildContext context) => Column(children: [
        _Header(title: 'Credit', guide: 'cashier', subtitle: '${_deskName(_Session().role)} · ${_Session().fullName}'),
        Expanded(
          child: _LoansList(top: [
            Text('Tap a customer to take a payment on their credit.', style: _txt(12.5, color: _mid)),
            const SizedBox(height: 12),
          ]),
        ),
      ]);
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

// ═══════════════════════════════════════════════════════════════
//  NEW SALE — the counter till on the Accounts phone
//
//  Pick items, type the invoice number, take cash. A walk-in needs no
//  name. To buy on credit, choose the customer: it goes on their
//  account, also above their limit.
// ═══════════════════════════════════════════════════════════════
class _NewSaleTab extends StatefulWidget {
  const _NewSaleTab();

  @override
  State<_NewSaleTab> createState() => _NewSaleTabState();
}

class _NewSaleTabState extends State<_NewSaleTab> {
  List<Map<String, dynamic>>? _products;
  String? _error;
  bool _busy = false;
  final _search = TextEditingController();
  final _ecn = TextEditingController();
  final Map<int, num> _cart = {};

  // Who is buying, and their credit. Nobody chosen: a walk-in, cash only.
  Map<String, dynamic>? _who;
  Map<String, dynamic>? _loan;
  bool _loanBusy = false;

  @override
  void initState() {
    super.initState();
    _load();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    for (final c in [_search, _ecn]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/products');
      if (!mounted) return;
      setState(() {
        _products = ((r['products'] as List?) ?? const [])
            .map((x) => (x as Map).cast<String, dynamic>())
            .toList();
        _error = null;
      });
    } on _ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Map<String, dynamic>? _prod(int id) {
    for (final p in _products ?? const []) {
      if (_int(p['id']) == id) return p;
    }
    return null;
  }

  int _price(int id) => _int(_prod(id)?['price']);
  int get _total =>
      _cart.entries.fold(0, (n, e) => n + (_price(e.key) * e.value).round());

  void _add(Map<String, dynamic> p) {
    final id = _int(p['id']);
    final have = _num(p['stock_available']);
    setState(() {
      final q = (_cart[id] ?? 0) + 1;
      if (q <= have) _cart[id] = q;
    });
  }

  void _setQty(int id, num q) => setState(() {
        if (q <= 0) {
          _cart.remove(id);
        } else {
          _cart[id] = q;
        }
      });

  Future<void> _typeQty(Map<String, dynamic> p) async {
    final id = _int(p['id']);
    final have = _num(p['stock_available']);
    final c = TextEditingController(text: _qtyText(_cart[id] ?? 0));
    final v = await showDialog<num>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('How many?', style: _title(18)),
        content: _Field(
          controller: c,
          hint: 'e.g. 0.5',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          autofocus: true,
        ),
        actions: [
          TextButton(
              onPressed: () => _Shut(ctx).pop(),
              child: Text('Back',
                  style: _txt(14, weight: FontWeight.w700, color: _mid))),
          TextButton(
              onPressed: () =>
                  _Shut(ctx).pop(num.tryParse(c.text.trim()) ?? 0),
              child: Text('OK',
                  style: _txt(14, weight: FontWeight.w800, color: _brandDark))),
        ],
      ),
    );
    Future.delayed(const Duration(milliseconds: 400), c.dispose);
    if (v == null) return;
    // Snap to halves, and never more than the shelf holds.
    final snapped = (v * 2).round() / 2;
    _setQty(id, snapped < 0 ? 0 : (snapped > have ? have : snapped));
  }

  Future<void> _choose() async {
    final c = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      elevation: 0,
      builder: (_) => const _CustomerSheet(),
    );
    if (c == null || !mounted) return;
    setState(() => _who = c);
    await _loadLoan();
  }

  Future<void> _loadLoan() async {
    final id = _int(_who?['id']);
    setState(() {
      _loan = null;
      _loanBusy = true;
      _error = null;
    });
    try {
      final r = await _apiGet('/api/credit/$id?forSale=1');
      if (!mounted || _int(_who?['id']) != id) return;
      setState(() {
        _loan = (r['account'] as Map?)?.cast<String, dynamic>();
        _loanBusy = false;
      });
    } on _ApiError catch (e) {
      if (!mounted || _int(_who?['id']) != id) return;
      setState(() {
        _loanBusy = false;
        _error = e.message;
      });
    }
  }

  bool get _mayCredit => _loan?['status'] == 'active';

  /// Their credit in one line, and whether to show it red.
  (String, bool) get _creditLine {
    final a = _loan;
    if (a == null) {
      return (_loanBusy ? 'Loading credit…' : 'Credit did not load. Tap to choose again.', false);
    }
    if (!_mayCredit) return ('Credit is stopped. Cash only.', true);
    final late = _int(a['overdue']);
    final left = _int(a['limit']) - _int(a['owed']);
    if (_total > left) {
      return ('Above limit by ${_ugx(_total - left)}. You can still sell.', true);
    }
    if (late > 0) return ('${_ugx(late)} is late. You can still sell.', true);
    return ('Credit left: ${_ugx(left)}', false);
  }

  Future<void> _sell(String method) async {
    if (_busy || _cart.isEmpty || _ecn.text.trim().length < 3) return;
    final credit = method == 'credit';
    if (credit && !_mayCredit) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    // Once the order is made it is kept: trying again must not make two.
    String? made;
    void clear() {
      _busy = false;
      _cart.clear();
      _ecn.clear();
      _who = null;
      _loan = null;
    }

    try {
      final body = <String, dynamic>{
        'items': [
          for (final e in _cart.entries)
            {'productId': e.key, 'quantity': e.value}
        ],
        'fulfilment': 'collect',
        if (_who != null) 'customerId': _int(_who!['id']),
      };
      final r = await _apiPost('/api/cashier/orders', body);
      final order = (r['order'] as Map).cast<String, dynamic>();
      final oid = _int(order['id']);
      made = '${order['order_no'] ?? ''}';
      final r2 = await _apiPost('/api/cashier/orders/$oid/payment', {
        'method': method,
        if (credit) 'paidNow': 0 else 'amountPaid': _int(order['total']),
        'ecn': _ecn.text.trim(),
      });
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      final asked = ((r2['order'] as Map?)?['credit_approval'] as Map?)?['status'];
      setState(clear);
      _toast(
          context,
          asked == 'pending'
              ? '$made waits for the owner.'
              : credit
                  ? 'Sold on credit. $made'
                  : 'Sale done. $made');
      _load();
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        if (made != null) {
          clear();
          _error = '${e.message} $made is saved. Finish it in Orders.';
        } else {
          _busy = false;
          _error = e.message;
        }
      });
    }
  }

  /// Who is buying: a walk-in until a customer is chosen.
  Widget _buyer() {
    final (line, red) = _creditLine;
    return Container(
      decoration: BoxDecoration(
        color: _who != null && red ? _emberPale : _tile,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [
        Expanded(
          child: _Pressable(
            scale: 0.98,
            onTap: _busy ? null : _choose,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
              child: Row(children: [
                const Icon(Icons.person_rounded, size: 21, color: _brand),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_who == null ? 'Walk-in customer' : '${_who!['fullName'] ?? ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _txt(13.5, weight: FontWeight.w700, color: _ink)),
                      Text(_who == null ? 'On credit? Choose the customer' : line,
                          maxLines: 2,
                          style: _txt(12, color: _who != null && red ? _ember : _mid)),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ),
        if (_who == null)
          const Padding(
            padding: EdgeInsets.only(right: 10),
            child: Icon(Icons.chevron_right_rounded, size: 22, color: _light),
          )
        else
          IconButton(
            tooltip: 'Remove customer',
            onPressed: _busy
                ? null
                : () => setState(() {
                      _who = null;
                      _loan = null;
                    }),
            icon: const Icon(Icons.close_rounded, size: 20, color: _mid),
          ),
      ]),
    );
  }

  Widget _roundBtn(IconData icon, VoidCallback? onTap, {bool filled = false}) =>
      _Pressable(
        scale: 0.9,
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          margin: const EdgeInsets.only(left: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: onTap == null ? _tile : (filled ? _lime : _tile),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon,
              size: 22,
              color: onTap == null ? _light : (filled ? _onLime : _ink)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim().toLowerCase();
    final all = _products ?? const <Map<String, dynamic>>[];
    final shown = q.isEmpty
        ? all
        : all
            .where((p) =>
                '${p['name']} ${p['code']} ${p['category_name'] ?? ''}'
                    .toLowerCase()
                    .contains(q))
            .toList();
    return LayoutBuilder(builder: (context, box) => Column(
      children: [
        _Header(
            title: 'New sale',
            subtitle:
                '${_deskName(_Session().role)} · ${_Session().fullName}'),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
          child: _Field(
              controller: _search,
              hint: 'Find an item by name or code',
              onChanged: (_) {}),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(_error!, style: _txt(13, color: _ember)),
          ),
        Expanded(
          child: _products == null
              ? const Center(
                  child: CircularProgressIndicator(color: _lime))
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                  itemCount: shown.length,
                  itemBuilder: (_, i) {
                    final p = shown[i];
                    final id = _int(p['id']);
                    final inCart = _cart[id] ?? 0;
                    final have = _num(p['stock_available']);
                    final price = _int(p['price']);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                      decoration: _cardBox(),
                      child: Row(children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${p['name']}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: _txt(13.5,
                                      weight: FontWeight.w700, color: _ink)),
                              const SizedBox(height: 2),
                              Text(
                                  [
                                    price > 0 ? _ugx(price) : 'No price',
                                    '${_qtyText(have)} ${p['unit'] ?? ''} left',
                                  ].join(' · '),
                                  style: _txt(12, color: _mid)),
                            ],
                          ),
                        ),
                        if (inCart > 0) ...[
                          _roundBtn(Icons.remove_rounded,
                              () => _setQty(id, inCart - 1)),
                          _Pressable(
                            scale: 0.95,
                            onTap: () => _typeQty(p),
                            child: Container(
                              width: 44,
                              alignment: Alignment.center,
                              child:
                                  Text(_qtyText(inCart), style: _title(15)),
                            ),
                          ),
                          _roundBtn(Icons.add_rounded,
                              inCart < have ? () => _setQty(id, inCart + 1) : null),
                        ] else
                          _roundBtn(Icons.add_rounded,
                              price > 0 && have > 0 ? () => _add(p) : null,
                              filled: true),
                      ]),
                    );
                  },
                ),
        ),
        if (_cart.isNotEmpty)
          Container(
            padding: EdgeInsets.fromLTRB(
                14, 12, 14, MediaQuery.paddingOf(context).bottom + 12),
            decoration: const BoxDecoration(
              color: _white,
              border: Border(top: BorderSide(color: _hairline)),
            ),
            // A small phone with the keyboard open: this part scrolls.
            constraints: BoxConstraints(
                maxHeight: (box.maxHeight - (_error == null ? 84 : 130) - 62 - MediaQuery.paddingOf(context).top)
                    .clamp(80.0, double.infinity)),
            child: SingleChildScrollView(child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buyer(),
                const SizedBox(height: 8),
                _Field(
                  controller: _ecn,
                  hint: 'Invoice number from Venus',
                  capitalisation: TextCapitalization.characters,
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 10),
                _BigButton(
                  _ecn.text.trim().length < 3
                      ? 'Type the invoice number first'
                      : 'Cash · ${_ugx(_total)}',
                  _ecn.text.trim().length >= 3 ? () => _sell('cash') : null,
                  busy: _busy,
                ),
                if (_mayCredit && _ecn.text.trim().length >= 3 && !_busy) ...[
                  const SizedBox(height: 8),
                  _Pressable(
                    scale: 0.98,
                    onTap: () => _sell('credit'),
                    child: Container(
                      height: 50,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _brandPale,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text('On credit · ${_ugx(_total)}',
                          maxLines: 1,
                          style: _txt(15.5,
                              weight: FontWeight.w800, color: _brandDark)),
                    ),
                  ),
                ],
              ],
            )),
          ),
      ],
    ));
  }
}

/// Finds a saved customer by name or phone, or saves a new one. Pops
/// the customer tapped or saved.
class _CustomerSheet extends StatefulWidget {
  const _CustomerSheet({this.addOnly = false});

  /// Opens on the new customer form.
  final bool addOnly;

  @override
  State<_CustomerSheet> createState() => _CustomerSheetState();
}

class _CustomerSheetState extends State<_CustomerSheet> {
  final _q = TextEditingController();
  Timer? _wait;
  int _ask = 0;
  List<Map<String, dynamic>>? _rows;
  String? _error;

  // Adding a new customer.
  final _name = TextEditingController();
  final _phone = TextEditingController();
  late bool _adding = widget.addOnly;
  bool _welcome = true;
  bool _saving = false;
  String? _note;

  @override
  void initState() {
    super.initState();
    _find();
  }

  @override
  void dispose() {
    _wait?.cancel();
    for (final c in [_q, _name, _phone]) {
      c.dispose();
    }
    super.dispose();
  }

  /// What was typed in the search goes into the right box.
  void _openNew() {
    final t = _q.text.trim();
    final phone = RegExp(r'^[\d\s+()-]+$').hasMatch(t);
    _name.text = phone ? '' : t;
    _phone.text = phone ? t : '';
    setState(() {
      _adding = true;
      _error = null;
      _note = null;
    });
  }

  bool get _newOk =>
      _name.text.trim().length >= 2 &&
      _phone.text.replaceAll(RegExp(r'\D'), '').length >= 9;

  Future<void> _save() async {
    if (_saving || !_newOk) return;
    final shut = _Shut(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final r = await _apiPost('/api/customers', {
        'fullName': _name.text.trim(),
        'phone': _phone.text.trim(),
        'welcome': _welcome,
      });
      if (!mounted) return;
      shut.pop((r['customer'] as Map).cast<String, dynamic>());
    } on _ApiError catch (e) {
      if (!mounted) return;
      if (e.code == 'ah_customer_exists') {
        // Already saved: back to the list, showing who has that number.
        _q.text = _phone.text.trim();
        setState(() {
          _saving = false;
          _adding = false;
          _rows = null;
          _note = e.message;
        });
        await _find();
        return;
      }
      setState(() {
        _saving = false;
        _error = e.message;
      });
    }
  }

  /// A phone typed with 0 or +256 in front is found either way.
  String get _word {
    final t = _q.text.trim();
    final plain = t.replaceAll(RegExp(r'[\s+()-]'), '');
    return RegExp(r'^\d{4,}$').hasMatch(plain)
        ? plain.replaceFirst(RegExp('^256'), '').replaceFirst(RegExp('^0'), '')
        : t;
  }

  Future<void> _find() async {
    final n = ++_ask;
    try {
      final r = await _apiGet('/api/customers?q=${Uri.encodeQueryComponent(_word)}');
      // A slow answer to an older search is dropped.
      if (!mounted || n != _ask) return;
      setState(() {
        _error = null;
        _rows = [
          for (final x in (r['customers'] as List? ?? const []))
            if ((x as Map)['role'] == null || x['role'] == 'customer')
              x.cast<String, dynamic>(),
        ].take(20).toList();
      });
    } on _ApiError catch (e) {
      if (mounted && n == _ask) setState(() => _error = e.message);
    }
  }

  List<Widget> _form() => [
        Row(children: [
          IconButton(
            tooltip: 'Back',
            onPressed: _saving
                ? null
                : widget.addOnly
                    ? () => _Shut(context).pop()
                    : () => setState(() {
                          _adding = false;
                          _error = null;
                        }),
            icon: const Icon(Icons.arrow_back_rounded, size: 22, color: _ink),
          ),
          Expanded(child: Text('New customer', style: _title(21))),
        ]),
        const SizedBox(height: 10),
        _Field(
          key: const ValueKey('name'),
          controller: _name,
          hint: 'Name',
          capitalisation: TextCapitalization.words,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        _Field(
          key: const ValueKey('phone'),
          controller: _phone,
          hint: 'Phone, like 0772 123 456',
          keyboardType: TextInputType.phone,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 4),
        _Pressable(
          scale: 0.98,
          onTap: _saving ? null : () => setState(() => _welcome = !_welcome),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(children: [
              Icon(
                  _welcome
                      ? Icons.check_box_rounded
                      : Icons.check_box_outline_blank_rounded,
                  size: 24,
                  color: _welcome ? _brand : _light),
              const SizedBox(width: 8),
              Expanded(
                  child: Text('Send them a welcome SMS',
                      style: _txt(13.5, color: _ink))),
            ]),
          ),
        ),
        if (_error != null) ...[
          Text(_error!, style: _txt(13, color: _ember)),
          const SizedBox(height: 8),
        ],
        _BigButton('Save customer', _newOk ? _save : null, busy: _saving),
      ];

  @override
  Widget build(BuildContext context) => _Sheet(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              18, 6, 18, MediaQuery.paddingOf(context).bottom + 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _adding ? _form() : [
              Text('Who is buying?', style: _title(21)),
              const SizedBox(height: 10),
              _Pressable(
                scale: 0.98,
                onTap: _openNew,
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: _brandPale, borderRadius: BorderRadius.circular(14)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.person_add_alt_1_rounded, size: 20, color: _brand),
                    const SizedBox(width: 8),
                    Text('New customer',
                        style: _txt(14.5, weight: FontWeight.w800, color: _brandDark)),
                  ]),
                ),
              ),
              const SizedBox(height: 10),
              if (_note != null) ...[
                Text(_note!, style: _txt(13, weight: FontWeight.w700, color: _amber)),
                const SizedBox(height: 8),
              ],
              _Field(
                key: const ValueKey('find'),
                controller: _q,
                hint: 'Name or phone',
                onChanged: (_) {
                  if (_note != null) setState(() => _note = null);
                  _wait?.cancel();
                  _wait = Timer(const Duration(milliseconds: 300), _find);
                },
              ),
              const SizedBox(height: 10),
              if (_error != null)
                Text(_error!, style: _txt(13, color: _ember))
              else if (_rows == null)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator(color: _lime)),
                )
              else if (_rows!.isEmpty)
                Text('Nobody found. Tap New customer to add them.',
                    style: _txt(13, color: _mid))
              else
                for (final c in _rows!)
                  _Pressable(
                    scale: 0.98,
                    onTap: () => _Shut(context).pop(c),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                          color: _tile, borderRadius: BorderRadius.circular(14)),
                      child: Row(children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${c['fullName'] ?? ''}',
                                  style: _txt(14, weight: FontWeight.w700, color: _ink)),
                              if ('${c['phone'] ?? ''}'.isNotEmpty)
                                Text('${c['phone']}', style: _txt(12.5, color: _mid)),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, size: 22, color: _light),
                      ]),
                    ),
                  ),
            ],
          ),
        ),
      );
}

/// Points from shillings: UGX 10,000 is 1 point, so 25,000 shows as 2.5.
String _points(int ugx) {
  final a = ugx.abs();
  // Two figures after the dot; more only when it would show as nothing.
  final p = (a / 10000).toStringAsFixed(a > 0 && a < 100 ? 4 : 2).split('.');
  final part = p[1].replaceFirst(RegExp(r'0+$'), '');
  return '${ugx < 0 ? '-' : ''}${_MoneyFormatter.show(int.parse(p[0]))}'
      '${part.isEmpty ? '' : '.$part'}';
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

// ═══════════════════════════════════════════════════════════════
//  CUSTOMERS — the manager finds, adds and looks after them
// ═══════════════════════════════════════════════════════════════

class _CustomersTab extends StatefulWidget {
  const _CustomersTab({required this.onExpired});
  final Future<void> Function() onExpired;

  @override
  State<_CustomersTab> createState() => _CustomersTabState();
}

class _CustomersTabState extends State<_CustomersTab> {
  final _q = TextEditingController();
  Timer? _wait;
  int _ask = 0;
  List<Map<String, dynamic>>? _rows;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _wait?.cancel();
    _q.dispose();
    super.dispose();
  }

  /// A phone typed with 0 or +256 in front is found either way.
  String get _word {
    final t = _q.text.trim();
    final plain = t.replaceAll(RegExp(r'[\s+()-]'), '');
    return RegExp(r'^\d{4,}$').hasMatch(plain)
        ? plain.replaceFirst(RegExp('^256'), '').replaceFirst(RegExp('^0'), '')
        : t;
  }

  Future<void> _load() async {
    final n = ++_ask;
    try {
      final r = await _apiGet('/api/customers?q=${Uri.encodeQueryComponent(_word)}');
      if (!mounted || n != _ask) return;
      setState(() {
        _error = null;
        _rows = [
          for (final x in (r['customers'] as List? ?? const []))
            if ((x as Map)['role'] == null || x['role'] == 'customer')
              x.cast<String, dynamic>(),
        ]..sort((a, b) => '${a['fullName']}'
            .toLowerCase()
            .compareTo('${b['fullName']}'.toLowerCase()));
      });
    } on _ApiError catch (e) {
      if (!mounted || n != _ask) return;
      if (e.unauthorised) {
        await widget.onExpired();
        return;
      }
      setState(() => _error = e.message);
    }
  }

  Future<T?> _show<T>(Widget sheet) => showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        builder: (_) => sheet,
      );

  Future<void> _open(Map<String, dynamic> c) async {
    final said = await _show<String>(_CustomerCareSheet(c));
    if (!mounted) return;
    await _load();
    if (said != null && mounted) _toast(context, said);
  }

  Future<void> _add() async {
    final c = await _show<Map<String, dynamic>>(const _CustomerSheet(addOnly: true));
    if (c == null || !mounted) return;
    await _open(c);
  }

  Widget _card(Map<String, dynamic> c) {
    final name = '${c['fullName'] ?? ''}';
    final stopped = c['status'] == 'suspended';
    final people = (c['people'] as List? ?? const []).length;
    final orders = _int(c['orderCount']);
    return _Pressable(
      scale: 0.98,
      onTap: () => _open(c),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 12, 10, 12),
        decoration: _cardBox(),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: stopped ? _tile : _brandPale, shape: BoxShape.circle),
            child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                style: _title(18, color: stopped ? _mid : _brandDark)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _txt(15, weight: FontWeight.w800, color: _ink)),
              Text(_localPhone(c['phone']),
                  style: _txt(13, weight: FontWeight.w600, color: _inkSoft)),
              const SizedBox(height: 2),
              Text(
                  [
                    '$orders ${orders == 1 ? 'order' : 'orders'}',
                    if (people > 0) '+$people ${people == 1 ? 'person' : 'people'}',
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _txt(12, color: _mid)),
            ]),
          ),
          const SizedBox(width: 6),
          if (stopped)
            const _Chip('Stopped', bg: _emberPale, fg: _ember)
          else
            Text(_shortUgx(_int(c['totalSpent'])),
                style: _txt(13.5, weight: FontWeight.w800, color: _ink)),
          const Icon(Icons.chevron_right_rounded, size: 22, color: _light),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows;
    return Column(children: [
      _Header(
        title: 'Customers',
        subtitle: '${_deskName(_Session().role)} · ${_Session().fullName}',
      ),
      Expanded(
        child: RefreshIndicator(
          color: _lime,
          onRefresh: _load,
          child: ListView(
            physics:
                const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 20),
            children: [
              _Field(
                key: const ValueKey('find-customer'),
                controller: _q,
                hint: 'Name or phone',
                onChanged: (_) {
                  _wait?.cancel();
                  _wait = Timer(const Duration(milliseconds: 300), _load);
                },
              ),
              const SizedBox(height: 10),
              _BigButton('New customer', _add),
              const SizedBox(height: 14),
              if (_error != null)
                _Empty(
                  icon: Icons.cloud_off_rounded,
                  tone: _ember,
                  title: 'This could not be loaded',
                  line: _error!,
                  action: 'Try again',
                  onAction: _load,
                )
              else if (rows == null)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(child: CircularProgressIndicator(color: _lime)),
                )
              else if (rows.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Nobody found.',
                      textAlign: TextAlign.center, style: _txt(14, color: _mid)),
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                  child: Text(
                      '${rows.length} ${rows.length == 1 ? 'customer' : 'customers'}',
                      style: _txt(13, weight: FontWeight.w700, color: _mid)),
                ),
                for (final c in rows) _card(c),
              ],
            ],
          ),
        ),
      ),
    ]);
  }
}

/// One customer: who they are, their credit, who can order for them,
/// their last orders, and the changes only the manager makes. Pops a
/// line to say when they are deleted.
class _CustomerCareSheet extends StatefulWidget {
  const _CustomerCareSheet(this.customer);
  final Map<String, dynamic> customer;

  @override
  State<_CustomerCareSheet> createState() => _CustomerCareSheetState();
}

class _CustomerCareSheetState extends State<_CustomerCareSheet> {
  late Map<String, dynamic> _c = widget.customer;
  late final _name = TextEditingController(text: '${_c['fullName'] ?? ''}');
  late final _phone = TextEditingController(text: _localPhone(_c['phone']));
  Map<String, dynamic>? _d;
  Map<String, dynamic>? _credit;
  bool _editing = false;
  bool _busy = false;
  String? _error;
  String? _done;

  int get _id => _int(_c['id']);
  bool get _stopped => _c['status'] == 'suspended';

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

  Future<void> _load() async {
    try {
      final r = await _apiGet('/api/customers/$_id');
      if (!mounted) return;
      setState(() {
        _d = r;
        _c = (r['customer'] as Map).cast<String, dynamic>();
      });
    } on _ApiError catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
    try {
      final r = await _apiGet('/api/credit/$_id');
      final a = (r['account'] as Map?)?.cast<String, dynamic>();
      if (mounted) setState(() => _credit = a?['status'] == 'none' ? null : a);
    } on _ApiError {/* no credit */}
  }

  Future<void> _change(Map<String, dynamic> body, String said) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _done = null;
    });
    try {
      final r = await _apiPost('/api/customers/$_id/edit', body);
      HapticFeedback.mediumImpact();
      if (!mounted) return;
      setState(() {
        _busy = false;
        _editing = false;
        _done = said;
        _c = {..._c, ...(r['customer'] as Map).cast<String, dynamic>()};
      });
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  Future<bool> _sure(String title, String text, String yes) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          elevation: 0,
          title: Text(title, style: _title(18)),
          content: Text(text, style: _txt(14, height: 1.45)),
          actions: [
            TextButton(
                onPressed: () => _Shut(c).pop(false),
                child: Text('No', style: _txt(14, weight: FontWeight.w600))),
            TextButton(
                onPressed: () => _Shut(c).pop(true),
                child: Text(yes,
                    style: _txt(14, weight: FontWeight.w700, color: _ember))),
          ],
        ),
      ) ==
      true;

  Future<void> _stop() async {
    if (_stopped) {
      return _change({'status': 'active'}, 'They can order again.');
    }
    if (await _sure(
        'Stop ${_c['fullName']}?',
        'They and their people cannot sign in or order in the app. You can allow them again.',
        'Stop')) {
      await _change({'status': 'suspended'}, 'Stopped.');
    }
  }

  Future<void> _delete() async {
    if (!await _sure('Delete ${_c['fullName']}?',
        'Their old orders stay in the books. This cannot be undone.', 'Delete')) {
      return;
    }
    if (!mounted) return;
    final shut = _Shut(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await _apiPost('/api/customers/delete', {
        'ids': [_id]
      });
      if (!mounted) return;
      if (_int(r['deleted']) > 0) {
        shut.pop('${_c['fullName']} is deleted.');
        return;
      }
      final kept = (r['kept'] as List? ?? const []);
      setState(() {
        _busy = false;
        _error = kept.isEmpty ? 'Not deleted.' : '${(kept.first as Map)['why']}';
      });
    } on _ApiError catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  Widget _head(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 20, 2, 10),
        child: Text(t, style: _title(17, weight: FontWeight.w900)),
      );

  Widget _figure(String k, String v, {Color? color}) => Expanded(
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          decoration: BoxDecoration(
              color: _tile, borderRadius: BorderRadius.circular(14)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(k, maxLines: 1, style: _txt(11.5, color: _mid)),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(v, style: _title(16, color: color ?? _ink)),
            ),
          ]),
        ),
      );

  Widget _act(String label, IconData icon, VoidCallback? onTap,
          {Color bg = _brandPale, Color fg = _brandDark}) =>
      Expanded(
        child: _Pressable(
          scale: 0.96,
          onTap: _busy ? null : onTap,
          child: Container(
            height: 60,
            alignment: Alignment.center,
            decoration:
                BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 21, color: fg),
              const SizedBox(height: 3),
              Text(label,
                  maxLines: 1,
                  style: _txt(12.5, weight: FontWeight.w800, color: fg)),
            ]),
          ),
        ),
      );

  void _openCredit() => showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        builder: (_) => _LoanSheet(customerId: _id, name: '${_c['fullName']}'),
      ).then((_) => _load());

  @override
  Widget build(BuildContext context) {
    final phone = '${_c['phone'] ?? ''}';
    final orders = ((_d?['orders'] as List?) ?? const [])
        .map((x) => (x as Map).cast<String, dynamic>())
        .toList();
    final ready = _name.text.trim().length >= 2 &&
        _phone.text.replaceAll(RegExp(r'\D'), '').length >= 9;

    return _Sheet(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
            16, 6, 16, MediaQuery.paddingOf(context).bottom + 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${_c['fullName'] ?? ''}',
                    style: _title(22, weight: FontWeight.w900)),
                Text(_localPhone(phone),
                    style: _txt(14.5, weight: FontWeight.w600, color: _inkSoft)),
              ]),
            ),
            _Chip(_stopped ? 'Stopped' : 'Can order',
                bg: _stopped ? _emberPale : _greenPale,
                fg: _stopped ? _ember : _green),
          ]),
          const SizedBox(height: 12),
          if (_done != null) ...[
            Text(_done!, style: _txt(13.5, weight: FontWeight.w700, color: _green)),
            const SizedBox(height: 8),
          ],
          if (_error != null) ...[
            Text(_error!, style: _txt(13.5, weight: FontWeight.w700, color: _ember)),
            const SizedBox(height: 8),
          ],
          if (_editing) ...[
            _Field(
              key: const ValueKey('edit-name'),
              controller: _name,
              hint: 'Name',
              capitalisation: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            _Field(
              key: const ValueKey('edit-phone'),
              controller: _phone,
              hint: 'Phone, like 0772 123 456',
              keyboardType: TextInputType.phone,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 6),
            Text('A new number signs everybody out. They sign in again.',
                style: _txt(12.5, color: _mid)),
            const SizedBox(height: 10),
            _BigButton(
                'Save',
                ready
                    ? () => _change({
                          'fullName': _name.text.trim(),
                          'phone': _phone.text.trim(),
                        }, 'Saved.')
                    : null,
                busy: _busy),
            TextButton(
              onPressed: _busy ? null : () => setState(() => _editing = false),
              child: Text('Cancel',
                  style: _txt(14, weight: FontWeight.w700, color: _mid)),
            ),
          ] else ...[
            Row(children: [
              _act('Call', Icons.call_rounded,
                  phone.isEmpty ? null : () => launchURL('tel:$phone'),
                  bg: _greenPale, fg: _green),
              const SizedBox(width: 8),
              _act('Edit', Icons.edit_rounded, () {
                _name.text = '${_c['fullName'] ?? ''}';
                _phone.text = _localPhone(_c['phone']);
                setState(() {
                  _editing = true;
                  _done = null;
                  _error = null;
                });
              }),
              const SizedBox(width: 8),
              _stopped
                  ? _act('Allow', Icons.check_circle_rounded, _stop, bg: _lime, fg: _onLime)
                  : _act('Stop', Icons.pause_circle_rounded, _stop,
                      bg: _amberPale, fg: _amber),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              _figure('Orders', _d == null ? '…' : '${orders.length}'),
              const SizedBox(width: 8),
              _figure('Paid for', _d == null ? '…' : _shortUgx(_int(_d!['spent']))),
              const SizedBox(width: 8),
              _figure('Credit', _credit == null ? 'None' : _shortUgx(_int(_credit!['owed'])),
                  color: _int(_credit?['overdue']) > 0 ? _ember : null),
            ]),
            if (_credit != null) ...[
              const SizedBox(height: 8),
              _Pressable(
                scale: 0.98,
                onTap: _openCredit,
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                      color: _brandPale, borderRadius: BorderRadius.circular(14)),
                  child: Row(children: [
                    const Icon(Icons.account_balance_wallet_rounded,
                        size: 20, color: _brandDark),
                    const SizedBox(width: 10),
                    Expanded(
                        child: Text('Credit and statement',
                            style: _txt(14, weight: FontWeight.w800, color: _brandDark))),
                    const Icon(Icons.chevron_right_rounded, size: 22, color: _brandDark),
                  ]),
                ),
              ),
            ],
          ],

          _head('People who can order'),
          _PeoplePart(path: '/api/customers/$_id/people'),

          if (orders.isNotEmpty) ...[
            _head('Last orders'),
            Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              decoration: BoxDecoration(
                  color: _tile, borderRadius: BorderRadius.circular(20)),
              child: Column(children: [
                for (final o in orders.take(5)) _OrderCard(o, done: _load),
              ]),
            ),
          ],
          const SizedBox(height: 8),
          TextButton(
            onPressed: _busy ? null : _delete,
            child: Text('Delete customer',
                style: _txt(14, weight: FontWeight.w700, color: _ember)),
          ),
        ]),
      ),
    );
  }
}
