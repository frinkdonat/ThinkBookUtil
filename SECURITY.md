# Security Policy

## Inspect Before Piping to `Invoke-Expression`
`ThinkBookUtil` distributes a standalone, **100% pure-ASCII, UTF-8 (no BOM)** script (`dist/ThinkBookUtil.ps1`) so you can run it directly from GitHub without cloning. Before executing any remote script as Administrator, you are encouraged to review `dist/ThinkBookUtil.ps1` directly in your browser or inspect it first:

```powershell
irm https://raw.githubusercontent.com/frinkdonat/ThinkBookUtil/main/dist/ThinkBookUtil.ps1
```

## Safety Guarantees
* **Zero third-party drivers or binaries:** Uses only built-in Windows PowerShell APIs (`powercfg`, Registry/Policies, Scheduled Tasks, `NetAdapter`) and Lenovo's official `root\wmi:Lenovo_BiosSetting` WMI provider.
* **No silent firmware writes:** Lenovo BIOS power toggles (`AlwaysOnUSB`, `ChargeInBatteryMode`, `WakeOnLAN`) require explicit user confirmation in a dedicated prompt.
* **Full reversibility:** All modified settings are backed up safely under `%LOCALAPPDATA%\ThinkBookUtil\backups\` before changes are applied, and can be restored with **Revert All to Stock**.

## Reporting a Vulnerability
If you discover a bug, unsafe tweak, or rollback issue, please open a GitHub Issue on `frinkdonat/ThinkBookUtil`.
