#requires -Version 5.1
<#
.SYNOPSIS
    Automated verification suite for ThinkBookUtil (runs locally and on GitHub Actions windows-latest).
#>
[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw "ASSERT FAILED: $Message" }
    Write-Host "  PASS: $Message" -ForegroundColor Green
}

Write-Host "=== 1. Build deterministic single-file release & verify Pure-ASCII / No-BOM ==="
& (Join-Path $root "Build-Release.ps1")
$distPath = Join-Path $root "dist\ThinkBookUtil.ps1"
$bytes = [System.IO.File]::ReadAllBytes($distPath)
Assert-True (-not ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)) "dist/ThinkBookUtil.ps1 has no UTF-8 BOM"
$nonAscii = 0
foreach ($b in $bytes) { if ($b -gt 0x7F) { $nonAscii++ } }
Assert-True ($nonAscii -eq 0) "dist/ThinkBookUtil.ps1 is 100% pure ASCII ($($bytes.Length) bytes)"

$crlfCount = 0
for ($i = 1; $i -lt $bytes.Length; $i++) { if ($bytes[$i] -eq 10 -and $bytes[$i - 1] -eq 13) { $crlfCount++ } }
Assert-True ($crlfCount -eq 0) "dist/ThinkBookUtil.ps1 uses deterministic LF line endings"

Write-Host "`n=== 2. AST parse validation on all .ps1 files ==="
$psFiles = @(
    (Join-Path $root "src\Config.ps1"),
    (Join-Path $root "src\Engine.ps1"),
    (Join-Path $root "src\App.ps1"),
    (Join-Path $root "Build-Release.ps1"),
    $distPath,
    $MyInvocation.MyCommand.Path
)
foreach ($f in $psFiles) {
    $tokens = $null; $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($f, [ref]$tokens, [ref]$errors)
    Assert-True ($errors.Count -eq 0) "AST valid: $(Split-Path -Leaf $f)"
}

Write-Host "`n=== 3. WPF XAML parse validation ==="
Add-Type -AssemblyName PresentationFramework
$xamlObj = [Windows.Markup.XamlReader]::Parse((Get-Content (Join-Path $root "src\MainWindow.xaml") -Raw -Encoding ASCII))
Assert-True ($xamlObj -is [System.Windows.Window]) "MainWindow.xaml parses as System.Windows.Window"
$xamlObj.Close()

Write-Host "`n=== 4. Config & Engine unit tests ==="
. (Join-Path $root "src\Config.ps1")
. (Join-Path $root "src\Engine.ps1")

# Unique (Scheme, Guid) pairs and valid Target/Stock
$seen = @{}
foreach ($p in $Script:PowerSettingsCatalog) {
    $k = "$($p.Scheme)|$($p.Guid.ToLowerInvariant())"
    Assert-True (-not $seen.ContainsKey($k)) "Unique catalog entry: $k ($($p.Key))"
    $seen[$k] = $true
    Assert-True ($null -ne $p.Target -and $null -ne $p.Stock) "Non-null Target & Stock for $($p.Key)"
    Assert-True ($p.Guid -match '^[0-9a-fA-F-]{36}$') "Valid GUID format for $($p.Key)"
}

# Protected services never overlap TargetServices patterns
foreach ($prot in $Script:ProtectedLenovoServices) {
    foreach ($ts in $Script:TargetServices) {
        Assert-True ($prot -notlike $ts.Pattern) "Protected service '$prot' excluded from TargetServices pattern '$($ts.Pattern)'"
    }
}

# Signed and unsigned 32-bit DWORD conversion
$dw = ConvertTo-RegDWord 4294967295
Assert-True ($dw -eq -1 -and $dw.GetType().Name -eq "Int32") "ConvertTo-RegDWord(4294967295) -> -1 (Int32)"
$dwNeg = ConvertTo-RegDWord -1
Assert-True ($dwNeg -eq -1 -and $dwNeg.GetType().Name -eq "Int32") "ConvertTo-RegDWord(-1) -> -1 (Int32)"

# HIBERNATEIDLE stock equals 0 (Windows Balanced Never)
$hibItem = $Script:PowerSettingsCatalog | Where-Object { $_.Key -eq "HIBERNATEIDLE" } | Select-Object -First 1
Assert-True ($null -ne $hibItem -and $hibItem.Stock -eq 0) "HIBERNATEIDLE Stock is 0 (Never)"

