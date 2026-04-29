$ErrorActionPreference = "Stop"

function Write-Check {
    param(
        [string]$Name,
        [bool]$Ok,
        [string]$Detail = ""
    )

    $prefix = if ($Ok) { "[OK]" } else { "[MISSING]" }
    $color = if ($Ok) { "Green" } else { "Yellow" }
    Write-Host "$prefix $Name" -ForegroundColor $color
    if ($Detail) {
        Write-Host "     $Detail"
    }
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
            $devices += [pscustomobject]@{
                Serial = $parts[0]
                State = $parts[1]
                Details = if ($parts.Count -ge 3) { $parts[2] } else { "" }
            }
        }
    }

    return $devices
}

$ProjectRoot = Resolve-Path (Join-Path $PSScriptRoot "..")

Write-Host "Samsung Note 8 scrcpy branch environment check" -ForegroundColor Cyan
Write-Host "Project root: $ProjectRoot"
Write-Host ""

$GitPath = Resolve-Executable -Name "git.exe"
Write-Check "Git for Windows" ([bool]$GitPath) $(if ($GitPath) { $GitPath } else { "Install Git for Windows and add it to PATH." })

$PowerShellVersion = $PSVersionTable.PSVersion.ToString()
Write-Check "PowerShell" $true "Version $PowerShellVersion"

$MsysPaths = @("C:\msys64", "$env:USERPROFILE\msys64")
$ExistingMsys = $MsysPaths | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
Write-Check "MSYS2 folder" ([bool]$ExistingMsys) $(if ($ExistingMsys) { $ExistingMsys } else { "Expected C:\msys64 or $env:USERPROFILE\msys64. Install MSYS2 for native scrcpy builds." })

$AdbPath = Resolve-Executable -Name "adb.exe" -ExtraPaths @(
    "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe",
    "$env:ANDROID_HOME\platform-tools\adb.exe",
    "$env:ANDROID_SDK_ROOT\platform-tools\adb.exe"
)
Write-Check "adb.exe" ([bool]$AdbPath) $(if ($AdbPath) { $AdbPath } else { "Install Android SDK Platform Tools and add platform-tools to PATH." })

$ScrcpyPath = Resolve-Executable -Name "scrcpy.exe" -ExtraPaths @(
    (Join-Path $ProjectRoot "build-win64\app\scrcpy.exe"),
    (Join-Path $ProjectRoot "build\app\scrcpy.exe"),
    (Join-Path $ProjectRoot "builddir\app\scrcpy.exe"),
    (Join-Path $ProjectRoot "x64\Release\scrcpy.exe")
)
Write-Check "scrcpy.exe" ([bool]$ScrcpyPath) $(if ($ScrcpyPath) { $ScrcpyPath } else { "Build official scrcpy in this repository or add scrcpy.exe to PATH." })

Write-Host ""
Write-Host "Android devices" -ForegroundColor Cyan
if (-not $AdbPath) {
    Write-Host "Skipping device check because adb.exe is missing."
    exit 0
}

try {
    & $AdbPath start-server | Out-Null
    $Devices = @(Get-AdbDevices -AdbPath $AdbPath)
}
catch {
    Write-Check "adb device query" $false $_.Exception.Message
    exit 1
}

if ($Devices.Count -eq 0) {
    Write-Check "Connected Android devices" $false "No devices found. Connect USB, enable USB debugging, then accept the phone authorization prompt."
    exit 0
}

Write-Check "Connected Android devices" $true "$($Devices.Count) device(s) reported by adb."
foreach ($device in $Devices) {
    $ok = $device.State -eq "device"
    $detail = "$($device.Serial)  $($device.State)  $($device.Details)"
    Write-Check "USB debugging authorization" $ok $detail
    if ($device.State -eq "unauthorized") {
        Write-Host "     Unlock the phone and accept the RSA debugging prompt."
    }
    elseif ($device.State -ne "device") {
        Write-Host "     adb state must be 'device' before scrcpy can control the phone."
    }
}
