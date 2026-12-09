import 'package:meta/meta.dart';
import 'package:project2027/domain/models/pillar.dart';

/// Something to do every day, or [targetDaysPerWeek] days a week.
@immutable
class Habit {
  const Habit({
    required this.id,
    required this.title,
    required this.pillar,
    required this.sortOrder,
    this.targetDaysPerWeek = 7,
    this.archived = false,
  });

  final String id;
  final String title;
  final Pillar pillar;
  final int targetDaysPerWeek;
  final int sortOrder;

  /// Archived habits keep their history but leave the checklist.
  final bool archived;

  Habit copyWith({
    String? title,
    Pillar? pillar,
    int? targetDaysPerWeek,
    int? sortOrder,
    bool? archived,
  }) => Habit(
    id: id,
    title: title ?? this.title,
    pillar: pillar ?? this.pillar,
    targetDaysPerWeek: targetDaysPerWeek ?? this.targetDaysPerWeek,
    sortOrder: sortOrder ?? this.sortOrder,
    archived: archived ?? this.archived,
  );

  @override
  bool operator ==(Object other) =>
      other is Habit &&
      other.id == id &&
      other.title == title &&
      other.pillar == pillar &&
      other.targetDaysPerWeek == targetDaysPerWeek &&
      other.sortOrder == sortOrder &&
      other.archived == archived;

  @override
  int get hashCode =>
      Object.hash(id, title, pillar, targetDaysPerWeek, sortOrder, archived);

  @override
  String toString() => 'Habit($title, ${pillar.name})';
}
