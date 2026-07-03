# ============================================================
#  Claude Dual-Window Launcher  (v2 - hardened)
#  Launches two independent Claude Desktop instances:
#    - Instance 1: primary (default data dir)
#    - Instance 2: cloned profile (parameterized, see below)
#  Path resolves dynamically via package family -> survives updates.
#  Logs every run to launch.log next to this script.
# ============================================================

param(
    # Data directory for the second instance (created if missing)
    [string]$Instance2Dir = (Join-Path $env:LOCALAPPDATA 'ClaudeInstance2'),
    # Max seconds to wait for instance 1's window before launching instance 2
    [int]$WaitSeconds = 15
)

$ErrorActionPreference = 'Stop'
$logPath = Join-Path $PSScriptRoot 'launch.log'
Start-Transcript -Path $logPath -Append | Out-Null

try {
    Write-Host "=== Claude Dual launch @ $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ==="

    # --- Resolve Claude exe dynamically (survives version bumps) ---
    $pkg = Get-AppxPackage -Name 'Claude' | Select-Object -First 1
    if (-not $pkg) {
        throw "Claude Appx package not found. Anthropic may have changed the install method - check for a new install location."
    }
    $exe = Join-Path $pkg.InstallLocation 'app\claude.exe'
    if (-not (Test-Path -LiteralPath $exe)) {
        throw "claude.exe not found at expected location: $exe (package layout may have changed in v$($pkg.Version))"
    }
    Write-Host "Resolved Claude v$($pkg.Version) at: $exe"

    # --- Verify instance 2 profile dir ---
    if (-not (Test-Path -LiteralPath $Instance2Dir)) {
        Write-Host "Instance 2 dir missing, creating: $Instance2Dir"
        New-Item -ItemType Directory -Path $Instance2Dir -Force | Out-Null
    }

    # --- Launch Instance 1 (primary, default data dir) ---
    $before = @(Get-Process claude -ErrorAction SilentlyContinue).Count
    Start-Process -FilePath $exe
    Write-Host "Instance 1 launch requested ($before claude processes before launch)."

    # --- Wait for instance 1 to actually come up (replaces fixed sleep) ---
    $deadline = (Get-Date).AddSeconds($WaitSeconds)
    $ready = $false
    while ((Get-Date) -lt $deadline) {
        $win = Get-Process claude -ErrorAction SilentlyContinue |
               Where-Object { $_.MainWindowTitle -ne '' }
        if ($win) { $ready = $true; break }
        Start-Sleep -Milliseconds 500
    }
    if ($ready) {
        Write-Host "Instance 1 window detected."
    } else {
        Write-Warning "No Claude window detected within $WaitSeconds s - launching instance 2 anyway."
    }

    # --- Launch Instance 2 (cloned profile) ---
    # NOTE: --user-data-dir is inherited Electron/Chromium behavior,
    # not a documented Claude Desktop feature. If dual launch breaks
    # after an update, check this flag first.
    Start-Process -FilePath $exe -ArgumentList "--user-data-dir=`"$Instance2Dir`""
    Write-Host "Instance 2 launch requested with profile: $Instance2Dir"

    # --- Verify both windows ---
    Start-Sleep -Seconds 5
    $windows = @(Get-Process claude -ErrorAction SilentlyContinue |
                 Where-Object { $_.MainWindowTitle -ne '' })
    Write-Host "Visible Claude windows: $($windows.Count) (PIDs: $($windows.Id -join ', '))"
    if ($windows.Count -lt 2) {
        Write-Warning "Expected 2 windows, found $($windows.Count). Check launch.log and the --user-data-dir note above."
    } else {
        Write-Host "Launched both Claude instances successfully."
    }
}
catch {
    Write-Error "Claude Dual launch FAILED: $($_.Exception.Message)"
    exit 1
}
finally {
    Stop-Transcript | Out-Null
}
