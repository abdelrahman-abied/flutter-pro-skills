import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(color: Theme.of(context).extension<BrandColors>()!.accent);
}
