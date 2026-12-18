import 'package:flutter/material.dart';

import '../../core/design_system/components/app_card.dart';

/// A feature widget named like a card that composes the shared AppCard.
class OrderCard extends StatelessWidget {
  const OrderCard({super.key, required this.title, required this.onOpen});

  final String title;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final style = TextButton.styleFrom(minimumSize: const Size(48, 48));
    return AppCard(
      child: Column(
        children: [
          Text(title),
          // Card(child: ...) would bypass AppCard; this comment must not count.
          TextButton(style: style, onPressed: onOpen, child: const Text('Open')),
          const CircularProgressIndicator(),
          Text('Card(child: x)'),
        ],
      ),
    );
  }
}

/// Named like a button, and the layer has no button component: nothing to compare it with.
class OpenOrderButton extends StatelessWidget {
  const OpenOrderButton({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => FilledButton(onPressed: onOpen, child: const Text('Open'));
}
