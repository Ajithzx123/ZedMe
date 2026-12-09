import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project2027/ui/core/theme/ascend_theme.dart';
import 'package:project2027/ui/core/theme/tokens.dart';
import 'package:project2027/ui/core/widgets/widgets.dart';

Future<void> pump(
  WidgetTester tester,
  Widget child, {
  Brightness brightness = Brightness.dark,
  double textScale = 1,
  bool reduceMotion = false,
}) async {
  tester.view
    ..physicalSize = const Size(400, 900)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: brightness == Brightness.dark
          ? ThemeMode.dark
          : ThemeMode.light,
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(textScale),
          disableAnimations: reduceMotion,
        ),
        child: app!,
      ),
      home: Scaffold(body: SafeArea(child: child)),
    ),
  );
}

/// Every component in one column, used for goldens and overflow checks.
Widget gallery() => ListView(
  padding: const EdgeInsets.all(Space.lg),
  children: [
    const BigNumber(value: '71', unit: '%', caption: 'Day 1 of Project 2027'),
    const SizedBox(height: Space.lg),
    const FocusPanel(
      label: 'Now · 8:30 AM',
      title: 'Commute',
      subtitle: 'Next: Office at 9:30',
    ),
    const SectionLabel('Priorities'),
    ListRow(
      title: 'Gym: upper body',
      leading: CheckCircle(
        checked: true,
        onChanged: (_) {},
        semanticLabel: 'Gym: upper body',
      ),
      dimmed: true,
      strikeThrough: true,
      showDivider: false,
    ),
    ListRow(
      title: 'Backend: REST controllers',
      leading: CheckCircle(
        checked: false,
        onChanged: (_) {},
        semanticLabel: 'Backend: REST controllers',
      ),
    ),
    const SectionLabel('This week'),
    const ListRow(
      title: 'Gym',
      trailing: Text('3 / 4'),
      showDivider: false,
    ),
    const SizedBox(height: Space.md),
    const ThinProgress(value: 0.4),
    const SizedBox(height: Space.lg),
    const SizedBox(
      height: 180,
      child: EmptyState(
        title: 'Start your first workout',
        message: 'Log sets and reps to see your progress.',
        actionLabel: 'Create programme',
      ),
    ),
    const SizedBox(
      height: 180,
      child: ErrorState(message: 'Your data could not be loaded.'),
    ),
  ],
);

void main() {
  group('goldens', () {
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 2.0]) {
        final name = '${brightness.name}_${scale == 1 ? 'normal' : 'text200'}';
        testWidgets('components $name', (tester) async {
          await pump(
            tester,
            gallery(),
            brightness: brightness,
            textScale: scale,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: 'no overflow');
          await expectLater(
            find.byType(Scaffold),
            matchesGoldenFile('goldens/components_$name.png'),
          );
        });
      }
    }
  });

  group('CheckCircle', () {
    testWidgets('toggles on tap and reports the new value', (tester) async {
      var value = false;
      await pump(
        tester,
        StatefulBuilder(
          builder: (context, setState) => CheckCircle(
            checked: value,
            onChanged: (v) => setState(() => value = v),
            semanticLabel: 'Woke up on schedule',
          ),
        ),
      );
      await tester.tap(find.byType(CheckCircle));
      await tester.pumpAndSettle();
      expect(value, isTrue);
      expect(find.byIcon(Icons.check), findsOneWidget);
      await tester.tap(find.byType(CheckCircle));
      await tester.pumpAndSettle();
      expect(value, isFalse);
    });

    testWidgets('has a 48 dp tap target and a semantic label', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(
        tester,
        CheckCircle(
          checked: true,
          onChanged: (_) {},
          semanticLabel: 'Workout done',
        ),
      );
      final size = tester.getSize(find.byType(CheckCircle));
      expect(size.width, greaterThanOrEqualTo(minTapTarget));
      expect(size.height, greaterThanOrEqualTo(minTapTarget));
      expect(
        tester.getSemantics(find.byType(CheckCircle)),
        matchesSemantics(
          label: 'Workout done',
          hasCheckedState: true,
          isChecked: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('is read-only when onChanged is null', (tester) async {
      await pump(
        tester,
        const CheckCircle(
          checked: false,
          onChanged: null,
          semanticLabel: 'Locked',
        ),
      );
      await tester.tap(find.byType(CheckCircle));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check), findsNothing);
    });
  });

  group('ThinProgress', () {
    testWidgets('clamps out-of-range and NaN values', (tester) async {
      for (final v in [-1.0, 0.0, 0.5, 1.0, 7.0, double.nan]) {
        await pump(tester, ThinProgress(value: v));
        await tester.pumpAndSettle();
        final factor = tester
            .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
            .widthFactor!;
        expect(factor, inInclusiveRange(0, 1), reason: 'value $v');
      }
    });

    testWidgets('skips animation when reduce motion is on', (tester) async {
      await pump(tester, const ThinProgress(value: 0.5), reduceMotion: true);
      await tester.pump();
      final factor = tester
          .widget<FractionallySizedBox>(find.byType(FractionallySizedBox))
          .widthFactor;
      expect(factor, 0.5);
    });
  });

  group('ListRow', () {
    testWidgets('is tappable only when onTap is set', (tester) async {
      var taps = 0;
      await pump(
        tester,
        ListRow(title: 'Row', onTap: () => taps++),
      );
      await tester.tap(find.text('Row'));
      expect(taps, 1);
      expect(find.byType(InkWell), findsOneWidget);

      await pump(tester, const ListRow(title: 'Row'));
      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets('is at least 48 dp tall', (tester) async {
      await pump(tester, const ListRow(title: 'Row'));
      expect(
        tester.getSize(find.byType(ListRow)).height,
        greaterThanOrEqualTo(minTapTarget),
      );
    });
  });

  group('state views', () {
    testWidgets('EmptyState runs its action', (tester) async {
      var ran = false;
      await pump(
        tester,
        EmptyState(
          title: 'Nothing yet',
          message: 'Add one.',
          actionLabel: 'Add',
          onAction: () => ran = true,
        ),
      );
      await tester.tap(find.text('Add'));
      expect(ran, isTrue);
    });

    testWidgets('ErrorState offers retry only when it can', (tester) async {
      var retried = false;
      await pump(
        tester,
        ErrorState(message: 'Failed.', onRetry: () => retried = true),
      );
      await tester.tap(find.text('Try again'));
      expect(retried, isTrue);

      await pump(tester, const ErrorState(message: 'Failed.'));
      expect(find.text('Try again'), findsNothing);
    });
  });

  testWidgets('BigNumber and FocusPanel expose one readable label', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(
      tester,
      const Column(
        children: [
          BigNumber(value: '71', unit: '%', caption: 'Score'),
          FocusPanel(label: 'Now', title: 'Commute', subtitle: 'Next: Office'),
        ],
      ),
    );
    expect(find.bySemanticsLabel('71 %, Score'), findsOneWidget);
    expect(find.bySemanticsLabel('Now. Commute. Next: Office'), findsOneWidget);
    handle.dispose();
  });
}
