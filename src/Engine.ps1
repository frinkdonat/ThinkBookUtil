#requires -Version 5.1
<#
.SYNOPSIS
    Core telemetry, hardware guard, audit, Omakase apply, and rollback engine for ThinkBookUtil.
#>

function Test-IsAdministrator {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $pr = New-Object Security.Principal.WindowsPrincipal($id)
    return $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Invoke-Progress {
    param([scriptblock]$Callback, [int]$Percent, [string]$Message)
    if ($Callback) { & $Callback $Percent $Message }
}

function Write-ThinkBookLog {
    param([string]$Level = "INFO", [string]$Message)
    try {
        if (-not (Test-Path $Script:ReportDir)) {
            New-Item -ItemType Directory -Force -Path $Script:ReportDir -ErrorAction SilentlyContinue | Out-Null
        }
        $logPath = Join-Path $Script:ReportDir "thinkbookutil.log"
        $line = "[{0}] [{1}] {2}" -f (Get-Date).ToString("yyyy-MM-dd HH:mm:ss"), $Level, $Message
        Add-Content -Path $logPath -Value $line -Encoding ASCII -ErrorAction SilentlyContinue
    } catch { }
}

function ConvertTo-RegDWord {
    param([Parameter(Mandatory)][object]$Value)
    $i64 = [int64]$Value
    if ($i64 -lt 0) { return [int32]$i64 }
    $u = [uint32]$i64
    return [BitConverter]::ToInt32([BitConverter]::GetBytes($u), 0)
}

function Invoke-PowerCfgSafe {
    param([Parameter(Mandatory)][string[]]$Arguments)
    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $lines = @(& powercfg @Arguments 2>&1 | ForEach-Object { "$_" })
        return [PSCustomObject]@{ ExitCode = $LASTEXITCODE; Lines = $lines }
    } finally {
        $ErrorActionPreference = $prevEap
    }
}

function Get-WakeArmedDevices {
    $res = Invoke-PowerCfgSafe @('/devicequery', 'wake_armed')
    if ($res.ExitCode -ne 0) { return @() }
    $devs = @($res.Lines | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -ne 'NONE' })
    return $devs
}

function Get-HardwareGuard {
    $bios = Get-ItemProperty "HKLM:\HARDWARE\DESCRIPTION\System\BIOS" -ErrorAction SilentlyContinue
    $cpu  = Get-ItemProperty "HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0" -ErrorAction SilentlyContinue
    $mfg  = if ($bios) { [string]$bios.SystemManufacturer } else { "" }
    $fam  = if ($bios) { [string]$bios.SystemFamily } else { "" }
    $prod = if ($bios) { [string]$bios.SystemProductName } else { "" }
    $cpuName = if ($cpu) { [string]$cpu.ProcessorNameString } else { "" }

    $isLenovoThinkPad = ($mfg -match 'LENOVO') -and ($fam -match 'ThinkPad')
    $isAmdCpu         = ($cpuName -match 'AMD')
    $isTargetModel    = $isLenovoThinkPad -and ($fam -match 'T14s Gen 1') -and $isAmdCpu

    return [PSCustomObject]@{
        Manufacturer     = $mfg.Trim()
        Family           = $fam.Trim()
        Product          = $prod.Trim()
        Cpu              = $cpuName.Trim()
        IsLenovoThinkPad = $isLenovoThinkPad
        IsAmdCpu         = $isAmdCpu
        IsTargetModel    = $isTargetModel
        Summary          = ("{0} {1} ({2}) | {3}" -f $mfg.Trim(), $fam.Trim(), $prod.Trim(), $cpuName.Trim())
    }
}

function Get-ActiveWifiRegKey {
    $keys = @(Get-ChildItem "HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}" -ErrorAction SilentlyContinue |
        ForEach-Object {
            $p = Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue
            if ($p -and $p.DriverDesc -and $p.DriverDesc -notmatch 'Virtual|Direct|Miniport|Bluetooth') {
                [PSCustomObject]@{ Key = $_; Desc = [string]$p.DriverDesc }
            }
        })
    $best = $keys | Where-Object { $_.Desc -match 'AX200|AX210|AX211|AX201' } | Select-Object -First 1
    if (-not $best) { $best = $keys | Where-Object { $_.Desc -match 'Wi-Fi|Wireless|WLAN' } | Select-Object -First 1 }
    if ($best) { return $best.Key }
    return $null
}

function Get-ActiveWifiAdapterName {
    param($WifiRegKey = $null)
    try {
        if (-not $WifiRegKey) { $WifiRegKey = Get-ActiveWifiRegKey }
        if ($WifiRegKey) {
            $wp = Get-ItemProperty $WifiRegKey.PSPath -ErrorAction SilentlyContinue
            if ($wp -and $wp.NetCfgInstanceId) {
                $connPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Network\{4D36E972-E325-11CE-BFC1-08002BE10318}\$($wp.NetCfgInstanceId)\Connection"
                $connName = (Get-ItemProperty $connPath -Name Name -ErrorAction SilentlyContinue).Name
                if (-not [string]::IsNullOrWhiteSpace($connName)) { return [string]$connName }
            }
        }
    } catch { }
    try {
        $cands = @(Get-NetAdapter -ErrorAction Stop |
            Where-Object { ($_.InterfaceDescription -match 'Wi-Fi|Wireless|AX200|AX210|WLAN' -or $_.Name -match 'Wi-Fi|WLAN') -and $_.InterfaceDescription -notmatch 'Virtual|Direct|Bluetooth' })
        $up = @($cands | Where-Object { $_.Status -eq 'Up' }) | Select-Object -First 1
        if ($up) { return $up.Name }
        $any = $cands | Select-Object -First 1
        if ($any) { return $any.Name }
    } catch { }
    return "Wi-Fi"
}

function Get-WifiAdvancedValueMap {
    param([string]$AdapterName, $WifiRegKey = $null)
    $map = @{}
    if (-not $WifiRegKey) { $WifiRegKey = Get-ActiveWifiRegKey }
    $wp = if ($WifiRegKey) { Get-ItemProperty $WifiRegKey.PSPath -ErrorAction SilentlyContinue } else { $null }
    foreach ($w in $Script:WifiAdvancedTargets) {
        if ($wp) {
            if ($wp.PSObject.Properties.Name -contains $w.Keyword) {
                $map[$w.Keyword] = [string]$wp.($w.Keyword)
            }
        } else {
            $prop = Get-NetAdapterAdvancedProperty -Name $AdapterName -RegistryKeyword $w.Keyword -ErrorAction SilentlyContinue
            if ($prop) {
                $map[$w.Keyword] = ($prop.RegistryValue -join ',')
            }
        }
    }
    return $map
}

