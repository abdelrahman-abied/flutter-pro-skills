import 'package:flutter/material.dart';

enum AppButtonVariant { primary, secondary, danger }

/// The one button every screen composes.
/// Design: Button
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.busy = false,
  });

  const AppButton.danger({super.key, required this.label, required this.onPressed})
      : variant = AppButtonVariant.danger,
        busy = false;

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final child = busy ? const CircularProgressIndicator() : Text(label);
    return switch (variant) {
      AppButtonVariant.primary => FilledButton(onPressed: busy ? null : onPressed, child: child),
      AppButtonVariant.secondary => OutlinedButton(onPressed: busy ? null : onPressed, child: child),
      AppButtonVariant.danger => FilledButton(
          style: FilledButton.styleFrom(backgroundColor: scheme.error, foregroundColor: scheme.onError),
          onPressed: busy ? null : onPressed,
          child: child,
        ),
    };
  }
}
