import 'package:flutter/material.dart';
import 'icons.dart';
import 'data/product.dart';
export 'icons.dart';

const ink = Color(0xff141e34),
    muted = Color(0xff5d6b83),
    line = Color(0xffe2e7ef),
    pale = Color(0xfff6f8fc),
    blue = Color(0xff215cec),
    sky = Color(0xffeaf1ff),
    green = Color(0xff087651),
    mint = Color(0xffe3f7ef),
    orange = Color(0xffa75403),
    cream = Color(0xfffff2da),
    red = Color(0xffc42c40),
    pink = Color(0xffffeaed),
    white = Colors.white;

TextStyle txt(
  double size, [
  FontWeight weight = FontWeight.w500,
  Color color = ink,
]) => TextStyle(
  fontFamily: 'Inter',
  fontSize: size,
  fontWeight: weight,
  color: color,
  letterSpacing: size >= 24 ? -0.8 : -0.15,
);
const bold = FontWeight.w700,
    medium = FontWeight.w600,
    normal = FontWeight.w400;

BorderRadius radius([double r = 12]) => BorderRadius.circular(r);
BoxDecoration panel({Color color = white, double r = 14}) => BoxDecoration(
  color: color,
  borderRadius: radius(r),
  border: Border.all(color: line),
);

ThemeData inventoryTheme() {
  final shape = RoundedRectangleBorder(borderRadius: radius(10));
  OutlineInputBorder edge(Color color) => OutlineInputBorder(
    borderRadius: radius(10),
    borderSide: BorderSide(color: color),
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    colorScheme: ColorScheme.fromSeed(seedColor: blue).copyWith(
      primary: blue,
      surface: white,
      onSurface: ink,
      onSurfaceVariant: muted,
      outline: line,
      error: red,
    ),
    scaffoldBackgroundColor: pale,
    dividerColor: line,
    dividerTheme: const DividerThemeData(color: line, thickness: 1, space: 1),
    iconTheme: const IconThemeData(size: 20, color: muted),
    splashFactory: InkRipple.splashFactory,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: txt(14, normal, muted),
      labelStyle: txt(14, FontWeight.w500, muted),
      border: edge(line),
      enabledBorder: edge(const Color(0xffd9dfeb)),
      focusedBorder: edge(blue),
      errorBorder: edge(red),
      focusedErrorBorder: edge(red),
      errorMaxLines: 2,
      prefixIconColor: muted,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: radius(20)),
      titleTextStyle: txt(21, bold),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: shape,
        backgroundColor: blue,
        foregroundColor: white,
        textStyle: txt(14, medium),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 48),
        padding: const EdgeInsets.symmetric(horizontal: 15),
        side: const BorderSide(color: Color(0xffd9dfeb)),
        shape: shape,
        backgroundColor: white,
        foregroundColor: ink,
        textStyle: txt(14, medium),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: white,
      surfaceTintColor: Colors.transparent,
      elevation: 5,
      shadowColor: ink.withValues(alpha: .25),
      shape: shape,
      textStyle: txt(14),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ink,
      shape: shape,
      actionTextColor: const Color(0xffbad4ff),
    ),
  );
}

class SymbolTile extends StatelessWidget {
  const SymbolTile(
    this.icon, {
    super.key,
    this.color = blue,
    this.bg = sky,
    this.size = 44,
  });
  final IconData icon;
  final Color color, bg;
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: bg, borderRadius: radius(size * .28)),
    child: Icon(icon, color: color, size: size * .5),
  );
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});
  final Stock? status;
  @override
  Widget build(BuildContext context) {
    final (fg, bg, dot) = switch (status) {
      Stock.available => (green, mint, const Color(0xff0db57b)),
      Stock.low => (orange, cream, const Color(0xfff39811)),
      Stock.empty => (red, pink, const Color(0xfff04757)),
      null => (muted, pale, muted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: bg, borderRadius: radius(24)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: dot),
            child: const SizedBox.square(dimension: 7),
          ),
          const SizedBox(width: 7),
          Text(status?.label ?? 'Archivé', style: txt(12, medium, fg)),
        ],
      ),
    );
  }
}

class PanelTitle extends StatelessWidget {
  const PanelTitle(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: txt(21, bold))),
      IconButton(
        onPressed: () => Navigator.pop(context),
        icon: const Icon(LucideIcons.x),
        tooltip: 'Fermer',
      ),
    ],
  );
}

void toast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(duration: const Duration(seconds: 3), content: Text(message)),
    );
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String body,
  String action,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
