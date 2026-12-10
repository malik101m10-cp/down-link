import 'package:flutter/material.dart';

class PlatinumTheme {
  static const Color bg = Color(0xFF0A0A0A);
  static const Color card = Color(0xFF1E1E1E);
  static const Color cardDark = Color(0xFF141414);
  static const Color silver = Color(0xFFC0C0C0);
  static const Color silverLight = Color(0xFFE8E8E8);
  static const Color gold = Color(0xFFFFD700);
  static const Color greenActive = Color(0xFF0F2A12);
  static const Color green = Color(0xFF2ECC71);
  static const Color border = Color(0x1AFFFFFF);
  static ThemeData darkTheme() {
    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: bg,
      appBarTheme:
          const AppBarTheme(backgroundColor: Color(0xFF1A1A1A), elevation: 0),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: Color(0xFF111111)),
    );
  }

  static BoxDecoration elegantCard({bool selected = false}) {
    return BoxDecoration(
        color: selected ? greenActive : card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: selected ? green : border));
  }

  static BoxDecoration paymentCard() {
    return BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border));
  }

  static BoxDecoration payTab({required bool selected}) {
    return BoxDecoration(
        color: selected ? silver : card,
        borderRadius: BorderRadius.circular(14));
  }

  static TextStyle title() => const TextStyle(
      color: Colors.white, fontWeight: FontWeight.bold, fontSize: 17);
  static TextStyle subtitle() =>
      const TextStyle(color: Colors.white60, fontSize: 11);
  static TextStyle fieldLabel() =>
      const TextStyle(color: Colors.white70, fontSize: 13);
  static TextStyle fieldValue() => const TextStyle(color: Colors.white);
  static ButtonStyle primaryButton({bool enabled = true}) {
    return ElevatedButton.styleFrom(
        backgroundColor: enabled ? silver : Colors.grey,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)));
  }

  static ButtonStyle outlineButton() {
    return OutlinedButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        side: const BorderSide(color: Colors.white24));
  }
}
