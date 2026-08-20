# codex-atlas

This is my working fork of [`openai/codex`](https://github.com/openai/codex).
`upstream` remains the official repository; `origin` is
[`sinthesys-vica/codex`](https://github.com/sinthesys-vica/codex).

## First delta: Windows non-BMP input

The stock Windows TUI loses characters above `U+FFFF` when the Windows emoji
panel injects each UTF-16 surrogate as interleaved key-down and key-up records.
The fork pins a patched Crossterm commit that ignores surrogate key-up halves,
allowing the two key-down halves to decode into the intended Unicode scalar.

- Codex branch: `atlas/windows-non-bmp-input`
- Crossterm branch: `atlas/non-bmp-windows-input`
- Crossterm commit: `fc558ef643ee6afab37487161e7b9ec45cc4be41`
- Upstream report: `openai/codex#37578`
- Original fix: `crossterm-rs/crossterm#1073` by kt81

The Windows release build also raises the recursion limit at the three crate
boundaries that instantiate the current remote-exec async type chain. Without
that compile-only adjustment, Rust 1.95 overflows trait evaluation in release
mode even though `cargo check` succeeds.

## Build and run

From `codex-rs`, with the Visual Studio x64 developer environment loaded:

```powershell
cargo build --release -p codex-cli --bin codex
..\codex-atlas.ps1
```

The launcher intentionally reuses the normal Codex home, login, sessions, and
configuration. It changes the executable, not the house keys.

## Validation on 2026-08-20

- Patched Crossterm: `cargo check --all-features` passed.
- Codex TUI: `cargo check -p codex-tui` passed on Windows.
- TUI suite: 3,711 of 3,717 tests passed. The six failures were pre-existing,
  environment-sensitive snapshots (global `AGENTS.md`, locale, and local
  terminal/image state), not input-path failures.
- Release binary: `codex-rs/target/release/codex.exe`
- SHA-256: `0538a8739ccb77a22f7cb00702ff95ad2efad5d399a23b2df023d1f5b4237df3`

The remaining acceptance test is intentionally physical: launch this build in
Windows Terminal, open the Windows emoji panel, and type a non-BMP character
such as the black heart. That exercises the console event stream that
a non-interactive test cannot reproduce faithfully.
