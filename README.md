<p align="center">
  <img src="apps/orbitleaf-flutter/assets/logo/orbitleaf-logo.png" width="128" height="128" alt="OrbitLeaf logo">
</p>

<h1 align="center">OrbitLeaf</h1>

<p align="center">
  <b>All-format document reader and lightweight document &amp; PDF tools, powered by Rust and Flutter.</b><br>
  Android · iOS · Windows · macOS · Linux
</p>

<p align="center">
  <img alt="License: MIT OR Apache-2.0" src="https://img.shields.io/badge/license-MIT%20OR%20Apache--2.0-147af3?style=flat-square">
  <img alt="Core: Rust" src="https://img.shields.io/badge/core-Rust-b7410e?style=flat-square">
  <img alt="UI: Flutter" src="https://img.shields.io/badge/UI-Flutter-02569B?style=flat-square">
  <img alt="Package ID: com.sekaiorbit.orbitleaf" src="https://img.shields.io/badge/id-com.sekaiorbit.orbitleaf-2ea44f?style=flat-square">
</p>

---

## Architecture

- **`apps/orbitleaf-flutter`**: Cross-platform Flutter UI (`com.sekaiorbit.orbitleaf`) targeting Android, iOS, Linux, macOS, and Windows.
- **`apps/orbitleaf-cli`**: Headless CLI and MCP server (`orbitleaf-cli`).
- **`crates/`**: Pure-Rust PDF and document engine (`orbitleaf-engine`, `orbitleaf-render`, `orbitleaf-organize`, `orbitleaf-optimize`, `orbitleaf-export`, `orbitleaf-create`, `orbitleaf-edit`, `orbitleaf-annot`, `orbitleaf-automation`, and supporting crates).
- **Roadmap & Agent Rules**: See [docs/PROJECT_PLAN.md](docs/PROJECT_PLAN.md).

## Build & Test

```sh
# Rust bridge & core unit tests
cargo test -p orbitleaf-flutter

# Flutter tests
cd apps/orbitleaf-flutter
flutter pub get
flutter test

# Android arm64 release APK
flutter build apk --release --target-platform android-arm64
```

## License & Attribution

Dual-licensed under **MIT OR Apache-2.0** ([LICENSE-MIT](LICENSE-MIT), [LICENSE-APACHE](LICENSE-APACHE)).

The Rust PDF core engine is based on OrbitLeaf by the SekaiOrbit team (MIT OR Apache-2.0). See [NOTICE](NOTICE) and [ATTRIBUTION.md](ATTRIBUTION.md) for third-party notices.
