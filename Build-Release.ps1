#requires -Version 5.1
<#
.SYNOPSIS
    Compiles src\Config.ps1, src\Engine.ps1, src\MainWindow.xaml, and src\App.ps1 into a deterministic, pure-ASCII, no-BOM dist\ThinkBookUtil.ps1.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$src  = Join-Path $root "src"
$dist = Join-Path $root "dist"
New-Item -ItemType Directory -Force -Path $dist | Out-Null

function Strip-ScriptPreamble {
    param([string]$Text)
    $t = $Text -replace "`r`n", "`n"
    $t = $t -replace '(?m)^#requires -Version 5\.1\n', ''
    $t = $t -replace '(?s)<#.*?#>\n*', ''
    return $t.Trim()
}

$configCode = Strip-ScriptPreamble (Get-Content (Join-Path $src "Config.ps1") -Raw -Encoding UTF8)
$engineCode = Strip-ScriptPreamble (Get-Content (Join-Path $src "Engine.ps1") -Raw -Encoding UTF8)
$xamlText   = ((Get-Content (Join-Path $src "MainWindow.xaml") -Raw -Encoding UTF8) -replace "`r`n", "`n").Trim()
$appCode    = Strip-ScriptPreamble (Get-Content (Join-Path $src "App.ps1") -Raw -Encoding UTF8)
$appCode    = $appCode -replace '(?s)^\[CmdletBinding\(\)\]\s*param\(\[switch\]\$HeadlessTest\)\s*', ''

$bundle = @"
#requires -Version 5.1
<#
.SYNOPSIS
    ThinkBookUtil - Standalone zero-local-file release bundle for ThinkPad T14s Gen 1 AMD.
.DESCRIPTION
    Compiled from src/ via Build-Release.ps1 (CTT WinUtil-style single-script distribution).
    Pure ASCII, LF line endings, UTF-8 without BOM; safe for direct 'irm <raw-url> | iex' execution.
#>
[CmdletBinding()]
param([switch]`$HeadlessTest)

`$Script:EmbeddedApp      = `$true
`$Script:SelfCompiledPath = `$PSCommandPath

function Start-ThinkBookUtil {
    [CmdletBinding()]
    param([switch]`$HeadlessTest)

    `$Script:EmbeddedApp = `$true

    `$Script:EmbeddedXaml = @'
$xamlText
'@

# --- Config.ps1 ---
$configCode

# --- Engine.ps1 ---
$engineCode

# --- App.ps1 ---
$appCode
}

Start-ThinkBookUtil -HeadlessTest:`$HeadlessTest
"@

$bundle = ($bundle -replace "`r`n", "`n") + "`n"
$outPath = Join-Path $dist "ThinkBookUtil.ps1"
[System.IO.File]::WriteAllText($outPath, $bundle, [System.Text.UTF8Encoding]::new($false))

# Pure-ASCII & Zero-BOM Verification Gate
$bytes = [System.IO.File]::ReadAllBytes($outPath)
if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
    throw "BUILD GATE FAILED: UTF-8 BOM detected in $outPath"
}
$nonAsciiIdx = -1
for ($i = 0; $i -lt $bytes.Length; $i++) {
    if ($bytes[$i] -gt 0x7F) { $nonAsciiIdx = $i; break }
}
if ($nonAsciiIdx -ge 0) {
    throw ("BUILD GATE FAILED: Non-ASCII byte (0x{0:X2}) found at offset {1} in {2}" -f $bytes[$nonAsciiIdx], $nonAsciiIdx, $outPath)
}

Write-Host "Built & verified pure-ASCII no-BOM release: $outPath ($($bytes.Length) bytes)" -ForegroundColor Green
