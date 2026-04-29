# Note 8 Launcher

This folder contains the custom PowerShell launcher layer for the Windows-native scrcpy project.

The launcher keeps Phase 1 custom logic outside official scrcpy source code. It reads `config.json`, checks `adb`, selects the Samsung Note 8 when possible, and starts `scrcpy.exe` with practical defaults for USB phone control.

## Run

From the project root:

```powershell
.\launcher\start-note8.ps1
```

Enable recording for one run:

```powershell
.\launcher\start-note8.ps1 -Record
```

Choose a specific connected device:

```powershell
.\launcher\start-note8.ps1 -Serial <adb-serial>
```

## Configuration

Edit `config.json` to change max video size, bit rate, window title, recording path, and screen behavior.

The current phase is USB-first. Wireless ADB fields are present as future extension points, but the launcher does not automatically switch the phone into wireless mode yet.
