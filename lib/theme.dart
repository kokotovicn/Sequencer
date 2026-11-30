import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  static const primary = Color(0xFF4361EE);
  static const pageBackground = Color(0xFFF8F9FB);
  static const cardBorder = Color(0xFFE6E8EC);
  static const textPrimary = Color(0xFF202123);
  static const textSecondary = Color(0xFF8A8F98);

  static const stepInactive = Color(0xFFE9EAEE);
  static const stepActive = primary;
  static const stepAccent = Color(0xFFF4514E);
  static const stepPlayhead = Color(0xFF111111);

  static const knobFace = Color(0xFF2A3646);
  static const knobTempo = Color(0xFF4B66D7);
  static const knobSwing = Color(0xFFCD7A00);
  static const knobAccent = Color(0xFFE35C62);

  static const myLayer = Color(0xFF0072B2);
  static const layerColors = [
    Color(0xFFE69F00),
    Color(0xFF009E73),
    Color(0xFFCC79A7),
    Color(0xFFD55E00),
  ];
  static const layerMuted = Color(0xFFB0B4BB);

  static const outOfScaleRow = Color(0xFFDDDFE3);

  static const danger = Color(0xFFD32F2F);

  static const success = Color(0xFF43A047);

  static final cardDecoration = BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: cardBorder),
  );

  static const sectionLabel = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.8,
    color: textPrimary,
  );

  static final sectionDecoration = BoxDecoration(
    color: pageBackground,
    borderRadius: BorderRadius.circular(10),
    border: Border.all(color: cardBorder),
  );

  static const valueLabel = TextStyle(fontSize: 13, color: textSecondary);

  static Color noteColor(int key) =>
      HSLColor.fromAHSL(1, (key % 12) * 30.0, 0.65, 0.6).toColor();

  static Color rowHeaderColor(int key) =>
      Color.alphaBlend(noteColor(key).withValues(alpha: 0.2), Colors.white);
}
