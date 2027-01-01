import 'package:flutter/services.dart';

/// Listens for incoming Android ACTION_VIEW file-open intents.
class AndroidIntentService {
  static const _channel = MethodChannel('com.sekaiorbit.orbitleaf/files');

  Future<void> init(void Function(String path) onFileOpened) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onOpenFile' && call.arguments is String) {
        onFileOpened(call.arguments as String);
      }
    });
    try {
      final initial = await _channel.invokeMethod<String>('getInitialFile');
      if (initial != null && initial.isNotEmpty) {
        onFileOpened(initial);
      }
    } on MissingPluginException {
      // Non-Android / widget test environment.
    }
  }
}
