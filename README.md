# ThinkBookUtil - Omakase ThinkPad T14s Gen 1 AMD Multitool

A native, dark-mode **PowerShell + WPF** desktop multitool (inspired by [CTT WinUtil](https://github.com/christitustech/winutil)) engineered specifically for the **Lenovo ThinkPad T14s Gen 1 AMD (Ryzen 5 PRO 4650U)** on Windows 11.

Built around a **zero-clutter "Chef's Omakase" philosophy**: no walls of confusing sliders or dozens of toggles - just live hardware telemetry, clear green/amber audit tabs for everything the Windows Settings app hides, **one click to apply/fix drift**, and **one click to revert everything safely**.

---

## Run Directly From GitHub (Zero Local Files Required)

Just like CTT's WinUtil, you can run `ThinkBookUtil` straight from GitHub with zero local files. Open **PowerShell** (Administrator recommended, or click **Relaunch as Admin** inside the app) and run:

```powershell
irm https://raw.githubusercontent.com/frinkdonat/ThinkBookUtil/main/dist/ThinkBookUtil.ps1 | iex
```

---

## Safety Architecture & Important Notes

* **Data & Backup Location:** All backups and logs are stored in **`%LOCALAPPDATA%\ThinkBookUtil\backups\`** and **`%LOCALAPPDATA%\ThinkBookUtil\reports\`**, so the tool behaves identically whether launched from GitHub or a local clone (and preserves your originals even if you delete the repo folder).
* **Confirmation & Restore Point:** Before applying changes, ThinkBookUtil previews the exact count of settings that will change and asks for confirmation, creates a best-effort Windows System Restore Point before the first run, and logs every change to `thinkbookutil.log`.
* **Hardware Compatibility Guard:** Verifies `LENOVO` / `ThinkPad T14s Gen 1` / `AMD` at runtime and warns before applying on unsupported machines.
* **Plugged-In Performance Untouched:** Every CPU/GPU/radio power-saving adjustment applies to battery (`DC`) only; plugged-in (`AC`) performance remains completely uncapped.
* **Opt-In BIOS Writes:** ThinkPad BIOS power flags (`AlwaysOnUSB`, `ChargeInBatteryMode`, `WakeOnLAN`) are audited read-only by default and only modified if you confirm a dedicated BIOS prompt.
* **Parsec Still Works Normally:** Only Parsec's background autostart is set to `Manual`; `Parsec Virtual USB Adapter` stays enabled so Parsec works whenever you open it.
* **Browser Policy Notice:** Chrome and Edge will display *"Managed by your organization"* in Settings because ThinkBookUtil enforces `BackgroundModeEnabled = 0`, Sleeping Tabs, and Battery Saver via official HKLM browser policies. Clicking **Revert All to Stock** removes those policies cleanly.
* **Telemetry Policy Scope:** `AllowTelemetry = 0` is fully honored on Windows Enterprise/Education editions and clamps telemetry to the minimum allowed level on Windows Pro.
* **Pure-ASCII, Zero-BOM Guarantee:** `Build-Release.ps1` enforces 0 non-ASCII bytes and no UTF-8 BOM in `dist/ThinkBookUtil.ps1` so `irm | iex` renders cleanly on every Windows 10/11 codepage.

---

## What ThinkBookUtil Tunes (That Windows Settings Leaves Out)

### 1. Power & CPU
* **Tames Ryzen 4000 Boost Spikes:** Switches hidden `PERFBOOSTMODE` from `Aggressive (2)` to `Efficient Enabled (3)`, caps battery boost ceiling at `2600 MHz`, and aligns `PERFEPP` to `85%` across efficiency classes (`0`/`1`/`2`).
* **Core Parking & Timer Coalescing:** Allows parking idle cores (`CPMINCORES = 0%`), enables `100 ms` I/O coalescing (`COALTIME`) and `45 ms` P-state polling (`PERFCHECK`), and prioritizes silent passive cooling (`SYSCOOLPOL = 0`).
* **Energy Saver & Overlay Alignment:** Pins Windows Energy Saver at `100%` on battery (`ESBATTTHRESHOLD = 100`) and aligns `OVERLAY_SCHEME_MIN` + AMD Power Slider to Battery Saver (`0`).

### 2. Sleep & Radio
* **Zero-Drain Bag Sleep:** Disables Wi-Fi polling during Modern Standby (`CONNECTIVITYINSTANDBY = 0`), enables Aggressive Disconnected Standby, sets an adaptive `2%` standby drain budget, and auto-hibernates after `30 minutes` (`HIBERNATEIDLE = 1800s`).
* **Intel Wi-Fi 6 AX200 Radio Power Save:** Enables `uAPSDSupport` (WMM Power Save) and `*DeviceSleepOnDisconnect`, and disables `*WakeOnMagicPacket` / `*WakeOnPattern`.
* **Storage, PCIe & Display:** Enables `30 ms` NVMe idle timeout, `NVMe NOPPME`, `HIPM+DIPM`, `PCIe ASPM`, `USB 3 LPM`, and fixes Windows' default display dim bug (`VIDEODIM = 45s` -> `25%`).

### 3. Debloat & Privacy
* **On-Demand Services:** Sets `Parsec`, `DiagTrack`, `SysMain`, `AMD Crash Defender Service`, `LenovoSmartStandby`, `InventorySvc`, `whesvc`, `WSAIFabricSvc`, `PcaSvc`, `edgeupdate`, and `GoogleUpdater*` to `Manual` startup (while protecting `IBMPMSVC`, `LITSSVC`, `LPlatSvc`, `TPHKLOAD`, `LenovoVantageService`, `WSearch`, `ClickToRunSvc`, and `WinDefend`).
* **Telemetry & Browser Policies:** Disables 8 Windows telemetry scheduled tasks, disables P2P Windows Update uploads (`DODownloadMode = 0`), minimizes telemetry policy (`AllowTelemetry = 0`), and enforces Chrome/Edge Sleeping Tabs + no background mode.

### 4. ThinkPad & Polish
* **Official Lenovo WMI BIOS Audit/Opt-In:** Uses `root\wmi:Lenovo_BiosSetting` (zero third-party drivers) for `AlwaysOnUSB`, `ChargeInBatteryMode`, `WakeOnLAN`, and `SleepState` verification.
* **Clean UI, Power-User & Touchpad Feel:** Disables acrylic blur (`EnableTransparency = 0`), GameDVR, background UWP apps, Start/lockscreen suggestions, and Bing Start web search; restores the classic Win11 full right-click context menu, shows file extensions, disables pointer acceleration (`1:1` linear mouse), and sets zero precision-touchpad palm-delay lag (`AAPThreshold = 0`).

---

## How to Revert Everything
Run the same one-liner from GitHub as Administrator and click **`Revert All to Stock`**:
* Restores verified Windows stock DC power settings (`Stock` values from `Config.ps1`)
* Restores original service startup types, scheduled tasks, Wi-Fi adapter properties, startup entries, BIOS settings (if changed), and `HKCU` values from `%LOCALAPPDATA%\ThinkBookUtil\backups\`
* Removes all added Chrome, Edge, and Windows HKLM policies

---

## Local Development
* Launch GUI locally: double-click **[`ThinkBookUtil.cmd`](ThinkBookUtil.cmd)**
* Rebuild standalone bundle: `.\Build-Release.ps1`
* Run test suite: `powershell.exe -STA -NoProfile -ExecutionPolicy Bypass -File .\tests\Test-ThinkBookUtil.ps1`
