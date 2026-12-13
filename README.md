# pc1-shell

The PC1 console shell: a controller-first Godot 4 interface with a game library,
Files, settings and an on-screen keyboard, plus an embedded Chromium browser built
as a CEF GDExtension.

## What it is

PC1 is a controller-only console OS (see
[MarwanOS](https://github.com/MarwanSummakieh/MarwanOS)). This repository is the
full-screen shell that runs in its session: everything the player sees, from the
library to Wi-Fi settings, works with a gamepad alone. System work is done by
Linux helpers and by the backend components
([pc1-installers](https://github.com/MarwanSummakieh/pc1-installers),
[pc1-controllers](https://github.com/MarwanSummakieh/pc1-controllers),
[pc1-services](https://github.com/MarwanSummakieh/pc1-services)); the shell sends
them requests and renders their state.

MarwanOS carries a pinned copy of these files at the same paths, recorded in its
`pc1-components.json`, and exports the shell during the image build.

## Features

- Library of desktop apps, Steam games and Windows applications, with an
  in-application overlay (Home menu) and launch/resume/close lifecycle.
- Files: browse, search, split view, previews, copy/move with cancel, rename,
  trash and restore.
- Browser (Mowser): embedded Chromium with tabs, history, bookmarks, downloads,
  file uploads and web dialogs, all controller-driven.
- Compact, movable on-screen keyboard.
- Settings for Wi-Fi, audio, display, updates, power and system info.
- Controller setup screen for Windows installers, and a notification inbox.

Controls and limits of Files and Browser are in
[docs/built-in-tools.md](docs/built-in-tools.md).

## Tech stack

Godot 4.7.1 (GDScript), C++ GDExtension on CEF and godot-cpp (`mowser/`),
Bash test harnesses, Phosphor icon font.

## Project layout

| Path | Purpose |
|---|---|
| `shell/` | The Godot project (`project.godot`, `scenes/`, `src/`); see [shell/README.md](shell/README.md) |
| `mowser/` | Browser GDExtension and CEF helper, built with `make` inside the image build |
| `tests/` | Headless Godot test scenes and browser fixtures |
| `scripts/` | Test runners (`check-*.sh`), Xvfb/WSL harnesses and dated bench deploy scripts |
| `config/godot.env` | Pinned Godot version and editor checksum |

## Running the checks

Use Godot 4.7.1. Point `GODOT_BIN` at the editor binary:

```bash
GODOT_BIN=/path/to/godot bash scripts/check-shell.sh
```

The CI (`.github/workflows/checks.yml`) downloads the editor pinned in
`config/godot.env`, verifies its SHA-512 and runs the same script on Ubuntu. The
headless suites run without the Chromium extension; building and testing the real
browser needs the pinned CEF and godot-cpp inputs from the MarwanOS image build.

## Status

Part of the [PC1 project](https://github.com/users/MarwanSummakieh/projects/3).
Split out of MarwanOS on 2026-10-06; the exported implementation includes the
2026-10-05 work from MarwanOS commit `a634e6ce3001f197524daa8cf357b160383890db`.
Verified in VMs and under Xvfb; physical controller, GPU and TV acceptance is still
pending.

## License

MIT. See [LICENSE](LICENSE). The Phosphor icons in `shell/assets/phosphor/` keep
their own license.
