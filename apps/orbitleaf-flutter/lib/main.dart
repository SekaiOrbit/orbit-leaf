import 'dart:async';

import 'package:flutter/material.dart';

import 'bridge/generated/frb_generated.dart';
import 'services/android_intent_service.dart';
import 'state/app_controller.dart';
import 'ui/app_root.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RustLib.init();
  final controller = AppController();
  final intents = AndroidIntentService();
  unawaited(intents.init(controller.openPath));
  runApp(AppRoot(controller: controller));
}
