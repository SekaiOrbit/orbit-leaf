import 'package:flutter/material.dart';

import '../state/app_controller.dart';
import '../theme/pdf_theme.dart';
import 'home/home_screen.dart';
import 'viewer/viewer_screen.dart';

/// Root widget switching between HomeScreen and ViewerScreen (mirrors AppRoot.kt).
class AppRoot extends StatelessWidget {
  const AppRoot({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final platformBrightness = MediaQuery.platformBrightnessOf(context);
        final brightness = switch (controller.themeChoice) {
          ThemeChoice.system => platformBrightness,
          ThemeChoice.light => Brightness.light,
          ThemeChoice.dark => Brightness.dark,
        };

        return MaterialApp(
          title: 'OrbitLeaf',
          debugShowCheckedModeBanner: false,
          theme: buildPdfcraftTheme(brightness),
          home: PopScope(
            canPop: !controller.inViewer,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop && controller.inViewer) {
                controller.returnHome();
              }
            },
            child: controller.inViewer
                ? ViewerScreen(controller: controller)
                : HomeScreen(controller: controller),
          ),
        );
      },
    );
  }
}
