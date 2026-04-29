param(
    [switch]$Record,
    [string]$RecordPath,
    [string]$Serial,
    [string]$ConfigPath = (Join-Path $PSScriptRoot "config.json")
)

$ErrorActionPreference = "Stop"

Start-Sleep -Seconds 10

function Write-Status {
    param([string]$Message)
    Write-Host "[samsung-note8-scrcpy] $Message" -ForegroundColor Cyan
}

function Write-Warn {
    param([string]$Message)
    Write-Host "[warning] $Message" -ForegroundColor Yellow
}

function Write-Fail {
    param([string]$Message)
    Write-Host "[error] $Message" -ForegroundColor Red
}

function Resolve-Executable {
    param(
        [Parameter(Mandatory = $true)][string]$Name,
        [string[]]$ExtraPaths = @()
    )

    $cmd = Get-Command $Name -ErrorAction SilentlyContinue
    if ($cmd) {
        return $cmd.Source
    }

    foreach ($path in $ExtraPaths) {
        if ($path -and (Test-Path -LiteralPath $path)) {
            return (Resolve-Path -LiteralPath $path).Path
        }
    }

    return $null
}

function Get-AdbDevices {
    param([Parameter(Mandatory = $true)][string]$AdbPath)

    $output = & $AdbPath devices -l
    $devices = @()

    foreach ($line in $output) {
        if ($line -match "^\s*$" -or $line -match "^List of devices attached") {
            continue
        }

        $parts = $line -split "\s+", 3
        if ($parts.Count -ge 2) {
            $details = if ($parts.Count -ge 3) { $parts[2] } else { "" }
            $devices += [pscustomobject]@{
                Serial = $parts[0]
                State = $parts[1]
                Details = $details
            }
        }
    }

    return $devices
}

function Test-Note8Device {
    param(
        [Parameter(Mandatory = $true)]$Device
    )

    $text = "$($Device.Serial) $($Device.Details)"
    return (
        $text -match "note\s*8" -or
        $text -match "SM-N950" -or
        $text -match "dream2"
    )
}

function Load-Config {
    param([string]$Path)

    $defaults = [pscustomobject]@{
        deviceName = "Samsung Note 8"
        maxSize = 1280
        videoBitRate = "8M"
        stayAwake = $true
        turnScreenOff = $true
        windowTitle = "Samsung Note 8 Control"
        recordEnabled = $false
        recordPath = "recordings/note8-control.mp4"
        wirelessModeEnabled = $false
        wirelessIp = ""
    }

    if (-not (Test-Path -LiteralPath $Path)) {
        Write-Warn "Config file was not found at: $Path"
        Write-Warn "Using built-in defaults. Create launcher/config.json to customize launch options."
        return $defaults
    }

    try {
        $loaded = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
        foreach ($property in $defaults.PSObject.Properties.Name) {
            if (-not ($loaded.PSObject.Properties.Name -contains $property)) {
                $loaded | Add-Member -NotePropertyName $property -NotePropertyValue $defaults.$property
            }
        }
        return $loaded
    }
    catch {
        Write-Fail "Could not read config file: $Path"
        Write-Host "Fix JSON syntax or run without custom config. Details: $($_.Exception.Message)"
        exit 1
    }
}

$ProjectRoot = Resolve-Path (Join-Path $PSScriptRoot "..")
$Config = Load-Config -Path $ConfigPath

Write-Status "Preparing Note 8 scrcpy launch..."

if ($Config.wirelessModeEnabled -eq $true) {
    Write-Warn "wirelessModeEnabled is set, but this launcher phase is USB-first."
    if ([string]::IsNullOrWhiteSpace($Config.wirelessIp)) {
        Write-Fail "wirelessIp is empty. Disable wirelessModeEnabled or set a valid phone IP."
        exit 1
    }
}

$AdbPath = Resolve-Executable -Name "adb.exe" -ExtraPaths @(
    "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe",
    "$env:ANDROID_HOME\platform-tools\adb.exe",
    "$env:ANDROID_SDK_ROOT\platform-tools\adb.exe"
)

if (-not $AdbPath) {
    Write-Fail "adb.exe was not found."
    Write-Host "Install Android SDK Platform Tools, then add the platform-tools folder to PATH."
    Write-Host "Common path: $env:LOCALAPPDATA\Android\Sdk\platform-tools"
    exit 1
}

$ScrcpyPath = Resolve-Executable -Name "scrcpy.exe" -ExtraPaths @(
    (Join-Path $ProjectRoot "build-win64\app\scrcpy.exe"),
    (Join-Path $ProjectRoot "build\app\scrcpy.exe"),
    (Join-Path $ProjectRoot "builddir\app\scrcpy.exe"),
    (Join-Path $ProjectRoot "x64\Release\scrcpy.exe")
)

if (-not $ScrcpyPath) {
    Write-Fail "scrcpy.exe was not found."
    Write-Host "Build official scrcpy in this repository or add an existing scrcpy.exe to PATH."
    Write-Host "See docs/WINDOWS_BUILD_GUIDE.md for the native Windows MSYS2 build path."
    exit 1
}

