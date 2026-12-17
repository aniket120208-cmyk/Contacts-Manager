import 'package:flutter/material.dart';

abstract final class AppColors {
  static const Color indigo = Color(0xFF5B5BD6);
  static const Color indigoBright = Color(0xFF6D5DF6);
  static const Color indigoDeep = Color(0xFF4338CA);
  static const Color violet = Color(0xFF7C5CFC);
  static const Color teal = Color(0xFF14B8A6);
  static const Color cyan = Color(0xFF0EA5E9);
  static const Color amber = Color(0xFFF59E0B);
  static const Color rose = Color(0xFFF43F5E);
  static const Color emerald = Color(0xFF10B981);
  static const Color white = Color(0xFFFFFFFF);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [indigoBright, indigoDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient accentGradient = LinearGradient(
    colors: [teal, cyan],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient sunsetGradient = LinearGradient(
    colors: [amber, Color(0xFFFB7185)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
