import 'dart:convert';
import 'dart:isolate';
import 'dart:isolate' as iso;

import 'package:flutter/foundation.dart';

class FeedSource {
  Future<List<Object?>> a(String body) => compute((raw) => jsonDecode(raw) as List<Object?>, body);
  Future<List<Object?>> b(String body) => compute((String raw) {
        final trimmed = raw.trim();
        return jsonDecode(trimmed) as List<Object?>;
      }, body);
  Future<List<Object?>> c(String body) => Isolate.run(() => jsonDecode(body) as List<Object?>);
  Future<List<Object?>> e(String body) => iso.Isolate.run(() => jsonDecode(body) as List<Object?>);
  Future<List<Object?>> f(String body) => Isolate.run(debugName: 'feed', () => jsonDecode(body) as List<Object?>);

  // Only the callback runs in the other isolate; the message is decoded here.
  Future<int> d(String body) => compute(count, jsonDecode(body) as List<Object?>); // expect: PERF-011
}
