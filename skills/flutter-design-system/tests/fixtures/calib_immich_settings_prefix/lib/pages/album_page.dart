import 'package:flutter/material.dart';

class AlbumPage extends StatelessWidget {
  const AlbumPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Card(child: Text('Album')),
        SwitchListTile(value: true, onChanged: (_) {}),
      ],
    );
  }
}
