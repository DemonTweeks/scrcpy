# Samsung Note 8 scrcpy Branch

Custom Windows-native wrapper branch for controlling a Samsung Note 8 from a Windows laptop over USB.

This branch is based on official upstream scrcpy. Phase 1 keeps scrcpy core source unchanged and adds a small custom layer in `launcher/`, `tools/`, and `docs/`.

## Why Windows Native

This project uses Windows 11, PowerShell, Git for Windows, VS Code, MSYS2 MinGW64, Android Platform Tools, and USB debugging directly on Windows.

WSL is intentionally not used in this phase because the goal is reliable USB device control, native Windows builds, simple PowerShell launch scripts, and fewer layers between `adb`, `scrcpy.exe`, and the phone.

## Quick Start

From PowerShell:

```powershell
cd C:\Samsung\scrcpy\scrcpy-upstream-custom
.\tools\check-environment.ps1
.\launcher\start-note8.ps1
```

If PowerShell blocks scripts on your machine, run this once for the current session:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
```

## Custom Files Added By This Branch

```text
launcher/
├─ start-note8.ps1
├─ config.json
└─ README.md
tools/
└─ check-environment.ps1
docs/
├─ WINDOWS_BUILD_GUIDE.md
├─ DEVELOPMENT_PLAN.md
└─ FUTURE_FEATURES.md
SAMSUNG_CUSTOM_README.md
```

Official scrcpy source remains at the repository root.

## Build Instructions Summary

1. Install Git for Windows, MSYS2, Android SDK Platform Tools, and VS Code.
2. Open **MSYS2 MinGW x64**.
3. Install scrcpy build dependencies with `pacman`.
4. Build this repository with Meson and Ninja.
5. Run `launcher/start-note8.ps1` from PowerShell.

Full steps are in [docs/WINDOWS_BUILD_GUIDE.md](docs/WINDOWS_BUILD_GUIDE.md).

## Run the Launcher

Default launch:

```powershell
.\launcher\start-note8.ps1
```

Launch and record:

```powershell
.\launcher\start-note8.ps1 -Record
```

Select a specific device when more than one Android device is connected:

```powershell
.\launcher\start-note8.ps1 -Serial <adb-serial>
```

Default scrcpy options:

```text
--max-size 1280
--video-bit-rate 8M
--stay-awake
--turn-screen-off
--window-title "Samsung Note 8 Control"
```

## Updating From Official scrcpy Later

Keep `upstream` pointed at official scrcpy:

```powershell
git remote add upstream https://github.com/Genymobile/scrcpy.git
git fetch upstream
git merge upstream/master
```

Resolve conflicts only in custom files unless you intentionally changed scrcpy core.

## Development Rules

- Do not modify scrcpy core unless necessary.
- Put custom logic in the launcher first.
- Keep changes maintainable and readable.
- Document every core modification if made later.
- Prefer config files and scripts over patching C code during Phase 1.
