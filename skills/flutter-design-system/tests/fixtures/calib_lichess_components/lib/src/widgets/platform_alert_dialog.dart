import 'package:flutter/material.dart';

/// The app's alert dialog. A system prefix plus the kind, and it wraps AlertDialog.
class const PlatformAlertDialog({
  super.key,

  /// Shown in a large font at the top.
  final Widget? title,
  final Widget? content,
  final List<Widget>? actions,
  final bool scrollable = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return AlertDialog(title: title, content: content, actions: actions, scrollable: scrollable);
  }
}
