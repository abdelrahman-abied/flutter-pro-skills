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

// Where a guard ends.
void endings(Dio dio, Bloc bloc, bool verbose) {
  final server = kReleaseMode ? prodUrl : devUrl
    ..interceptors.add(LogInterceptor()); // expect: SEC-005
  dio.options = verbose ? a : b
    ..logger = kDebugMode ? LogInterceptor() : null
    ..other = LogInterceptor(); // expect: SEC-005
  for (final d in clients)
    if (!kDebugMode) continue;
  dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  final all = const {if (kDebugMode) LogInterceptor()};
  final spread = [...?kDebugMode ? [LogInterceptor()] : null];
  final other = (kDebugMode)? LogInterceptor() : null;
}

void nextStatement(Dio dio) {
  if (kDebugMode) {
    dio.interceptors.add(LogInterceptor());
  }
  on<Started>((event, emit) => dio.interceptors.add(LogInterceptor())); // expect: SEC-005
}

void nextLiteral(Dio dio) {
  if (kDebugMode) {
    show();
  }
  <Interceptor>[LogInterceptor()].forEach(dio.interceptors.add); // expect: SEC-005
}

// Words that make a flag a debug flag, and words that don't.
void words(Dio dio) {
  if (config.enableAuditLog) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (config.showCallLogs) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (remoteConfig.enableLogs) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (!(config?.isProd ?? false)) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (config?.isDebug ?? true) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (kDebugMode | verbose) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (verbose ? kDebugMode : true) dio.interceptors.add(LogInterceptor()); // expect: SEC-005
  if (config?.isDebug ?? false) dio.interceptors.add(LogInterceptor());
  if (env == 'nonprod') dio.interceptors.add(LogInterceptor());
  if (isDevelop) dio.interceptors.add(LogInterceptor());
  if (config.enableLogcat) dio.interceptors.add(LogInterceptor());
  if (!isProductionServer) dio.interceptors.add(LogInterceptor());
}
