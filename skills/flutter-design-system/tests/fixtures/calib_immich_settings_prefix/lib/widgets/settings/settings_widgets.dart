import 'package:flutter/material.dart';

/// A domain word on three kinds of widget. "Settings" is where they are used, not a system
/// prefix, so none of these is the app's generic card, switch or radio.
class SettingsCard extends StatelessWidget {
  const SettingsCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Card(child: child);
}

class SettingsSwitchListTile extends StatelessWidget {
  const SettingsSwitchListTile({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(value: value, onChanged: onChanged);
}

class SettingsRadioListTile extends StatelessWidget {
  const SettingsRadioListTile({super.key, required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) => RadioListTile<int>(value: value, groupValue: 0, onChanged: onChanged);
}
