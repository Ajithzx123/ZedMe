import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:project2027/ui/core/widgets/widgets.dart';
import 'package:project2027/ui/features/shell/controllers/shell_controller.dart';

/// Hosts the five tabs. Only the selected tab is built, so hidden tabs cost
/// nothing; each tab's own state lives in its controller.
class ShellView extends GetView<ShellController> {
  const ShellView({super.key});

  static const _icons = <ShellTab, IconData>{
    ShellTab.today: Icons.wb_sunny_outlined,
    ShellTab.progress: Icons.show_chart,
    ShellTab.coach: Icons.auto_awesome_outlined,
    ShellTab.journal: Icons.book_outlined,
    ShellTab.profile: Icons.person_outline,
  };

  static const _comingIn = <ShellTab, String>{
    ShellTab.today: 'Your day, priorities and habits arrive in Phase 1.',
    ShellTab.progress:
        'Scores, streaks and the weekly scorecard arrive in Phase 1.',
    ShellTab.coach:
        'The AI coach arrives in Phase 5. Everything else works without it.',
    ShellTab.journal: 'Check-ins and notes arrive in Phase 1.',
    ShellTab.profile:
        'Goals, habits, reminders and app lock arrive in Phase 1.',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Obx(() {
          final tab = controller.tab.value;
          return EmptyState(title: tab.label, message: _comingIn[tab]!);
        }),
      ),
      bottomNavigationBar: Obx(
        () => NavigationBar(
          selectedIndex: controller.tab.value.index,
          onDestinationSelected: (i) => controller.select(ShellTab.values[i]),
          destinations: [
            for (final t in ShellTab.values)
              NavigationDestination(icon: Icon(_icons[t]), label: t.label),
          ],
        ),
      ),
    );
  }
}
