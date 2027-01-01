fn main() {
    println!("cargo::rustc-check-cfg=cfg(has_frb)");
    println!("cargo::rustc-check-cfg=cfg(frb_expand)");
    println!("cargo:rerun-if-changed=src/frb_generated.rs");
    if std::path::Path::new("src/frb_generated.rs").exists() {
        println!("cargo:rustc-cfg=has_frb");
    }
}