# Safe powercfg and wake_armed helpers
$pcRes = Invoke-PowerCfgSafe @('/getactivescheme')
Assert-True ($pcRes.ExitCode -eq 0 -and $pcRes.Lines.Count -ge 1) "Invoke-PowerCfgSafe(/getactivescheme) succeeded"
$wakeList = @(Get-WakeArmedDevices)
Assert-True ($null -ne $wakeList) "Get-WakeArmedDevices executed cleanly (count=$($wakeList.Count))"

# Self-healing service detection
Assert-True (Test-SelfHealingService "edgeupdate") "Test-SelfHealingService detects edgeupdate"
Assert-True (Test-SelfHealingService "GoogleUpdaterService159.0.8140.0") "Test-SelfHealingService detects GoogleUpdater*"

# Hardware guard
$hw = Get-HardwareGuard
Assert-True (-not [string]::IsNullOrWhiteSpace($hw.Summary)) "HardwareGuard returned: $($hw.Summary)"

# Wi-Fi registry key check (must never return a Virtual/Direct adapter)
$wk = Get-ActiveWifiRegKey
if ($wk) {
    $desc = (Get-ItemProperty $wk.PSPath -ErrorAction SilentlyContinue).DriverDesc
    Assert-True ($desc -notmatch 'Virtual|Direct') "Get-ActiveWifiRegKey selected physical adapter: $desc"
} else {
    Write-Host "  SKIP: No physical Wi-Fi registry key on this runner" -ForegroundColor DarkGray
}
$wNameFast = Get-ActiveWifiAdapterName -WifiRegKey $wk
Assert-True (-not [string]::IsNullOrWhiteSpace($wNameFast)) "Get-ActiveWifiAdapterName returned '$wNameFast'"
$wMap = Get-WifiAdvancedValueMap -AdapterName $wNameFast -WifiRegKey $wk
Assert-True ($null -ne $wMap) "Get-WifiAdvancedValueMap succeeded (keys=$($wMap.Count))"

# Fast COM task scheduler audit helper
$tMap = Get-ScheduledTaskStateMap
Assert-True ($null -ne $tMap) "Get-ScheduledTaskStateMap succeeded (tasks=$($tMap.Count))"
foreach ($tv in $tMap.Values) {
    Assert-True ($tv -in @('Disabled', 'Queued', 'Ready', 'Running', 'Unknown')) "Valid task state value: $tv"
}

# JSON no-BOM helper round-trip
$tmpJson = Join-Path $env:TEMP ("tbu-json-" + [Guid]::NewGuid().ToString("N") + ".json")
try {
    Write-JsonFile -Path $tmpJson -Data @([PSCustomObject]@{ A = 1; B = "ok" })
    $jb = [System.IO.File]::ReadAllBytes($tmpJson)
    Assert-True (-not ($jb.Length -ge 3 -and $jb[0] -eq 0xEF -and $jb[1] -eq 0xBB -and $jb[2] -eq 0xBF)) "Write-JsonFile outputs UTF-8 without BOM"
    $jr = @(Read-JsonFile $tmpJson)
    Assert-True ($jr.Count -eq 1 -and $jr[0].A -eq 1 -and $jr[0].B -eq "ok") "Read-JsonFile round-trips cleanly"
} finally {
    Remove-Item $tmpJson -Force -ErrorAction SilentlyContinue
}

# HKCU optimality helper edge cases (touchpad uint32/int32 and empty string default)
Assert-True (Test-HkcuOptimal @{ Name="TapsEnabled"; Val=1 } @{ Exists=$true; Value=4294967295 }) "Test-HkcuOptimal accepts 4294967295 for TapsEnabled"
Assert-True (Test-HkcuOptimal @{ Name="TwoFingerTapEnabled"; Val=1 } @{ Exists=$true; Value=-1 }) "Test-HkcuOptimal accepts -1 for TwoFingerTapEnabled"
Assert-True (Test-HkcuOptimal @{ Name="(default)"; Val="" } @{ Exists=$true; Value="" }) "Test-HkcuOptimal accepts empty string for default CLSID"

