import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:project2027/core/logging/app_logger.dart';

void main() {
  tearDown(Logger.root.clearListeners);

  test('redact hides content but keeps length', () {
    expect(redact('my private note'), '<redacted 15 chars>');
    expect(redact(''), '<redacted 0 chars>');
    expect(redact(null), '<null>');
  });

  test('debug mode prints every level', () {
    final lines = <String>[];
    configureLogging(debug: true, sink: lines.add);
    Logger('t')
      ..fine('detail')
      ..info('hello');
    expect(lines, ['FINE t: detail', 'INFO t: hello']);
  });

  test('release mode prints nothing and drops info', () {
    final lines = <String>[];
    final reported = <Object>[];
    configureLogging(
      debug: false,
      sink: lines.add,
      report: (e, _) => reported.add(e),
    );
    Logger('t').info('hello');
    expect(lines, isEmpty);
    expect(reported, isEmpty);
  });

  test('severe errors are reported without the error message in the line', () {
    final lines = <String>[];
    final reported = <Object>[];
    configureLogging(
      debug: true,
      sink: lines.add,
      report: (e, _) => reported.add(e),
    );
    Logger('t').severe('failed', StateError('private text'));
    expect(reported.single, isA<StateError>());
    expect(lines.single, 'SEVERE t: failed | StateError');
    expect(lines.single, isNot(contains('private text')));
  });

  test('installErrorHandlers routes Flutter errors to the logger', () {
    final lines = <String>[];
    configureLogging(debug: true, sink: lines.add);
    final restore = installErrorHandlers();
    addTearDown(restore);

    FlutterError.onError!(
      FlutterErrorDetails(exception: StateError('boom')),
    );
    expect(lines.single, startsWith('SEVERE uncaught: Flutter error'));
  });

  test('installErrorHandlers handles platform errors and restores', () {
    final lines = <String>[];
    configureLogging(debug: true, sink: lines.add);
    final before = PlatformDispatcher.instance.onError;
    final restore = installErrorHandlers();

    final handled = PlatformDispatcher.instance.onError!(
      StateError('x'),
      StackTrace.empty,
    );
    expect(handled, isTrue);
    expect(lines.single, startsWith('SEVERE uncaught: Platform error'));

    restore();
    expect(PlatformDispatcher.instance.onError, before);
  });
}
