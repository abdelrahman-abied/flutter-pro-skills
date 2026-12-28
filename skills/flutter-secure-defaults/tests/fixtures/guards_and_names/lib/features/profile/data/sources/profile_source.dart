import 'package:dio/dio.dart';
import 'package:hive_ce/hive.dart';

class ProfileSource {
  ProfileSource(this.dio, this._client, this._box, this._cache);
  final Dio dio;
  final ApiClient _client;
  final Box<String> _box;
  final KeyValueCache _cache;

  // HTTP PUTs, not key-value stores.
  Future<void> change(String pw) => dio.put('/v1/user/password', data: {'newPassword': pw});
  Future<void> reset(String pw) => _client.put(passwordUrl, pw);
  Future<void> rotate(String t) => backend.put('auth/token', body: t);

  Future<void> remember(String accessToken) async {
    await _box.put('access_token', accessToken); // expect: SEC-001
    await _cache.put('access_token', accessToken); // expect: SEC-001
  }
}
