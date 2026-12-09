import 'package:meta/meta.dart';

enum JournalKind {
  reflection,
  gratitude,
  free;

  static JournalKind parse(String name) => JournalKind.values.firstWhere(
    (k) => k.name == name,
    orElse: () => JournalKind.free,
  );
}

@immutable
class JournalEntry {
  const JournalEntry({
    required this.id,
    required this.day,
    required this.kind,
    required this.body,
  });

  final String id;
  final String day;
  final JournalKind kind;
  final String body;

  @override
  bool operator ==(Object other) =>
      other is JournalEntry &&
      other.id == id &&
      other.day == day &&
      other.kind == kind &&
      other.body == body;

  @override
  int get hashCode => Object.hash(id, day, kind, body);
}
