import 'package:flutter/material.dart';

Future<void> showResignDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Resign?'),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('OK'))],
    ),
  );
}

class ResignNotice extends StatelessWidget {
  const ResignNotice({super.key});

  @override
  Widget build(BuildContext context) => const Text('Resigned');
}
