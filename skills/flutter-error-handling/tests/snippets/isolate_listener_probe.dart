// Runs the isolate error listener of references/global-handlers.md (Firebase Crashlytics) on a real uncaught error.
// tests/run.sh replaces the marker below with the statement it extracts from the reference.
import 'dart:async';
import 'dart:io';
import 'dart:isolate';

class FirebaseCrashlytics {
  static final instance = FirebaseCrashlytics();
  final recorded = Completer<(Object?, StackTrace?)>();

  Future<void> recordError(
    Object? error,
    StackTrace? stack, {
    bool fatal = false,
  }) async {
    if (!recorded.isCompleted) recorded.complete((error, stack));
  }
}

void _thrower() => throw StateError('boom');

Future<void> main() async {
  Isolate.current.setErrorsFatal(false);
  // SNIPPET
  Timer.run(_thrower);
  final (error, stack) = await FirebaseCrashlytics.instance.recorded.future
      .timeout(const Duration(seconds: 5), onTimeout: () => (null, null));
  final ok = '$error'.contains('boom') && '$stack'.contains('_thrower');
  stdout.writeln(
    'recorded: $error, stack ${stack == null ? 'missing' : 'present'}',
  );
  exit(ok ? 0 : 1);
}
