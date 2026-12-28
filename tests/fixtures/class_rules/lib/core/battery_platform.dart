import 'package:plugin_platform_interface/plugin_platform_interface.dart';

abstract class BatteryPlatform extends PlatformInterface {
  BatteryPlatform() : super(token: _token);

  static final Object _token = Object();

  Future<int> level();
}

class DesktopBattery implements BatteryPlatform { // PLAT-009
  DesktopBattery({required this.fallback});

  final int fallback;

  @override
  Future<int> level() async => fallback;
}
