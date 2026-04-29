# Windows Native Build Guide

This project uses a Windows-native build environment only. Do not use WSL for this phase.

## 1. Install Required Tools

Install these tools on Windows 11:

- Git for Windows
- MSYS2
- Android SDK Platform Tools
- VS Code

Recommended install paths:

- MSYS2: `C:\msys64`
- Android Platform Tools: `%LOCALAPPDATA%\Android\Sdk\platform-tools`

After installing Android Platform Tools, make sure `adb.exe` is available from PowerShell:

```powershell
adb version
```

## 2. Open MSYS2 MinGW64

Open the **MSYS2 MinGW x64** terminal from the Start menu.

Confirm the shell is MinGW64:

```bash
echo $MSYSTEM
```

Expected output:

```text
MINGW64
```

## 3. Update MSYS2

In the MSYS2 MinGW64 terminal:

```bash
pacman -Syu
```

If MSYS2 asks you to close the terminal, close it, reopen **MSYS2 MinGW x64**, then run:

```bash
pacman -Syu
```

## 4. Install scrcpy Build Dependencies

In the MSYS2 MinGW64 terminal:

```bash
pacman -S --needed git mingw-w64-x86_64-toolchain mingw-w64-x86_64-meson mingw-w64-x86_64-ninja mingw-w64-x86_64-pkgconf mingw-w64-x86_64-SDL2 mingw-w64-x86_64-ffmpeg mingw-w64-x86_64-libusb
```

If a package name changes in a future MSYS2 release, search for it:

```bash
pacman -Ss SDL2
pacman -Ss ffmpeg
```

## 5. Clone This Branch Or Official scrcpy

For this custom branch workflow, clone your fork and check out the custom branch:

```powershell
cd C:\Samsung\scrcpy
git clone https://github.com/<your-github-user>/scrcpy.git scrcpy-upstream-custom
cd .\scrcpy-upstream-custom
git checkout samsung-note8-windows-wrapper
```

If you only need official upstream source first:

```powershell
cd C:\Samsung\scrcpy
git clone https://github.com/Genymobile/scrcpy.git scrcpy-upstream-custom
```

## 6. Build scrcpy

Open **MSYS2 MinGW x64** and move to this repository. MSYS2 paths map `C:\` to `/c/`:

```bash
cd /c/Samsung/scrcpy/scrcpy-upstream-custom
meson setup build-win64
ninja -C build-win64
```

The expected executable path is usually:

```text
build-win64/app/scrcpy.exe
```

## 7. Run Compiled scrcpy

From PowerShell:

```powershell
cd C:\Samsung\scrcpy\scrcpy-upstream-custom
.\build-win64\app\scrcpy.exe --version
.\launcher\start-note8.ps1
```

## Common Errors and Fixes

### `adb.exe was not found`

Install Android SDK Platform Tools and add the folder containing `adb.exe` to PATH.

Temporary PowerShell PATH example:

```powershell
$env:PATH += ";$env:LOCALAPPDATA\Android\Sdk\platform-tools"
```

### Device shows as `unauthorized`

Unlock the phone and accept the USB debugging RSA prompt. If it does not appear:

1. Disconnect USB.
2. On the phone, revoke USB debugging authorizations.
3. Reconnect USB.
4. Run `adb devices -l`.

### Meson cannot find SDL2, FFmpeg, or libusb

Make sure you are using **MSYS2 MinGW x64**, not the plain MSYS shell. Then reinstall dependencies:

```bash
pacman -S --needed mingw-w64-x86_64-SDL2 mingw-w64-x86_64-ffmpeg mingw-w64-x86_64-libusb
```

### `ninja` command not found

Install Ninja in MSYS2 MinGW64:

```bash
pacman -S --needed mingw-w64-x86_64-ninja
```

### scrcpy starts but cannot control the phone

Check:

- USB debugging is enabled.
- `adb devices -l` shows the device state as `device`.
- Samsung USB drivers are installed if Windows does not recognize the phone.
- The USB cable supports data, not charging only.

### scrcpy executable is missing after build

Check the build output and search for the executable:

```powershell
Get-ChildItem .\scrcpy -Recurse -Filter scrcpy.exe
```

If no executable exists, rebuild in MSYS2 MinGW64 and read the first build error above the failure.
