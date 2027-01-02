param(
    [switch]$NoBackend,
    [switch]$ConnectOnly,
    [int]$Port = 8000,
    [string]$FlutterSdk
)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$mobile = Join-Path $root 'frontend\mobile'
$backend = Join-Path $root 'backend'

function Find-Adb {
    $cmd = Get-Command adb -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $sdks = @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, "$env:LOCALAPPDATA\Android\Sdk")
    $settings = Join-Path $env:APPDATA '.flutter_settings'
    if (Test-Path $settings) {
        $sdks += (Get-Content $settings -Raw | ConvertFrom-Json).'android-sdk'
    }
    $props = Join-Path $mobile 'android\local.properties'
    if (Test-Path $props) {
        $line = Select-String -Path $props -Pattern '^sdk\.dir=(.+)$' | Select-Object -First 1
        if ($line) { $sdks = @($line.Matches[0].Groups[1].Value -replace '\\\\', '\') + $sdks }
    }
    foreach ($sdk in $sdks) {
        if ($sdk) {
            $adb = Join-Path $sdk 'platform-tools\adb.exe'
            if (Test-Path $adb) { return $adb }
        }
    }
    return $null
}

function Get-LanIp {
    $route = Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue |
        Sort-Object RouteMetric | Select-Object -First 1
    if (-not $route) { return $null }
    $ip = Get-NetIPAddress -InterfaceIndex $route.InterfaceIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object { $_.IPAddress -notlike '169.254.*' } | Select-Object -First 1
    if ($ip) { return $ip.IPAddress }
    return $null
}

function Test-Port([int]$p) {
    $c = Get-NetTCPConnection -LocalPort $p -State Listen -ErrorAction SilentlyContinue
    return [bool]$c
}
if (-not $NoBackend -and -not $ConnectOnly) {
    if (Test-Port $Port) {
        Write-Host "Backend already listening on port $Port." -ForegroundColor Green
    } else {
        Write-Host "Starting the backend in a new window (go run ./cmd/api)..." -ForegroundColor Cyan
        Start-Process powershell -WorkingDirectory $backend -ArgumentList @(
            '-NoExit', '-Command', 'go run ./cmd/api'
        )
        for ($i = 0; $i -lt 60 -and -not (Test-Port $Port); $i++) { Start-Sleep -Seconds 1 }
        if (Test-Port $Port) {
            Write-Host "Backend is up on port $Port." -ForegroundColor Green
        } else {
            Write-Host "Backend did not start yet; check its window (PostgreSQL running? backend\.env set?)." -ForegroundColor Yellow
        }
    }
}
$adb = Find-Adb
if (-not $adb) {
    Write-Host "adb not found; skipping the USB link. Install Android platform-tools." -ForegroundColor Yellow
} else {
    $devices = & $adb devices | Select-Object -Skip 1 |
        Where-Object { $_ -match '^(\S+)\s+device$' } | ForEach-Object { ($_ -split '\s+')[0] }
    if (-not $devices) {
        Write-Host "No phone on USB (or USB debugging not allowed). Using Wi-Fi only." -ForegroundColor Yellow
    }
    foreach ($d in $devices) {
        & $adb -s $d reverse "tcp:$Port" "tcp:$Port" | Out-Null
        Write-Host "Phone $d -> laptop port $Port linked over USB." -ForegroundColor Green
    }
}
$lan = Get-LanIp
$defines = @()
if ($lan) {
    $defines += "--dart-define=DEV_LAN_API_URL=http://${lan}:$Port/api/v1"
    Write-Host "Wi-Fi fallback: http://${lan}:$Port (phone must be on the same Wi-Fi)." -ForegroundColor Green
    $rule = Get-NetFirewallRule -DisplayName "Shwaskar backend $Port" -ErrorAction SilentlyContinue
    if (-not $rule) {
        Write-Host "  Tip: allow the phone through Windows Firewall once (run as Administrator):" -ForegroundColor Yellow
        Write-Host "  New-NetFirewallRule -DisplayName 'Shwaskar backend $Port' -Direction Inbound -Protocol TCP -LocalPort $Port -Action Allow -Profile Private" -ForegroundColor Yellow
    }
}

if ($ConnectOnly) { return }

$flutter = 'flutter'
if ($FlutterSdk) { $flutter = Join-Path $FlutterSdk 'bin\flutter.bat' }
Write-Host "Running the app on the phone..." -ForegroundColor Cyan
Push-Location $mobile
try {
    & $flutter run @defines
} finally {
    Pop-Location
}
