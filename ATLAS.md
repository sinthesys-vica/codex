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

From the repository root:

```powershell
.\build-atlas.ps1
.\codex-atlas.ps1
```

The build script compiles both `codex.exe` and `codex-code-mode-host.exe`. It
resolves the pinned `v8` crate version, downloads the matching Windows archive
and binding from the verified `openai/codex` Rusty V8 release, checks their
SHA-256 manifest, and passes the two required overrides to Cargo. This avoids
the missing default `denoland/rusty_v8` Windows artifact without compiling V8
from source.

The launcher intentionally reuses the normal Codex home, login, sessions, and
configuration. It changes the executable, not the house keys.

## Validation on 2026-08-20

- Patched Crossterm: `cargo check --all-features` passed.
- Codex TUI: `cargo check -p codex-tui` passed on Windows.
- TUI suite: 3,711 of 3,717 tests passed. The six failures were pre-existing,
  environment-sensitive snapshots (global `AGENTS.md`, locale, and local
  terminal/image state), not input-path failures.
- Release binary: `codex-rs/target/release/codex.exe`
- SHA-256: `40b28c96d9b8b52efebc93dbc8975f634a7e0f0470290ab259e3af41575e0837`
- Code Mode host: `codex-rs/target/release/codex-code-mode-host.exe`
- Code Mode host SHA-256:
  `2385e587e3294cf57cf300050f2e44b6790fb2294e1845d996448a1f0395047b`

The remaining acceptance test is intentionally physical: launch this build in
Windows Terminal, open the Windows emoji panel, and type a non-BMP character
such as the black heart. That exercises the console event stream that
a non-interactive test cannot reproduce faithfully.
