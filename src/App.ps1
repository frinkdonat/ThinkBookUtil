#requires -Version 5.1
<#
.SYNOPSIS
    ThinkBookUtil WPF Desktop GUI entry point.
.PARAMETER HeadlessTest
    Instantiates the XAML window, verifies all controls and live audit binding, and returns cleanly without showing a blocking dialog.
#>
[CmdletBinding()]
param([switch]$HeadlessTest)

$ErrorActionPreference = "Stop"
if ($env:THINKBOOKUTIL_HEADLESS -eq "1") { $HeadlessTest = $true }

function Invoke-SelfRelaunch {
    param([switch]$Elevate, [switch]$StageOnly)
    $targetPath = if ($Script:SelfCompiledPath) { $Script:SelfCompiledPath } elseif ($PSCommandPath) { $PSCommandPath } else { $null }
    $createdStage = $false
    if ((-not $targetPath -or $StageOnly) -and (Get-Command Start-ThinkBookUtil -ErrorAction SilentlyContinue)) {
        $elevDir = Join-Path $env:LOCALAPPDATA "ThinkBookUtil"
        New-Item -ItemType Directory -Force -Path $elevDir | Out-Null
        $targetPath = Join-Path $elevDir "ThinkBookUtil-elevate.ps1"
        $fnBody = (Get-Command Start-ThinkBookUtil).Definition
        $staged = "function Start-ThinkBookUtil {`r`n$fnBody`r`n}`r`nStart-ThinkBookUtil"
        [System.IO.File]::WriteAllText($targetPath, $staged, [System.Text.UTF8Encoding]::new($false))
        $createdStage = $true
    }
    if ($StageOnly) { return $targetPath }
    if (-not $targetPath) { return $false }
    $argList = @("-STA", "-NoProfile", "-ExecutionPolicy", "Bypass", "-WindowStyle", "Hidden", "-File", "`"$targetPath`"")
    try {
        if ($Elevate) {
            Start-Process -FilePath "powershell.exe" -ArgumentList $argList -Verb RunAs
        } else {
            Start-Process -FilePath "powershell.exe" -ArgumentList $argList
        }
        return $true
    } catch {
        if ($createdStage -and $targetPath -and (Test-Path $targetPath)) {
            Remove-Item -Path $targetPath -Force -ErrorAction SilentlyContinue
        }
        return $false
    }
}

# Clean up any temporary elevation wrapper after startup
if ($PSCommandPath -and ($PSCommandPath -like "*ThinkBookUtil-elevate.ps1") -and (Test-Path $PSCommandPath)) {
    Remove-Item -Path $PSCommandPath -Force -ErrorAction SilentlyContinue
}

# Ensure STA apartment state for WPF (never call exit; return keeps caller's shell open under irm | iex)
if (-not $HeadlessTest -and [System.Threading.Thread]::CurrentThread.ApartmentState -ne [System.Threading.ApartmentState]::STA) {
    if (Invoke-SelfRelaunch) { return }
}

if (-not $Script:EmbeddedApp) {
    $srcDir = Split-Path -Parent $MyInvocation.MyCommand.Path
    . (Join-Path $srcDir "Config.ps1")
    . (Join-Path $srcDir "Engine.ps1")
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

if ($Script:EmbeddedXaml) {
    $xamlText = $Script:EmbeddedXaml
} else {
    $xamlText = Get-Content (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) "MainWindow.xaml") -Raw -Encoding UTF8
}

$reader = [System.Xml.XmlReader]::Create([System.IO.StringReader]::new($xamlText))
$window = [Windows.Markup.XamlReader]::Load($reader)

function Get-UiCtrl {
    param([string]$Name)
    $c = $window.FindName($Name)
    if (-not $c) { throw "Missing XAML control: $Name" }
    return $c
}

$ctrl = @{
    NavHome           = Get-UiCtrl "NavHome"
    NavPower          = Get-UiCtrl "NavPower"
    NavSleep          = Get-UiCtrl "NavSleep"
    NavDebloat        = Get-UiCtrl "NavDebloat"
    NavThinkPad       = Get-UiCtrl "NavThinkPad"
    TxtVersion        = Get-UiCtrl "TxtVersion"
    AdminBanner       = Get-UiCtrl "AdminBanner"
    BtnElevate        = Get-UiCtrl "BtnElevate"
    HardwareBanner    = Get-UiCtrl "HardwareBanner"
    TxtHardwareBanner = Get-UiCtrl "TxtHardwareBanner"
    TxtStatus         = Get-UiCtrl "TxtStatus"
    ProgressBarMain   = Get-UiCtrl "ProgressBarMain"
    ViewHome          = Get-UiCtrl "ViewHome"
    ViewAudit         = Get-UiCtrl "ViewAudit"
    TxtDrainValue     = Get-UiCtrl "TxtDrainValue"
    TxtDrainSub       = Get-UiCtrl "TxtDrainSub"
    TxtRuntimeValue   = Get-UiCtrl "TxtRuntimeValue"
    TxtRuntimeSub     = Get-UiCtrl "TxtRuntimeSub"
    TxtSleepValue     = Get-UiCtrl "TxtSleepValue"
    TxtSleepSub       = Get-UiCtrl "TxtSleepSub"
    TxtScoreValue     = Get-UiCtrl "TxtScoreValue"
    TxtScoreSub       = Get-UiCtrl "TxtScoreSub"
    TxtCpuBrightValue = Get-UiCtrl "TxtCpuBrightValue"
    TxtCpuBrightSub   = Get-UiCtrl "TxtCpuBrightSub"
    TxtTopAppValue    = Get-UiCtrl "TxtTopAppValue"
    TxtTopAppSub      = Get-UiCtrl "TxtTopAppSub"
    BtnApplyOmakase   = Get-UiCtrl "BtnApplyOmakase"
    BtnRevertAll      = Get-UiCtrl "BtnRevertAll"
    TxtAuditTitle     = Get-UiCtrl "TxtAuditTitle"
    TxtAuditSummary   = Get-UiCtrl "TxtAuditSummary"
    AuditRowsHost     = Get-UiCtrl "AuditRowsHost"
    TechRowsHost      = Get-UiCtrl "TechRowsHost"
}

$ctrl.TxtVersion.Text = "v$($Script:AppVersion) | MIT License"
$ctrl.TxtStatus.Text  = "Ready | Backups: $($Script:BackupDir)"
$isAdmin = Test-IsAdministrator
if (-not $isAdmin) {
    $ctrl.AdminBanner.Visibility = "Visible"
}

$Script:CurrentTab  = "Home"
$Script:LastAudit   = $null
$Script:CachedSleep = $null
$Script:TickCounter = 0

$brushGreen       = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#22C55E")
$brushAmber       = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#F59E0B")
$brushBlue        = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#60A5FA")
$brushCard        = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#161922")
$brushBorder      = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#252A38")
$brushNavAct      = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#1E2230")
$brushTrans       = [System.Windows.Media.Brushes]::Transparent
$brushText        = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#F9FAFB")
$brushMuted       = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#9CA3AF")
$brushBadgeOkBg   = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#0F291E")
$brushBadgeWarnBg = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#2B1F0B")
$brushBadgeInfoBg = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#172554")

function Update-TelemetryUI {
    param([switch]$RefreshSleep, [switch]$SkipTopProcess)
    if ($RefreshSleep -or $null -eq $Script:CachedSleep) {
        $Script:CachedSleep = Get-SleepStats
    }
    $t = Get-LiveTelemetry -SkipSleep -SkipTopProcess:$SkipTopProcess
    $s = $Script:CachedSleep

    if ($null -eq $t.PowerOnline) {
        $ctrl.TxtDrainValue.Text = "n/a"
        $ctrl.TxtDrainSub.Text   = "Battery telemetry unavailable"
    } elseif ($t.PowerOnline) {
        $ctrl.TxtDrainValue.Text = "Plugged In"
        $ctrl.TxtDrainValue.Foreground = $brushBlue
        $ctrl.TxtDrainSub.Text   = "AC mode (full speed)"
    } else {
        $ctrl.TxtDrainValue.Text = ("{0:N2} W" -f $t.DischargeWatts)
        $ctrl.TxtDrainValue.Foreground = $(if ($t.DischargeWatts -le 7.5) { $brushGreen } else { $brushAmber })
        $ctrl.TxtDrainSub.Text   = "On battery (target 4.5-7.5 W)"
    }

    $ctrl.TxtRuntimeValue.Text = $(if ($t.EstHours -gt 0) { "$($t.EstHours) hrs" } elseif ($t.PowerOnline) { "AC" } else { "-- hrs" })
    $healthVal = if ($null -ne $t.BatteryHealthPct) { $t.BatteryHealthPct } elseif ($s -and $null -ne $s.HealthPct) { $s.HealthPct } else { $null }
    $healthStr = if ($null -ne $healthVal) { " | $healthVal% health" } else { "" }
    $ctrl.TxtRuntimeSub.Text   = ("{0:N1} / {1:N1} Wh{2}" -f $t.RemainingWh, $t.FullWh, $healthStr)

    if ($s -and $null -ne $s.DripsPct) {
        $ctrl.TxtSleepValue.Text = "$($s.DripsPct)% DRIPS"
        $drainStr = if ($null -ne $s.DrainPct) { "$($s.DrainPct)% lost over $($s.Minutes)m" } else { "$($s.Minutes)m sleep" }
        $ctrl.TxtSleepSub.Text   = $drainStr
    } else {
        $ctrl.TxtSleepValue.Text = "No recent sleep"
        $ctrl.TxtSleepSub.Text   = "Auto-hibernate at 30 min"
    }

    $brStr = if ($null -ne $t.BrightnessPct) { "$($t.BrightnessPct)%" } else { "--%" }
    $ctrl.TxtCpuBrightValue.Text = "$($t.CpuLoadPct)% | $brStr"
    if (-not $SkipTopProcess -and $t.TopProcess) {
        $ctrl.TxtTopAppValue.Text = $t.TopProcess
    }
}

function Render-AuditTab {
    param([string]$TabName)
    if (-not $Script:LastAudit) { return }

    $ctrl.TxtAuditTitle.Text = $TabName
    $rows = @($Script:LastAudit.Items | Where-Object { $_.Tab -eq $TabName })
    $opt  = @($rows | Where-Object { $_.Status -eq "Optimal" }).Count
    $drf  = @($rows | Where-Object { $_.Status -eq "Drifted" }).Count
    $ctrl.TxtAuditSummary.Text = "$opt Optimal | $drf Drifted"

    $ctrl.AuditRowsHost.Children.Clear()
    $ctrl.TechRowsHost.Children.Clear()

    foreach ($r in $rows) {
        $card = New-Object System.Windows.Controls.Border
        $card.Background = $brushCard
        $card.BorderBrush = $brushBorder
        $card.BorderThickness = [System.Windows.Thickness]::new(1)
        $card.CornerRadius = [System.Windows.CornerRadius]::new(8)
        $card.Padding = [System.Windows.Thickness]::new(14, 10, 14, 10)
        $card.Margin = [System.Windows.Thickness]::new(0, 0, 0, 6)

        $dp = New-Object System.Windows.Controls.DockPanel

        $badge = New-Object System.Windows.Controls.Border
        $badge.CornerRadius = [System.Windows.CornerRadius]::new(6)
        $badge.Padding = [System.Windows.Thickness]::new(10, 4, 10, 4)
        $badge.VerticalAlignment = "Center"
        [System.Windows.Controls.DockPanel]::SetDock($badge, "Right")

        $badgeTxt = New-Object System.Windows.Controls.TextBlock
        $badgeTxt.Text = $r.Status
        $badgeTxt.FontSize = 11.5
        $badgeTxt.FontWeight = "SemiBold"

        if ($r.Status -eq "Optimal") {
            $badge.Background = $brushBadgeOkBg
            $badgeTxt.Foreground = $brushGreen
        } elseif ($r.Status -eq "Drifted") {
            $badge.Background = $brushBadgeWarnBg
            $badgeTxt.Foreground = $brushAmber
        } else {
            $badge.Background = $brushBadgeInfoBg
            $badgeTxt.Foreground = $brushBlue
        }
        $badge.Child = $badgeTxt
        [void]$dp.Children.Add($badge)

        $sp = New-Object System.Windows.Controls.StackPanel
        $sp.Margin = [System.Windows.Thickness]::new(0, 0, 12, 0)
        $t1 = New-Object System.Windows.Controls.TextBlock
        $t1.Text = $r.Title
        $t1.FontSize = 13.5
        $t1.FontWeight = "SemiBold"
        $t1.Foreground = $brushText

        $t2 = New-Object System.Windows.Controls.TextBlock
        $t2.Text = $r.FriendlySummary
        $t2.FontSize = 12
        $t2.Foreground = $brushMuted
        $t2.TextWrapping = "Wrap"

        [void]$sp.Children.Add($t1)
        [void]$sp.Children.Add($t2)
        [void]$dp.Children.Add($sp)

        $card.Child = $dp
        [void]$ctrl.AuditRowsHost.Children.Add($card)

        $tech = New-Object System.Windows.Controls.TextBlock
        $tech.Text = "[$($r.Status)] $($r.TechnicalDetail) | Expected: $($r.Expected) | Actual: $($r.Actual)"
        $tech.FontFamily = [System.Windows.Media.FontFamily]::new("Consolas")
        $tech.FontSize = 11
        $tech.Foreground = $brushMuted
        $tech.Margin = [System.Windows.Thickness]::new(0, 1, 0, 2)
        [void]$ctrl.TechRowsHost.Children.Add($tech)
    }
}

function Update-AuditUI {
    $Script:LastAudit = Get-SystemAudit
    $a = $Script:LastAudit

    if ($a.Hardware -and -not $a.Hardware.IsTargetModel) {
        $ctrl.HardwareBanner.Visibility = "Visible"
        $ctrl.TxtHardwareBanner.Text = "Unsupported hardware: $($a.Hardware.Summary). ThinkBookUtil is tuned for ThinkPad T14s Gen 1 AMD."
    } else {
        $ctrl.HardwareBanner.Visibility = "Collapsed"
    }

    $ctrl.TxtScoreValue.Text = "$($a.ScorePct)%"
    $ctrl.TxtScoreValue.Foreground = $(if ($a.DriftedCount -eq 0) { $brushGreen } else { $brushAmber })
    $ctrl.TxtScoreSub.Text   = "$($a.OptimalCount) / $($a.TotalChecked) optimal ($($a.DriftedCount) drifted)"

    if ($a.DriftedCount -eq 0) {
        $ctrl.BtnApplyOmakase.Content = "All Optimal - Re-verify"
    } else {
        $ctrl.BtnApplyOmakase.Content = "Fix $($a.DriftedCount) Drifted Settings (Omakase)"
    }

    if ($Script:CurrentTab -ne "Home") {
        Render-AuditTab -TabName $Script:CurrentTab
    }
}

function Switch-Tab {
    param([string]$TabName)
    $Script:CurrentTab = $TabName
    $navMap = @{
        "Home"              = $ctrl.NavHome
        "Power & CPU"       = $ctrl.NavPower
        "Sleep & Radio"     = $ctrl.NavSleep
        "Debloat & Privacy" = $ctrl.NavDebloat
        "ThinkPad & Polish" = $ctrl.NavThinkPad
    }
    foreach ($kv in $navMap.GetEnumerator()) {
        if ($kv.Key -eq $TabName) {
            $kv.Value.Background = $brushNavAct
            $kv.Value.Foreground = $brushText
            $kv.Value.FontWeight = "SemiBold"
        } else {
            $kv.Value.Background = $brushTrans
            $kv.Value.Foreground = $brushMuted
            $kv.Value.FontWeight = "Normal"
        }
    }
    if ($TabName -eq "Home") {
        $ctrl.ViewHome.Visibility = "Visible"
        $ctrl.ViewAudit.Visibility = "Collapsed"
    } else {
        $ctrl.ViewHome.Visibility = "Collapsed"
        $ctrl.ViewAudit.Visibility = "Visible"
        Render-AuditTab -TabName $TabName
    }
}

$ctrl.NavHome.Add_Click({ Switch-Tab "Home" })
$ctrl.NavPower.Add_Click({ Switch-Tab "Power & CPU" })
$ctrl.NavSleep.Add_Click({ Switch-Tab "Sleep & Radio" })
$ctrl.NavDebloat.Add_Click({ Switch-Tab "Debloat & Privacy" })
$ctrl.NavThinkPad.Add_Click({ Switch-Tab "ThinkPad & Polish" })

$ctrl.BtnElevate.Add_Click({
    if (Invoke-SelfRelaunch -Elevate) {
        $window.Close()
    } else {
        $ctrl.TxtStatus.Text = "Elevation canceled - staying in read-only preview mode."
    }
})

$ctrl.BtnApplyOmakase.Add_Click({
    if (-not $isAdmin) {
        [System.Windows.MessageBox]::Show("Click 'Relaunch as Admin' in the yellow banner first so ThinkBookUtil can update services, Wi-Fi, and policies.", "Administrator Required", "OK", "Information") | Out-Null
        return
    }

    $allowUnsupported = $false
    if ($Script:LastAudit.Hardware -and -not $Script:LastAudit.Hardware.IsTargetModel) {
        $hwAns = [System.Windows.MessageBox]::Show(
            "This PC ($($Script:LastAudit.Hardware.Summary)) is not a ThinkPad T14s Gen 1 AMD.`r`n`r`nApplying a 2600 MHz CPU cap and ThinkPad profile on other hardware is not recommended. Continue anyway?",
            "Unsupported Hardware Warning",
            [System.Windows.MessageBoxButton]::YesNo,
            [System.Windows.MessageBoxImage]::Warning,
            [System.Windows.MessageBoxResult]::No
        )
        if ($hwAns -ne [System.Windows.MessageBoxResult]::Yes) { return }
        $allowUnsupported = $true
    }

    $preview = Invoke-OmakaseApply -DryRun
    $driftedBios = @($Script:LastAudit.Items | Where-Object { -not $_.AuditOnly -and $_.BiosKey -and $_.Status -eq "Drifted" })

    if ($preview.Applied -eq 0 -and $driftedBios.Count -eq 0) {
        Update-AuditUI
        Update-TelemetryUI -RefreshSleep
        [System.Windows.MessageBox]::Show("All $($Script:LastAudit.TotalChecked) settings are already optimal - no changes needed!", "ThinkBookUtil", "OK", "Information") | Out-Null
        return
    }

    if ($preview.Applied -gt 0) {
        $conf = [System.Windows.MessageBox]::Show(
            "$($preview.Applied) setting(s) will be updated ($($preview.Skipped) already optimal).`r`n`r`nBackups are stored in:`r`n$($Script:BackupDir)`r`n`r`nYou can undo everything anytime with 'Revert All to Stock'. Proceed?",
            "Confirm Omakase Apply",
            [System.Windows.MessageBoxButton]::YesNo,
            [System.Windows.MessageBoxImage]::Question,
            [System.Windows.MessageBoxResult]::No
        )
        if ($conf -ne [System.Windows.MessageBoxResult]::Yes) { return }
    }

    $includeBios = $false
    if ($driftedBios.Count -gt 0) {
        $biosList = ($driftedBios | ForEach-Object { "- $($_.Title): $($_.Actual) -> $($_.Expected)" }) -join "`r`n"
        $bAns = [System.Windows.MessageBox]::Show(
            "Optional ThinkPad BIOS power settings can also be optimized:`r`n`r`n$biosList`r`n`r`nApply these Lenovo BIOS NVRAM updates as well? (No applies Windows tweaks only.)",
            "Optional ThinkPad BIOS Update",
            [System.Windows.MessageBoxButton]::YesNo,
            [System.Windows.MessageBoxImage]::Question,
            [System.Windows.MessageBoxResult]::No
        )
        $includeBios = ($bAns -eq [System.Windows.MessageBoxResult]::Yes)
    }

    if ($preview.Applied -eq 0 -and -not $includeBios) { return }

    $ctrl.BtnApplyOmakase.IsEnabled = $false
    $ctrl.BtnRevertAll.IsEnabled = $false
    try {
        $res = Invoke-OmakaseApply -IncludeBiosChanges:$includeBios -AllowUnsupportedHardware:$allowUnsupported -ProgressCallback {
            param($p, $m)
            $ctrl.ProgressBarMain.Value = $p
            $ctrl.TxtStatus.Text = $m
            $window.Dispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::Background)
        }
        Update-AuditUI
        Update-TelemetryUI -RefreshSleep
        $warnNote = if ($res.Warnings.Count -gt 0) { "`r`nWarnings ($($res.Warnings.Count)): see $($res.LogPath)" } else { "" }
        $tipNote  = if ($res.Applied -gt 0) { "`r`n`r`nTip: Sign out or restart Windows once so File Explorer, touchpad, and any BIOS changes take full effect." } else { "" }
        $ctrl.TxtStatus.Text = "Applied: $($res.Applied) | Skipped: $($res.Skipped) | Warnings: $($res.Warnings.Count) | Backups: $($Script:BackupDir)"
        [System.Windows.MessageBox]::Show(
            "MacBook Mode Omakase complete!`r`n`r`nScore: $($Script:LastAudit.OptimalCount)/$($Script:LastAudit.TotalChecked) optimal`r`nApplied: $($res.Applied) | Already Optimal: $($res.Skipped)$warnNote$tipNote",
            "ThinkBookUtil",
            "OK",
            "Information"
        ) | Out-Null
    } catch {
        [System.Windows.MessageBox]::Show("Error applying tweaks: $($_.Exception.Message)", "ThinkBookUtil Error", "OK", "Error") | Out-Null
    } finally {
        $ctrl.BtnApplyOmakase.IsEnabled = $true
        $ctrl.BtnRevertAll.IsEnabled = $true
    }
})

$ctrl.BtnRevertAll.Add_Click({
    if (-not $isAdmin) {
        [System.Windows.MessageBox]::Show("Click 'Relaunch as Admin' in the yellow banner first to revert system changes.", "Administrator Required", "OK", "Information") | Out-Null
        return
    }
    $ans = [System.Windows.MessageBox]::Show(
        "Restore all ThinkPad power, service, Wi-Fi, policy, and desktop settings back to your original backups in:`r`n$($Script:BackupDir)?",
        "Confirm Revert",
        [System.Windows.MessageBoxButton]::YesNo,
        [System.Windows.MessageBoxImage]::Warning,
        [System.Windows.MessageBoxResult]::No
    )
    if ($ans -ne [System.Windows.MessageBoxResult]::Yes) { return }
    $ctrl.BtnApplyOmakase.IsEnabled = $false
    $ctrl.BtnRevertAll.IsEnabled = $false
    try {
        $res = Invoke-OmakaseRevert -ProgressCallback {
            param($p, $m)
            $ctrl.ProgressBarMain.Value = $p
            $ctrl.TxtStatus.Text = $m
            $window.Dispatcher.Invoke([Action]{}, [System.Windows.Threading.DispatcherPriority]::Background)
        }
        Update-AuditUI
        Update-TelemetryUI -RefreshSleep
        $warnNote = if ($res.Warnings.Count -gt 0) { "`r`nWarnings ($($res.Warnings.Count)): see $($res.LogPath)" } else { "" }
        $ctrl.TxtStatus.Text = "Reverted: $($res.Restored) | Warnings: $($res.Warnings.Count)"
        [System.Windows.MessageBox]::Show("Original backed-up settings restored ($($res.Restored) items).$warnNote`r`n`r`nTip: Sign out or restart Windows once for all Explorer/touchpad defaults to settle.", "ThinkBookUtil", "OK", "Information") | Out-Null
    } catch {
        [System.Windows.MessageBox]::Show("Error reverting: $($_.Exception.Message)", "ThinkBookUtil Error", "OK", "Error") | Out-Null
    } finally {
        $ctrl.BtnApplyOmakase.IsEnabled = $true
        $ctrl.BtnRevertAll.IsEnabled = $true
    }
})

# Lightweight 5-second telemetry timer; pauses when minimized, refreshes TopProcess every 15s
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromSeconds(5)
$timer.Add_Tick({
    if ($window.WindowState -eq [System.Windows.WindowState]::Minimized -or -not $window.IsVisible) { return }
    $Script:TickCounter++
    try {
        Update-TelemetryUI -SkipTopProcess:($Script:TickCounter % 3 -ne 0)
    } catch { }
})

if ($HeadlessTest) {
    Update-TelemetryUI -RefreshSleep
    Update-AuditUI
    if ($env:THINKBOOKUTIL_STAGE_ONLY -eq "1") {
        $stagedPath = Invoke-SelfRelaunch -StageOnly
        Write-Host "STAGED_PATH=$stagedPath"
    }
    Write-Host ("HEADLESS_OK | Score={0}% ({1}/{2} optimal, {3} drifted) | Drain={4} | Runtime={5} | Sleep={6} | Backups={7}" -f `
        $Script:LastAudit.ScorePct, $Script:LastAudit.OptimalCount, $Script:LastAudit.TotalChecked, $Script:LastAudit.DriftedCount, `
        $ctrl.TxtDrainValue.Text, $ctrl.TxtRuntimeSub.Text, $ctrl.TxtSleepValue.Text, $Script:BackupDir)
    $window.Close()
    return
}

# Paint window immediately before running initial audit
$ctrl.BtnApplyOmakase.IsEnabled = $false
$ctrl.BtnRevertAll.IsEnabled = $false
$ctrl.TxtStatus.Text = "Scanning ThinkPad hardware & telemetry..."
$ctrl.ProgressBarMain.IsIndeterminate = $true

$window.Add_ContentRendered({
    $window.Dispatcher.BeginInvoke([Action]{
        try {
            Update-TelemetryUI -RefreshSleep
            Update-AuditUI
            $ctrl.TxtStatus.Text = "Ready | Backups: $($Script:BackupDir)"
        } catch {
            $ctrl.TxtStatus.Text = "Scan warning: $($_.Exception.Message)"
        } finally {
            $ctrl.ProgressBarMain.IsIndeterminate = $false
            $ctrl.ProgressBarMain.Value = 0
            $ctrl.BtnApplyOmakase.IsEnabled = $true
            $ctrl.BtnRevertAll.IsEnabled = $true
            $timer.Start()
        }
    }, [System.Windows.Threading.DispatcherPriority]::Background) | Out-Null
})

$window.Add_Closed({ $timer.Stop() })
[void]$window.ShowDialog()
