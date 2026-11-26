# ============================================================
# uninstall.ps1  -  removes what install.ps1 added
#   - reverts the registry Support File Search Path change(s)
#   - deletes gcaddoc.lsp only if install.ps1 created it fresh
#   - optionally deletes the installed files (-RemoveFiles)
# ============================================================
param(
    [switch]$RemoveFiles
)

$ErrorActionPreference = 'Stop'

# Find install-log.json: alongside this script, or one of the known default
# install locations (D:\[Korean: 설계자료]\LISP first, then %LOCALAPPDATA%\SPart\LISP)
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$logPath = Join-Path $Here 'install-log.json'
if (-not (Test-Path -LiteralPath $logPath)) {
    $preferred = [System.Text.Encoding]::UTF8.GetString([byte[]](0xEC,0x84,0xA4,0xEA,0xB3,0x84,0xEC,0x9E,0x90,0xEB,0xA3,0x8C))
    $logPath = Join-Path "D:\$preferred\LISP" 'install-log.json'
}
if (-not (Test-Path -LiteralPath $logPath)) {
    $logPath = Join-Path (Join-Path $env:LOCALAPPDATA 'SPart\LISP') 'install-log.json'
}
if (-not (Test-Path -LiteralPath $logPath)) {
    Write-Host "install-log.json not found. Nothing to undo automatically." -ForegroundColor Yellow
    Write-Host "Remove the SPart folder manually and delete its entry from OPTIONS > Files > Support File Search Path." -ForegroundColor Yellow
    exit 1
}

$log = Get-Content -LiteralPath $logPath -Raw | ConvertFrom-Json
Write-Host "Reverting install recorded at $($log.InstallDate) ($($log.InstallDir))" -ForegroundColor Cyan

foreach ($regPath in $log.TouchedRegistry) {
    try {
        $cur = (Get-ItemProperty -LiteralPath $regPath).ACAD
        $list = $cur -split ';' | Where-Object { $_.TrimEnd('\') -ine $log.InstallDir.TrimEnd('\') }
        Set-ItemProperty -LiteralPath $regPath -Name 'ACAD' -Value ($list -join ';')
        Write-Host "  [OK] $regPath - removed $($log.InstallDir)" -ForegroundColor Green
    } catch {
        Write-Host "  [WARN] $regPath - $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

if ($log.GcaddocCreated -and (Test-Path -LiteralPath $log.GcaddocPath)) {
    Remove-Item -LiteralPath $log.GcaddocPath -Force
    Write-Host "  [OK] Removed $($log.GcaddocPath)" -ForegroundColor Green
}

if ($RemoveFiles) {
    Remove-Item -LiteralPath $log.InstallDir -Recurse -Force
    Write-Host "  [OK] Removed folder $($log.InstallDir)" -ForegroundColor Green
} else {
    Write-Host "  Files kept at $($log.InstallDir) (re-run with -RemoveFiles to delete them too)" -ForegroundColor Yellow
}

Write-Host "`nDone. Restart GstarCAD." -ForegroundColor Cyan
