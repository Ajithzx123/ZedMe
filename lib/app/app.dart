import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:project2027/app/bindings.dart';
import 'package:project2027/app/routes.dart';
import 'package:project2027/ui/core/theme/ascend_theme.dart';

class AscendApp extends StatelessWidget {
  const AscendApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'ASCEND',
      debugShowCheckedModeBanner: false,
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      initialBinding: AppBindings(),
      initialRoute: AppRoutes.shell,
      getPages: AppRoutes.pages,
    );
  }
}
