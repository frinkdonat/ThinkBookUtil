#requires -Version 5.1
<#
.SYNOPSIS
    Declarative configuration and Omakase definitions for ThinkBookUtil (ThinkPad T14s Gen 1 AMD).
#>

$Script:AppName        = "ThinkBookUtil"
$Script:AppVersion     = "1.0.0"
$Script:TargetHardware = "ThinkPad T14s Gen 1 AMD (Ryzen 5 PRO 4650U)"

$Script:RepoSlug = "frinkdonat/ThinkBookUtil"

# All state (backups, logs) lives under LOCALAPPDATA so it behaves identically when run
# from GitHub (irm | iex), from a local clone, or after the local project is deleted.
$Script:DataRoot  = Join-Path $env:LOCALAPPDATA "ThinkBookUtil"
$Script:BackupDir = Join-Path $Script:DataRoot "backups"
$Script:ReportDir = Join-Path $Script:DataRoot "reports"

# Updater services that re-assert their own startup type; treated as Optimal when simply Stopped.
$Script:SelfHealingServices = @("edgeupdate", "GoogleUpdaterService*", "GoogleUpdaterInternalService*")

$Script:BalancedScheme   = "381b4222-f694-41f0-9685-ff5bb260df2e"
$Script:OverlayMinScheme = "961cc777-2547-4f9d-8174-7d86181b8a7a"

$Script:ProtectedLenovoServices = @(
    "IBMPMSVC", "LITSSVC", "LPlatSvc", "TPHKLOAD", "LenovoVantageService",
    "WSearch", "ClickToRunSvc", "WinDefend", "RpcSs", "DcomLaunch",
    "PlugPlay", "Power", "WlanSvc", "EventLog", "AudioSrv", "AudioEndpointBuilder"
)

