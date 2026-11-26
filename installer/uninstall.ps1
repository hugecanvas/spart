# ============================================================
# uninstall.ps1  v1.1  -  removes what install.ps1 added
#   - removes the install folder from the support paths install.ps1 changed
#   - gcaddoc.lsp: takes only the SPart names / the SPart block out of it.
#     SPart's own gcaddoc.lsp is deleted only when no other file is left in
#     its list. A copy is kept as gcaddoc.lsp.bak-<date>-<time> whenever
#     something written by someone else is in the file.
#   - -RemoveFiles: deletes only the files install.ps1 copied, and the
#     install folder only when nothing else is left in it
#
# Close GstarCAD first (the script waits for gcad.exe; -Force skips that).
#
# Usage:  double-click uninstall.bat
#     or: powershell -ExecutionPolicy Bypass -File uninstall.ps1 [-RemoveFiles] [-InstallDir "C:\OtherFolder"]
#
# v1.1 (2026-11-13): v1 deleted the whole install folder with -RemoveFiles
#   (other tools, manuals and backups in it too), deleted gcaddoc.lsp even
#   after other names were added to it, and never removed a block it had
#   appended to another gcaddoc.lsp. ASCII only on purpose.
# ============================================================
param(
    [switch]$RemoveFiles,
    # Folder that holds install-log.json, when it is not one of the defaults
    [string]$InstallDir,
    # Do not wait for GstarCAD to close
    [switch]$Force,
    # Registry key searched for GstarCAD profiles (only the self-test changes it)
    [string]$RegistryRoot = 'HKCU:\Software\Gstarsoft'
)

$ErrorActionPreference = 'Stop'

function Write-Ok($msg)   { Write-Host "  [OK] $msg" -ForegroundColor Green }
function Write-Warn2($msg){ Write-Host "  [WARN] $msg" -ForegroundColor Yellow }

