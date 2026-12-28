// Runs the TokenStorage and AuthInterceptor of references/secure-defaults-by-layer.md §1.1 and §1.2 against an
// in-memory backend. tests/run.sh extracts both classes from the markdown and runs this file next to them.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'auth_interceptor.dart';
import 'token_storage.dart';

const _tick = Duration(milliseconds: 10);

/// Accepts only the newest access token, and rotates both tokens: a refresh token works once.
class Backend implements HttpClientAdapter {
  Backend({
    this.refreshStatus = 200,
    this.refreshBody,
    this.refreshFailure,
    this.retryStatus = 200,
    this.rotates = true,
  });
  final int refreshStatus;
  final Object? refreshBody;
  final DioExceptionType? refreshFailure;
  final int retryStatus;
  final bool rotates;
  final servedTokens = <Object?>{}, foreignTokens = <Object?>[];
  int refreshes = 0;
  int issued = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancelled,
  ) async {
    await body?.drain<void>();
    final token = options.headers['Authorization'];
    if (options.uri.host != 'api.test') {
      foreignTokens.add(token);
      return _json(200, const {});
    }
    if (options.path != '/auth/refresh') {
      await Future<void>.delayed(_tick);
      final valid =
          token == 'Bearer bob' ||
          issued > 0 && token == 'Bearer access$issued';
      if (valid) servedTokens.add(token);
      return _json(valid ? retryStatus : 401, const {'ok': true});
    }
    refreshes++;
    final sent = (options.data as Map)['refresh_token'];
    final fresh = sent == (rotates ? 'refresh$issued' : 'refresh0');
    if (fresh) issued++;
    final tokens = {
      'access_token': 'access$issued',
      if (rotates) 'refresh_token': 'refresh$issued',
    };
    await Future<void>.delayed(_tick * 5);
    if (refreshFailure case final type?)
      throw DioException(requestOptions: options, type: type);
    if (!fresh) return _json(401, const {});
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

/// One app: the shared client with the interceptor, its storage, and how often the user was signed out.
class App {
  App(this.backend) {
    dio = _client()
      ..interceptors.add(
        AuthInterceptor(
          tokens,
          refreshClient: _client(),
          onSignedOut: () async {
            signOuts++;
            await send(); // like a sign-out that calls the API: it must not wait for itself
          },
        ),
      );
  }
  final Backend backend;
  final values = {
    'access_token': 'expired',
    'refresh_token': 'refresh0',
    'db_key': 'k',
  };
  late final storage = FlutterSecureStorage(values);
  late final tokens = TokenStorage(storage);
  late final Dio dio;
  int signOuts = 0;

  Dio _client() =>
      Dio(BaseOptions(baseUrl: 'https://api.test'))
        ..httpClientAdapter = backend;

  /// The status, or the kind of error when there is no response.
  Future<Object?> send({CancelToken? cancel, Object? data}) async {
    try {
      final options = Options(method: data == null ? 'GET' : 'POST');
      return (await dio.request<Object?>(
        '/items',
        data: data,
        options: options,
        cancelToken: cancel,
      )).statusCode;
    } on DioException catch (e) {
      final shown = '$e ${e.error} ${e.requestOptions.data} ${e.response}';
      if (shown.contains(RegExp('refresh[0-9]'))) return 'LEAKED REFRESH TOKEN';
      if (e.requestOptions.path != '/items')
        return 'the error of another request';
      return e.response?.statusCode ?? e.type.name;
    }
  }

  Future<List<Object?>> sendAll(int n, {CancelToken? cancel}) => Future.wait([
    for (var i = 0; i < n; i++) send(cancel: cancel),
  ]).timeout(const Duration(seconds: 10), onTimeout: () => const ['hangs']);

  String get state =>
      'refreshes ${backend.refreshes}, sign-outs $signOuts, stored ${values['access_token']}';
}

var _failed = false;

void expect(String name, Object? got, Object? want) {
  final ok = '$got' == '$want';
  _failed |= !ok;
  stdout.writeln('${ok ? 'PASS' : 'FAIL'} auth interceptor: $name');
  if (!ok) stdout.writeln('     got:  $got\n     want: $want');
}

Future<void> check(
  String name,
  Backend backend, {
  int requests = 1,
  required Object status,
  required String state,
}) async {
  final app = App(backend);
  final got = await app.sendAll(requests);
  expect(name, '$got ${app.state}', '${List.filled(requests, status)} $state');
}

Future<void> main() async {
  exitCode = 1; // a request that never completes ends the program here, not at exit() below
  await check(
    'five parallel 401s cause one refresh',
    Backend(),
    requests: 5,
    status: 200,
    state: 'refreshes 1, sign-outs 0, stored access1',
  );
  await check(
    'a 500 on the retried request keeps the session',
    Backend(retryStatus: 500),
    status: 500,
    state: 'refreshes 1, sign-outs 0, stored access1',
  );
  for (final status in [400, 401, 403]) {
    await check(
      'a refresh refused with $status signs out once',
      Backend(refreshStatus: status),
      requests: 5,
      status: 401,
      state: 'refreshes 1, sign-outs 1, stored null',
    );
  }

  // An outage: the caller gets the outage, not a 401, and never the refresh token.
  await check(
    'a 503 on the refresh keeps the session, and the caller sees the 503',
    Backend(refreshStatus: 503),
    status: 503,
    state: 'refreshes 1, sign-outs 0, stored expired',
  );
  await check(
    'a timeout on the refresh keeps the session, and five requests wait for one refresh',
    Backend(refreshFailure: DioExceptionType.receiveTimeout),
    requests: 5,
    status: 'receiveTimeout',
    state: 'refreshes 1, sign-outs 0, stored expired',
  );
  await check(
    'a refresh response without tokens keeps the session',
    Backend(refreshBody: const {'message': 'ok'}),
    status: 'unknown',
    state: 'refreshes 1, sign-outs 0, stored expired',
  );

  // The user leaves the screen while the refresh is running.
  for (final everything in [true, false]) {
    final app = App(Backend());
    final cancel = CancelToken();
    final leaving = app.sendAll(everything ? 5 : 1, cancel: cancel);
    final staying = app.sendAll(everything ? 0 : 4);
    await Future<void>.delayed(_tick * 3);
    cancel.cancel();
    await leaving;
    final got = '${await staying}, next ${await app.send()}, ${app.state}';
    expect(
      'cancelling ${everything ? 'every request' : 'one request'} during the refresh keeps the new tokens',
      got,
      '${List.filled(everything ? 0 : 4, 200)}, next 200, refreshes 1, sign-outs 0, stored access1',
    );
  }

  await check(
    'a refresh response without a refresh token keeps the old one',
    Backend(rotates: false),
    status: 200,
    state: 'refreshes 1, sign-outs 0, stored access1',
  );

  // The session changes just before the nth storage operation, for every operation a refresh needs.
  final signedOut = <String>{}, switched = <String>{};
  var steps = 0;
  for (var n = 1; ; n++) {
    final app = App(Backend());
    app.storage.before(n, app.tokens.clear);
    await app.send();
    if (!app.storage.interrupted) break;
    await Future<void>.delayed(_tick * 2);
    signedOut.add('${app.values} ${await app.send()}');

    final shared = App(Backend());
    shared.storage.before(n, () async {
      await shared.tokens.clear();
      await shared.tokens.save(access: 'bob', refresh: 'bobs');
    });
    await shared.sendAll(3);
    await Future<void>.delayed(_tick * 2);
    final sentAsBob = shared.backend.servedTokens.contains('Bearer bob');
    switched.add(
      '$sentAsBob ${shared.values['access_token']} ${shared.values['refresh_token']}',
    );
    steps++;
  }
  expect('a refresh has several steps to interrupt', steps >= 5, true);
  expect('signing out at any step of the refresh stays signed out', signedOut, {
    '{db_key: k} 401',
  });
  expect(
    'a waiting request is never sent as the next user, whose tokens stay',
    switched,
    {'false bob bobs'},
  );

  final elsewhere = App(Backend());
  await elsewhere.dio.get<Object?>('https://files.test/a.png');
  expect('another host never gets the token', elsewhere.backend.foreignTokens, [
    null,
  ]);

  final folder = Directory.systemTemp.createTempSync('auth_probe');
  final downloads = App(Backend(refreshStatus: 503));
  final failed = await downloads.dio
      .download('/items', '${folder.path}/a')
      .then<Object?>((r) => r.statusCode, onError: (Object e) => e);
  expect(
    'a download during an outage fails with a DioException',
    failed is DioException ? failed.response?.statusCode : failed.runtimeType,
    503,
  );
  final saved = await App(Backend()).dio.download('/items', '${folder.path}/b');
  expect('a download is retried after the refresh', saved.statusCode, 200);
  folder.deleteSync(recursive: true);

  expect(
    'a stream body is not sent twice',
    await App(Backend()).send(data: Stream.value(<int>[1, 2])),
    401,
  );

  final form = FormData.fromMap({
    'file': MultipartFile.fromString('x', filename: 'x.txt'),
  });
  expect(
    'an upload is sent again after the refresh',
    await App(Backend()).send(data: form),
    200,
  );
  expect(
    'a String request still gets a String',
    (await App(Backend()).dio.get<String>('/items')).data,
    '{"ok":true}',
  );

  final broken = App(
    Backend(refreshStatus: 200, refreshBody: const ['refresh1']),
  );
  expect(
    'a malformed refresh response does not leak into the error',
    '${await broken.send()} ${broken.state}',
    'unknown refreshes 1, sign-outs 0, stored expired',
  );

  final refused = App(Backend(refreshStatus: 401));
  await refused.send();
  expect(
    'a refused refresh leaves other secrets in the storage',
    refused.values,
    const {'db_key': 'k'},
  );
  exit(_failed ? 1 : 0);
}
