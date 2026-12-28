import 'package:flutter/material.dart';

class BrandColors extends ThemeExtension<BrandColors> {
  const BrandColors({required this.accent});
  final Color accent;

  @override
  BrandColors copyWith({Color? accent}) => BrandColors(accent: accent ?? this.accent);

  @override
  BrandColors lerp(BrandColors? other, double t) => BrandColors(accent: Color.lerp(accent, other?.accent, t)!);
}

final baseTheme = ThemeData(brightness: .light, extensions: const [BrandColors(accent: Color(0xFF006D77))]);
final alternateTheme = ThemeData(brightness: .dark); // expect: DS-005
