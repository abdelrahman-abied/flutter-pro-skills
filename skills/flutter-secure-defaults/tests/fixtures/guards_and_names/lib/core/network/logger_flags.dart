import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

// Names that look like a debug flag and aren't one, and guards written in other ways.
void flavors(Dio dio, Flavor flavor, String env) {
  if (env == 'prd') dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (env == 'prod_eu') dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (flavor == Flavor.prodEu) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (env == kProdEnv) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (env == null) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (config.env == selectedEnv) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (env == 'pre_prod') dio.interceptors.add(LogInterceptor());
  if (flavor case Flavor.dev || Flavor.staging) dio.interceptors.add(LogInterceptor());
  if ([Flavor.dev, Flavor.qa].contains(flavor)) dio.interceptors.add(LogInterceptor());
  if ([Flavor.dev, Flavor.prod].contains(flavor)) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  switch (flavor) {
    case Flavor.prod:
    case Flavor.staging:
      dio.interceptors.add(LogInterceptor()); // expect: SEC-005
    case Flavor.dev:
    case Flavor.qa:
      dio.interceptors.add(LogInterceptor());
    default:
  }
}

void flags(Dio dio) {
  if (remoteConfig.getBool('enableLogging')) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (config.loginEnabled) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (config.logHttp) dio.interceptors.add(LogInterceptor());
  if (config.logLevel == LogLevel.debug) dio.interceptors.add(LogInterceptor());
  if (!const bool.fromEnvironment('dart.vm.product')) dio.interceptors.add(LogInterceptor());
  if (isProductLoaded) {
    show();
  } else {
    dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  }
  if (movie.isReleased) {
    show();
  } else {
    dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  }
  final logger = switch (kDebugMode) { true => LogInterceptor(), false => null };
  final other = switch (kDebugMode) { true => null, false => LogInterceptor() }; // expect: SEC-005
  final a = kReleaseMode ? null : Alice(), b = LogInterceptor(); // expect: SEC-005
}

class Api {
  // The ternary ends with the initializers; it doesn't guard the body.
  Api(Dio dio) : _logger = kReleaseMode ? null : Logger() {
    dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  }
  final Logger? _logger;

  void inspect(Dio dio) {
    if (kDebugMode) return;
    dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  }

  void debugOnly(Dio dio) {
    if (!kDebugMode) return;
    dio.interceptors.add(LogInterceptor());
  }

  void debugOnlyToo(Dio dio) {
    if (kReleaseMode) {
      return;
    }
    dio.interceptors.add(LogInterceptor());
  }
}