# Steady-state tick telemetry latency (must not block UI thread)
Initialize-CpuCounter
$null = Get-LiveTelemetry -SkipSleep -SkipTopProcess
$tickSw = [System.Diagnostics.Stopwatch]::StartNew()
$tickTel = Get-LiveTelemetry -SkipSleep -SkipTopProcess
$tickSw.Stop()
Clear-TelemetryResources
Assert-True ($tickSw.ElapsedMilliseconds -lt 600 -and $null -ne $tickTel) "Steady-state telemetry tick is fast ($($tickSw.ElapsedMilliseconds)ms < 600ms)"

Write-Host "`n=== 5. Elevation staging AST test & zero-local-file irm|iex simulation ==="
$stageCmd = @"
`$env:THINKBOOKUTIL_HEADLESS='1'
`$env:THINKBOOKUTIL_STAGE_ONLY='1'
`$c = Get-Content '$distPath' -Raw
Invoke-Expression `$c
"@
$stageOut = powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -Command "Set-Location `$env:TEMP; $stageCmd"
if ($LASTEXITCODE -ne 0) { throw "Zero-local-file iex / staging test failed (exit $LASTEXITCODE)" }
$joined = $stageOut -join "`n"
$m = [regex]::Match($joined, 'STAGED_PATH=(.+)')
Assert-True ($m.Success) "Staged elevation file created by Invoke-SelfRelaunch -StageOnly"
$stagedFile = $m.Groups[1].Value.Trim()
Assert-True (Test-Path $stagedFile) "Staged elevation file exists on disk: $stagedFile"
$t = $null; $e = $null
[void][System.Management.Automation.Language.Parser]::ParseFile($stagedFile, [ref]$t, [ref]$e)
Remove-Item $stagedFile -Force -ErrorAction SilentlyContinue
Assert-True ($e.Count -eq 0) "Staged elevate script has 0 AST syntax errors"
Assert-True ($joined -match 'HEADLESS_OK') "Zero-local-file iex from TEMP succeeded"

Write-Host "`n=== 6. Headless GUI tests (src + dist) ==="
powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -File (Join-Path $root "src\App.ps1") -HeadlessTest
Assert-True ($LASTEXITCODE -eq 0) "src/App.ps1 -HeadlessTest exited 0"
powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -File $distPath -HeadlessTest
Assert-True ($LASTEXITCODE -eq 0) "dist/ThinkBookUtil.ps1 -HeadlessTest exited 0"

Write-Host "`n=== 7. Apply & Revert Dry-Run checks ==="
$appDry = Invoke-OmakaseApply -DryRun
Assert-True ($appDry.Warnings.Count -eq 0) "Invoke-OmakaseApply -DryRun had 0 warnings (Applied=$($appDry.Applied), Skipped=$($appDry.Skipped))"
$revDry = Invoke-OmakaseRevert -DryRun
if (Test-Path (Join-Path $Script:BackupDir "hkcu-backup.json")) {
    Assert-True ($revDry.Warnings.Count -eq 0) "Invoke-OmakaseRevert -DryRun had 0 warnings (Restored=$($revDry.Restored))"
} else {
    Assert-True ($revDry.Warnings.Count -eq 4 -and $revDry.Restored -eq 1) "Invoke-OmakaseRevert -DryRun cleanly warned on missing backups (Warnings=$($revDry.Warnings.Count))"
}
$savedBackupDir = $Script:BackupDir
try {
    $Script:BackupDir = Join-Path $env:TEMP ("tbu-empty-backups-" + [Guid]::NewGuid().ToString("N"))
    $revEmptyDry = Invoke-OmakaseRevert -DryRun
    Assert-True ($revEmptyDry.Warnings.Count -eq 4 -and $revEmptyDry.Restored -eq 1) "Simulated empty backup dir Revert -DryRun warned cleanly (Warnings=$($revEmptyDry.Warnings.Count))"
} finally {
    $Script:BackupDir = $savedBackupDir
}

Write-Host "`n=== 8. Local backup JSON integrity (if present) ==="
if (Test-Path $Script:BackupDir) {
    foreach ($jf in Get-ChildItem (Join-Path $Script:BackupDir "*.json")) {
        $null = Get-Content $jf.FullName -Raw | ConvertFrom-Json
        Assert-True $true "Backup JSON valid: $($jf.Name)"
    }
}

Write-Host "`nALL THINKBOOKUTIL TESTS PASSED!" -ForegroundColor Cyan
