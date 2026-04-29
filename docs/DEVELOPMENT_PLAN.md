# Development Plan

## Phase 1: Clean Windows Native Foundation

- Use official scrcpy unchanged.
- Build and run scrcpy successfully on Windows 11.
- Keep all custom behavior in PowerShell scripts.
- Create a simple Note 8 launcher with config-based defaults.
- Confirm USB control works with keyboard and mouse.

Success criteria:

- `tools/check-environment.ps1` reports the required tools.
- `launcher/start-note8.ps1` launches scrcpy for the phone.
- No official scrcpy core files are modified.

## Phase 2: Automation Wrapper Features

- Add config-based launch profiles.
- Add optional recording helpers.
- Add screenshot helpers.
- Add phone health checks for battery, storage, model, and authorization state.
- Improve device detection and troubleshooting output.

Keep these features in the launcher layer unless official scrcpy cannot support the required behavior from command-line options or ADB.

## Phase 3: Study scrcpy Source Before Core Changes

Study official scrcpy structure before modifying it:

- Video pipeline and decoding.
- Input injection and HID/AOA paths.
- Device connection and server startup logic.
- Window creation, sizing, and display behavior.
- Command-line option parsing.

Only modify scrcpy core if the wrapper cannot support the required function. Every core change must be documented with:

- Reason for the change.
- Files changed.
- Upstream version or commit used as the base.
- How to rebuild and test.
- Risk when updating from official scrcpy later.

## Phase 4: Package as a Simple Windows Tool

- Package scripts, config, docs, and compiled scrcpy into a simple folder.
- Add a one-click launcher shortcut.
- Add a simple release checklist.
- Keep official source and custom wrapper logic separated.
- Document update steps for refreshing upstream scrcpy.
