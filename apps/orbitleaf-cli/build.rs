//! Windows only: embed version info (VERSIONINFO) into `orbitleaf-cli.exe`, so Explorer's
//! Details tab, `(Get-Item orbitleaf-cli.exe).VersionInfo` and inventory tools can read the version
//! and publisher, as they can for `orbitleaf.exe` (`apps/orbitleaf/build.rs`).
//!
//! On every other target this does nothing. A missing resource compiler is a warning, so a
//! cross-compile from macOS or Linux still links, unless `ORBITLEAF_REQUIRE_WINRES=1` turns it
//! into an error (for release builds).

fn main() {
    println!("cargo:rerun-if-changed=build.rs");
    println!("cargo:rerun-if-env-changed=ORBITLEAF_REQUIRE_WINRES");
    if std::env::var("CARGO_CFG_TARGET_OS").as_deref() != Ok("windows") {
        return;
    }
    let mut res = winresource::WindowsResource::new();
    res.set("ProductName", "OrbitLeaf")
        .set("FileDescription", "OrbitLeaf command-line tool")
        .set("LegalCopyright", "Copyright (c) the OrbitLeaf contributors. MIT OR Apache-2.0.")
        .set("OriginalFilename", "orbitleaf-cli.exe")
        .set("InternalName", "orbitleaf-cli");
    if let Err(e) = res.compile() {
        if std::env::var_os("ORBITLEAF_REQUIRE_WINRES").is_some() {
            println!("cargo::error=embedding Windows resources failed: {e}");
            return;
        }
        println!("cargo:warning=orbitleaf-cli.exe built without version resources: {e}");
    }
}