Write-Status "Using adb: $AdbPath"
Write-Status "Using scrcpy: $ScrcpyPath"

Write-Status "Starting adb server..."
& $AdbPath start-server | Out-Null

$Devices = @(Get-AdbDevices -AdbPath $AdbPath)
if ($Devices.Count -eq 0) {
    Write-Warn "No Android device was detected. Retry after USB is ready, or run this launcher again."
    Write-Host "Waiting 10 seconds before exit..."
    Start-Sleep -Seconds 10
    exit 0
}

Write-Status "Connected devices:"
foreach ($device in $Devices) {
    Write-Host "  $($device.Serial)  $($device.State)  $($device.Details)"
}

$Unauthorized = @($Devices | Where-Object { $_.State -eq "unauthorized" })
if ($Unauthorized.Count -gt 0) {
    Write-Fail "A device is connected but USB debugging is not authorized."
    Write-Host "Unlock the phone and accept the RSA debugging prompt, then run this launcher again."
    Write-Host "If the prompt does not appear, revoke USB debugging authorizations on the phone and reconnect USB."
    exit 1
}

$OnlineDevices = @($Devices | Where-Object { $_.State -eq "device" })
if ($OnlineDevices.Count -eq 0) {
    Write-Fail "No authorized online Android device is available."
    Write-Host "Device states shown by adb must be 'device'. Current states:"
    foreach ($device in $Devices) {
        Write-Host "  $($device.Serial): $($device.State)"
    }
    exit 1
}

$SelectedDevice = $null

if (-not [string]::IsNullOrWhiteSpace($Serial)) {
    $SelectedDevice = $OnlineDevices | Where-Object { $_.Serial -eq $Serial } | Select-Object -First 1
    if (-not $SelectedDevice) {
        Write-Fail "Requested serial was not found or not online: $Serial"
        exit 1
    }
}
elseif ($OnlineDevices.Count -eq 1) {
    $SelectedDevice = $OnlineDevices[0]
    Write-Status "Only one authorized device found. Using $($SelectedDevice.Serial)."
}
else {
    $Note8Matches = @($OnlineDevices | Where-Object { Test-Note8Device -Device $_ })
    if ($Note8Matches.Count -eq 1) {
        $SelectedDevice = $Note8Matches[0]
        Write-Status "Detected Samsung Note 8 candidate: $($SelectedDevice.Serial)."
    }
    else {
        Write-Fail "Multiple devices are connected and the Note 8 could not be selected safely."
        Write-Host "Run again with an explicit serial:"
        Write-Host "  .\launcher\start-note8.ps1 -Serial <adb-serial>"
        exit 1
    }
}

$ScrcpyArgs = @(
    "--serial", $SelectedDevice.Serial,
    "--max-size", [string]$Config.maxSize,
    "--video-bit-rate", [string]$Config.videoBitRate,
    "--max-fps", "60",
    "--capture-orientation=0",
    ### "--window-borderless",
    "--window-title", [string]$Config.windowTitle
)

if ($Config.stayAwake -eq $true) {
    $ScrcpyArgs += "--stay-awake"
}

if ($Config.turnScreenOff -eq $true) {
    $ScrcpyArgs += "--turn-screen-off"
}

$ShouldRecord = ($Record.IsPresent -or $Config.recordEnabled -eq $true)
if ($ShouldRecord) {
    $ResolvedRecordPath = if ($RecordPath) { $RecordPath } else { [string]$Config.recordPath }
    if (-not [System.IO.Path]::IsPathRooted($ResolvedRecordPath)) {
        $ResolvedRecordPath = Join-Path $ProjectRoot $ResolvedRecordPath
    }

    $RecordDirectory = Split-Path -Parent $ResolvedRecordPath
    if ($RecordDirectory -and -not (Test-Path -LiteralPath $RecordDirectory)) {
        New-Item -ItemType Directory -Force -Path $RecordDirectory | Out-Null
    }

    $ScrcpyArgs += @("--record", $ResolvedRecordPath)
    Write-Status "Recording enabled: $ResolvedRecordPath"
}

Write-Status "Launching scrcpy for $($SelectedDevice.Serial)..."
Write-Host "Command:"
Write-Host "  `"$ScrcpyPath`" $($ScrcpyArgs -join ' ')"

try {
    & $ScrcpyPath @ScrcpyArgs
    $ExitCode = $LASTEXITCODE
    if ($ExitCode -ne 0) {
        Write-Fail "scrcpy exited with code $ExitCode."
        Write-Host "Troubleshooting:"
        Write-Host "- Confirm the phone stays connected and authorized: adb devices -l"
        Write-Host "- Try removing --turn-screen-off in launcher/config.json if the device behaves oddly."
        Write-Host "- Rebuild scrcpy if the executable is outdated or missing server files."
        exit $ExitCode
    }
}
catch {
    Write-Fail "scrcpy failed to start."
    Write-Host $_.Exception.Message
    exit 1
}
