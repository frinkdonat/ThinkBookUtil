#requires -Version 5.1
<#
.SYNOPSIS
    Core telemetry, hardware guard, audit, Omakase apply, and rollback engine for ThinkBookUtil.
#>

$Script:CpuCounter          = $null
$Script:CachedBatteryStatic = $null

function Test-IsAdministrator {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    return (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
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
        $line = "[{0}] [{1}] {2}" -f (Get-Date).ToString("yyyy-MM-dd HH:mm:ss"), $Level, $Message
        Add-Content -Path (Join-Path $Script:ReportDir "thinkbookutil.log") -Value $line -Encoding ASCII -ErrorAction SilentlyContinue
    } catch { }
}

function ConvertTo-RegDWord {
    param([Parameter(Mandatory)][object]$Value)
    $i64 = [int64]$Value
    if ($i64 -lt 0) { return [int32]$i64 }
    return [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]$i64), 0)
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

function Read-JsonFile {
    param([string]$Path)
    if (-not (Test-Path $Path)) { return $null }
    try {
        $raw = Get-Content -Path $Path -Raw -Encoding UTF8 -ErrorAction Stop
        if ([string]::IsNullOrWhiteSpace($raw)) { return $null }
        return ($raw | ConvertFrom-Json)
    } catch { return $null }
}

function Write-JsonFile {
    param([string]$Path, $Data, [int]$Depth = 3)
    $dir = Split-Path -Parent $Path
    if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    $json = ConvertTo-Json -InputObject $Data -Depth $Depth
    [System.IO.File]::WriteAllText($Path, ($json -replace "`r`n", "`n"), [System.Text.UTF8Encoding]::new($false))
}

function New-AuditItem {
    param(
        [string]$Tab, [string]$Group, [string]$Title, [string]$Friendly,
        [string]$Tech, [string]$Expected, [string]$Actual, [string]$Status,
        [string]$BiosKey = $null, [bool]$AuditOnly = $false
    )
    return [PSCustomObject]@{
        Tab = $Tab; Group = $Group; Title = $Title; FriendlySummary = $Friendly
        TechnicalDetail = $Tech; Expected = $Expected; Actual = $Actual; Status = $Status
        BiosKey = $BiosKey; AuditOnly = $AuditOnly
    }
}

function Test-HkcuOptimal {
    param([hashtable]$Tweak, [hashtable]$RegVal)
    if (-not $RegVal.Exists) { return $false }
    if ($Tweak.Name -in @("TapsEnabled", "TwoFingerTapEnabled")) {
        return ([string]$RegVal.Value -in @("1", "4294967295", "-1"))
    }
    return ("$($RegVal.Value)" -eq "$($Tweak.Val)")
}

function Get-WakeArmedDevices {
    $res = Invoke-PowerCfgSafe @('/devicequery', 'wake_armed')
    if ($res.ExitCode -ne 0) { return @() }
    return @($res.Lines | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -ne 'NONE' })
}

function Get-HardwareGuard {
    $bios = Get-ItemProperty "HKLM:\HARDWARE\DESCRIPTION\System\BIOS" -ErrorAction SilentlyContinue
    $cpu  = Get-ItemProperty "HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0" -ErrorAction SilentlyContinue
    $mfg  = if ($bios) { ([string]$bios.SystemManufacturer).Trim() } else { "" }
    $fam  = if ($bios) { ([string]$bios.SystemFamily).Trim() } else { "" }
    $prod = if ($bios) { ([string]$bios.SystemProductName).Trim() } else { "" }
    $cpuN = if ($cpu)  { ([string]$cpu.ProcessorNameString).Trim() } else { "" }

    $isTP  = ($mfg -match 'LENOVO') -and ($fam -match 'ThinkPad')
    $isAmd = ($cpuN -match 'AMD')
    return [PSCustomObject]@{
        Manufacturer = $mfg; Family = $fam; Product = $prod; Cpu = $cpuN
        IsLenovoThinkPad = $isTP; IsAmdCpu = $isAmd
        IsTargetModel    = ($isTP -and ($fam -match 'T14s Gen 1') -and $isAmd)
        Summary          = ("{0} {1} ({2}) | {3}" -f $mfg, $fam, $prod, $cpuN)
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
                $cp = "HKLM:\SYSTEM\CurrentControlSet\Control\Network\{4D36E972-E325-11CE-BFC1-08002BE10318}\$($wp.NetCfgInstanceId)\Connection"
                $cn = (Get-ItemProperty $cp -Name Name -ErrorAction SilentlyContinue).Name
                if (-not [string]::IsNullOrWhiteSpace($cn)) { return [string]$cn }
            }
        }
    } catch { }
    try {
        $cands = @(Get-NetAdapter -ErrorAction Stop | Where-Object {
            ($_.InterfaceDescription -match 'Wi-Fi|Wireless|AX200|AX210|WLAN' -or $_.Name -match 'Wi-Fi|WLAN') -and $_.InterfaceDescription -notmatch 'Virtual|Direct|Bluetooth'
        })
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
            if ($wp.PSObject.Properties.Name -contains $w.Keyword) { $map[$w.Keyword] = [string]$wp.($w.Keyword) }
        } else {
            $prop = Get-NetAdapterAdvancedProperty -Name $AdapterName -RegistryKeyword $w.Keyword -ErrorAction SilentlyContinue
            if ($prop) { $map[$w.Keyword] = ($prop.RegistryValue -join ',') }
        }
    }
    return $map
}

