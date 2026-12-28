import 'package:flutter/widgets.dart';

// A palette class may hold raw colours (dart-flutter-review: hardcoded-color).
class AppColors {
  const AppColors({required this.brand});

  final Color brand;

  Color get shade => const Color(0xFF00897B);
}
