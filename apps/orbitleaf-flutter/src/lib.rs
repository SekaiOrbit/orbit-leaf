//! OrbitLeaf Flutter FFI crate.
//!
//! All safe Rust APIs live in [`api`]. `frb_generated` is produced by
//! `flutter_rust_bridge_codegen generate` during native builds.

pub mod api;
pub mod universal;

#[cfg(has_frb)]
#[allow(unsafe_code)]
mod frb_generated;