function Set-WifiAdapterProperty {
    param([string]$AdapterName, $WifiRegKey, [string]$Keyword, [string]$Value)
    try {
        Set-NetAdapterAdvancedProperty -Name $AdapterName -RegistryKeyword $Keyword -RegistryValue $Value -ErrorAction Stop | Out-Null
    } catch {
        if ($WifiRegKey -and (Test-Path $WifiRegKey.PSPath)) {
            Set-ItemProperty -Path $WifiRegKey.PSPath -Name $Keyword -Value $Value -Force -ErrorAction Stop
        } else {
            throw
        }
    }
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
                $fp = if ($t.Path -eq '\') { '\' } else { $t.Path.TrimEnd('\') }
                $tk = $ss.GetFolder($fp).GetTask($t.Name)
                $map["$($t.Path)$($t.Name)"] = switch ([int]$tk.State) { 1 {"Disabled"} 2 {"Queued"} 3 {"Ready"} 4 {"Running"} default {"Unknown"} }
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

function Set-ScheduledTaskEnabled {
    param([string]$Path, [string]$Name, [bool]$Enabled)
    try {
        $ss = New-Object -ComObject Schedule.Service
        $ss.Connect()
        $fp = if ($Path -eq '\') { '\' } else { $Path.TrimEnd('\') }
        $tk = $ss.GetFolder($fp).GetTask($Name)
        $tk.Enabled = $Enabled
        return
    } catch { }
    if ($Enabled) {
        Enable-ScheduledTask -TaskPath $Path -TaskName $Name -ErrorAction Stop | Out-Null
    } else {
        Disable-ScheduledTask -TaskPath $Path -TaskName $Name -ErrorAction Stop | Out-Null
    }
}

function Test-SelfHealingService {
    param([string]$Name)
    foreach ($pat in $Script:SelfHealingServices) { if ($Name -like $pat) { return $true } }
    return $false
}

function Get-ServiceStartType {
    param([string]$Name)
    return (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$Name" -Name Start -ErrorAction SilentlyContinue).Start
}

function Test-ServiceOptimal {
    param([Parameter(Mandatory)]$Service, $StartVal = $null)
    if ($null -eq $StartVal) { $StartVal = Get-ServiceStartType $Service.Name }
    if (Test-SelfHealingService $Service.Name) { return (($StartVal -in @(3, 4)) -or $Service.Status -ne 'Running') }
    return ($StartVal -in @(3, 4))
}

function Get-PowerSchemeDcMap {
    param([string]$SchemeGuid)
    $map = @{}
    $res = Invoke-PowerCfgSafe @('/qh', $SchemeGuid)
    if ($res.ExitCode -ne 0) { return $map }
    $cur = $null
    foreach ($line in $res.Lines) {
        if ($line -match 'Power Setting GUID:\s*([0-9a-fA-F-]{36})') { $cur = $Matches[1].ToLowerInvariant() }
        elseif ($cur -and $line -match 'Current DC Power Setting Index:\s*0x([0-9a-fA-F]+)') { $map[$cur] = [Convert]::ToInt64($Matches[1], 16) }
    }
    return $map
}

function Get-SleepStats {
    $out = [ordered]@{ DripsPct = $null; DrainPct = $null; Minutes = $null; HealthPct = $null }
    try {
        $evts = Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 507; StartTime = (Get-Date).AddDays(-3) } -ErrorAction SilentlyContinue | Select-Object -First 10
        foreach ($ev in $evts) {
            $xml = [xml]$ev.ToXml()
            $d = @{}
            foreach ($x in $xml.Event.EventData.Data) { $d[$x.Name] = $x.'#text' }
            if ($d['SleepEntered'] -eq 'true' -and [double]$d['SleepDurationInUs'] -gt 60000000) {
                $durUs = [double]$d['SleepDurationInUs']
                $out.DripsPct = [math]::Round(100.0 * [double]$d['SleepHwDripsResidencyInUs'] / $durUs, 1)
                $out.Minutes  = [math]::Round($durUs / 60000000.0, 0)
                $startCap = [double]$d['SleepEnergyCapacityAtStart']; $endCap = [double]$d['SleepEnergyCapacityAtEnd']; $fullCap = [double]$d['SleepFullEnergyCapacityAtEnd']
                if ($fullCap -gt 0 -and $startCap -ge $endCap) { $out.DrainPct = [math]::Round(100.0 * ($startCap - $endCap) / $fullCap, 1) }
                if ([int]$d['FullChargeCapacityRatio'] -gt 0) { $out.HealthPct = [int]$d['FullChargeCapacityRatio'] }
                break
            }
        }
    } catch { }
    return [PSCustomObject]$out
}

function Initialize-CpuCounter {
    if ($Script:CpuCounter) { return }
    try {
        $pc = New-Object System.Diagnostics.PerformanceCounter('Processor', '% Processor Time', '_Total')
        $null = $pc.NextValue()
        $Script:CpuCounter = $pc
    } catch { $Script:CpuCounter = $null }
}

function Get-CpuLoadPct {
    if ($Script:CpuCounter) {
        try { return [int][math]::Min(100, [math]::Max(0, [math]::Round($Script:CpuCounter.NextValue(), 0))) } catch { }
    }
    try {
        $cpu = (Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Measure-Object -Property LoadPercentage -Average).Average
        if ($null -ne $cpu) { return [int][math]::Round($cpu, 0) }
    } catch { }
    return 0
}

function Clear-TelemetryResources {
    if ($Script:CpuCounter) {
        try { $Script:CpuCounter.Dispose() } catch { }
        $Script:CpuCounter = $null
    }
}

function Get-LiveTelemetry {
    param([switch]$SkipSleep, [switch]$SkipTopProcess)
    $res = [ordered]@{
        PowerOnline = $null; DischargeWatts = 0.0; RemainingWh = 0.0; FullWh = 0.0; EstHours = 0.0
        BatteryHealthPct = $null; BrightnessPct = $null; CpuLoadPct = 0; TopProcess = "n/a"
        LastSleepDripsPct = $null; LastSleepDrainPct = $null; LastSleepMinutes = $null
    }

    try {
        $bat = Get-CimInstance -Namespace root\wmi -ClassName BatteryStatus -ErrorAction Stop | Select-Object -First 1
        if ($bat) {
            $res.PowerOnline    = [bool]$bat.PowerOnline
            $res.DischargeWatts = [math]::Round([double]$bat.DischargeRate / 1000.0, 2)
            $res.RemainingWh    = [math]::Round([double]$bat.RemainingCapacity / 1000.0, 2)
        }
        if ($null -eq $Script:CachedBatteryStatic) {
            $fullWh = 0.0; $hpct = $null
            $bf = Get-CimInstance -Namespace root\wmi -ClassName BatteryFullChargedCapacity -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($bf -and $bf.FullChargedCapacity -gt 0) { $fullWh = [math]::Round([double]$bf.FullChargedCapacity / 1000.0, 2) }
            $bs = Get-CimInstance -Namespace root\wmi -ClassName BatteryStaticData -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($bs -and $bs.DesignedCapacity -gt 0 -and $fullWh -gt 0) { $hpct = [math]::Round(100.0 * $fullWh / ($bs.DesignedCapacity / 1000.0), 0) }
            $Script:CachedBatteryStatic = @{ FullWh = $fullWh; HealthPct = $hpct }
        }
        $res.FullWh = $Script:CachedBatteryStatic.FullWh
        $res.BatteryHealthPct = $Script:CachedBatteryStatic.HealthPct
        if (-not $res.PowerOnline -and $res.DischargeWatts -gt 0.1 -and $res.RemainingWh -gt 0) {
            $res.EstHours = [math]::Round($res.RemainingWh / $res.DischargeWatts, 1)
        }
    } catch { }

    try {
        $br = Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorBrightness -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($br) { $res.BrightnessPct = [int]$br.CurrentBrightness }
    } catch { }

    $res.CpuLoadPct = Get-CpuLoadPct

    if (-not $SkipTopProcess) {
        try {
            $top = Get-Process -ErrorAction SilentlyContinue |
                Where-Object { $_.ProcessName -notin @("Idle", "System", "powershell", "pwsh") } |
                Sort-Object CPU -Descending | Select-Object -First 1
            if ($top) { $res.TopProcess = $top.ProcessName }
        } catch { }
    }

    if (-not $SkipSleep) {
        $s = Get-SleepStats
        $res.LastSleepDripsPct = $s.DripsPct; $res.LastSleepDrainPct = $s.DrainPct; $res.LastSleepMinutes = $s.Minutes
        if ($null -eq $res.BatteryHealthPct -and $null -ne $s.HealthPct) { $res.BatteryHealthPct = $s.HealthPct }
    }
    return [PSCustomObject]$res
}

function Get-RegistryPropertyValue {
    param([string]$Path, [string]$Name)
    if (-not (Test-Path $Path)) { return @{ Exists = $false; Value = $null } }
    if ($Name -eq "(default)") {
        $k = Get-Item -Path $Path -ErrorAction SilentlyContinue
        $v = if ($k) { $k.GetValue("", $null) } else { $null }
        return @{ Exists = ($null -ne $v); Value = $(if ($null -ne $v) { [string]$v } else { $null }) }
    }
    $obj = Get-ItemProperty -Path $Path -ErrorAction SilentlyContinue
    if ($obj -and ($obj.PSObject.Properties.Name -contains $Name)) { return @{ Exists = $true; Value = $obj.$Name } }
    return @{ Exists = $false; Value = $null }
}

function Get-LenovoBiosAudit {
    param([pscustomobject]$Hardware)
    $items = @()
    if ($Hardware -and -not $Hardware.IsLenovoThinkPad) {
        $items += New-AuditItem -Tab "ThinkPad & Polish" -Group "ThinkPad BIOS Power" -Title "ThinkPad WMI BIOS Interface" `
            -Friendly "Skipped on non-ThinkPad hardware ($($Hardware.Manufacturer) $($Hardware.Family))" `
            -Tech "root\wmi:Lenovo_BiosSetting" -Expected "ThinkPad only" -Actual $Hardware.Summary -Status "Info" -AuditOnly $true
        return $items
    }
    try {
        $parsed = @{}
        foreach ($row in (Get-CimInstance -Namespace root\wmi -ClassName Lenovo_BiosSetting -ErrorAction Stop)) {
            if ([string]$row.CurrentSetting -match '^([^,]+),(.+)$') { $parsed[$Matches[1].Trim()] = ($Matches[2] -split ';')[0].Trim() }
        }
        foreach ($spec in $Script:BiosSpecs) {
            if (-not $parsed.ContainsKey($spec.Key)) { continue }
            $actual = $parsed[$spec.Key]
            $isOk   = if ($spec.AuditOnly) { $actual -match '^Windows' } else { $actual -match '^Disable' }
            $status = if ($spec.AuditOnly -and -not $isOk) { "Info" } elseif ($isOk) { "Optimal" } else { "Drifted" }
            $items += New-AuditItem -Tab "ThinkPad & Polish" -Group "ThinkPad BIOS Power" -Title $spec.Title -Friendly $spec.Friendly `
                -Tech "Lenovo_BiosSetting::$($spec.Key)" -Expected $spec.Target -Actual $actual -Status $status -BiosKey $spec.Key -AuditOnly $spec.AuditOnly
        }
    } catch {
        $items += New-AuditItem -Tab "ThinkPad & Polish" -Group "ThinkPad BIOS Power" -Title "ThinkPad WMI BIOS Interface" `
            -Friendly "Run ThinkBookUtil as Administrator to read/audit ThinkPad BIOS power flags" `
            -Tech "root\wmi:Lenovo_BiosSetting" -Expected "Accessible (Admin)" -Actual "Requires Admin" -Status "Info" -AuditOnly $true
    }
    return $items
}

function Set-LenovoBiosValues {
    param([array]$Changes)
    $applied = 0; $warnings = @()
    $setter = Get-CimInstance -Namespace root\wmi -ClassName Lenovo_SetBiosSetting -ErrorAction Stop | Select-Object -First 1
    $saver  = Get-CimInstance -Namespace root\wmi -ClassName Lenovo_SaveBiosSettings -ErrorAction Stop | Select-Object -First 1
    foreach ($c in $Changes) {
        $r = Invoke-CimMethod -InputObject $setter -MethodName SetBiosSetting -Arguments @{ parameter = "$($c.Key),$($c.Value)" } -ErrorAction Stop
        if ($r.return -eq "Success") {
            $applied++
            Write-ThinkBookLog "APPLY" "BIOS $($c.Key) -> $($c.Value)"
        } else {
            $warnings += "BIOS $($c.Key): $($r.return)"
            Write-ThinkBookLog "WARN" "BIOS $($c.Key) returned: $($r.return)"
        }
    }
    if ($applied -gt 0) {
        $sr = Invoke-CimMethod -InputObject $saver -MethodName SaveBiosSettings -Arguments @{ parameter = "" } -ErrorAction Stop
        if ($sr.return -and $sr.return -ne "Success") { $warnings += "SaveBiosSettings: $($sr.return)" }
    }
    return [PSCustomObject]@{ Applied = $applied; Warnings = $warnings }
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

    foreach ($p in $Script:PowerSettingsCatalog) {
        if (-not $hw.IsAmdCpu -and $p.Key -in @("AMD_POWER_SLIDER", "MIN_AMD_SLIDER")) { continue }
        if ($p.Scheme -eq "OverlayMin" -and $minMap.Count -eq 0) { continue }
        $map = if ($p.Scheme -eq "OverlayMin") { $minMap } else { $balMap }
        $g = $p.Guid.ToLowerInvariant()
        $actual = if ($map.ContainsKey($g)) { $map[$g] } else { $null }
        $u = if ($p.Unit) { " $($p.Unit)" } else { "" }
        $st = if ($null -ne $actual -and $actual -eq $p.Target) { "Optimal" } else { "Drifted" }
        $items += New-AuditItem -Tab $p.Tab -Group $p.Group -Title $p.Title -Friendly $p.Friendly `
            -Tech "$($p.Scheme) / $($p.Key) ($g)" -Expected "$($p.Target)$u" -Actual $(if ($null -ne $actual) { "$actual$u" } else { "Unknown" }) -Status $st
    }

    foreach ($w in $Script:WifiAdvancedTargets) {
        if (-not $wifiMap.ContainsKey($w.Keyword)) { continue }
        $act = $wifiMap[$w.Keyword]
        $items += New-AuditItem -Tab "Sleep & Radio" -Group "Wi-Fi Radio Power Save ($wifiName)" -Title $w.Title -Friendly $w.Friendly `
            -Tech "$wifiName::$($w.Keyword)" -Expected $w.Target -Actual $act -Status $(if ($act -eq $w.Target) { "Optimal" } else { "Drifted" })
    }

    $wakeDevs = @(Get-WakeArmedDevices)
    $wakeOk = ($wakeDevs.Count -eq 0)
    $items += New-AuditItem -Tab "Sleep & Radio" -Group "Wake Hygiene" -Title "Zero Wake-Armed Peripherals" `
        -Friendly "Ensures no USB/network device can silently wake the laptop in your bag" `
        -Tech "powercfg /devicequery wake_armed" -Expected "NONE" -Actual $(if ($wakeOk) { "NONE" } else { $wakeDevs -join '; ' }) -Status $(if ($wakeOk) { "Optimal" } else { "Drifted" })

    foreach ($ts in $Script:TargetServices) {
        $found = @(Get-Service -Name $ts.Pattern -ErrorAction SilentlyContinue | Where-Object { $Script:ProtectedLenovoServices -notcontains $_.Name })
        if ($found.Count -eq 0) { continue }
        $allOk = $true; $states = @()
        foreach ($svc in $found) {
            $sv = Get-ServiceStartType $svc.Name
            if (-not (Test-ServiceOptimal $svc $sv)) { $allOk = $false }
            $states += "$($svc.Name):Start=$sv/$($svc.Status)"
        }
        $exp = if (Test-SelfHealingService $ts.Pattern) { "Not running (self-managing updater)" } else { "Manual/Disabled (Start=3 or 4)" }
        $items += New-AuditItem -Tab "Debloat & Privacy" -Group "Background Services" -Title $ts.Title -Friendly $ts.Friendly `
            -Tech "Service($($ts.Pattern))" -Expected $exp -Actual ($states -join "; ") -Status $(if ($allOk) { "Optimal" } else { "Drifted" })
    }

    foreach ($t in $Script:TelemetryTasks) {
        $tk = "$($t.Path)$($t.Name)"
        if (-not $taskMap.ContainsKey($tk)) { continue }
        $tState = $taskMap[$tk]
        $items += New-AuditItem -Tab "Debloat & Privacy" -Group "Telemetry Tasks" -Title $t.Title -Friendly $t.Friendly `
            -Tech $tk -Expected "Disabled" -Actual $tState -Status $(if ($tState -eq 'Disabled') { "Optimal" } else { "Drifted" })
    }

    $logi = Get-RegistryPropertyValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" -Name "Logitech Download Assistant"
    $items += New-AuditItem -Tab "Debloat & Privacy" -Group "Startup Bloat" -Title "Logitech Download Assistant Removed" `
        -Friendly "Prevents background Logitech fetcher DLL from spawning at login" -Tech "HKLM\...\Run\Logitech Download Assistant" `
        -Expected "Absent" -Actual $(if ($logi.Exists) { "Present" } else { "Absent" }) -Status $(if (-not $logi.Exists) { "Optimal" } else { "Drifted" })

    foreach ($pol in $Script:HklmPolicies) {
        $rv = Get-RegistryPropertyValue -Path $pol.Path -Name $pol.Name
        $ok = ($rv.Exists -and "$($rv.Value)" -eq "$($pol.Val)")
        $items += New-AuditItem -Tab $pol.Tab -Group $pol.Group -Title $pol.Title -Friendly $pol.Friendly `
            -Tech "$($pol.Path)\$($pol.Name)" -Expected "$($pol.Val)" -Actual $(if ($rv.Exists) { "$($rv.Value)" } else { "Unset" }) -Status $(if ($ok) { "Optimal" } else { "Drifted" })
    }

    foreach ($tk in $Script:HkcuTweaks) {
        $rv = Get-RegistryPropertyValue -Path $tk.Path -Name $tk.Name
        $ok = Test-HkcuOptimal $tk $rv
        $dispExp = if ($tk.Val -is [string] -and $tk.Val -eq "") { '"" (Enabled)' } else { "$($tk.Val)" }
        $dispAct = if (-not $rv.Exists) { "Unset" } elseif ($rv.Value -is [string] -and $rv.Value -eq "") { '"" (Enabled)' } else { "$($rv.Value)" }
        $items += New-AuditItem -Tab "ThinkPad & Polish" -Group $tk.Group -Title $tk.Title -Friendly $tk.Friendly `
            -Tech "$($tk.Path)\$($tk.Name)" -Expected $dispExp -Actual $dispAct -Status $(if ($ok) { "Optimal" } else { "Drifted" })
    }

    $items += Get-LenovoBiosAudit -Hardware $hw
    $checked = @($items | Where-Object { $_.Status -ne "Info" })
    $optimal = @($checked | Where-Object { $_.Status -eq "Optimal" }).Count
    $total   = $checked.Count
    return [PSCustomObject]@{
        Items = $items; OptimalCount = $optimal; DriftedCount = ($total - $optimal)
        TotalChecked = $total; ScorePct = $(if ($total -gt 0) { [int][math]::Round(100.0 * $optimal / $total, 0) } else { 100 }); Hardware = $hw
    }
}

function Save-MergedArrayBackup {
    param([string]$FileName, [scriptblock]$KeySelector, [array]$Items)
    $path = Join-Path $Script:BackupDir $FileName
    $snap = @(); $seen = @{}
    $existing = Read-JsonFile $path
    if ($existing) {
        foreach ($x in @($existing)) {
            if ($null -eq $x) { continue }
            $k = & $KeySelector $x
            if ($k) { $snap += $x; $seen[$k] = $true }
        }
    }
    foreach ($it in $Items) {
        if ($null -eq $it) { continue }
        $k = & $KeySelector $it
        if ($k -and -not $seen.ContainsKey($k)) { $snap += $it; $seen[$k] = $true }
    }
    Write-JsonFile -Path $path -Data @($snap)
}

function Save-MergedBackups {
    param([switch]$DryRun)
    if ($DryRun) { return }
    New-Item -ItemType Directory -Force -Path $Script:BackupDir, $Script:ReportDir | Out-Null

    $powBackup = Join-Path $Script:BackupDir "pre-thinkbookutil-snapshot.pow"
    if (-not (Test-Path $powBackup)) { [void](Invoke-PowerCfgSafe @('/export', $powBackup, $Script:BalancedScheme)) }

    $svcItems = @()
    foreach ($ts in $Script:TargetServices) {
        foreach ($svc in @(Get-Service -Name $ts.Pattern -ErrorAction SilentlyContinue)) {
            if ($Script:ProtectedLenovoServices -notcontains $svc.Name) {
                $svcItems += [PSCustomObject]@{ Name = $svc.Name; Status = $svc.Status.ToString(); Start = (Get-ServiceStartType $svc.Name) }
            }
        }
    }
    Save-MergedArrayBackup "before-services.json" { param($x) $x.Name } $svcItems

    $taskStateMap = Get-ScheduledTaskStateMap
    $taskItems = @($Script:TelemetryTasks | ForEach-Object {
        $k = "$($_.Path)$($_.Name)"
        if ($taskStateMap.ContainsKey($k)) { [PSCustomObject]@{ Path = $_.Path; Name = $_.Name; State = $taskStateMap[$k] } }
    })
    Save-MergedArrayBackup "before-tasks.json" { param($x) if ($x.Name) { "$($x.Path)$($x.Name)" } } $taskItems

    $wifiKey  = Get-ActiveWifiRegKey
    $wifiName = Get-ActiveWifiAdapterName -WifiRegKey $wifiKey
    $wifiMap  = Get-WifiAdvancedValueMap -AdapterName $wifiName -WifiRegKey $wifiKey
    $wifiPath = Join-Path $Script:BackupDir "before-wifi.json"
    $wVals = [ordered]@{}
    $lw = Read-JsonFile $wifiPath
    if ($lw -and $lw.Values) { foreach ($p in $lw.Values.PSObject.Properties) { $wVals[$p.Name] = $p.Value } }
    foreach ($w in $Script:WifiAdvancedTargets) { if (-not $wVals.Contains($w.Keyword) -and $wifiMap.ContainsKey($w.Keyword)) { $wVals[$w.Keyword] = $wifiMap[$w.Keyword] } }
    Write-JsonFile -Path $wifiPath -Data ([ordered]@{ AdapterName = $wifiName; KeyPath = $(if ($wifiKey) { $wifiKey.PSPath } else { "" }); Values = $wVals })

    $hkcuItems = @($Script:HkcuTweaks | ForEach-Object {
        $rv = Get-RegistryPropertyValue -Path $_.Path -Name $_.Name
        [PSCustomObject]@{ Path = $_.Path; Name = $_.Name; Exists = $rv.Exists; Value = $rv.Value }
    })
    Save-MergedArrayBackup "hkcu-backup.json" { param($x) if ($x.Path -and $x.Name) { "$($x.Path)|$($x.Name)" } } $hkcuItems

    $runBackup = Join-Path $Script:BackupDir "before-hklm-run.json"
    $logi = Get-RegistryPropertyValue -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run" -Name "Logitech Download Assistant"
    if ($logi.Exists -and -not (Test-Path $runBackup)) {
        Write-JsonFile -Path $runBackup -Data ([PSCustomObject]@{ Path = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run"; Name = "Logitech Download Assistant"; Value = $logi.Value })
    }

    $wakeBackup = Join-Path $Script:BackupDir "before-wake.json"
    if (-not (Test-Path $wakeBackup)) {
        $wakeDevs = @(Get-WakeArmedDevices)
        if ($wakeDevs.Count -gt 0) { Write-JsonFile -Path $wakeBackup -Data @($wakeDevs) -Depth 2 }
    }
}

function Invoke-OmakaseApply {
    param([switch]$DryRun, [switch]$IncludeBiosChanges, [switch]$AllowUnsupportedHardware, [scriptblock]$ProgressCallback)
    if (-not $DryRun -and -not (Test-IsAdministrator)) { throw "Administrator privileges are required to apply all Omakase tweaks." }
    $hw = Get-HardwareGuard
    if (-not $DryRun -and -not $hw.IsTargetModel -and -not $AllowUnsupportedHardware) {
        throw "Unsupported hardware ($($hw.Summary)). ThinkBookUtil is tuned for the ThinkPad T14s Gen 1 AMD. Re-run with explicit confirmation to override."
    }

    $applied = 0; $skipped = 0; $warnings = @()
    Write-ThinkBookLog "INFO" ("Starting Omakase Apply (DryRun={0}, IncludeBios={1}) on {2}" -f $DryRun, $IncludeBiosChanges, $hw.Summary)
    Invoke-Progress $ProgressCallback 5 "Saving safety backups & creating restore point..."
    Save-MergedBackups -DryRun:$DryRun

    $rpMarker = Join-Path $Script:BackupDir "restore-point-created.flag"
    if (-not $DryRun -and -not (Test-Path $rpMarker)) {
        try {
            Checkpoint-Computer -Description "ThinkBookUtil Pre-Omakase" -RestorePointType "MODIFY_SETTINGS" -ErrorAction Stop
            "Created $(Get-Date -Format o)" | Out-File -FilePath $rpMarker -Encoding ASCII -ErrorAction SilentlyContinue
            Write-ThinkBookLog "INFO" "Created System Restore Point: ThinkBookUtil Pre-Omakase"
        } catch { Write-ThinkBookLog "INFO" "System Restore Point skipped: $($_.Exception.Message)" }
    }

    Invoke-Progress $ProgressCallback 20 "Applying MacBook power, sleep & coalescing curve..."
    $balMap = Get-PowerSchemeDcMap -SchemeGuid $Script:BalancedScheme
    $minMap = Get-PowerSchemeDcMap -SchemeGuid $Script:OverlayMinScheme
    $changedPower = $false
    foreach ($p in $Script:PowerSettingsCatalog) {
        if ((-not $hw.IsAmdCpu -and $p.Key -in @("AMD_POWER_SLIDER", "MIN_AMD_SLIDER")) -or ($p.Scheme -eq "OverlayMin" -and $minMap.Count -eq 0)) { $skipped++; continue }
        $map = if ($p.Scheme -eq "OverlayMin") { $minMap } else { $balMap }
        $scheme = if ($p.Scheme -eq "OverlayMin") { $Script:OverlayMinScheme } else { $Script:BalancedScheme }
        $g = $p.Guid.ToLowerInvariant()
        if ($map.ContainsKey($g) -and $map[$g] -eq $p.Target) { $skipped++; continue }
        if ($DryRun) { $applied++; continue }
        $pRes = Invoke-PowerCfgSafe @('/setdcvalueindex', $scheme, $p.Sub, $p.Guid, "$($p.Target)")
        if ($pRes.ExitCode -eq 0) { $applied++; $changedPower = $true; Write-ThinkBookLog "APPLY" "Power $($p.Scheme)::$($p.Key) -> $($p.Target)" }
        else { $msg = ($pRes.Lines -join ' ').Trim(); $warnings += "Power $($p.Key): $msg"; Write-ThinkBookLog "WARN" "Power $($p.Key) failed: $msg" }
    }
    if (-not $DryRun -and $changedPower) { [void](Invoke-PowerCfgSafe @('/setactive', $Script:BalancedScheme)) }

    Invoke-Progress $ProgressCallback 40 "Setting bloat & telemetry services to on-demand..."
    foreach ($ts in $Script:TargetServices) {
        foreach ($svc in @(Get-Service -Name $ts.Pattern -ErrorAction SilentlyContinue)) {
            if ($Script:ProtectedLenovoServices -contains $svc.Name) { $warnings += "Protected service skipped: $($svc.Name)"; continue }
            if (Test-ServiceOptimal $svc) { $skipped++; continue }
            if ($DryRun) { $applied++; continue }
            try {
                if ($svc.Status -eq 'Running') { Stop-Service -Name $svc.Name -Force -ErrorAction Stop }
                Set-Service -Name $svc.Name -StartupType Manual -ErrorAction Stop
                $applied++; Write-ThinkBookLog "APPLY" "Service $($svc.Name) -> Manual & Stopped"
            } catch { $warnings += "Service $($svc.Name): $($_.Exception.Message)"; Write-ThinkBookLog "WARN" "Service $($svc.Name) failed: $($_.Exception.Message)" }
        }
    }

    $logiPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run"
    if ((Get-RegistryPropertyValue $logiPath "Logitech Download Assistant").Exists) {
        if ($DryRun) { $applied++ }
        else {
            try { Remove-ItemProperty -Path $logiPath -Name "Logitech Download Assistant" -ErrorAction Stop; $applied++; Write-ThinkBookLog "APPLY" "Removed Logitech Download Assistant" }
            catch { $warnings += "Startup Logitech Download Assistant: $($_.Exception.Message)" }
        }
    } else { $skipped++ }

    Invoke-Progress $ProgressCallback 55 "Disabling background telemetry scheduled tasks..."
    $taskMap = Get-ScheduledTaskStateMap
    foreach ($t in $Script:TelemetryTasks) {
        $tk = "$($t.Path)$($t.Name)"
        if (-not $taskMap.ContainsKey($tk)) { continue }
        if ($taskMap[$tk] -eq 'Disabled') { $skipped++; continue }
        if ($DryRun) { $applied++; continue }
        try { Set-ScheduledTaskEnabled -Path $t.Path -Name $t.Name -Enabled $false; $applied++; Write-ThinkBookLog "APPLY" "Disabled task $($t.Name)" }
        catch { $warnings += "Task $($t.Name): $($_.Exception.Message)" }
    }

    Invoke-Progress $ProgressCallback 70 "Tuning Wi-Fi radio power save & wake hygiene (idempotent)..."
    $wifiKey = Get-ActiveWifiRegKey; $wifiName = Get-ActiveWifiAdapterName -WifiRegKey $wifiKey
    $wifiMap = Get-WifiAdvancedValueMap -AdapterName $wifiName -WifiRegKey $wifiKey
    foreach ($w in $Script:WifiAdvancedTargets) {
        if (-not $wifiMap.ContainsKey($w.Keyword)) { continue }
        if ($wifiMap[$w.Keyword] -eq $w.Target) { $skipped++; continue }
        if ($DryRun) { $applied++; continue }
        try { Set-WifiAdapterProperty -AdapterName $wifiName -WifiKey $wifiKey -Keyword $w.Keyword -Value $w.Target; $applied++; Write-ThinkBookLog "APPLY" "Wi-Fi $wifiName::$($w.Keyword) -> $($w.Target)" }
        catch { $warnings += "Wi-Fi $($w.Keyword): $($_.Exception.Message)" }
    }

    $wakeDevs = @(Get-WakeArmedDevices | Where-Object { $_ -notmatch 'ACPI|Lid|Power Button|Sleep Button' })
    if ($wakeDevs.Count -eq 0) { $skipped++ }
    else {
        foreach ($dev in $wakeDevs) {
            if ($DryRun) { $applied++; continue }
            $wRes = Invoke-PowerCfgSafe @('/devicedisablewake', $dev)
            if ($wRes.ExitCode -eq 0) { $applied++; Write-ThinkBookLog "APPLY" "Disabled wake-armed device: $dev" }
            else { $msg = ($wRes.Lines -join ' ').Trim(); $warnings += "Wake $dev`: $msg"; Write-ThinkBookLog "WARN" "Disable wake failed ($dev): $msg" }
        }
    }

    Invoke-Progress $ProgressCallback 82 "Applying browser, delivery optimization & desktop polish..."
    foreach ($pol in $Script:HklmPolicies) {
        $rv = Get-RegistryPropertyValue $pol.Path $pol.Name
        if ($rv.Exists -and ("$($rv.Value)" -eq "$($pol.Val)")) { $skipped++; continue }
        if ($DryRun) { $applied++; continue }
        try {
            if (-not (Test-Path $pol.Path)) { New-Item -Path $pol.Path -Force | Out-Null }
            Set-ItemProperty -Path $pol.Path -Name $pol.Name -Value $pol.Val -Type DWord -Force -ErrorAction Stop
            $applied++; Write-ThinkBookLog "APPLY" "Policy $($pol.Path)\$($pol.Name) -> $($pol.Val)"
        } catch { $warnings += "Policy $($pol.Name): $($_.Exception.Message)" }
    }
    foreach ($tk in $Script:HkcuTweaks) {
        $rv = Get-RegistryPropertyValue $tk.Path $tk.Name
        if (Test-HkcuOptimal $tk $rv) { $skipped++; continue }
        if ($DryRun) { $applied++; continue }
        try {
            if (-not (Test-Path $tk.Path)) { New-Item -Path $tk.Path -Force | Out-Null }
            if ($tk.Name -eq "(default)") { Set-ItemProperty -Path $tk.Path -Name "(default)" -Value $tk.Val -Force -ErrorAction Stop }
            else { Set-ItemProperty -Path $tk.Path -Name $tk.Name -Value $tk.Val -Type $(if ($tk.Type -eq "String") { "String" } else { "DWord" }) -Force -ErrorAction Stop }
            $applied++; Write-ThinkBookLog "APPLY" "HKCU $($tk.Path)\$($tk.Name) -> $($tk.Val)"
        } catch { $warnings += "HKCU $($tk.Name): $($_.Exception.Message)" }
    }

    Invoke-Progress $ProgressCallback 92 "Checking ThinkPad WMI BIOS power settings..."
    if ($IncludeBiosChanges -and $hw.IsLenovoThinkPad) {
        $biosAudit = Get-LenovoBiosAudit -Hardware $hw
        $biosChanges = @($biosAudit | Where-Object { -not $_.AuditOnly -and $_.Status -eq "Drifted" -and $_.BiosKey })
        if ($biosChanges.Count -gt 0 -and -not $DryRun) {
            $biosBackupPath = Join-Path $Script:BackupDir "before-bios.json"
            if (-not (Test-Path $biosBackupPath)) {
                Write-JsonFile -Path $biosBackupPath -Data @($biosAudit | Where-Object { -not $_.AuditOnly -and $_.BiosKey } | Select-Object BiosKey, Actual)
            }
            try {
                $bRes = Set-LenovoBiosValues @($biosChanges | ForEach-Object { @{ Key = $_.BiosKey; Value = $_.Expected } })
                $applied += $bRes.Applied; $warnings += $bRes.Warnings
            } catch { $warnings += "BIOS WMI: $($_.Exception.Message)"; Write-ThinkBookLog "WARN" "BIOS WMI error: $($_.Exception.Message)" }
        }
    } else { Write-ThinkBookLog "INFO" "BIOS writes skipped (opt-in not requested or non-ThinkPad)" }

    Invoke-Progress $ProgressCallback 100 "Omakase optimization complete!"
    return [PSCustomObject]@{ Applied = $applied; Skipped = $skipped; Warnings = $warnings; LogPath = (Join-Path $Script:ReportDir "thinkbookutil.log") }
}

function Invoke-OmakaseRevert {
    param([switch]$DryRun, [scriptblock]$ProgressCallback)
    if (-not $DryRun -and -not (Test-IsAdministrator)) { throw "Administrator privileges are required to revert system optimizations." }
    $restored = 0; $warnings = @()
    Write-ThinkBookLog "INFO" "Starting Omakase Revert (DryRun=$DryRun)"

    Invoke-Progress $ProgressCallback 15 "Restoring verified Windows stock power plan values..."
    $hw = Get-HardwareGuard; $minMap = Get-PowerSchemeDcMap -SchemeGuid $Script:OverlayMinScheme
    if (-not $DryRun) {
        foreach ($p in $Script:PowerSettingsCatalog) {
            if ((-not $hw.IsAmdCpu -and $p.Key -in @("AMD_POWER_SLIDER", "MIN_AMD_SLIDER")) -or ($p.Scheme -eq "OverlayMin" -and $minMap.Count -eq 0)) { continue }
            $scheme = if ($p.Scheme -eq "OverlayMin") { $Script:OverlayMinScheme } else { $Script:BalancedScheme }
            $rRes = Invoke-PowerCfgSafe @('/setdcvalueindex', $scheme, $p.Sub, $p.Guid, "$($p.Stock)")
            if ($rRes.ExitCode -eq 0) { $restored++ }
            else { $msg = ($rRes.Lines -join ' ').Trim(); $warnings += "Power revert $($p.Key): $msg"; Write-ThinkBookLog "WARN" "Power revert $($p.Key) failed: $msg" }
        }
        [void](Invoke-PowerCfgSafe @('/setactive', $Script:BalancedScheme))
    } else { $restored++ }

    Invoke-Progress $ProgressCallback 35 "Restoring services & scheduled tasks..."
    $svcData = Read-JsonFile (Join-Path $Script:BackupDir "before-services.json")
    if ($null -eq $svcData) { $warnings += "Backup file missing (skipped service restore): before-services.json" }
    elseif (-not $DryRun) {
        foreach ($s in @($svcData)) {
            if (-not $s -or -not $s.Name -or ($Script:ProtectedLenovoServices -contains $s.Name)) { continue }
            try {
                $rp = "HKLM:\SYSTEM\CurrentControlSet\Services\$($s.Name)"
                if ((Test-Path $rp) -and $null -ne $s.Start) { Set-ItemProperty -Path $rp -Name Start -Value $s.Start -Force -ErrorAction Stop }
                if ($s.Status -eq "Running") { Start-Service -Name $s.Name -ErrorAction SilentlyContinue }
                $restored++
            } catch { $warnings += "Service $($s.Name): $($_.Exception.Message)" }
        }
    }

    $taskData = Read-JsonFile (Join-Path $Script:BackupDir "before-tasks.json")
    if ($null -eq $taskData) { $warnings += "Backup file missing (skipped task restore): before-tasks.json" }
    elseif (-not $DryRun) {
        foreach ($t in @($taskData)) {
            if ($t.State -ne "Disabled") {
                try { Set-ScheduledTaskEnabled -Path $t.Path -Name $t.Name -Enabled $true; $restored++ }
                catch { $warnings += "Task $($t.Name): $($_.Exception.Message)" }
            }
        }
    }

    Invoke-Progress $ProgressCallback 55 "Restoring Wi-Fi & startup entries..."
    $w = Read-JsonFile (Join-Path $Script:BackupDir "before-wifi.json")
    if ($null -eq $w) { $warnings += "Backup file missing (skipped Wi-Fi restore): before-wifi.json" }
    elseif (-not $DryRun) {
        try {
            $adapterName = if ($w.AdapterName) { $w.AdapterName } else { Get-ActiveWifiAdapterName }
            $wkObj = if ($w.KeyPath -and (Test-Path $w.KeyPath)) { Get-Item $w.KeyPath -ErrorAction SilentlyContinue } else { Get-ActiveWifiRegKey }
            if ($w.Values) {
                foreach ($prop in $w.Values.PSObject.Properties) {
                    try { Set-WifiAdapterProperty -AdapterName $adapterName -WifiKey $wkObj -Keyword $prop.Name -Value ([string]$prop.Value); $restored++ }
                    catch { $warnings += "Wi-Fi revert $($prop.Name): $($_.Exception.Message)" }
                }
            }
        } catch { $warnings += "Wi-Fi revert: $($_.Exception.Message)" }
    }

    $rRun = Read-JsonFile (Join-Path $Script:BackupDir "before-hklm-run.json")
    if ($rRun -and -not $DryRun) {
        try { Set-ItemProperty -Path $rRun.Path -Name $rRun.Name -Value $rRun.Value -Force -ErrorAction Stop; $restored++ }
        catch { $warnings += "Startup revert: $($_.Exception.Message)" }
    }
    $wakeData = Read-JsonFile (Join-Path $Script:BackupDir "before-wake.json")
    if ($wakeData -and -not $DryRun) {
        try {
            foreach ($dev in @($wakeData)) {
                if (-not [string]::IsNullOrWhiteSpace($dev) -and (Invoke-PowerCfgSafe @('/deviceenablewake', "$dev")).ExitCode -eq 0) { $restored++ }
            }
        } catch { $warnings += "Wake revert: $($_.Exception.Message)" }
    }

    Invoke-Progress $ProgressCallback 75 "Restoring UI, browser & desktop defaults..."
    if (-not $DryRun) {
        foreach ($pol in $Script:HklmPolicies) {
            if ((Get-RegistryPropertyValue $pol.Path $pol.Name).Exists) {
                Remove-ItemProperty -Path $pol.Path -Name $pol.Name -ErrorAction SilentlyContinue
                $restored++
            }
        }
        foreach ($pk in @("HKLM:\SOFTWARE\Policies\Google\Chrome", "HKLM:\SOFTWARE\Policies\Google", "HKLM:\SOFTWARE\Policies\Microsoft\Edge")) {
            if (Test-Path $pk) {
                try { $it = Get-Item $pk -ErrorAction Stop; if ($it.Property.Count -eq 0 -and $it.SubKeyCount -eq 0) { Remove-Item -Path $pk -ErrorAction SilentlyContinue } } catch { }
            }
        }
    }

    $hkcuData = Read-JsonFile (Join-Path $Script:BackupDir "hkcu-backup.json")
    if ($null -eq $hkcuData) { $warnings += "Backup file missing (skipped HKCU restore): hkcu-backup.json" }
    elseif (-not $DryRun) {
        foreach ($it in @($hkcuData)) {
            try {
                if ($it.Name -eq "(default)") {
                    if (-not $it.Exists) {
                        $clsid = "HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}"
                        if (Test-Path $clsid) { Remove-Item -Path $clsid -Recurse -Force -ErrorAction Stop; $restored++ }
                    } else {
                        if (-not (Test-Path $it.Path)) { New-Item -Path $it.Path -Force | Out-Null }
                        Set-ItemProperty -Path $it.Path -Name "(default)" -Value $it.Value -Force -ErrorAction Stop; $restored++
                    }
                } elseif ($it.Exists) {
                    if (-not (Test-Path $it.Path)) { New-Item -Path $it.Path -Force | Out-Null }
                    if ($it.Value -is [int] -or $it.Value -is [long] -or $it.Value -is [uint32]) {
                        Set-ItemProperty -Path $it.Path -Name $it.Name -Value (ConvertTo-RegDWord $it.Value) -Type DWord -Force -ErrorAction Stop
                    } else {
                        Set-ItemProperty -Path $it.Path -Name $it.Name -Value ([string]$it.Value) -Type String -Force -ErrorAction Stop
                    }
                    $restored++
                } elseif ((Get-RegistryPropertyValue $it.Path $it.Name).Exists) {
                    Remove-ItemProperty -Path $it.Path -Name $it.Name -ErrorAction Stop; $restored++
                }
            } catch { $warnings += "HKCU $($it.Name): $($_.Exception.Message)"; Write-ThinkBookLog "WARN" "HKCU revert $($it.Name) failed: $($_.Exception.Message)" }
        }
    }

    Invoke-Progress $ProgressCallback 90 "Restoring ThinkPad WMI BIOS defaults if backed up..."
    $biosData = Read-JsonFile (Join-Path $Script:BackupDir "before-bios.json")
    if ($biosData -and -not $DryRun) {
        try {
            $bRes = Set-LenovoBiosValues @($biosData | ForEach-Object { @{ Key = $_.BiosKey; Value = $_.Actual } })
            $restored += $bRes.Applied; $warnings += $bRes.Warnings
        } catch { $warnings += "BIOS revert: $($_.Exception.Message)" }
    }

    Write-ThinkBookLog "INFO" ("Revert finished (Restored={0}, Warnings={1})" -f $restored, $warnings.Count)
    Invoke-Progress $ProgressCallback 100 "Reverted to original backed-up settings."
    return [PSCustomObject]@{ Restored = $restored; Warnings = $warnings; LogPath = (Join-Path $Script:ReportDir "thinkbookutil.log") }
}