function Get-ScheduledTaskStateMap {
    $map = @{}
    $comOk = $false
    try {
        $ss = New-Object -ComObject Schedule.Service
        $ss.Connect()
        $comOk = $true
        foreach ($t in $Script:TelemetryTasks) {
            try {
                $folder = $ss.GetFolder($t.Path.TrimEnd('\'))
                $tk = $folder.GetTask($t.Name)
                $stateStr = switch ([int]$tk.State) {
                    1 { "Disabled" }
                    2 { "Queued" }
                    3 { "Ready" }
                    4 { "Running" }
                    default { "Unknown" }
                }
                $map["$($t.Path)$($t.Name)"] = $stateStr
            } catch { }
        }
    } catch { }
    if (-not $comOk) {
        foreach ($t in $Script:TelemetryTasks) {
            $st = Get-ScheduledTask -TaskPath $t.Path -TaskName $t.Name -ErrorAction SilentlyContinue
            if ($st) { $map["$($t.Path)$($t.Name)"] = $st.State.ToString() }
        }
    }
    return $map
}

function Test-SelfHealingService {
    param([string]$Name)
    foreach ($pat in $Script:SelfHealingServices) { if ($Name -like $pat) { return $true } }
    return $false
}

function Test-ServiceOptimal {
    param([Parameter(Mandatory)]$Service)
    $startVal = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$($Service.Name)" -Name Start -ErrorAction SilentlyContinue).Start
    if (Test-SelfHealingService $Service.Name) {
        return (($startVal -in @(3, 4)) -or $Service.Status -ne 'Running')
    }
    # Startup type is what matters (a user may legitimately be running e.g. Parsec right now).
    return ($startVal -in @(3, 4))
}

function Get-PowerSchemeDcMap {
    param([string]$SchemeGuid)
    $map = @{}
    $res = Invoke-PowerCfgSafe @('/qh', $SchemeGuid)
    if ($res.ExitCode -ne 0) { return $map }
    $curGuid = $null
    foreach ($line in $res.Lines) {
        if ($line -match 'Power Setting GUID:\s*([0-9a-fA-F-]{36})') {
            $curGuid = $Matches[1].ToLowerInvariant()
        } elseif ($curGuid -and $line -match 'Current DC Power Setting Index:\s*0x([0-9a-fA-F]+)') {
            $map[$curGuid] = [Convert]::ToInt64($Matches[1], 16)
        }
    }
    return $map
}

function Get-SleepStats {
    $out = [ordered]@{ DripsPct = $null; DrainPct = $null; Minutes = $null; HealthPct = $null }
    try {
        $since = (Get-Date).AddDays(-3)
        $evts = Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 507; StartTime = $since } -ErrorAction SilentlyContinue |
            Select-Object -First 10
        foreach ($ev in $evts) {
            $xml = [xml]$ev.ToXml()
            $d = @{}
            foreach ($x in $xml.Event.EventData.Data) { $d[$x.Name] = $x.'#text' }
            if ($d['SleepEntered'] -eq 'true' -and [double]$d['SleepDurationInUs'] -gt 60000000) {
                $durUs = [double]$d['SleepDurationInUs']
                $hwUs  = [double]$d['SleepHwDripsResidencyInUs']
                $out.DripsPct = [math]::Round(100.0 * $hwUs / $durUs, 1)
                $out.Minutes  = [math]::Round($durUs / 60000000.0, 0)
                $startCap = [double]$d['SleepEnergyCapacityAtStart']
                $endCap   = [double]$d['SleepEnergyCapacityAtEnd']
                $fullCap  = [double]$d['SleepFullEnergyCapacityAtEnd']
                if ($fullCap -gt 0 -and $startCap -ge $endCap) {
                    $out.DrainPct = [math]::Round(100.0 * ($startCap - $endCap) / $fullCap, 1)
                }
                if ([int]$d['FullChargeCapacityRatio'] -gt 0) { $out.HealthPct = [int]$d['FullChargeCapacityRatio'] }
                break
            }
        }
    } catch { }
    return [PSCustomObject]$out
}

function Get-LiveTelemetry {
    param([switch]$SkipSleep, [switch]$SkipTopProcess)
    $res = [ordered]@{
        PowerOnline        = $null
        DischargeWatts     = 0.0
        RemainingWh        = 0.0
        FullWh             = 0.0
        EstHours           = 0.0
        BatteryHealthPct   = $null
        BrightnessPct      = $null
        CpuLoadPct         = 0
        TopProcess         = "n/a"
        LastSleepDripsPct  = $null
        LastSleepDrainPct  = $null
        LastSleepMinutes   = $null
    }

    try {
        $bat = Get-CimInstance -Namespace root\wmi -ClassName BatteryStatus -ErrorAction Stop | Select-Object -First 1
        if ($bat) {
            $res.PowerOnline    = [bool]$bat.PowerOnline
            $res.DischargeWatts = [math]::Round([double]$bat.DischargeRate / 1000.0, 2)
            $res.RemainingWh    = [math]::Round([double]$bat.RemainingCapacity / 1000.0, 2)
        }
        $bf = Get-CimInstance -Namespace root\wmi -ClassName BatteryFullChargedCapacity -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($bf -and $bf.FullChargedCapacity -gt 0) {
            $res.FullWh = [math]::Round([double]$bf.FullChargedCapacity / 1000.0, 2)
        }
        if (-not $res.PowerOnline -and $res.DischargeWatts -gt 0.1 -and $res.RemainingWh -gt 0) {
            $res.EstHours = [math]::Round($res.RemainingWh / $res.DischargeWatts, 1)
        }
        $bs = Get-CimInstance -Namespace root\wmi -ClassName BatteryStaticData -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($bs -and $bs.DesignedCapacity -gt 0 -and $res.FullWh -gt 0) {
            $res.BatteryHealthPct = [math]::Round(100.0 * $res.FullWh / ($bs.DesignedCapacity / 1000.0), 0)
        }
    } catch { }

    try {
        $br = Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorBrightness -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($br) { $res.BrightnessPct = [int]$br.CurrentBrightness }
    } catch { }

    try {
        $cpu = (Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Measure-Object -Property LoadPercentage -Average).Average
        if ($null -ne $cpu) { $res.CpuLoadPct = [int][math]::Round($cpu, 0) }
    } catch { }

    if (-not $SkipTopProcess) {
        try {
            $top = Get-Process -ErrorAction SilentlyContinue |
                Where-Object { $_.ProcessName -notin @("Idle", "System", "powershell", "pwsh") } |
                Sort-Object CPU -Descending |
                Select-Object -First 1
            if ($top) { $res.TopProcess = $top.ProcessName }
        } catch { }
    }

    if (-not $SkipSleep) {
        $s = Get-SleepStats
        $res.LastSleepDripsPct = $s.DripsPct
        $res.LastSleepDrainPct = $s.DrainPct
        $res.LastSleepMinutes  = $s.Minutes
        if ($null -eq $res.BatteryHealthPct -and $null -ne $s.HealthPct) { $res.BatteryHealthPct = $s.HealthPct }
    }

    return [PSCustomObject]$res
}

function Get-RegistryPropertyValue {
    param([string]$Path, [string]$Name)
    if (-not (Test-Path $Path)) { return @{ Exists = $false; Value = $null } }
    if ($Name -eq "(default)") {
        $k = Get-Item -Path $Path -ErrorAction SilentlyContinue
        if ($k) {
            $v = $k.GetValue("", $null)
            if ($null -ne $v) { return @{ Exists = $true; Value = [string]$v } }
        }
        return @{ Exists = $false; Value = $null }
    }
    $obj = Get-ItemProperty -Path $Path -ErrorAction SilentlyContinue
    if ($obj -and ($obj.PSObject.Properties.Name -contains $Name)) {
        return @{ Exists = $true; Value = $obj.$Name }
    }
    return @{ Exists = $false; Value = $null }
}

function Get-LenovoBiosAudit {
    param([pscustomobject]$Hardware)
    $items = @()
    if ($Hardware -and -not $Hardware.IsLenovoThinkPad) {
        $items += [PSCustomObject]@{
            Tab             = "ThinkPad & Polish"
            Group           = "ThinkPad BIOS Power"
            Title           = "ThinkPad WMI BIOS Interface"
            FriendlySummary = "Skipped on non-ThinkPad hardware ($($Hardware.Manufacturer) $($Hardware.Family))"
            TechnicalDetail = "root\wmi:Lenovo_BiosSetting"
            Expected        = "ThinkPad only"
            Actual          = $Hardware.Summary
            Status          = "Info"
            BiosKey         = $null
            AuditOnly       = $true
        }
        return $items
    }

    try {
        $all = Get-CimInstance -Namespace root\wmi -ClassName Lenovo_BiosSetting -ErrorAction Stop
        $parsed = @{}
        foreach ($row in $all) {
            $cs = [string]$row.CurrentSetting
            if ($cs -match '^([^,]+),(.+)$') {
                $k = $Matches[1].Trim()
                $v = ($Matches[2] -split ';')[0].Trim()
                $parsed[$k] = $v
            }
        }

        foreach ($spec in @(
            @{ Key = "AlwaysOnUSB"; Title = "BIOS: Always-On USB"; Friendly = "Stops ThinkPad USB ports drawing battery power when asleep/off (opt-in prompt)"; Target = "Disable"; AuditOnly = $false },
            @{ Key = "ChargeInBatteryMode"; Title = "BIOS: Charge In Battery Mode"; Friendly = "Stops USB charging from the battery while on battery (opt-in prompt)"; Target = "Disable"; AuditOnly = $false },
            @{ Key = "WakeOnLAN"; Title = "BIOS: Wake on LAN"; Friendly = "Disables firmware Ethernet/LAN wake triggers (opt-in prompt)"; Target = "Disable"; AuditOnly = $false },
            @{ Key = "SleepState"; Title = "BIOS: Sleep State Mode"; Friendly = "Verifies Windows Modern Standby (S0ix) firmware alignment"; Target = "Windows"; AuditOnly = $true }
        )) {
            if (-not $parsed.ContainsKey($spec.Key)) { continue }
            $foundKey = $spec.Key
            $actual = $parsed[$foundKey]
            $isOk = if ($spec.AuditOnly) { $actual -match '^Windows' } else { $actual -match '^Disable' }
            $items += [PSCustomObject]@{
                Tab             = "ThinkPad & Polish"
                Group           = "ThinkPad BIOS Power"
                Title           = $spec.Title
                FriendlySummary = $spec.Friendly
                TechnicalDetail = "Lenovo_BiosSetting::$foundKey"
                Expected        = $spec.Target
                Actual          = $actual
                Status          = $(if ($spec.AuditOnly -and -not $isOk) { "Info" } elseif ($isOk) { "Optimal" } else { "Drifted" })
                BiosKey         = $foundKey
                AuditOnly       = $spec.AuditOnly
            }
        }
    } catch {
        $items += [PSCustomObject]@{
            Tab             = "ThinkPad & Polish"
            Group           = "ThinkPad BIOS Power"
            Title           = "ThinkPad WMI BIOS Interface"
            FriendlySummary = "Run ThinkBookUtil as Administrator to read/audit ThinkPad BIOS power flags"
            TechnicalDetail = "root\wmi:Lenovo_BiosSetting"
            Expected        = "Accessible (Admin)"
            Actual          = "Requires Admin"
            Status          = "Info"
            BiosKey         = $null
            AuditOnly       = $true
        }
    }
    return $items
}

function Get-SystemAudit {
    $hw       = Get-HardwareGuard
    $balMap   = Get-PowerSchemeDcMap -SchemeGuid $Script:BalancedScheme
    $minMap   = Get-PowerSchemeDcMap -SchemeGuid $Script:OverlayMinScheme
    $wifiKey  = Get-ActiveWifiRegKey
    $wifiName = Get-ActiveWifiAdapterName -WifiRegKey $wifiKey
    $wifiMap  = Get-WifiAdvancedValueMap -AdapterName $wifiName -WifiRegKey $wifiKey
    $taskMap  = Get-ScheduledTaskStateMap
    $items    = @()

    # 1. Power & Sleep Settings
    foreach ($p in $Script:PowerSettingsCatalog) {
        if (-not $hw.IsAmdCpu -and $p.Key -in @("AMD_POWER_SLIDER", "MIN_AMD_SLIDER")) { continue }
        if ($p.Scheme -eq "OverlayMin" -and $minMap.Count -eq 0) { continue }
        $map = if ($p.Scheme -eq "OverlayMin") { $minMap } else { $balMap }
        $g = $p.Guid.ToLowerInvariant()
        $actual = if ($map.ContainsKey($g)) { $map[$g] } else { $null }
        $ok = ($null -ne $actual -and $actual -eq $p.Target)
        $u = if ($p.Unit) { " $($p.Unit)" } else { "" }
        $items += [PSCustomObject]@{
            Tab             = $p.Tab
            Group           = $p.Group
            Title           = $p.Title
            FriendlySummary = $p.Friendly
            TechnicalDetail = "$($p.Scheme) / $($p.Key) ($g)"
            Expected        = "$($p.Target)$u"
            Actual          = $(if ($null -ne $actual) { "$actual$u" } else { "Unknown" })
            Status          = $(if ($ok) { "Optimal" } else { "Drifted" })
        }
    }

    # 2. Intel AX200 Radio Properties
    foreach ($w in $Script:WifiAdvancedTargets) {
        if (-not $wifiMap.ContainsKey($w.Keyword)) { continue }
        $actual = $wifiMap[$w.Keyword]
        $ok = ($actual -eq $w.Target)
        $items += [PSCustomObject]@{
            Tab             = "Sleep & Radio"
            Group           = "Wi-Fi Radio Power Save ($wifiName)"
            Title           = $w.Title
            FriendlySummary = $w.Friendly
            TechnicalDetail = "$wifiName::$($w.Keyword)"
            Expected        = $w.Target
            Actual          = $actual
            Status          = $(if ($ok) { "Optimal" } else { "Drifted" })
        }
    }

    # 3. Wake-armed devices
    $wakeDevs = @(Get-WakeArmedDevices)
    $wakeOk = ($wakeDevs.Count -eq 0)
    $items += [PSCustomObject]@{
        Tab             = "Sleep & Radio"
        Group           = "Wake Hygiene"
        Title           = "Zero Wake-Armed Peripherals"
        FriendlySummary = "Ensures no USB/network device can silently wake the laptop in your bag"
        TechnicalDetail = "powercfg /devicequery wake_armed"
        Expected        = "NONE"
        Actual          = $(if ($wakeOk) { "NONE" } else { $wakeDevs -join '; ' })
        Status          = $(if ($wakeOk) { "Optimal" } else { "Drifted" })
    }

    # 4. Services
    foreach ($ts in $Script:TargetServices) {
        $found = Get-Service -Name $ts.Pattern -ErrorAction SilentlyContinue
        if (-not $found) { continue }
        $allOk = $true
        $states = @()
        foreach ($svc in $found) {
            if ($Script:ProtectedLenovoServices -contains $svc.Name) { continue }
            $startVal = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$($svc.Name)" -Name Start -ErrorAction SilentlyContinue).Start
            if (-not (Test-ServiceOptimal $svc)) { $allOk = $false }
            $states += "$($svc.Name):Start=$startVal/$($svc.Status)"
        }
        $items += [PSCustomObject]@{
            Tab             = "Debloat & Privacy"
            Group           = "Background Services"
            Title           = $ts.Title
            FriendlySummary = $ts.Friendly
            TechnicalDetail = "Service($($ts.Pattern))"
            Expected        = $(if (Test-SelfHealingService $ts.Pattern) { "Not running (self-managing updater)" } else { "Manual (Start=3) & Stopped" })
            Actual          = ($states -join "; ")
            Status          = $(if ($allOk) { "Optimal" } else { "Drifted" })
        }
    }

    # 5. Telemetry Scheduled Tasks
    foreach ($t in $Script:TelemetryTasks) {
        $tk = "$($t.Path)$($t.Name)"
        if (-not $taskMap.ContainsKey($tk)) { continue }
        $tState = $taskMap[$tk]
        $ok = ($tState -eq 'Disabled')
        $items += [PSCustomObject]@{
            Tab             = "Debloat & Privacy"
            Group           = "Telemetry Tasks"
            Title           = $t.Title
            FriendlySummary = $t.Friendly
            TechnicalDetail = $tk
            Expected        = "Disabled"
            Actual          = $tState
            Status          = $(if ($ok) { "Optimal" } else { "Drifted" })
        }
    }

    # 6. HKLM Startup bloat
    $logi = Get-RegistryPropertyValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" -Name "Logitech Download Assistant"
    $items += [PSCustomObject]@{
        Tab             = "Debloat & Privacy"
        Group           = "Startup Bloat"
        Title           = "Logitech Download Assistant Removed"
        FriendlySummary = "Prevents background Logitech fetcher DLL from spawning at login"
        TechnicalDetail = "HKLM\...\Run\Logitech Download Assistant"
        Expected        = "Absent"
        Actual          = $(if ($logi.Exists) { "Present" } else { "Absent" })
        Status          = $(if (-not $logi.Exists) { "Optimal" } else { "Drifted" })
    }

    # 7. HKLM Browser & Windows Policies
    foreach ($pol in $Script:HklmPolicies) {
        $rv = Get-RegistryPropertyValue -Path $pol.Path -Name $pol.Name
        $ok = ($rv.Exists -and "$($rv.Value)" -eq "$($pol.Val)")
        $items += [PSCustomObject]@{
            Tab             = $pol.Tab
            Group           = $pol.Group
            Title           = $pol.Title
            FriendlySummary = $pol.Friendly
            TechnicalDetail = "$($pol.Path)\$($pol.Name)"
            Expected        = "$($pol.Val)"
            Actual          = $(if ($rv.Exists) { "$($rv.Value)" } else { "Unset" })
            Status          = $(if ($ok) { "Optimal" } else { "Drifted" })
        }
    }

    # 8. HKCU Polish Tweaks
    foreach ($tk in $Script:HkcuTweaks) {
        $rv = Get-RegistryPropertyValue -Path $tk.Path -Name $tk.Name
        if ($tk.Name -in @("TapsEnabled", "TwoFingerTapEnabled")) {
            $ok = ($rv.Exists -and ([string]$rv.Value -in @("1", "4294967295", "-1")))
        } else {
            $ok = ($rv.Exists -and ("$($rv.Value)" -eq "$($tk.Val)"))
        }
        $isEmptyExp = ($tk.Val -is [string] -and $tk.Val -eq "")
        $isEmptyAct = ($rv.Value -is [string] -and $rv.Value -eq "")
        $dispExp = if ($isEmptyExp) { '"" (Enabled)' } else { "$($tk.Val)" }
        $dispAct = if (-not $rv.Exists) { "Unset" } elseif ($isEmptyAct) { '"" (Enabled)' } else { "$($rv.Value)" }
        $items += [PSCustomObject]@{
            Tab             = "ThinkPad & Polish"
            Group           = $tk.Group
            Title           = $tk.Title
            FriendlySummary = $tk.Friendly
            TechnicalDetail = "$($tk.Path)\$($tk.Name)"
            Expected        = $dispExp
            Actual          = $dispAct
            Status          = $(if ($ok) { "Optimal" } else { "Drifted" })
        }
    }

    # 9. ThinkPad BIOS Audit
    $items += Get-LenovoBiosAudit -Hardware $hw

    $checked = @($items | Where-Object { $_.Status -ne "Info" })
    $optimal = @($checked | Where-Object { $_.Status -eq "Optimal" }).Count
    $drifted = @($checked | Where-Object { $_.Status -eq "Drifted" }).Count
    $total   = $checked.Count
    $pct     = if ($total -gt 0) { [int][math]::Round(100.0 * $optimal / $total, 0) } else { 100 }

    return [PSCustomObject]@{
        Items        = $items
        OptimalCount = $optimal
        DriftedCount = $drifted
        TotalChecked = $total
        ScorePct     = $pct
        Hardware     = $hw
    }
}

function Save-MergedBackups {
    param([switch]$DryRun)
    if ($DryRun) { return }
    New-Item -ItemType Directory -Force -Path $Script:BackupDir | Out-Null
    New-Item -ItemType Directory -Force -Path $Script:ReportDir | Out-Null

    # Informational snapshot only; Revert restores verified Stock values from Config.ps1
    $powBackup = Join-Path $Script:BackupDir "pre-thinkbookutil-snapshot.pow"
    if (-not (Test-Path $powBackup)) {
        [void](Invoke-PowerCfgSafe @('/export', "$powBackup", $Script:BalancedScheme))
    }

    # Merge Services backup
    $svcPath = Join-Path $Script:BackupDir "before-services.json"
    $svcSnap = @(); $seenSvc = @{}
    if (Test-Path $svcPath) {
        try {
            foreach ($x in @(Get-Content $svcPath -Raw | ConvertFrom-Json)) {
                if ($x -and $x.Name) { $svcSnap += $x; $seenSvc[$x.Name] = $true }
            }
        } catch { }
    }
    foreach ($ts in $Script:TargetServices) {
        Get-Service -Name $ts.Pattern -ErrorAction SilentlyContinue | ForEach-Object {
            if (-not ($Script:ProtectedLenovoServices -contains $_.Name) -and -not $seenSvc.ContainsKey($_.Name)) {
                $st = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$($_.Name)" -Name Start -ErrorAction SilentlyContinue).Start
                $svcSnap += [PSCustomObject]@{ Name = $_.Name; Status = $_.Status.ToString(); Start = $st }
                $seenSvc[$_.Name] = $true
            }
        }
    }
    ConvertTo-Json -InputObject @($svcSnap) -Depth 3 | Out-File -FilePath $svcPath -Encoding UTF8

    # Merge Tasks backup
    $taskPath = Join-Path $Script:BackupDir "before-tasks.json"
    $taskSnap = @(); $seenTask = @{}
    if (Test-Path $taskPath) {
        try {
            foreach ($x in @(Get-Content $taskPath -Raw | ConvertFrom-Json)) {
                if ($x -and $x.Name) { $taskSnap += $x; $seenTask["$($x.Path)$($x.Name)"] = $true }
            }
        } catch { }
    }
    $taskStateMap = Get-ScheduledTaskStateMap
    foreach ($t in $Script:TelemetryTasks) {
        $key = "$($t.Path)$($t.Name)"
        if (-not $seenTask.ContainsKey($key) -and $taskStateMap.ContainsKey($key)) {
            $taskSnap += [PSCustomObject]@{ Path = $t.Path; Name = $t.Name; State = $taskStateMap[$key] }
            $seenTask[$key] = $true
        }
    }
    ConvertTo-Json -InputObject @($taskSnap) -Depth 3 | Out-File -FilePath $taskPath -Encoding UTF8

    # Merge Wi-Fi backup
    $wifiKey  = Get-ActiveWifiRegKey
    $wifiName = Get-ActiveWifiAdapterName -WifiRegKey $wifiKey
    $wifiMap  = Get-WifiAdvancedValueMap -AdapterName $wifiName -WifiRegKey $wifiKey
    $wifiPath = Join-Path $Script:BackupDir "before-wifi.json"
    $wVals = [ordered]@{}
    if (Test-Path $wifiPath) {
        try {
            $lw = Get-Content $wifiPath -Raw | ConvertFrom-Json
            if ($lw.Values) { foreach ($p in $lw.Values.PSObject.Properties) { $wVals[$p.Name] = $p.Value } }
        } catch { }
    }
    foreach ($w in $Script:WifiAdvancedTargets) {
        if (-not $wVals.Contains($w.Keyword) -and $wifiMap.ContainsKey($w.Keyword)) {
            $wVals[$w.Keyword] = $wifiMap[$w.Keyword]
        }
    }
    $kp = if ($wifiKey) { $wifiKey.PSPath } else { "" }
    [ordered]@{ AdapterName = $wifiName; KeyPath = $kp; Values = $wVals } | ConvertTo-Json -Depth 3 | Out-File -FilePath $wifiPath -Encoding UTF8

    # Merge HKCU backup (never overwrite previously saved pre-optimization values)
    $hkcuPath = Join-Path $Script:BackupDir "hkcu-backup.json"
    $hkcuSnap = @(); $seenHkcu = @{}
    if (Test-Path $hkcuPath) {
        try {
            foreach ($x in @(Get-Content $hkcuPath -Raw | ConvertFrom-Json)) {
                if ($x -and $x.Path -and $x.Name) { $hkcuSnap += $x; $seenHkcu["$($x.Path)|$($x.Name)"] = $true }
            }
        } catch { }
    }
    foreach ($tk in $Script:HkcuTweaks) {
        $k = "$($tk.Path)|$($tk.Name)"
        if (-not $seenHkcu.ContainsKey($k)) {
            $rv = Get-RegistryPropertyValue -Path $tk.Path -Name $tk.Name
            $hkcuSnap += [PSCustomObject]@{ Path = $tk.Path; Name = $tk.Name; Exists = $rv.Exists; Value = $rv.Value }
            $seenHkcu[$k] = $true
        }
    }
    ConvertTo-Json -InputObject @($hkcuSnap) -Depth 3 | Out-File -FilePath $hkcuPath -Encoding UTF8

    # HKLM Run backup
    $runBackup = Join-Path $Script:BackupDir "before-hklm-run.json"
    $logi = Get-RegistryPropertyValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" -Name "Logitech Download Assistant"
    if ($logi.Exists -and -not (Test-Path $runBackup)) {
        [PSCustomObject]@{ Path = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run"; Name = "Logitech Download Assistant"; Value = $logi.Value } |
            ConvertTo-Json -Depth 3 | Out-File -FilePath $runBackup -Encoding UTF8
    }

    # Wake-armed devices backup
    $wakeBackup = Join-Path $Script:BackupDir "before-wake.json"
    if (-not (Test-Path $wakeBackup)) {
        $wakeDevs = @(Get-WakeArmedDevices)
        if ($wakeDevs.Count -gt 0) {
            ConvertTo-Json -InputObject @($wakeDevs) -Depth 2 | Out-File -FilePath $wakeBackup -Encoding UTF8
        }
    }
}

function Invoke-OmakaseApply {
    param(
        [switch]$DryRun,
        [switch]$IncludeBiosChanges,
        [switch]$AllowUnsupportedHardware,
        [scriptblock]$ProgressCallback
    )

    if (-not $DryRun -and -not (Test-IsAdministrator)) {
        throw "Administrator privileges are required to apply all Omakase tweaks."
    }

    $hw       = Get-HardwareGuard
    if (-not $DryRun -and -not $hw.IsTargetModel -and -not $AllowUnsupportedHardware) {
        throw "Unsupported hardware ($($hw.Summary)). ThinkBookUtil is tuned for the ThinkPad T14s Gen 1 AMD. Re-run with explicit confirmation to override."
    }
    $applied  = 0
    $skipped  = 0
    $warnings = @()

    Write-ThinkBookLog "INFO" ("Starting Omakase Apply (DryRun={0}, IncludeBios={1}) on {2}" -f $DryRun, $IncludeBiosChanges, $hw.Summary)

    Invoke-Progress $ProgressCallback 5 "Saving safety backups & creating restore point..."
    Save-MergedBackups -DryRun:$DryRun
    $rpMarker = Join-Path $Script:BackupDir "restore-point-created.flag"
    if (-not $DryRun -and -not (Test-Path $rpMarker)) {
        try {
            Checkpoint-Computer -Description "ThinkBookUtil Pre-Omakase" -RestorePointType "MODIFY_SETTINGS" -ErrorAction Stop
            "Created $(Get-Date -Format o)" | Out-File -FilePath $rpMarker -Encoding ASCII -ErrorAction SilentlyContinue
            Write-ThinkBookLog "INFO" "Created System Restore Point: ThinkBookUtil Pre-Omakase"
        } catch {
            Write-ThinkBookLog "INFO" "System Restore Point skipped: $($_.Exception.Message)"
        }
    }

    Invoke-Progress $ProgressCallback 20 "Applying MacBook power, sleep & coalescing curve..."
    $balMap = Get-PowerSchemeDcMap -SchemeGuid $Script:BalancedScheme
    $minMap = Get-PowerSchemeDcMap -SchemeGuid $Script:OverlayMinScheme
    $changedPower = $false
    foreach ($p in $Script:PowerSettingsCatalog) {
        if (-not $hw.IsAmdCpu -and $p.Key -in @("AMD_POWER_SLIDER", "MIN_AMD_SLIDER")) {
            $skipped++
            continue
        }
        if ($p.Scheme -eq "OverlayMin" -and $minMap.Count -eq 0) {
            $skipped++
            continue
        }
        $map    = if ($p.Scheme -eq "OverlayMin") { $minMap } else { $balMap }
        $scheme = if ($p.Scheme -eq "OverlayMin") { $Script:OverlayMinScheme } else { $Script:BalancedScheme }
        $g      = $p.Guid.ToLowerInvariant()
        if ($map.ContainsKey($g) -and $map[$g] -eq $p.Target) {
            $skipped++
            continue
        }
        if (-not $DryRun) {
            $pRes = Invoke-PowerCfgSafe @('/setdcvalueindex', $scheme, $p.Sub, $p.Guid, "$($p.Target)")
            if ($pRes.ExitCode -eq 0) {
                $applied++; $changedPower = $true
                Write-ThinkBookLog "APPLY" "Power $($p.Scheme)::$($p.Key) -> $($p.Target)"
            } else {
                $msg = ($pRes.Lines -join ' ').Trim()
                $warnings += "Power $($p.Key): $msg"
                Write-ThinkBookLog "WARN" "Power $($p.Key) failed: $msg"
            }
        } else {
            $applied++
        }
    }
    if (-not $DryRun -and $changedPower) {
        [void](Invoke-PowerCfgSafe @('/setactive', $Script:BalancedScheme))
    }

    Invoke-Progress $ProgressCallback 40 "Setting bloat & telemetry services to on-demand..."
    foreach ($ts in $Script:TargetServices) {
        Get-Service -Name $ts.Pattern -ErrorAction SilentlyContinue | ForEach-Object {
            if ($Script:ProtectedLenovoServices -contains $_.Name) {
                $warnings += "Protected service skipped: $($_.Name)"
                return
            }
            if (Test-ServiceOptimal $_) {
                $skipped++
                return
            }
            if (-not $DryRun) {
                try {
                    if ($_.Status -eq 'Running') { Stop-Service -Name $_.Name -Force -ErrorAction Stop }
                    Set-Service -Name $_.Name -StartupType Manual -ErrorAction Stop
                    $applied++
                    Write-ThinkBookLog "APPLY" "Service $($_.Name) -> Manual & Stopped"
                } catch {
                    $warnings += "Service $($_.Name): $($_.Exception.Message)"
                    Write-ThinkBookLog "WARN" "Service $($_.Name) failed: $($_.Exception.Message)"
                }
            } else {
                $applied++
            }
        }
    }
    $logi = Get-RegistryPropertyValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" -Name "Logitech Download Assistant"
    if ($logi.Exists) {
        if (-not $DryRun) {
            try {
                Remove-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" -Name "Logitech Download Assistant" -ErrorAction Stop
                $applied++
                Write-ThinkBookLog "APPLY" "Removed Logitech Download Assistant startup entry"
            } catch {
                $warnings += "Startup Logitech Download Assistant: $($_.Exception.Message)"
            }
        } else {
            $applied++
        }
    } else {
        $skipped++
    }

    Invoke-Progress $ProgressCallback 55 "Disabling background telemetry scheduled tasks..."
    $applyTaskMap = Get-ScheduledTaskStateMap
    foreach ($t in $Script:TelemetryTasks) {
        $tk = "$($t.Path)$($t.Name)"
        if (-not $applyTaskMap.ContainsKey($tk)) { continue }
        if ($applyTaskMap[$tk] -eq 'Disabled') { $skipped++; continue }
        if (-not $DryRun) {
            try {
                Disable-ScheduledTask -TaskPath $t.Path -TaskName $t.Name -ErrorAction Stop | Out-Null
                $applied++
                Write-ThinkBookLog "APPLY" "Disabled task $($t.Name)"
            } catch {
                $warnings += "Task $($t.Name): $($_.Exception.Message)"
            }
        } else {
            $applied++
        }
    }

    Invoke-Progress $ProgressCallback 70 "Tuning Wi-Fi radio power save & wake hygiene (idempotent)..."
    $wifiKey  = Get-ActiveWifiRegKey
    $wifiName = Get-ActiveWifiAdapterName -WifiRegKey $wifiKey
    $applyWifiMap = Get-WifiAdvancedValueMap -AdapterName $wifiName -WifiRegKey $wifiKey
    foreach ($w in $Script:WifiAdvancedTargets) {
        if (-not $applyWifiMap.ContainsKey($w.Keyword)) { continue }
        $cur = $applyWifiMap[$w.Keyword]
        if ($cur -eq $w.Target) {
            $skipped++
            continue
        }
        if (-not $DryRun) {
            try {
                Set-NetAdapterAdvancedProperty -Name $wifiName -RegistryKeyword $w.Keyword -RegistryValue $w.Target -ErrorAction Stop | Out-Null
                $applied++
                Write-ThinkBookLog "APPLY" "Wi-Fi $wifiName::$($w.Keyword) -> $($w.Target)"
            } catch {
                if ($wifiKey) {
                    try {
                        Set-ItemProperty -Path $wifiKey.PSPath -Name $w.Keyword -Value $w.Target -Force -ErrorAction Stop
                        $applied++
                    } catch {
                        $warnings += "Wi-Fi $($w.Keyword): $($_.Exception.Message)"
                    }
                } else {
                    $warnings += "Wi-Fi $($w.Keyword): $($_.Exception.Message)"
                }
            }
        } else {
            $applied++
        }
    }

    $wakeDevs = @(Get-WakeArmedDevices | Where-Object { $_ -notmatch 'ACPI|Lid|Power Button|Sleep Button' })
    if ($wakeDevs.Count -eq 0) {
        $skipped++
    } else {
        foreach ($dev in $wakeDevs) {
            if (-not $DryRun) {
                $wRes = Invoke-PowerCfgSafe @('/devicedisablewake', $dev)
                if ($wRes.ExitCode -eq 0) {
                    $applied++
                    Write-ThinkBookLog "APPLY" "Disabled wake-armed device: $dev"
                } else {
                    $msg = ($wRes.Lines -join ' ').Trim()
                    $warnings += "Wake $dev`: $msg"
                    Write-ThinkBookLog "WARN" "Disable wake failed ($dev): $msg"
                }
            } else {
                $applied++
            }
        }
    }

    Invoke-Progress $ProgressCallback 82 "Applying browser, delivery optimization & desktop polish..."
    foreach ($pol in $Script:HklmPolicies) {
        $rv = Get-RegistryPropertyValue -Path $pol.Path -Name $pol.Name
        if ($rv.Exists -and ("$($rv.Value)" -eq "$($pol.Val)")) { $skipped++; continue }
        if (-not $DryRun) {
            try {
                if (-not (Test-Path $pol.Path)) { New-Item -Path $pol.Path -Force | Out-Null }
                Set-ItemProperty -Path $pol.Path -Name $pol.Name -Value $pol.Val -Type DWord -Force -ErrorAction Stop
                $applied++
                Write-ThinkBookLog "APPLY" "Policy $($pol.Path)\$($pol.Name) -> $($pol.Val)"
            } catch {
                $warnings += "Policy $($pol.Name): $($_.Exception.Message)"
            }
        } else {
            $applied++
        }
    }
    foreach ($tk in $Script:HkcuTweaks) {
        $rv = Get-RegistryPropertyValue -Path $tk.Path -Name $tk.Name
        if ($tk.Name -in @("TapsEnabled", "TwoFingerTapEnabled")) {
            if ($rv.Exists -and ([string]$rv.Value -in @("1", "4294967295", "-1"))) { $skipped++; continue }
        } else {
            if ($rv.Exists -and ("$($rv.Value)" -eq "$($tk.Val)")) { $skipped++; continue }
        }
        if (-not $DryRun) {
            try {
                if (-not (Test-Path $tk.Path)) { New-Item -Path $tk.Path -Force | Out-Null }
                if ($tk.Name -eq "(default)") {
                    Set-ItemProperty -Path $tk.Path -Name "(default)" -Value $tk.Val -Force -ErrorAction Stop
                } else {
                    $tp = if ($tk.Type -eq "String") { "String" } else { "DWord" }
                    Set-ItemProperty -Path $tk.Path -Name $tk.Name -Value $tk.Val -Type $tp -Force -ErrorAction Stop
                }
                $applied++
                Write-ThinkBookLog "APPLY" "HKCU $($tk.Path)\$($tk.Name) -> $($tk.Val)"
            } catch {
                $warnings += "HKCU $($tk.Name): $($_.Exception.Message)"
            }
        } else {
            $applied++
        }
    }

    Invoke-Progress $ProgressCallback 92 "Checking ThinkPad WMI BIOS power settings..."
    if ($IncludeBiosChanges -and $hw.IsLenovoThinkPad) {
        $biosAudit = Get-LenovoBiosAudit -Hardware $hw
        $biosChanges = @($biosAudit | Where-Object { -not $_.AuditOnly -and $_.Status -eq "Drifted" -and $_.BiosKey })
        if ($biosChanges.Count -gt 0 -and -not $DryRun) {
            $biosBackupPath = Join-Path $Script:BackupDir "before-bios.json"
            if (-not (Test-Path $biosBackupPath)) {
                ConvertTo-Json -InputObject @($biosAudit | Where-Object { -not $_.AuditOnly -and $_.BiosKey } | Select-Object BiosKey, Actual) -Depth 3 |
                    Out-File -FilePath $biosBackupPath -Encoding UTF8
            }
            try {
                $setter = Get-CimInstance -Namespace root\wmi -ClassName Lenovo_SetBiosSetting -ErrorAction Stop
                $saver  = Get-CimInstance -Namespace root\wmi -ClassName Lenovo_SaveBiosSettings -ErrorAction Stop
                $anySaved = $false
                foreach ($bc in $biosChanges) {
                    $r = Invoke-CimMethod -InputObject $setter -MethodName SetBiosSetting -Arguments @{ parameter = "$($bc.BiosKey),$($bc.Expected)" } -ErrorAction Stop
                    if ($r.return -eq "Success") {
                        $anySaved = $true; $applied++
                        Write-ThinkBookLog "APPLY" "BIOS $($bc.BiosKey) -> $($bc.Expected)"
                    } else {
                        $warnings += "BIOS $($bc.BiosKey): $($r.return)"
                        Write-ThinkBookLog "WARN" "BIOS $($bc.BiosKey) returned: $($r.return)"
                    }
                }
                if ($anySaved) {
                    $sr = Invoke-CimMethod -InputObject $saver -MethodName SaveBiosSettings -Arguments @{ parameter = "" } -ErrorAction Stop
                    if ($sr.return -and $sr.return -ne "Success") {
                        $warnings += "SaveBiosSettings: $($sr.return)"
                    }
                }
            } catch {
                $warnings += "BIOS WMI: $($_.Exception.Message)"
                Write-ThinkBookLog "WARN" "BIOS WMI error: $($_.Exception.Message)"
            }
        }
    } else {
        Write-ThinkBookLog "INFO" "BIOS writes skipped (opt-in not requested or non-ThinkPad)"
    }

    Invoke-Progress $ProgressCallback 100 "Omakase optimization complete!"
    return [PSCustomObject]@{
        Applied  = $applied
        Skipped  = $skipped
        Warnings = $warnings
        LogPath  = (Join-Path $Script:ReportDir "thinkbookutil.log")
    }
}

function Invoke-OmakaseRevert {
    param([switch]$DryRun, [scriptblock]$ProgressCallback)

    if (-not $DryRun -and -not (Test-IsAdministrator)) {
        throw "Administrator privileges are required to revert system optimizations."
    }

    $restored = 0
    $warnings = @()
    Write-ThinkBookLog "INFO" "Starting Omakase Revert (DryRun=$DryRun)"

    Invoke-Progress $ProgressCallback 15 "Restoring verified Windows stock power plan values..."
    $hw = Get-HardwareGuard
    $minMap = Get-PowerSchemeDcMap -SchemeGuid $Script:OverlayMinScheme
    if (-not $DryRun) {
        foreach ($p in $Script:PowerSettingsCatalog) {
            if (-not $hw.IsAmdCpu -and $p.Key -in @("AMD_POWER_SLIDER", "MIN_AMD_SLIDER")) { continue }
            if ($p.Scheme -eq "OverlayMin" -and $minMap.Count -eq 0) { continue }
            $scheme = if ($p.Scheme -eq "OverlayMin") { $Script:OverlayMinScheme } else { $Script:BalancedScheme }
            $rRes = Invoke-PowerCfgSafe @('/setdcvalueindex', $scheme, $p.Sub, $p.Guid, "$($p.Stock)")
            if ($rRes.ExitCode -eq 0) {
                $restored++
            } else {
                $msg = ($rRes.Lines -join ' ').Trim()
                $warnings += "Power revert $($p.Key): $msg"
                Write-ThinkBookLog "WARN" "Power revert $($p.Key) failed: $msg"
            }
        }
        [void](Invoke-PowerCfgSafe @('/setactive', $Script:BalancedScheme))
    } else {
        $restored++
    }

    Invoke-Progress $ProgressCallback 35 "Restoring services & scheduled tasks..."
    $svcPath = Join-Path $Script:BackupDir "before-services.json"
    if (-not (Test-Path $svcPath)) {
        $warnings += "Backup file missing (skipped service restore): before-services.json"
    } elseif (-not $DryRun) {
        foreach ($s in @(Get-Content $svcPath -Raw | ConvertFrom-Json)) {
            if (-not $s -or -not $s.Name -or ($Script:ProtectedLenovoServices -contains $s.Name)) { continue }
            try {
                $rp = "HKLM:\SYSTEM\CurrentControlSet\Services\$($s.Name)"
                if (Test-Path $rp -and $null -ne $s.Start) { Set-ItemProperty -Path $rp -Name Start -Value $s.Start -Force -ErrorAction Stop }
                if ($s.Status -eq "Running") { Start-Service -Name $s.Name -ErrorAction SilentlyContinue }
                $restored++
            } catch {
                $warnings += "Service $($s.Name): $($_.Exception.Message)"
            }
        }
    }
    $taskPath = Join-Path $Script:BackupDir "before-tasks.json"
    if (-not (Test-Path $taskPath)) {
        $warnings += "Backup file missing (skipped task restore): before-tasks.json"
    } elseif (-not $DryRun) {
        foreach ($t in @(Get-Content $taskPath -Raw | ConvertFrom-Json)) {
            if ($t.State -ne "Disabled") {
                try {
                    Enable-ScheduledTask -TaskPath $t.Path -TaskName $t.Name -ErrorAction Stop | Out-Null
                    $restored++
                } catch {
                    $warnings += "Task $($t.Name): $($_.Exception.Message)"
                }
            }
        }
    }

    Invoke-Progress $ProgressCallback 55 "Restoring Wi-Fi & startup entries..."
    $wifiPath = Join-Path $Script:BackupDir "before-wifi.json"
    if (-not (Test-Path $wifiPath)) {
        $warnings += "Backup file missing (skipped Wi-Fi restore): before-wifi.json"
    } elseif (-not $DryRun) {
        try {
            $w = Get-Content $wifiPath -Raw | ConvertFrom-Json
            $adapterName = if ($w.AdapterName) { $w.AdapterName } else { Get-ActiveWifiAdapterName }
            if ($w.Values) {
                foreach ($prop in $w.Values.PSObject.Properties) {
                    try {
                        Set-NetAdapterAdvancedProperty -Name $adapterName -RegistryKeyword $prop.Name -RegistryValue ([string]$prop.Value) -ErrorAction Stop | Out-Null
                        $restored++
                    } catch {
                        if ($w.KeyPath -and (Test-Path $w.KeyPath)) {
                            Set-ItemProperty -Path $w.KeyPath -Name $prop.Name -Value $prop.Value -Force -ErrorAction SilentlyContinue
                            $restored++
                        }
                    }
                }
            }
        } catch {
            $warnings += "Wi-Fi revert: $($_.Exception.Message)"
        }
    }
    $runBackup = Join-Path $Script:BackupDir "before-hklm-run.json"
    if ((Test-Path $runBackup) -and -not $DryRun) {
        try {
            $r = Get-Content $runBackup -Raw | ConvertFrom-Json
            Set-ItemProperty -Path $r.Path -Name $r.Name -Value $r.Value -Force -ErrorAction Stop
            $restored++
        } catch {
            $warnings += "Startup revert: $($_.Exception.Message)"
        }
    }
    $wakeBackup = Join-Path $Script:BackupDir "before-wake.json"
    if ((Test-Path $wakeBackup) -and -not $DryRun) {
        try {
            foreach ($dev in @(Get-Content $wakeBackup -Raw | ConvertFrom-Json)) {
                if (-not [string]::IsNullOrWhiteSpace($dev)) {
                    $wRes = Invoke-PowerCfgSafe @('/deviceenablewake', "$dev")
                    if ($wRes.ExitCode -eq 0) { $restored++ }
                }
            }
        } catch {
            $warnings += "Wake revert: $($_.Exception.Message)"
        }
    }

    Invoke-Progress $ProgressCallback 75 "Restoring UI, browser & desktop defaults..."
    foreach ($pol in $Script:HklmPolicies) {
        if (-not $DryRun) {
            $rv = Get-RegistryPropertyValue -Path $pol.Path -Name $pol.Name
            if ($rv.Exists) {
                Remove-ItemProperty -Path $pol.Path -Name $pol.Name -ErrorAction SilentlyContinue
                $restored++
            }
        }
    }
    if (-not $DryRun) {
        foreach ($pk in @("HKLM:\SOFTWARE\Policies\Google\Chrome", "HKLM:\SOFTWARE\Policies\Google", "HKLM:\SOFTWARE\Policies\Microsoft\Edge")) {
            if (Test-Path $pk) {
                try {
                    $item = Get-Item $pk -ErrorAction Stop
                    if ($item.Property.Count -eq 0 -and $item.SubKeyCount -eq 0) {
                        Remove-Item -Path $pk -ErrorAction SilentlyContinue
                    }
                } catch { }
            }
        }
    }
    $hkcuPath = Join-Path $Script:BackupDir "hkcu-backup.json"
    if (-not (Test-Path $hkcuPath)) {
        $warnings += "Backup file missing (skipped HKCU restore): hkcu-backup.json"
    } elseif (-not $DryRun) {
        foreach ($it in @(Get-Content $hkcuPath -Raw | ConvertFrom-Json)) {
            try {
                if ($it.Name -eq "(default)") {
                    if (-not $it.Exists) {
                        Remove-Item -Path "HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}" -Recurse -Force -ErrorAction SilentlyContinue
                    } else {
                        if (-not (Test-Path $it.Path)) { New-Item -Path $it.Path -Force | Out-Null }
                        Set-ItemProperty -Path $it.Path -Name "(default)" -Value $it.Value -Force -ErrorAction Stop
                    }
                } elseif ($it.Exists) {
                    if (-not (Test-Path $it.Path)) { New-Item -Path $it.Path -Force | Out-Null }
                    if ($it.Value -is [int] -or $it.Value -is [long] -or $it.Value -is [uint32]) {
                        $dw = ConvertTo-RegDWord $it.Value
                        Set-ItemProperty -Path $it.Path -Name $it.Name -Value $dw -Type DWord -Force -ErrorAction Stop
                    } else {
                        Set-ItemProperty -Path $it.Path -Name $it.Name -Value ([string]$it.Value) -Type String -Force -ErrorAction Stop
                    }
                } else {
                    Remove-ItemProperty -Path $it.Path -Name $it.Name -ErrorAction SilentlyContinue
                }
                $restored++
            } catch {
                $warnings += "HKCU $($it.Name): $($_.Exception.Message)"
                Write-ThinkBookLog "WARN" "HKCU revert $($it.Name) failed: $($_.Exception.Message)"
            }
        }
    }

    Invoke-Progress $ProgressCallback 90 "Restoring ThinkPad WMI BIOS defaults if backed up..."
    $biosBackup = Join-Path $Script:BackupDir "before-bios.json"
    if ((Test-Path $biosBackup) -and -not $DryRun) {
        try {
            $setter = Get-CimInstance -Namespace root\wmi -ClassName Lenovo_SetBiosSetting -ErrorAction Stop
            $saver  = Get-CimInstance -Namespace root\wmi -ClassName Lenovo_SaveBiosSettings -ErrorAction Stop
            foreach ($b in @(Get-Content $biosBackup -Raw | ConvertFrom-Json)) {
                Invoke-CimMethod -InputObject $setter -MethodName SetBiosSetting -Arguments @{ parameter = "$($b.BiosKey),$($b.Actual)" } -ErrorAction Stop | Out-Null
                $restored++
            }
            Invoke-CimMethod -InputObject $saver -MethodName SaveBiosSettings -Arguments @{ parameter = "" } -ErrorAction Stop | Out-Null
        } catch {
            $warnings += "BIOS revert: $($_.Exception.Message)"
        }
    }

    Write-ThinkBookLog "INFO" ("Revert finished (Restored={0}, Warnings={1})" -f $restored, $warnings.Count)
    Invoke-Progress $ProgressCallback 100 "Reverted to original backed-up settings."
    return [PSCustomObject]@{
        Restored = $restored
        Warnings = $warnings
        LogPath  = (Join-Path $Script:ReportDir "thinkbookutil.log")
    }
}
