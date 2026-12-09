import 'package:meta/meta.dart';

@immutable
class UserProfile {
  const UserProfile({
    required this.id,
    required this.displayName,
    required this.startDay,
  });

  final String id;
  final String displayName;

  /// First day of the plan, `yyyy-MM-dd`.
  final String startDay;

  @override
  bool operator ==(Object other) =>
      other is UserProfile &&
      other.id == id &&
      other.displayName == displayName &&
      other.startDay == startDay;

  @override
  int get hashCode => Object.hash(id, displayName, startDay);
}
