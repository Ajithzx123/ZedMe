import 'package:get/get.dart';
import 'package:project2027/core/clock.dart';

/// Global dependencies, registered once at startup. Controllers are created
/// by route bindings so they are disposed with their route.
class AppBindings extends Bindings {
  @override
  void dependencies() {
    Get.put<Clock>(const SystemClock(), permanent: true);
  }
}
