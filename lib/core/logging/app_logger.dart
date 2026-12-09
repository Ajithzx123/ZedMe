import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';

/// Replaces user content with a length marker. Use for anything that came
/// from the person (journal text, notes, amounts): logs must never contain it.
String redact(String? value) =>
    value == null ? '<null>' : '<redacted ${value.length} chars>';

/// Sink for errors that should reach a crash reporter (Crashlytics, 1.14).
typedef ErrorReporter = void Function(Object error, StackTrace? stack);

/// Configures the root logger. Debug builds print everything; release builds
/// only warnings and above, and only to [report] (never the console).
void configureLogging({
  bool? debug,
  void Function(String line)? sink,
  ErrorReporter? report,
}) {
  final isDebug = debug ?? kDebugMode;
  Logger.root
    ..level = isDebug ? Level.ALL : Level.WARNING
    ..clearListeners()
    ..onRecord.listen((r) {
      final line =
          '${r.level.name} ${r.loggerName}: ${r.message}'
          '${r.error == null ? '' : ' | ${r.error.runtimeType}'}';
      if (isDebug) (sink ?? debugPrint)(line);
      if (r.level >= Level.SEVERE && r.error != null) {
        report?.call(r.error!, r.stackTrace);
      }
    });
}

/// Routes uncaught Flutter and platform errors to the logger.
///
/// Returns a function that restores the previous handlers (used in tests).
VoidCallback installErrorHandlers({Logger? logger}) {
  final log = logger ?? Logger('uncaught');
  final previousFlutter = FlutterError.onError;
  final previousPlatform = PlatformDispatcher.instance.onError;

  FlutterError.onError = (details) {
    log.severe(
      'Flutter error: ${details.exceptionAsString()}',
      details.exception,
      details.stack,
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    log.severe('Platform error', error, stack);
    return true;
  };

  return () {
    FlutterError.onError = previousFlutter;
    PlatformDispatcher.instance.onError = previousPlatform;
  };
}
