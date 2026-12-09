import 'package:get/get.dart';

/// The five primary destinations (PLAN §10.3).
enum ShellTab {
  today('Today'),
  progress('Progress'),
  coach('Coach'),
  journal('Journal'),
  profile('Profile');

  const ShellTab(this.label);

  final String label;
}

class ShellController extends GetxController {
  final Rx<ShellTab> tab = ShellTab.today.obs;

  // ignore: use_setters_to_change_properties, an intent-revealing action.
  void select(ShellTab value) => tab.value = value;
}
