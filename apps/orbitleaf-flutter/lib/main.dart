import 'package:flutter/material.dart';

import 'state/app_controller.dart';
import 'ui/app_root.dart';

void main() {
  final controller = AppController();
  runApp(AppRoot(controller: controller));
}
