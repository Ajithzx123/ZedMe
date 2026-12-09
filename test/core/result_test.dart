import 'package:flutter_test/flutter_test.dart';
import 'package:project2027/core/result.dart';

void main() {
  test('Ok exposes its value', () {
    const r = Result<int>.ok(3);
    expect(r.valueOrNull, 3);
    expect(r.when(ok: (v) => 'ok $v', err: (f) => 'err'), 'ok 3');
  });

  test('Err exposes its failure', () {
    const r = Result<int>.err(AppFailure('nope'));
    expect(r.valueOrNull, isNull);
    expect(r.when(ok: (v) => 'ok', err: (f) => f.message), 'nope');
  });

  test('guard wraps a value', () async {
    final r = await Result.guard(() async => 7);
    expect(r.valueOrNull, 7);
  });

  test('guard keeps an AppFailure as is', () async {
    final r = await Result.guard<int>(() async => throw const AppFailure('x'));
    expect((r as Err<int>).failure.message, 'x');
  });

  test('guard converts any other error without leaking its message', () async {
    final r = await Result.guard<int>(() async => throw StateError('secret'));
    final failure = (r as Err<int>).failure;
    expect(failure.message, 'Unexpected error');
    expect(failure.cause, isA<StateError>());
    expect(failure.toString(), isNot(contains('secret')));
  });
}
