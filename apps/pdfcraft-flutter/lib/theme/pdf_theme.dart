import 'package:flutter/material.dart';

/// How the app chooses light or dark (Preferences -> Theme).
enum ThemeChoice { system, light, dark }

/// Colours used across screens beyond Material's standard roles (ported from Theme.kt).
@immutable
class PdfColors extends ThemeExtension<PdfColors> {
  const PdfColors({
    required this.dark,
    required this.surface,
    required this.surfaceRaised,
    required this.pressed,
    required this.desk,
    required this.pageEdge,
    required this.text,
    required this.textSecondary,
    required this.textTertiary,
    required this.icon,
    required this.divider,
    required this.handle,
    required this.accent,
    required this.onAccent,
    required this.button,
    required this.red,
    required this.scrim,
    required this.toast,
    required this.onToast,
    required this.label,
    this.cornerMark = const Color(0xFF4B4B4B),
    required this.toolAccent,
    required this.navigatorText,
    required this.replyBorder,
    required this.home,
    required this.pageCard,
    required this.menu,
    required this.navBand,
    required this.switchOff,
    required this.switchOn,
  });

  final bool dark;
  final Color surface;
  final Color surfaceRaised;
  final Color pressed;
  final Color desk;
  final Color pageEdge;
  final Color text;
  final Color textSecondary;
  final Color textTertiary;
  final Color icon;
  final Color divider;
  final Color handle;
  final Color accent;
  final Color onAccent;
  final Color button;
  final Color red;
  final Color scrim;
  final Color toast;
  final Color onToast;
  final Color label;
  final Color cornerMark;
  final Color toolAccent;
  final Color navigatorText;
  final Color replyBorder;
  final Color home;
  final Color pageCard;
  final Color menu;
  final Color navBand;
  final Color switchOff;
  final Color switchOn;

