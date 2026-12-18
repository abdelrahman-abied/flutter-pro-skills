import 'package:flutter/material.dart';

/// One-off widgets that happen to live in the shared folder. Neither is "the app's list tile"
/// or "the app's card", so a raw ListTile or Card elsewhere is not a finding.
class const ConnectionRatingListTile({final int rating = 0, super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListTile(leading: const Icon(Icons.wifi), title: Text('$rating'));
  }
}

class const StatCard(final String stat, {final Widget? child, super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(child: Column(children: [Text(stat), if (child != null) child!]));
  }
}
