import 'package:flutter/material.dart';

import '../../../../core/design_system/components/app_button.dart';

/// A second button component outside the layer.
class ReorderButton extends StatelessWidget {
  const ReorderButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => ElevatedButton(onPressed: onPressed, child: const Text('Reorder'));
}

/// Composes the shared component, which is what a feature widget should do.
class CancelOrderButton extends StatelessWidget {
  const CancelOrderButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => AppButton.danger(label: 'Cancel', onPressed: onPressed);
}

class OrderActions extends StatelessWidget {
  const OrderActions({super.key, required this.onHelp, required this.onReorder, required this.onCancel});

  final VoidCallback onHelp;
  final VoidCallback onReorder;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        TextButton(onPressed: onHelp, child: const Text('Help')),
        OutlinedButton.icon(onPressed: onHelp, icon: const Icon(Icons.chat), label: const Text('Chat')),
        const CircularProgressIndicator(),
        ReorderButton(onPressed: onReorder),
        CancelOrderButton(onPressed: onCancel),
      ],
    );
  }
}