# ----------------------------------------------------------
# Helpers (same as install.ps1)
# ----------------------------------------------------------
function Get-NormPath([string]$p) {
    if (-not $p) { return '' }
    $p = [Environment]::ExpandEnvironmentVariables($p.Trim())
    try { $p = [System.IO.Path]::GetFullPath($p) } catch { }
    if ($p.Length -gt 3) { $p = $p.TrimEnd('\') }
    return $p
}
function Test-SamePath([string]$a, [string]$b) {
    if (-not $a -or -not $b) { return $false }
    return ((Get-NormPath $a) -ieq (Get-NormPath $b))
}
$Latin1 = [System.Text.Encoding]::GetEncoding(28591)
function Read-Raw([string]$path) { return $Latin1.GetString([System.IO.File]::ReadAllBytes($path)) }
function Write-Raw([string]$path, [string]$text) { [System.IO.File]::WriteAllBytes($path, $Latin1.GetBytes($text)) }
function Backup-File([string]$path) {
    $bak = '{0}.bak-{1}' -f $path, (Get-Date -Format 'yyyyMMdd-HHmmss')
    Copy-Item -LiteralPath $path -Destination $bak -Force
    return $bak
}
function Wait-GstarClosed {
    if ($Force) { return }
    while ($true) {
        $running = @(Get-Process -Name 'gcad' -ErrorAction SilentlyContinue)
        if ($running.Count -eq 0) { return }
        Write-Warn2 ("GstarCAD is running (gcad.exe x {0}). When it exits it may write its old support path back to the registry and undo the change." -f $running.Count)
        $a = Read-Host '  Close every GstarCAD window (also gcad.exe in Task Manager), then press Enter.  C = continue anyway, Q = quit'
        if ($null -eq $a -or $a -match '^\s*[Qq]') { Write-Host '  Cancelled. Nothing was changed.'; exit 2 }
        if ($a -match '^\s*[Cc]') { Write-Warn2 'Continuing while GstarCAD is running.'; return }
    }
}
function Get-GstarProfiles {
    $result = @()
    if (-not (Test-Path -LiteralPath $RegistryRoot)) { return $result }
    foreach ($k in @(Get-ChildItem -LiteralPath $RegistryRoot -Recurse -ErrorAction SilentlyContinue)) {
        if ($k.PSChildName -ne 'General') { continue }
        foreach ($name in 'GCAD', 'ACAD') {
            if ($k.Property -contains $name) {
                $result += [PSCustomObject]@{
                    Path  = $k.PSPath
                    Value = $name
                    Raw   = [string]$k.GetValue($name, '', 'DoNotExpandEnvironmentNames')
                }
                break
            }
        }
    }
    return $result
}
function Get-KeyLabel($t) { return (($t.Path -replace '^.*?::HKEY_CURRENT_USER', 'HKCU') + " [$($t.Value)]") }

$OwnTag      = 'SPart auto loader for GstarCAD'
$BeginMarker = ';;; ==== SPart auto-added block (install.ps1) ===='
$EndMarker   = ';;; ==== end of SPart auto-added block ===='
$ListRegex   = '\(setq\s+\*SPART-FILES\*\s+\(list((?:\s*"[^"]*")*)\s*\)\s*\)'
$BlockRegex       = [regex]::Escape($BeginMarker) + '[\s\S]*?' + [regex]::Escape($EndMarker) + '[ \t]*(\r?\n)?'
# v1 appended "`n" + marker + "`n" + loader ending in (princ) + "`n" + CRLF, with no end marker
$LegacyBlockRegex = '(\r?\n)?' + [regex]::Escape($BeginMarker) + '[\s\S]*?\[SPart\] gcaddoc\.lsp end"\)\s*\(princ\)[ \t]*(\r?\n)?(\r?\n)?'
# SPPreview.lsp is never put in the auto-load list by install.ps1, but an SPart name is removed wherever it is found
$SPartLsp = @('SPPipe.lsp','SPProfile.lsp','SPBolt.lsp','SPTap.lsp','SPGear.lsp',
              'SPSprocket.lsp','SPBearing.lsp','SPChain.lsp','SPart.lsp','SPPreview.lsp')

function Get-GcaddocKind([string]$text) {
    if ($text.Contains($BeginMarker)) {
        if ($text.Contains($EndMarker)) { return 'block' }
        return 'legacy-block'
    }
    if ($text.Contains($OwnTag)) { return 'own' }
    return 'foreign'
}
function Get-ListNames([string]$text) {
    $m = [regex]::Match($text, $ListRegex, 'IgnoreCase')
    if (-not $m.Success) { return $null }
    return ,@([regex]::Matches($m.Groups[1].Value, '"([^"]*)"') | ForEach-Object { $_.Groups[1].Value })
}
function Set-ListNames([string]$text, [string[]]$names) {
    $m = [regex]::Match($text, $ListRegex, 'IgnoreCase')
    $inner = (@($names) | ForEach-Object { ' "' + $_ + '"' }) -join ''
    return ($text.Substring(0, $m.Index) + "(setq *SPART-FILES* (list$inner))" + $text.Substring($m.Index + $m.Length))
}
# Lines install.ps1 v1 and v1.1 write into their own gcaddoc.lsp. A file made
# only of these lines (any file list) holds nothing written by someone else.
$OwnLines = @(
    ';;; ============================================================'
    ";;; gcaddoc.lsp  - $OwnTag  (installed by install.ps1)"
    ';;; ASCII only on purpose (loads regardless of LISPSYS/encoding setting)'
    ';;; Other LISP files may be added to *SPART-FILES*: install.ps1 and'
    ';;; uninstall.ps1 change only the SPart names in that list.'
    '(vl-load-com)'
    '(princ "\n[SPart] gcaddoc.lsp start")'
    '(princ "\n[SPart] gcaddoc.lsp end")'
    '(princ "', '[SPart] gcaddoc.lsp start")', '[SPart] gcaddoc.lsp end")'
    '(defun SPART:LoadOne (fname / f r)'
    '(setq f (findfile fname))'
    '(cond'
    '((not f)'
    '(princ (strcat "\n[SPart] NOT FOUND : " fname))'
    '(princ (strcat "', '[SPart] NOT FOUND : " fname))'
    'nil)'
    '((vl-catch-all-error-p (setq r (vl-catch-all-apply ''load (list f))))'
    '(princ (strcat "\n[SPart] LOAD ERROR : " fname " -> " (vl-catch-all-error-message r)))'
    '[SPart] LOAD ERROR : " fname " -> " (vl-catch-all-error-message r)))'
    '(T T)'
    ')'
    '(foreach fn *SPART-FILES* (SPART:LoadOne fn))'
    '(princ)'
)
function Test-OnlyOwnLines([string]$text) {
    $t = [regex]::Replace($text, $ListRegex, '', 'IgnoreCase')
    foreach ($line in ($t -split "`r?`n")) {
        $s = $line.Trim()
        if ($s -and ($OwnLines -cnotcontains $s)) { return $false }
    }
    return $true
}

# ----------------------------------------------------------
# Find install-log.json: -InstallDir, next to this script, or one of the
# default install folders (D:\[Korean: design data]\LISP, %LOCALAPPDATA%\SPart\LISP)
# ----------------------------------------------------------
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$preferred = [System.Text.Encoding]::UTF8.GetString([byte[]](0xEC,0x84,0xA4,0xEA,0xB3,0x84,0xEC,0x9E,0x90,0xEB,0xA3,0x8C))
$logCands = @()
if ($InstallDir) {
    # a folder was named: never fall back to another install
    $logCands += (Join-Path $InstallDir 'install-log.json')
} else {
    $logCands += (Join-Path $Here 'install-log.json')
    $logCands += (Join-Path "D:\$preferred\LISP" 'install-log.json')
    $logCands += (Join-Path (Join-Path $env:LOCALAPPDATA 'SPart\LISP') 'install-log.json')
}
$logPath = $null
foreach ($c in $logCands) { if (Test-Path -LiteralPath $c) { $logPath = $c; break } }
if (-not $logPath) {
    Write-Host "install-log.json not found. Nothing to undo automatically." -ForegroundColor Yellow
    Write-Host "Remove the SPart files by hand and delete the folder from OPTIONS > Files > Support File Search Path." -ForegroundColor Yellow
    exit 1
}

$log = Get-Content -LiteralPath $logPath -Raw | ConvertFrom-Json
$Dir = Get-NormPath ([string]$log.InstallDir)
Write-Host "Reverting install recorded at $($log.InstallDate) ($Dir)" -ForegroundColor Cyan
Wait-GstarClosed

# ----------------------------------------------------------
# 1. Registry: take the install folder out of the paths install.ps1 changed
# ----------------------------------------------------------
$regFailed = @()
foreach ($t in @($log.TouchedRegistry)) {
    if ($null -eq $t) { continue }
    if ($t -is [string]) { $t = [PSCustomObject]@{ Path = $t; Value = 'ACAD' } }   # v1 log
    try {
        if (-not (Test-Path -LiteralPath $t.Path)) { Write-Ok "$(Get-KeyLabel $t) - key no longer exists"; continue }
        $k = Get-Item -LiteralPath $t.Path
        if ($k.Property -notcontains $t.Value) { Write-Ok "$(Get-KeyLabel $t) - value no longer exists"; continue }
        $kind = $k.GetValueKind($t.Value)
        $raw = [string]$k.GetValue($t.Value, '', 'DoNotExpandEnvironmentNames')
        $parts = @($raw -split ';')
        $keep = @($parts | Where-Object { -not (Test-SamePath $_ $Dir) })
        if ($keep.Count -eq $parts.Count) { Write-Ok "$(Get-KeyLabel $t) - $Dir was not in it"; continue }
        Set-ItemProperty -LiteralPath $t.Path -Name $t.Value -Value ($keep -join ';') -Type $kind
        Write-Ok "$(Get-KeyLabel $t) - removed $Dir"
    } catch {
        Write-Warn2 "$(Get-KeyLabel $t) - $($_.Exception.Message)"
        $regFailed += [PSCustomObject]@{ Path = [string]$t.Path; Value = [string]$t.Value }
    }
}

# ----------------------------------------------------------
# 2. gcaddoc.lsp: the recorded one, the one in the install folder, and any
#    gcaddoc.lsp on a GstarCAD support path that carries the SPart block
# ----------------------------------------------------------
# SPart's own gcaddoc.lsp is handled only where this install put it; a marked
# block is taken out wherever it is (a v1 log does not say where it went).
$ownCands = @((Join-Path $Dir 'gcaddoc.lsp'))
if ($log.GcaddocPath) { $ownCands += [string]$log.GcaddocPath }
$gcCands = @($ownCands)
foreach ($p in @(Get-GstarProfiles)) {
    foreach ($folder in ($p.Raw -split ';')) {
        if (-not $folder.Trim()) { continue }
        try { $gcCands += (Join-Path (Get-NormPath $folder) 'gcaddoc.lsp') } catch { }
    }
}
$seen = @{}
$gcFailed = $false
foreach ($f in $gcCands) {
    $key = (Get-NormPath $f).ToLowerInvariant()
    if ($seen.ContainsKey($key)) { continue }
    $seen[$key] = $true
    if (-not (Test-Path -LiteralPath $f)) { continue }
    try {
        $text = Read-Raw $f
        $kind = Get-GcaddocKind $text
        $isOwnPlace = @($ownCands | Where-Object { Test-SamePath $_ $f }).Count -gt 0
        if ($kind -eq 'own' -and $isOwnPlace) {
            $cur = Get-ListNames $text
            if ($null -eq $cur) { throw "its *SPART-FILES* list is not in the (list ""..."") form; edit it by hand" }
            $rest = @($cur | Where-Object { $SPartLsp -notcontains $_ })
            if ($rest.Count -eq $cur.Count -and $cur.Count -gt 0) { Write-Ok "$f loads no SPart file - left as is"; continue }
            if ($rest.Count -eq 0) {
                if (Test-OnlyOwnLines $text) {
                    Remove-Item -LiteralPath $f -Force
                    Write-Ok "Removed $f"
                } else {
                    $bak = Backup-File $f
                    Remove-Item -LiteralPath $f -Force
                    Write-Ok "Removed $f (it had lines added by hand - copy kept: $bak)"
                }
            } else {
                $bak = Backup-File $f
                Write-Raw $f (Set-ListNames $text $rest)
                Write-Ok ("Took the SPart names out of $f; it still loads " + ($rest -join ', ') + " (copy of the old file: $bak)")
            }
        } elseif ($kind -eq 'block' -or $kind -eq 'legacy-block') {
            $rx = if ($kind -eq 'block') { $BlockRegex } else { $LegacyBlockRegex }
            $m = [regex]::Match($text, $rx)
            if (-not $m.Success) { throw "found the SPart start marker but not the end of the block; edit it by hand" }
            $bak = Backup-File $f
            Write-Raw $f ($text.Substring(0, $m.Index) + $text.Substring($m.Index + $m.Length))
            Write-Ok "Took the SPart block out of $f (copy of the old file: $bak)"
        }
    } catch {
        Write-Warn2 "$f - $($_.Exception.Message)"
        $gcFailed = $true
    }
}

# ----------------------------------------------------------
# 3. Files (only with -RemoveFiles) and the log
# ----------------------------------------------------------
$allReverted = ($regFailed.Count -eq 0) -and (-not $gcFailed)
if ($RemoveFiles) {
    foreach ($name in @($log.InstalledFiles)) {
        $name = [string]$name
        if (-not $name -or $name -match '[\\/:]' -or $name -eq '..') { continue }
        $p = Join-Path $Dir $name
        if (Test-Path -LiteralPath $p -PathType Leaf) {
            Remove-Item -LiteralPath $p -Force
            Write-Ok "Deleted $name"
        }
    }
}
if ($allReverted -and $RemoveFiles) {
    Remove-Item -LiteralPath $logPath -Force
} else {
    # Keep what is still left to undo, so the script can be run again
    $log2 = [PSCustomObject]@{
        LogVersion       = 2
        InstallDir       = $Dir
        InstalledFiles   = $(if ($RemoveFiles) { @() } else { @($log.InstalledFiles) })
        GcaddocPath      = $(if ($gcFailed) { $log.GcaddocPath } else { $null })
        GcaddocMode      = $(if ($gcFailed) { $log.GcaddocMode } else { 'none' })
        GcaddocCreated   = $(if ($gcFailed) { [bool]$log.GcaddocCreated } else { $false })
        TouchedRegistry  = $regFailed
        InstallDate      = $log.InstallDate
        FirstInstallDate = $log.FirstInstallDate
        UninstallDate    = (Get-Date).ToString('s')
    }
    $log2 | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $logPath -Encoding UTF8
}
if ($RemoveFiles) {
    if (Test-Path -LiteralPath $Dir) {
        $left = @(Get-ChildItem -LiteralPath $Dir -Force)
        if ($left.Count -eq 0) {
            Remove-Item -LiteralPath $Dir -Force
            Write-Ok "Removed the empty folder $Dir"
        } else {
            Write-Host "  Folder kept: $Dir still holds $($left.Count) item(s) SPart did not install" -ForegroundColor Yellow
        }
    }
} else {
    Write-Host "  Files kept at $Dir (re-run with -RemoveFiles to delete the SPart files too)" -ForegroundColor Yellow
}
if (-not $allReverted) { Write-Warn2 "Some changes could not be undone (see [WARN] above). install-log.json keeps them; run uninstall again after fixing." }

Write-Host "`nDone. Restart GstarCAD." -ForegroundColor Cyan