# Declarative Power Plan & Overlay checks (Tab 1: Power & CPU, Tab 2: Sleep & Radio)
$Script:PowerSettingsCatalog = @(
    # --- Tab 1: Power & CPU ---
    @{ Key="PROCFREQMAX"; Scheme="Balanced"; Tab="Power & CPU"; Group="CPU Frequency & Boost"; Title="Max CPU Frequency (Primary)"; Friendly="Caps battery boost spikes at the 2.6 GHz Zen 2 efficiency sweet spot"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="75b0ae3f-bce0-45a7-8c89-c9611c25e100"; Target=2600; Stock=0; Unit="MHz" },
    @{ Key="PROCFREQMAX1"; Scheme="Balanced"; Tab="Power & CPU"; Group="CPU Frequency & Boost"; Title="Max CPU Frequency (Class 1)"; Friendly="Applies 2.6 GHz efficiency cap to class-1 scheduling"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="75b0ae3f-bce0-45a7-8c89-c9611c25e101"; Target=2600; Stock=0; Unit="MHz" },
    @{ Key="PROCFREQMAX2"; Scheme="Balanced"; Tab="Power & CPU"; Group="CPU Frequency & Boost"; Title="Max CPU Frequency (Class 2)"; Friendly="Applies 2.6 GHz efficiency cap to class-2 scheduling"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="75b0ae3f-bce0-45a7-8c89-c9611c25e102"; Target=2600; Stock=0; Unit="MHz" },
    @{ Key="PERFBOOSTMODE"; Scheme="Balanced"; Tab="Power & CPU"; Group="CPU Frequency & Boost"; Title="Processor Performance Boost Mode"; Friendly="Uses Efficient Enabled (3) instead of Aggressive (2) to eliminate voltage spikes"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="be337238-0d82-4146-a960-4f3749d470c7"; Target=3; Stock=2; Unit="" },
    @{ Key="PERFEPP"; Scheme="Balanced"; Tab="Power & CPU"; Group="CPU Frequency & Boost"; Title="Energy Performance Preference (Primary)"; Friendly="Biases Ryzen CPPC hardware scheduler strongly toward battery efficiency (85%)"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="36687f9e-e3a5-4dbf-b1dc-15eb381c6863"; Target=85; Stock=50; Unit="%" },
    @{ Key="PERFEPP1"; Scheme="Balanced"; Tab="Power & CPU"; Group="CPU Frequency & Boost"; Title="Energy Performance Preference (Class 1)"; Friendly="Consistent 85% efficiency preference for heterogeneous class 1"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="36687f9e-e3a5-4dbf-b1dc-15eb381c6864"; Target=85; Stock=50; Unit="%" },
    @{ Key="PERFEPP2"; Scheme="Balanced"; Tab="Power & CPU"; Group="CPU Frequency & Boost"; Title="Energy Performance Preference (Class 2)"; Friendly="Consistent 85% efficiency preference for heterogeneous class 2"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="36687f9e-e3a5-4dbf-b1dc-15eb381c6865"; Target=85; Stock=50; Unit="%" },
    @{ Key="CPMINCORES"; Scheme="Balanced"; Tab="Power & CPU"; Group="Core Parking & Coalescing"; Title="Minimum Unparked Cores"; Friendly="Allows parking all idle CPU cores (0% floor) during light tasks"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="0cc5b647-c1df-4637-891a-dec35c318583"; Target=0; Stock=10; Unit="%" },
    @{ Key="PERFBOOSTPOL"; Scheme="Balanced"; Tab="Power & CPU"; Group="Core Parking & Coalescing"; Title="Boost Policy Aggressiveness"; Friendly="Reduces transient boost sensitivity (15%) on battery"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="45bcc044-d885-43e2-8605-ee0ec6e96b59"; Target=15; Stock=40; Unit="%" },
    @{ Key="PERFDECTHRESHOLD"; Scheme="Balanced"; Tab="Power & CPU"; Group="Core Parking & Coalescing"; Title="Performance Decrease Threshold"; Friendly="Steps CPU clocks back down faster after brief load bursts"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="12a0ab44-fe28-4fa9-b3bd-4b64f44960a6"; Target=45; Stock=30; Unit="%" },
    @{ Key="PERFCHECK"; Scheme="Balanced"; Tab="Power & CPU"; Group="Core Parking & Coalescing"; Title="Processor Check Interval"; Friendly="Polls P-state transitions at 45 ms for smoother idle residency"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="4d2b0152-7d5c-498b-88e2-34345392a2c5"; Target=45; Stock=30; Unit="ms" },
    @{ Key="SYSCOOLPOL"; Scheme="Balanced"; Tab="Power & CPU"; Group="Thermals & GPU"; Title="System Cooling Policy"; Friendly="Passive cooling first on battery for silent MacBook-like acoustics"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="94d3a615-a899-4ac5-ae2b-e4d8f634367f"; Target=0; Stock=0; Unit="" },
    @{ Key="COALTIME"; Scheme="Balanced"; Tab="Power & CPU"; Group="Core Parking & Coalescing"; Title="I/O Timer Coalescing"; Friendly="Batches background I/O wakeups (100 ms) like macOS Timer Coalescing"; Sub="2e601130-5351-4d9d-8e04-252966bad054"; Guid="c36f0eb4-2988-4a70-8eee-0884fc2c2433"; Target=100; Stock=50; Unit="ms" },
    @{ Key="GPUPREFERENCEPOLICY"; Scheme="Balanced"; Tab="Power & CPU"; Group="Thermals & GPU"; Title="GPU Preference Policy"; Friendly="Favors low-power integrated Radeon state (1) on battery"; Sub="5fb4938d-1ee8-4b0f-9a3c-5036b0ab995c"; Guid="dd848b2a-8a5d-4451-9ae2-39cd41658f6c"; Target=1; Stock=0; Unit="" },
    @{ Key="AMD_POWER_SLIDER"; Scheme="Balanced"; Tab="Power & CPU"; Group="Thermals & GPU"; Title="AMD Power Slider"; Friendly="Pins AMD power driver overlay to Battery Saver (0) on DC"; Sub="c763b4ec-0e50-4b6b-9bed-2b92a6ee884e"; Guid="7ec1751b-60ed-4588-afb5-9819d3d77d90"; Target=0; Stock=2; Unit="" },
    @{ Key="ESBATTTHRESHOLD"; Scheme="Balanced"; Tab="Power & CPU"; Group="Energy Saver"; Title="Always-On Energy Saver Threshold"; Friendly="Keeps Energy Saver active at 100% on battery to throttle background sync"; Sub="de830923-a562-41af-a086-e3a2c6bad2da"; Guid="e69653ca-cf7f-4f05-aa73-cb833fa90ad4"; Target=100; Stock=30; Unit="%" },
    @{ Key="ESBRIGHTNESS"; Scheme="Balanced"; Tab="Power & CPU"; Group="Energy Saver"; Title="Energy Saver Screen Scaling"; Friendly="Prevents harsh brightness drops (90%) while Energy Saver runs continuously"; Sub="de830923-a562-41af-a086-e3a2c6bad2da"; Guid="13d09884-f74e-474a-a852-b6bde8ad03a8"; Target=90; Stock=100; Unit="%" },
    @{ Key="MIN_PERFEPP"; Scheme="OverlayMin"; Tab="Power & CPU"; Group="Best Efficiency Overlay"; Title="Overlay EPP (Best Efficiency)"; Friendly="Aligns Windows Best Power Efficiency overlay EPP to 85%"; Sub="54533251-82be-4824-96c1-47b60b740d00"; Guid="36687f9e-e3a5-4dbf-b1dc-15eb381c6863"; Target=85; Stock=70; Unit="%" },
    @{ Key="MIN_GPUPREF"; Scheme="OverlayMin"; Tab="Power & CPU"; Group="Best Efficiency Overlay"; Title="Overlay GPU Policy"; Friendly="Keeps Best Efficiency overlay on Power Saving GPU preference"; Sub="5fb4938d-1ee8-4b0f-9a3c-5036b0ab995c"; Guid="dd848b2a-8a5d-4451-9ae2-39cd41658f6c"; Target=1; Stock=1; Unit="" },
    @{ Key="MIN_AMD_SLIDER"; Scheme="OverlayMin"; Tab="Power & CPU"; Group="Best Efficiency Overlay"; Title="Overlay AMD Slider"; Friendly="Sets Best Efficiency overlay AMD Power Slider to 0 (Battery Saver)"; Sub="c763b4ec-0e50-4b6b-9bed-2b92a6ee884e"; Guid="7ec1751b-60ed-4588-afb5-9819d3d77d90"; Target=0; Stock=1; Unit="" },

    # --- Tab 2: Sleep & Radio ---
    @{ Key="CONNECTIVITYINSTANDBY"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Modern Standby & Hibernate"; Title="Network During Modern Standby"; Friendly="Disables Wi-Fi polling during sleep (0) to eliminate standby drain"; Sub="fea3413e-7e05-4911-9a71-700331f1c294"; Guid="f15576e8-98b7-4186-b944-eafa664402d9"; Target=0; Stock=2; Unit="" },
    @{ Key="DISCONNECTEDSTANDBYMODE"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Modern Standby & Hibernate"; Title="Disconnected Standby Mode"; Friendly="Uses Aggressive (1) deep hardware sleep when lid is closed"; Sub="fea3413e-7e05-4911-9a71-700331f1c294"; Guid="68afb2d9-ee95-47a8-8f50-4115088073b1"; Target=1; Stock=0; Unit="" },
    @{ Key="HIBERNATEIDLE"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Modern Standby & Hibernate"; Title="Auto-Hibernate Timeout"; Friendly="Transitions from Modern Standby to 0%-drain Hibernate after 30 minutes"; Sub="238c9fa8-0aad-41ed-83f4-97be242c8f20"; Guid="9d7815a6-7ee4-497e-8888-515a05f02364"; Target=1800; Stock=0x7fffffff; Unit="sec" },
    @{ Key="STANDBYBUDGETPERCENT"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Modern Standby & Hibernate"; Title="Adaptive Standby Drain Cap"; Friendly="Forces auto-hibernate if sleep ever uses more than 2% battery"; Sub="8619b916-e004-4dd8-9b66-dae86f806698"; Guid="9fe527be-1b70-48da-930d-7bcf17b44990"; Target=2; Stock=5; Unit="%" },
    @{ Key="WIRELESS_PSM"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="Wireless Adapter Power Saving"; Friendly="Sets Wi-Fi power saving to Maximum (3) on battery"; Sub="19cbb8fa-5279-450e-9fac-8a3d5fedd0c1"; Guid="12bbebe6-58d6-4636-95bb-3217ef867c1a"; Target=3; Stock=2; Unit="" },
    @{ Key="USB3_LPM"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="USB 3 Link Power Management"; Friendly="Uses Maximum Power Savings (3) for idle USB ports/controllers"; Sub="2a737441-1930-4402-8d77-b2bebba308a3"; Guid="d4e98f31-5ffe-4ce1-be31-1b38b384c009"; Target=3; Stock=2; Unit="" },
    @{ Key="AHCI_LPM"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="AHCI Link Power Management"; Friendly="Enables HIPM+DIPM (2) for storage link idle transitions"; Sub="0012ee47-9041-4b5d-9b77-535fba8b1442"; Guid="0b2d69d7-a2a1-449c-9680-f91c70521c60"; Target=2; Stock=1; Unit="" },
    @{ Key="NVME_IDLE_TIMEOUT"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="Primary NVMe Idle Timeout"; Friendly="Drops SSD into low-power state after 30 ms of inactivity"; Sub="0012ee47-9041-4b5d-9b77-535fba8b1442"; Guid="d639518a-e56d-4345-8af2-b9f32fb26109"; Target=30; Stock=100; Unit="ms" },
    @{ Key="NVME_SEC_IDLE_TIMEOUT"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="Secondary NVMe Idle Timeout"; Friendly="Aggressive 250 ms idle timeout for secondary NVMe transitions"; Sub="0012ee47-9041-4b5d-9b77-535fba8b1442"; Guid="d3d55efd-c1ff-424e-9dc3-441be7833010"; Target=250; Stock=1000; Unit="ms" },
    @{ Key="NVME_NOPPME"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="NVMe Non-Operational Power State"; Friendly="Allows autonomous low-power NVMe states (NOPPME=1) on battery"; Sub="0012ee47-9041-4b5d-9b77-535fba8b1442"; Guid="fc7372b6-ab2d-43ee-8797-15e9841f2cca"; Target=1; Stock=0; Unit="" },
    @{ Key="PCIE_ASPM"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="PCI Express Link Power (ASPM)"; Friendly="Maximum Power Savings (2) across PCIe lanes on battery"; Sub="501a4d13-42af-4429-9fd1-a8218c268e20"; Guid="ee12f906-d277-404b-b6da-e5fa1a576df5"; Target=2; Stock=2; Unit="" },
    @{ Key="VIDEO_PLAYBACK"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="Video Playback Power Bias"; Friendly="Optimizes hardware video decode for power efficiency (2)"; Sub="9596fb26-9850-41fd-ac3e-f7c3c00afd4b"; Guid="34c7b99f-9a6d-4b3c-8dc7-b6693b78cef4"; Target=2; Stock=1; Unit="" },
    @{ Key="VIDEODIM"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="Display Auto-Dim Timer"; Friendly="Dims display after 45s idle (fixing stock bug where dim never ran)"; Sub="7516b95f-f776-4464-8c53-06167f40cc99"; Guid="17aaa29b-8b43-4b94-aafe-35f64daaf1ee"; Target=45; Stock=225; Unit="sec" },
    @{ Key="VIDEODIMLEVEL"; Scheme="Balanced"; Tab="Sleep & Radio"; Group="Radio, Storage & Display"; Title="Dimmed Display Level"; Friendly="Dims idle panel down to 25% before screen-off"; Sub="7516b95f-f776-4464-8c53-06167f40cc99"; Guid="f1fbfde2-a960-4165-9f88-50667911ce96"; Target=25; Stock=50; Unit="%" }
)

$Script:WifiAdvancedTargets = @(
    @{ Keyword="*WakeOnMagicPacket"; Title="Wi-Fi Wake on Magic Packet"; Friendly="Prevents LAN magic packets from waking laptop in sleep"; Target="0" },
    @{ Keyword="*WakeOnPattern"; Title="Wi-Fi Wake on Pattern Match"; Friendly="Prevents random network chatter from waking Modern Standby"; Target="0" },
    @{ Keyword="uAPSDSupport"; Title="Intel AX200 U-APSD Power Save"; Friendly="Enables WMM Unscheduled Automatic Power Save Delivery on Wi-Fi 6"; Target="1" },
    @{ Keyword="*DeviceSleepOnDisconnect"; Title="Sleep Wi-Fi Radio on Disconnect"; Friendly="Drops AX200 radio into low-power state when disconnected"; Target="1" }
)

# Tab 3: Debloat & Privacy
$Script:TargetServices = @(
    @{ Pattern="Parsec"; Title="Parsec Background Daemon"; Friendly="Manual startup so Parsec works whenever opened without draining idle"; },
    @{ Pattern="AMD Crash Defender Service"; Title="AMD Crash Defender"; Friendly="Manual startup to stop background telemetry polling"; },
    @{ Pattern="DiagTrack"; Title="Connected User Experiences & Telemetry"; Friendly="Manual/stopped to eliminate background diagnostic uploads"; },
    @{ Pattern="SysMain"; Title="SysMain (Superfetch)"; Friendly="Manual/stopped; unnecessary on fast NVMe SSDs"; },
    @{ Pattern="LenovoSmartStandby"; Title="Lenovo Smart Standby"; Friendly="Manual/stopped so Windows hibernation & Modern Standby stay predictable"; },
    @{ Pattern="edgeupdate"; Title="Microsoft Edge Update Service"; Friendly="Manual startup to prevent periodic background update checks"; },
    @{ Pattern="GoogleUpdaterService*"; Title="Google Updater Service"; Friendly="Manual startup; stops constant Chrome update polling"; },
    @{ Pattern="GoogleUpdaterInternalService*"; Title="Google Internal Updater"; Friendly="Manual startup; stops secondary updater polling"; },
    @{ Pattern="InventorySvc"; Title="Program Inventory Service"; Friendly="Manual/stopped to avoid background app telemetry scans"; },
    @{ Pattern="whesvc"; Title="Windows Health & Optimized Experiences"; Friendly="Manual/stopped to reduce background diagnostics"; },
    @{ Pattern="WSAIFabricSvc"; Title="Windows AI Fabric Service"; Friendly="Manual/stopped (unneeded on non-NPU Ryzen 4650U)"; },
    @{ Pattern="PcaSvc"; Title="Program Compatibility Assistant"; Friendly="Manual startup to minimize background compatibility hooks"; }
)

$Script:TelemetryTasks = @(
    @{ Path="\Microsoft\Windows\Application Experience\"; Name="Microsoft Compatibility Appraiser Exp"; Title="Compatibility Appraiser"; Friendly="Stops scheduled background disk/app telemetry sweeps" },
    @{ Path="\Microsoft\Windows\Customer Experience Improvement Program\"; Name="Consolidator"; Title="CEIP Consolidator"; Friendly="Disables Windows Customer Experience upload task" },
    @{ Path="\Microsoft\Windows\Customer Experience Improvement Program\"; Name="UsbCeip"; Title="USB Telemetry Task"; Friendly="Stops periodic USB device usage telemetry" },
    @{ Path="\Microsoft\Windows\Maps\"; Name="MapsToastTask"; Title="Offline Maps Toast"; Friendly="Disables background Maps notification checks" },
    @{ Path="\Microsoft\Windows\PerformanceTrace\"; Name="ShowFeedbackToast"; Title="Performance Feedback Toast"; Friendly="Disables background performance feedback prompts" },
    @{ Path="\Microsoft\Windows\Windows Error Reporting\"; Name="QueueReporting"; Title="Error Reporting Queue"; Friendly="Stops background crash-report queue uploads" },
    @{ Path="\Microsoft\Windows\DiskDiagnostic\"; Name="Microsoft-Windows-DiskDiagnosticDataCollector"; Title="Disk Diagnostic Collector"; Friendly="Disables scheduled S.M.A.R.T. telemetry uploads" },
    @{ Path="\Microsoft\Windows\Sustainability\"; Name="SustainabilityTelemetry"; Title="Sustainability Telemetry"; Friendly="Disables periodic Windows sustainability telemetry sweep" }
)

$Script:HklmPolicies = @(
    @{ Tab="Debloat & Privacy"; Group="Browser Efficiency"; Path="HKLM:\SOFTWARE\Policies\Google\Chrome"; Name="BackgroundModeEnabled"; Val=0; Title="Chrome: Disable Background Apps"; Friendly="Stops Chrome processes staying resident after closing browser" },
    @{ Tab="Debloat & Privacy"; Group="Browser Efficiency"; Path="HKLM:\SOFTWARE\Policies\Google\Chrome"; Name="HighEfficiencyModeEnabled"; Val=1; Title="Chrome: Memory Saver"; Friendly="Automatically suspends idle tabs to save RAM & CPU" },
    @{ Tab="Debloat & Privacy"; Group="Browser Efficiency"; Path="HKLM:\SOFTWARE\Policies\Google\Chrome"; Name="BatterySaverModeAvailability"; Val=2; Title="Chrome: Auto Battery Saver"; Friendly="Enables Chrome Energy Saver automatically on battery" },
    @{ Tab="Debloat & Privacy"; Group="Browser Efficiency"; Path="HKLM:\SOFTWARE\Policies\Microsoft\Edge"; Name="BackgroundModeEnabled"; Val=0; Title="Edge: Disable Background Mode"; Friendly="Stops Edge processes running invisibly in background" },
    @{ Tab="Debloat & Privacy"; Group="Browser Efficiency"; Path="HKLM:\SOFTWARE\Policies\Microsoft\Edge"; Name="SleepingTabsEnabled"; Val=1; Title="Edge: Sleeping Tabs"; Friendly="Freezes inactive tabs to cut browser battery draw" },
    @{ Tab="Debloat & Privacy"; Group="Browser Efficiency"; Path="HKLM:\SOFTWARE\Policies\Microsoft\Edge"; Name="EfficiencyModeEnabled"; Val=1; Title="Edge: Efficiency Mode"; Friendly="Throttles background tab timers and GPU activity" },
    @{ Tab="Debloat & Privacy"; Group="Browser Efficiency"; Path="HKLM:\SOFTWARE\Policies\Microsoft\Edge"; Name="EfficiencyModeOnPowerEnabled"; Val=1; Title="Edge: Efficiency Mode on Battery"; Friendly="Activates aggressive tab efficiency whenever unplugged" },
    @{ Tab="Debloat & Privacy"; Group="Windows Policies"; Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization"; Name="DODownloadMode"; Val=0; Title="Disable P2P Update Sharing"; Friendly="Stops Windows Update uploading patches to other PCs" },
    @{ Tab="Debloat & Privacy"; Group="Windows Policies"; Path="HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection"; Name="AllowTelemetry"; Val=0; Title="Minimize Diagnostic Telemetry"; Friendly="Caps Windows diagnostic collection to minimum policy level" }
)

# Tab 4: ThinkPad & Polish (HKCU + Classic Win11 + Touchpad/Input)
$Script:HkcuTweaks = @(
    @{ Group="Clean & Snappy UI"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"; Name="EnableTransparency"; Val=0; Type="DWord"; Title="Disable Acrylic Transparency Blur"; Friendly="Eliminates continuous DWM GPU shader blur for crisper UI & lower draw" },
    @{ Group="Clean & Snappy UI"; Path="HKCU:\System\GameConfigStore"; Name="GameDVR_Enabled"; Val=0; Type="DWord"; Title="Disable GameDVR Recording"; Friendly="Stops background Xbox overlay capture hooks" },
    @{ Group="Clean & Snappy UI"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\GameDVR"; Name="AppCaptureEnabled"; Val=0; Type="DWord"; Title="Disable Background App Capture"; Friendly="Prevents background video buffer allocation" },
    @{ Group="Clean & Snappy UI"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications"; Name="GlobalUserDisabled"; Val=1; Type="DWord"; Title="Block Background UWP Apps"; Friendly="Stops Store/UWP apps running silently when minimized" },
    @{ Group="Clean & Snappy UI"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="SubscribedContent-338389Enabled"; Val=0; Type="DWord"; Title="Disable Windows Tips & Suggestions"; Friendly="Kills lockscreen & shell promotional tips" },
    @{ Group="Clean & Snappy UI"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="SystemPaneSuggestionsEnabled"; Val=0; Type="DWord"; Title="Disable Start Menu Ads"; Friendly="Removes promoted Start suggestions" },
    @{ Group="Clean & Snappy UI"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="SoftLandingEnabled"; Val=0; Type="DWord"; Title="Disable SoftLanding App Prompts"; Friendly="Prevents background consumer app suggestions" },
    @{ Group="Clean & Snappy UI"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"; Name="RotatingLockScreenEnabled"; Val=0; Type="DWord"; Title="Disable Spotlight Lockscreen Sync"; Friendly="Stops background Spotlight wallpaper downloads" },

    @{ Group="Power-User Desktop Polish"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name="HideFileExt"; Val=0; Type="DWord"; Title="Show File Extensions"; Friendly="Always display real file extensions in File Explorer" },
    @{ Group="Power-User Desktop Polish"; Path="HKCU:\Software\Policies\Microsoft\Windows\Explorer"; Name="DisableSearchBoxSuggestions"; Val=1; Type="DWord"; Title="Disable Bing Web Search in Start"; Friendly="Keeps Start search instant & local with zero web requests" },
    @{ Group="Power-User Desktop Polish"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Search"; Name="BingSearchEnabled"; Val=0; Type="DWord"; Title="Disable Bing Search Integration"; Friendly="Prevents Start menu search from querying Bing in background" },
    @{ Group="Power-User Desktop Polish"; Path="HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32"; Name="(default)"; Val=""; Type="String"; Title="Classic Full Right-Click Menu"; Friendly="Restores instant full context menu without 'Show more options' click" },

    @{ Group="Touchpad & Input Feel"; Path="HKCU:\Control Panel\Mouse"; Name="MouseSpeed"; Val="0"; Type="String"; Title="Disable Pointer Acceleration"; Friendly="1:1 raw linear cursor movement without Windows Enhance Pointer Precision" },
    @{ Group="Touchpad & Input Feel"; Path="HKCU:\Control Panel\Mouse"; Name="MouseThreshold1"; Val="0"; Type="String"; Title="Pointer Threshold 1 (Linear)"; Friendly="Removes cursor acceleration knee 1" },
    @{ Group="Touchpad & Input Feel"; Path="HKCU:\Control Panel\Mouse"; Name="MouseThreshold2"; Val="0"; Type="String"; Title="Pointer Threshold 2 (Linear)"; Friendly="Removes cursor acceleration knee 2" },
    @{ Group="Touchpad & Input Feel"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\PrecisionTouchPad"; Name="TapsEnabled"; Val=1; Type="DWord"; Title="Touchpad Tap-to-Click"; Friendly="Enables crisp single-finger tap-to-click like macOS" },
    @{ Group="Touchpad & Input Feel"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\PrecisionTouchPad"; Name="TwoFingerTapEnabled"; Val=1; Type="DWord"; Title="Touchpad Two-Finger Right-Click"; Friendly="Enables macOS-style two-finger tap for right-click" },
    @{ Group="Touchpad & Input Feel"; Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\PrecisionTouchPad"; Name="AAPThreshold"; Val=0; Type="DWord"; Title="Zero Touchpad Palm-Delay Lag"; Friendly="Removes post-typing cursor freeze delay for MacBook-like responsiveness" }
)
