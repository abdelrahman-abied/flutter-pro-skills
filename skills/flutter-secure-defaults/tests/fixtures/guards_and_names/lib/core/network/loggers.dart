import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

// Each line marked "expect" installs a logger that runs in release builds. The others are guarded.
void guards(Dio dio, Flavor flavor, bool verbose) {
  if (!kDebugMode) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (kDebugMode) dio.interceptors.add(LogInterceptor());
  if (!kReleaseMode) dio.interceptors.add(LogInterceptor());
  if (kReleaseMode) {
    dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  } else {
    dio.interceptors.add(LogInterceptor());
  }
  if (kDebugMode || verbose) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (kDebugMode && verbose) dio.interceptors.add(LogInterceptor());
  if (flavor == Flavor.prod) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (flavor != Flavor.prod) dio.interceptors.add(LogInterceptor());
  if (kDebugMode) debugPrint('dio ready');
  dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  assert(() {
    dio.interceptors.add(LogInterceptor());
    return true;
  }());
}

void elements(Dio dio) {
  dio.interceptors.addAll([
    if (kDebugMode) DevInterceptor(),
    LogInterceptor(requestBody: true), // expect: SEC-005
  ]);
  dio.interceptors.addAll([
    HeaderInterceptor(),
    if (kDebugMode) LogInterceptor(requestBody: true),
    if (kDebugMode) ...[DevInterceptor(), LogInterceptor()],
    if (kDebugMode) DevInterceptor() else LogInterceptor(), // expect: SEC-005
  ]);
}

final Interceptor? debugLogger = kDebugMode ? LogInterceptor() : null;
final Interceptor? releaseLogger = kDebugMode ? null : LogInterceptor(); // expect: SEC-005

List<Interceptor> byFlavor(Flavor flavor) => switch (flavor) {
      .dev => [LogInterceptor()],
      .prod => [LogInterceptor()], // expect: SEC-005
    };
