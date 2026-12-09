import 'package:flutter/widgets.dart';
import 'package:project2027/app/app.dart';
import 'package:project2027/core/logging/app_logger.dart';

/// Bootstrap only: logging, error handlers, then the app. Anything slow
/// (sync, notifications) is started after the first frame.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  configureLogging();
  installErrorHandlers();
  runApp(const AscendApp());
}
