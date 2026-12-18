param([string]$AutoHotkeyExe)
$ErrorActionPreference='Stop'
$root=$PSScriptRoot
if (!$AutoHotkeyExe) {
    & "$root\Install-Shortcuts.ps1"
    return
}
$resolved=(Resolve-Path -LiteralPath $AutoHotkeyExe).Path
if ((Get-Item -LiteralPath $resolved).VersionInfo.FileVersion -notmatch '^1\.1\.37') {throw 'Use AutoHotkey 1.1.37 Unicode x64.'}
$node=(Get-Command node.exe -ErrorAction Stop).Source
New-Item -ItemType Directory -Path "$root\runtime","$root\work-notes" -Force | Out-Null
$destination=Join-Path $root 'runtime\AutoHotkeyU64.exe'
if ($resolved -ne $destination) {Copy-Item -LiteralPath $resolved -Destination $destination}
Set-Content -LiteralPath "$root\node-path.txt" -Value $node -Encoding utf8
& "$root\Build-Heading.ps1"
if ($LASTEXITCODE -ne 0) {throw 'OCR helper compilation failed.'}
& "$root\Install-Shortcuts.ps1"
