// Runs the AuthInterceptor of references/secure-defaults-by-layer.md §1.2 against an in-memory backend.
// tests/run.sh extracts the class into auth_interceptor.dart and runs this file next to it.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'auth_interceptor.dart';
import 'token_storage.dart';

/// Accepts only the newest access token and rotates both tokens on every refresh.
class Backend implements HttpClientAdapter {
  Backend({
    this.refreshStatus = 200,
    this.refreshBody,
    this.refreshTimesOut = false,
    this.retryStatus = 200,
  });
  final int refreshStatus;
  final Object? refreshBody;
  final bool refreshTimesOut;
  final int retryStatus;
  int refreshes = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancelled,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 5));
    if (options.path != '/auth/refresh') {
      final valid =
          refreshes > 0 &&
          options.headers['Authorization'] == 'Bearer access$refreshes';
      return _json(valid ? retryStatus : 401, const {});
    }
    refreshes++;
    if (refreshTimesOut) {
      throw DioException.receiveTimeout(
        timeout: const Duration(seconds: 1),
        requestOptions: options,
      );
    }
    final tokens = {
      'access_token': 'access$refreshes',
      'refresh_token': 'refresh$refreshes',
    };
    return _json(
      refreshStatus,
      refreshStatus == 200 ? refreshBody ?? tokens : const {},
    );
  }

  ResponseBody _json(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

Future<bool> check(
  String name,
  Backend backend, {
  int requests = 5,
  required int refreshes,
  required int signOuts,
  required int? status,
  required String? stored,
}) async {
  final tokens = TokenStorage();
  var signedOut = 0;
  Dio client() =>
      Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..httpClientAdapter = backend;
  final dio = client()
    ..interceptors.add(
      AuthInterceptor(
        tokens,
        refreshClient: client(),
        onSignedOut: () async => signedOut++,
      ),
    );
  Future<int?> send(int i) async {
    try {
      return (await dio.get<Object?>('/items/$i')).statusCode;
    } on DioException catch (e) {
      return e.response?.statusCode;
    }
  }

  final got = await Future.wait([for (var i = 0; i < requests; i++) send(i)])
      .timeout(const Duration(seconds: 10), onTimeout: () => const [-1]);
  final ok =
      backend.refreshes == refreshes &&
      signedOut == signOuts &&
      got.length == requests &&
      got.every((s) => s == status) &&
      tokens.access == stored;
  stdout.writeln('${ok ? 'PASS' : 'FAIL'} auth interceptor: $name');
  if (!ok) {
    stdout.writeln(
      '     refreshes ${backend.refreshes} (want $refreshes), sign-outs $signedOut (want $signOuts), '
      'statuses $got (want $status), stored access token ${tokens.access} (want $stored)',
    );
  }
  return ok;
}

Future<void> main() async {
  final results = [
    await check(
      'five parallel 401s cause one refresh',
      Backend(),
      refreshes: 1,
      signOuts: 0,
      status: 200,
      stored: 'access1',
    ),
    await check(
      'a 500 on the retried request keeps the session',
      Backend(retryStatus: 500),
      requests: 1,
      refreshes: 1,
      signOuts: 0,
      status: 500,
      stored: 'access1',
    ),
    await check(
      'a refused refresh token signs out once and clears the tokens',
      Backend(refreshStatus: 401),
      refreshes: 1,
      signOuts: 1,
      status: 401,
      stored: null,
    ),
    await check(
      "OAuth's 400 invalid_grant signs out",
      Backend(refreshStatus: 400),
      requests: 1,
      refreshes: 1,
      signOuts: 1,
      status: 401,
      stored: null,
    ),
    await check(
      'a 503 on the refresh keeps the session',
      Backend(refreshStatus: 503),
      requests: 1,
      refreshes: 1,
      signOuts: 0,
      status: 401,
      stored: 'expired',
    ),
    await check(
      'a timeout on the refresh keeps the session',
      Backend(refreshTimesOut: true),
      requests: 1,
      refreshes: 1,
      signOuts: 0,
      status: 401,
      stored: 'expired',
    ),
    await check(
      'a refresh response without tokens keeps the session and the queue moving',
      Backend(refreshBody: const {'message': 'ok'}),
      requests: 2,
      refreshes: 2,
      signOuts: 0,
      status: 401,
      stored: 'expired',
    ),
  ];
  exit(results.contains(false) ? 1 : 0);
}
