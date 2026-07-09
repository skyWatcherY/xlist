import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flex_color_scheme/flex_color_scheme.dart';

class Themes {
  static const lightPrimarySeed = Color(0xFFE0A100);
  static const lightSecondarySeed = Color(0xFFD4B04C);
  static const darkPrimarySeed = Color(0xFF8FA8C2);
  static const darkSecondarySeed = Color(0xFF5E88B0);

  // Light
  static final light = FlexThemeData.light(
    scheme: FlexScheme.flutterDash,
    primary: lightPrimarySeed,
    secondary: lightSecondarySeed,
  ).copyWith(
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    splashFactory: NoSplash.splashFactory,
    cupertinoOverrideTheme: const CupertinoThemeData(
      primaryColor: lightPrimarySeed,
      barBackgroundColor: Colors.white,
      scaffoldBackgroundColor: Colors.white,
    ),
  );

  // Dark
  static final dark = FlexThemeData.dark(
    scheme: FlexScheme.flutterDash,
    primary: darkPrimarySeed,
    secondary: darkSecondarySeed,
  ).copyWith(
    splashColor: Colors.transparent,
    highlightColor: Colors.transparent,
    splashFactory: NoSplash.splashFactory,
    cupertinoOverrideTheme: const CupertinoThemeData(
      primaryColor: darkPrimarySeed,
      barBackgroundColor: Color(0xFF16181D),
      scaffoldBackgroundColor: Color(0xFF111317),
      textTheme: CupertinoTextThemeData(),
    ),
  );
}
