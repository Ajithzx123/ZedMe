import 'package:meta/meta.dart';
import 'package:project2027/domain/models/day_type.dart';
import 'package:project2027/domain/models/pillar.dart';

/// One of the (up to three) things that matter on a day.
@immutable
class Priority {
  const Priority({
    required this.id,
    required this.day,
    required this.title,
    required this.sortOrder,
    this.done = false,
  });

  final String id;
  final String day;
  final String title;
  final bool done;
  final int sortOrder;

  @override
  bool operator ==(Object other) =>
      other is Priority &&
      other.id == id &&
      other.day == day &&
      other.title == title &&
      other.done == done &&
      other.sortOrder == sortOrder;

  @override
  int get hashCode => Object.hash(id, day, title, done, sortOrder);
}

/// A block of the day. Times are minutes from midnight; [endMinute] is null
/// for a point in time such as "wake up".
@immutable
class ScheduleBlock {
  const ScheduleBlock({
    required this.id,
    required this.startMinute,
    required this.title,
    this.endMinute,
    this.pillar,
  });

  final String id;
  final int startMinute;
  final int? endMinute;
  final String title;
  final Pillar? pillar;

  /// Whether [minute] (from midnight) falls inside this block.
  bool contains(int minute) => endMinute == null
      ? minute == startMinute
      : minute >= startMinute && minute < endMinute!;

  @override
  bool operator ==(Object other) =>
      other is ScheduleBlock &&
      other.id == id &&
      other.startMinute == startMinute &&
      other.endMinute == endMinute &&
      other.title == title &&
      other.pillar == pillar;

  @override
  int get hashCode => Object.hash(id, startMinute, endMinute, title, pillar);
}

/// The schedule for one day type.
class DaySchedule {
  const DaySchedule({required this.dayType, required this.blocks});

  final DayType dayType;
  final List<ScheduleBlock> blocks;

  /// The block in progress at [minute], or the next one when between blocks.
  ScheduleBlock? currentOrNext(int minute) {
    for (final b in blocks) {
      if (b.contains(minute)) return b;
    }
    for (final b in blocks) {
      if (b.startMinute > minute) return b;
    }
    return null;
  }
}

/// The evening check-in.
@immutable
class CheckIn {
  const CheckIn({
    required this.id,
    required this.day,
    this.mood,
    this.energy,
    this.wakeMinute,
    this.wentWell = '',
    this.challenge = '',
    this.improvement = '',
  });

  final String id;
  final String day;
  final int? mood;
  final int? energy;
  final int? wakeMinute;
  final String wentWell;
  final String challenge;
  final String improvement;

  @override
  bool operator ==(Object other) =>
      other is CheckIn &&
      other.id == id &&
      other.day == day &&
      other.mood == mood &&
      other.energy == energy &&
      other.wakeMinute == wakeMinute &&
      other.wentWell == wentWell &&
      other.challenge == challenge &&
      other.improvement == improvement;

  @override
  int get hashCode => Object.hash(
    id,
    day,
    mood,
    energy,
    wakeMinute,
    wentWell,
    challenge,
    improvement,
  );
}
