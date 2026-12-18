import 'package:flutter/material.dart';

class GameListScreen extends StatelessWidget {
  const GameListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const ListTile(title: Text('Game')),
        const Card(child: Text('Result')),
        Dialog(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 400))),
      ],
    );
  }
}

/// Named like a tile and builds a ListTile, but the layer has no generic list tile.
class GameListTile extends StatelessWidget {
  const GameListTile({super.key});

  @override
  Widget build(BuildContext context) => const ListTile(title: Text('Game'));
}
