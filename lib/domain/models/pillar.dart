/// The six areas ASCEND tracks. Pure domain: icons and colours live in the UI
/// layer (`ui/core/theme/pillar_style.dart`).
enum Pillar {
  body('Body', 'Fitness, nutrition, sleep and recovery'),
  mind('Mind', 'Habits, focus, mood and well-being'),
  career('Career', 'Full-stack, AI, projects and interviews'),
  trading('Trading', 'Funded accounts, journal and discipline'),
  finance('Finance', 'Income, expenses, debt and savings'),
  life('Life', 'Relationships, experiences and reflection');

  const Pillar(this.label, this.description);

  final String label;
  final String description;

  /// Parses a stored name; unknown values fall back to [mind] rather than
  /// crashing on data written by a newer app version.
  static Pillar parse(String name) => Pillar.values.firstWhere(
    (p) => p.name == name,
    orElse: () => Pillar.mind,
  );
}
