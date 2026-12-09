import 'package:meta/meta.dart';

/// A body measurement. [value] is in hundredths of the unit (7250 = 72.50 kg),
/// so no floating point is stored.
@immutable
class Measurement {
  const Measurement({
    required this.id,
    required this.day,
    required this.kind,
    required this.value,
  });

  final String id;
  final String day;
  final String kind;
  final int value;

  double get asDouble => value / 100;

  @override
  bool operator ==(Object other) =>
      other is Measurement &&
      other.id == id &&
      other.day == day &&
      other.kind == kind &&
      other.value == value;

  @override
  int get hashCode => Object.hash(id, day, kind, value);
}
