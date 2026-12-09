import 'package:get/get.dart';
import 'package:project2027/ui/features/shell/controllers/shell_controller.dart';
import 'package:project2027/ui/features/shell/views/shell_view.dart';

abstract final class AppRoutes {
  static const shell = '/';

  static final pages = <GetPage<dynamic>>[
    GetPage<void>(
      name: shell,
      page: ShellView.new,
      binding: BindingsBuilder<void>(() => Get.lazyPut(ShellController.new)),
    ),
  ];
}
