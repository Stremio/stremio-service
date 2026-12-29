//! Copyright (C) 2017-2026 Smart Code OOD 203358507

use std::fs;

/// The deb and rpm packages install the service under `/usr` and the Flatpak under `/app`,
/// so the desktop entry they share has to find the `stremio-service` wrapper through `PATH`.
#[test]
fn exec_does_not_depend_on_install_prefix() {
    let desktop_entry = fs::read_to_string(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/resources/com.stremio.service.desktop"
    ))
    .unwrap();

    let exec = desktop_entry
        .lines()
        .find_map(|line| line.strip_prefix("Exec="))
        .expect("Desktop entry should have an Exec key");

    assert!(
        !exec.contains('/'),
        "Exec should not contain an absolute path: {exec}"
    );
}
