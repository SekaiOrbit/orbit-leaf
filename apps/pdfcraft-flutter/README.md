# PdfCraft Flutter (`apps/pdfcraft-flutter`)

Cross-platform Flutter UI (Android-first, iOS/Desktop-ready) backed by `pdftune`'s Rust engine (`pdfcraft-engine`, `pdfcraft-render`, `pdfcraft-automation`).

> **Note:** `apps/pdfcraft-android` (Kotlin/Jetpack Compose) is kept untouched until the Flutter port reaches parity and passes all tests.

## Step 1 Status
- `Cargo.toml` & `src/lib.rs`: Rust FFI crate (`FlutterSession`) mirroring `MobileSession` for `flutter_rust_bridge`.
- `lib/theme/pdf_theme.dart`: Exact port of `Theme.kt` (`LightPdfColors`, `DarkPdfColors`, `ThemeChoice`, `PdfcraftTheme`).
- `lib/models/document_models.dart`: Document, page, outline, file row, and multi-tab + reading-progress models.
- `lib/bridge/engine_bridge.dart`: `EngineBridge` interface + `StubEngineBridge` (replace with generated `flutter_rust_bridge` bindings once codegen runs).
- `lib/state/app_controller.dart`: Multi-tab + home/viewer state controller.
- `lib/ui/app_root.dart`, `lib/ui/home/home_screen.dart`, `lib/ui/viewer/viewer_screen.dart`: App shell, 4-tab home navigation, and initial multi-tab viewer shell.
- `test/app_test.dart`: Widget & unit tests.

## Build & Test (on your PC / CI)

```sh
# 1. Test the Rust bridge crate
cargo test -p pdfcraft-flutter

# 2. Run Flutter tests
cd apps/pdfcraft-flutter
flutter pub get
flutter test

# 3. Run on Android device/emulator
flutter run
```
