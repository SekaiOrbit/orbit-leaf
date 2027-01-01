import 'dart:async';

import 'package:flutter/material.dart';

import 'services/android_intent_service.dart';
import 'state/app_controller.dart';
import 'ui/app_root.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController();
  final intents = AndroidIntentService();
  unawaited(intents.init(controller.openPath));
  runApp(AppRoot(controller: controller));
}
