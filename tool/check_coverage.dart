// Fails when line coverage of hand-written code is below a threshold.
//
// Usage: dart run tool/check_coverage.dart coverage/lcov.info 90
//
// Generated files and the app bootstrap are excluded: they are covered by
// the generator's own guarantees and by integration tests respectively.
import 'dart:io';

const _excluded = <String>['.g.dart', '.freezed.dart', 'lib/main.dart'];

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln('usage: check_coverage <lcov.info> <minPercent>');
    exit(64);
  }
  final minPercent = double.parse(args[1]);
  final lines = File(args[0]).readAsLinesSync();

  var found = 0;
  var hit = 0;
  String? file;
  var skip = false;
  final perFile = <String, (int, int)>{};
  var fileFound = 0;
  var fileHit = 0;

  void closeFile() {
    if (file != null && !skip) perFile[file] = (fileHit, fileFound);
  }

  for (final line in lines) {
    if (line.startsWith('SF:')) {
      closeFile();
      file = line.substring(3).replaceAll(r'\', '/');
      skip = _excluded.any((e) => file!.endsWith(e));
      fileFound = 0;
      fileHit = 0;
    } else if (line.startsWith('DA:') && !skip) {
      final parts = line.substring(3).split(',');
      fileFound++;
      found++;
      if (int.parse(parts[1]) > 0) {
        fileHit++;
        hit++;
      }
    }
  }
  closeFile();

  final percent = found == 0 ? 0.0 : hit * 100 / found;
  stdout.writeln(
    'Line coverage: ${percent.toStringAsFixed(1)}% '
    '($hit of $found lines)',
  );
  final weakest = perFile.entries.where((e) => e.value.$2 > 0).toList()
    ..sort(
      (a, b) => (a.value.$1 / a.value.$2).compareTo(b.value.$1 / b.value.$2),
    );
  for (final e in weakest.take(5)) {
    stdout.writeln(
      '  ${(e.value.$1 * 100 / e.value.$2).toStringAsFixed(0)}% '
      '${e.key}',
    );
  }
  if (percent < minPercent) {
    stderr.writeln('Below the required $minPercent%');
    exit(1);
  }
}