  static const light = PdfColors(
    dark: false,
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFF4F4F4),
    pressed: Color(0xFFE9E9E9),
    desk: Color(0xFFE1E1E1),
    pageEdge: Color(0x1F000000),
    text: Color(0xFF202020),
    textSecondary: Color(0xFF5E5E5E),
    textTertiary: Color(0xFF6D6D6D),
    icon: Color(0xFF222222),
    divider: Color(0xFFD5D5D5),
    handle: Color(0xFF909090),
    accent: Color(0xFF147AF3),
    onAccent: Color(0xFFFFFFFF),
    button: Color(0xFF0265DC),
    red: Color(0xFFD7373F),
    scrim: Color(0x66000000),
    toast: Color(0xFF474747),
    onToast: Color(0xFFFFFFFF),
    label: Color(0xFF000000),
    toolAccent: Color(0xFF0265DC),
    navBand: Color(0xFFFFFFFF),
    menu: Color(0xFFFFFFFF),
    pageCard: Color(0xFFE6E6E6),
    home: Color(0xFFFFFFFF),
    navigatorText: Color(0xFF2C2C2C),
    replyBorder: Color(0xFF464646),
    switchOff: Color(0xFFE9E9E9),
    switchOn: Color(0xFF3B63FB),
  );

  static const darkTheme = PdfColors(
    dark: true,
    surface: Color(0xFF1D1D1D),
    surfaceRaised: Color(0xFF2A2A2A),
    pressed: Color(0xFF303030),
    desk: Color(0xFF000000),
    pageEdge: Color(0x00000000),
    text: Color(0xFFFFFFFF),
    textSecondary: Color(0xFFB2B2B2),
    textTertiary: Color(0xFFB0B0B0),
    icon: Color(0xFFEBEBEB),
    divider: Color(0xFF4B4B4B),
    handle: Color(0xFF8D8D8D),
    accent: Color(0xFF5EAAF7),
    onAccent: Color(0xFF000000),
    button: Color(0xFF0265DC),
    red: Color(0xFFF2545B),
    scrim: Color(0x99000000),
    toast: Color(0xFF474747),
    onToast: Color(0xFFFFFFFF),
    label: Color(0xFFFFFFFF),
    toolAccent: Color(0xFF5EAAF7),
    navBand: Color(0xFF080808),
    menu: Color(0xFF080808),
    pageCard: Color(0xFF303030),
    home: Color(0xFF000000),
    navigatorText: Color(0xFFEFEFEF),
    replyBorder: Color(0xFFD1D1D1),
    switchOff: Color(0xFF505050),
    switchOn: Color(0xFF4B75FF),
  );

  @override
  PdfColors copyWith({
    bool? dark,
    Color? surface,
    Color? surfaceRaised,
    Color? pressed,
    Color? desk,
    Color? pageEdge,
    Color? text,
    Color? textSecondary,
    Color? textTertiary,
    Color? icon,
    Color? divider,
    Color? handle,
    Color? accent,
    Color? onAccent,
    Color? button,
    Color? red,
    Color? scrim,
    Color? toast,
    Color? onToast,
    Color? label,
    Color? cornerMark,
    Color? toolAccent,
    Color? navigatorText,
    Color? replyBorder,
    Color? home,
    Color? pageCard,
    Color? menu,
    Color? navBand,
    Color? switchOff,
    Color? switchOn,
  }) {
    return PdfColors(
      dark: dark ?? this.dark,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      pressed: pressed ?? this.pressed,
      desk: desk ?? this.desk,
      pageEdge: pageEdge ?? this.pageEdge,
      text: text ?? this.text,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      icon: icon ?? this.icon,
      divider: divider ?? this.divider,
      handle: handle ?? this.handle,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      button: button ?? this.button,
      red: red ?? this.red,
      scrim: scrim ?? this.scrim,
      toast: toast ?? this.toast,
      onToast: onToast ?? this.onToast,
      label: label ?? this.label,
      cornerMark: cornerMark ?? this.cornerMark,
      toolAccent: toolAccent ?? this.toolAccent,
      navigatorText: navigatorText ?? this.navigatorText,
      replyBorder: replyBorder ?? this.replyBorder,
      home: home ?? this.home,
      pageCard: pageCard ?? this.pageCard,
      menu: menu ?? this.menu,
      navBand: navBand ?? this.navBand,
      switchOff: switchOff ?? this.switchOff,
      switchOn: switchOn ?? this.switchOn,
    );
  }

  @override
  PdfColors lerp(ThemeExtension<PdfColors>? other, double t) {
    if (other is! PdfColors) return this;
    return PdfColors(
      dark: t < 0.5 ? dark : other.dark,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      pressed: Color.lerp(pressed, other.pressed, t)!,
      desk: Color.lerp(desk, other.desk, t)!,
      pageEdge: Color.lerp(pageEdge, other.pageEdge, t)!,
      text: Color.lerp(text, other.text, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      icon: Color.lerp(icon, other.icon, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      handle: Color.lerp(handle, other.handle, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      button: Color.lerp(button, other.button, t)!,
      red: Color.lerp(red, other.red, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      toast: Color.lerp(toast, other.toast, t)!,
      onToast: Color.lerp(onToast, other.onToast, t)!,
      label: Color.lerp(label, other.label, t)!,
      cornerMark: Color.lerp(cornerMark, other.cornerMark, t)!,
      toolAccent: Color.lerp(toolAccent, other.toolAccent, t)!,
      navigatorText: Color.lerp(navigatorText, other.navigatorText, t)!,
      replyBorder: Color.lerp(replyBorder, other.replyBorder, t)!,
      home: Color.lerp(home, other.home, t)!,
      pageCard: Color.lerp(pageCard, other.pageCard, t)!,
      menu: Color.lerp(menu, other.menu, t)!,
      navBand: Color.lerp(navBand, other.navBand, t)!,
      switchOff: Color.lerp(switchOff, other.switchOff, t)!,
      switchOn: Color.lerp(switchOn, other.switchOn, t)!,
    );
  }
}

ThemeData buildPdfcraftTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? PdfColors.darkTheme : PdfColors.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.accent,
    onPrimary: c.onAccent,
    secondary: c.button,
    onSecondary: Colors.white,
    error: c.red,
    onError: Colors.white,
    surface: c.surface,
    onSurface: c.text,
    surfaceContainerHighest: c.surfaceRaised,
    onSurfaceVariant: c.textSecondary,
    outline: c.divider,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: c.home,
    dividerColor: c.divider,
    extensions: [c],
  );
}

extension PdfColorsContext on BuildContext {
  PdfColors get pdfColors =>
      Theme.of(this).extension<PdfColors>() ?? PdfColors.light;
}
