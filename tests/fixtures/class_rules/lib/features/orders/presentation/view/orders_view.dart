import 'package:flutter/material.dart';

class OrdersView extends StatelessWidget {
  const OrdersView({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return count == 0 ? const EmptyNotice(message: 'No orders yet') : Text('$count'); // I18N-010
  }
}

class EmptyNotice extends StatelessWidget {
  const EmptyNotice({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Center(child: Text(message));
}
