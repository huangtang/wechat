import 'package:flutter/material.dart';

class WeChatColors {
  static const Color brand = Color(0xFF07C160);
  static const Color brandDark = Color(0xFF06AD56);
  static const Color chatBg = Color(0xFFEDEDED);
  static const Color bubbleSelf = Color(0xFF95EC69);
  static const Color bubblePeer = Colors.white;
  static const Color navBar = Color(0xFFEDEDED);
  static const Color divider = Color(0xFFD9D9D9);
  static const Color textPrimary = Color(0xFF191919);
  static const Color textSecondary = Color(0xFF888888);
  static const Color danger = Color(0xFFFA5151);
}

ThemeData buildWeChatTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: WeChatColors.brand,
      primary: WeChatColors.brand,
      brightness: Brightness.light,
    ),
    scaffoldBackgroundColor: WeChatColors.chatBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: WeChatColors.navBar,
      foregroundColor: WeChatColors.textPrimary,
      elevation: 0.5,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: WeChatColors.textPrimary,
        fontSize: 17,
        fontWeight: FontWeight.w600,
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: WeChatColors.brand,
      foregroundColor: Colors.white,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: WeChatColors.brand,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: WeChatColors.divider),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: WeChatColors.divider),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: WeChatColors.brand, width: 1.4),
      ),
    ),
  );
  return base;
}
