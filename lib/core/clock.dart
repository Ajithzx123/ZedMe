/// Source of "now". Everything that needs the current time takes a [Clock]
/// so tests can freeze time and midnight behaviour is verifiable.
// ignore: one_member_abstracts, an injectable seam that tests replace.
abstract interface class Clock {
  DateTime now();
}

class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now();
}

/// A clock that always returns the same instant, or whatever [advance] set.
class FixedClock implements Clock {
  FixedClock(this._now);

  DateTime _now;

  @override
  DateTime now() => _now;

  void advance(Duration by) => _now = _now.add(by);

  // ignore: use_setters_to_change_properties, a method reads clearer in tests.
  void set(DateTime value) => _now = value;
}
