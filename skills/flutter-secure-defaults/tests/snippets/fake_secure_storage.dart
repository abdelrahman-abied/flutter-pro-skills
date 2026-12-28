// Stands in for flutter_secure_storage. tests/run.sh appends the TokenStorage class of
// references/secure-defaults-by-layer.md §1.1 to this file.

/// In memory, but asynchronous like the platform channel.
class FlutterSecureStorage {
  FlutterSecureStorage(this.values);
  final Map<String, String> values;

  Future<void> _hop() => Future<void>.delayed(const Duration(milliseconds: 1));

  Future<String?> read({required String key}) async {
    await _hop();
    return values[key];
  }

  Future<void> write({required String key, required String? value}) async {
    await _hop();
    value == null ? values.remove(key) : values[key] = value;
  }

  Future<void> delete({required String key}) async {
    await _hop();
    values.remove(key);
  }

  Future<void> deleteAll() async {
    await _hop();
    values.clear();
  }
}
