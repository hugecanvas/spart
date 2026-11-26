# ============================================================
# install.ps1  v1.1  -  SPart auto-installer for GstarCAD Mechanical
#   (SPPipe / SPProfile / SPBolt / SPTap / SPGear / SPSprocket /
#    SPBearing / SPChain + SPART launcher)
#
# What it does (no administrator rights required):
#   1. Copies all SP*.lsp / SP*.dcl files next to this script into an
#      install folder (default: D:\Seolgyejaryo\LISP  == D:\[Korean: design
#      data]\LISP). Starting it from inside the install folder is fine.
#   2. Makes GstarCAD load them on every drawing open, through gcaddoc.lsp:
#        no gcaddoc.lsp yet              -> creates one in the install folder
#        SPart's own gcaddoc.lsp exists  -> only completes its file list;
#                                           names other tools added stay
#        another gcaddoc.lsp is found on the support path
#                                         -> appends one marked SPart block
#      gcaddoc.lsp is never overwritten. Before any change a copy is kept
#      as gcaddoc.lsp.bak-<date>-<time>.
#   3. Adds the install folder to every GstarCAD profile's "Support File
#      Search Path" in the registry (HKCU, value GCAD; older versions use
#      ACAD), for every GstarCAD product/version found on this PC
#   4. Writes install-log.json so uninstall.ps1 can reverse only what the
#      installer changed (a re-install merges into the existing log)
#
# Close GstarCAD first: a running GstarCAD may write its own copy of the
# support path back to the registry when it exits. The script waits until
# gcad.exe is gone (-Force skips the wait).
#
# Usage:  double-click install.bat   (recommended)
#     or: powershell -ExecutionPolicy Bypass -File install.ps1
#     or: powershell -ExecutionPolicy Bypass -File install.ps1 -InstallDir "C:\OtherFolder"
#
# If drive D: does not exist on this PC, the default install folder is
# %LOCALAPPDATA%\SPart\LISP.
#
# v1.1 (2026-11-13)
#   - GstarCAD 2026 keeps the support path in the GCAD value. v1 looked only
#     for ACAD, found no profile and registered nothing.
#   - gcaddoc.lsp is no longer overwritten (v1 dropped names such as
#     BOSSPLATE.lsp that had been added to its list).
#   - Works when started from inside the install folder (v1 stopped with
#     "Cannot overwrite the item ... with itself").
#   - A re-install keeps the registry record of the earlier install.
#   - Waits for GstarCAD to close.
#   This file is ASCII only on purpose (Windows PowerShell 5.1 reads a .ps1
#   without BOM in the ANSI code page).
# ============================================================

param(
    [string]$InstallDir = $(
        $preferred = [System.Text.Encoding]::UTF8.GetString([byte[]](0xEC,0x84,0xA4,0xEA,0xB3,0x84,0xEC,0x9E,0x90,0xEB,0xA3,0x8C))
        $preferredPath = "D:\$preferred\LISP"
        if (Test-Path -LiteralPath 'D:\') { $preferredPath }
        else { Join-Path $env:LOCALAPPDATA "SPart\LISP" }
    ),
    # Do not wait for GstarCAD to close
    [switch]$Force,
    # Registry key searched for GstarCAD profiles (only the self-test changes it)
    [string]$RegistryRoot = 'HKCU:\Software\Gstarsoft'
)

$ErrorActionPreference = 'Stop'
$Src = Split-Path -Parent $MyInvocation.MyCommand.Path

function Write-Step($msg) { Write-Host "`n== $msg ==" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "  [OK] $msg" -ForegroundColor Green }
function Write-Warn2($msg){ Write-Host "  [WARN] $msg" -ForegroundColor Yellow }

# ----------------------------------------------------------
# Helpers (uninstall.ps1 has the same ones)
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

# gcaddoc.lsp is read and written byte for byte (Latin-1 maps every byte to
# one character), so whatever encoding the rest of the file uses is kept.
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
        if ($a -match '^\s*[Cc]') {
            Write-Warn2 'Continuing while GstarCAD is running. If SPART is unknown after GstarCAD restarts, run install.bat again with GstarCAD closed.'
            return
        }
    }
}

# Every GstarCAD profile that has a support path value (GCAD; older versions ACAD)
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
                    Kind  = $k.GetValueKind($name)
                    Raw   = [string]$k.GetValue($name, '', 'DoNotExpandEnvironmentNames')
                }
                break
            }
        }
    }
    return $result
}
function Get-KeyLabel($p) { return (($p.Path -replace '^.*?::HKEY_CURRENT_USER', 'HKCU') + " [$($p.Value)]") }

# ----------------------------------------------------------
# gcaddoc.lsp text
# ----------------------------------------------------------
$OwnTag      = 'SPart auto loader for GstarCAD'
$BeginMarker = ';;; ==== SPart auto-added block (install.ps1) ===='
$EndMarker   = ';;; ==== end of SPart auto-added block ===='
$ListRegex   = '\(setq\s+\*SPART-FILES\*\s+\(list((?:\s*"[^"]*")*)\s*\)\s*\)'
# v1 appended a block that has no end marker; it ends after the "gcaddoc.lsp end" message
$BlockRegex       = [regex]::Escape($BeginMarker) + '[\s\S]*?' + [regex]::Escape($EndMarker) + '[ \t]*(\r?\n)?'
$LegacyBlockRegex = [regex]::Escape($BeginMarker) + '[\s\S]*?\[SPart\] gcaddoc\.lsp end"\)\s*\(princ\)[ \t]*(\r?\n)?'

function Get-LoaderLines([string[]]$names) {
    $list = (@($names) | ForEach-Object { '"' + $_ + '"' }) -join ' '
    return @(
        "(setq *SPART-FILES* (list $list))"
        '(defun SPART:LoadOne (fname / f r)'
        '  (setq f (findfile fname))'
        '  (cond'
        '    ((not f)'
        '     (princ (strcat "\n[SPart] NOT FOUND : " fname))'
        '     nil)'
        '    ((vl-catch-all-error-p (setq r (vl-catch-all-apply ''load (list f))))'
        '     (princ (strcat "\n[SPart] LOAD ERROR : " fname " -> " (vl-catch-all-error-message r)))'
        '     nil)'
        '    (T T)'
        '  )'
        ')'
        '(foreach fn *SPART-FILES* (SPART:LoadOne fn))'
    )
}
function New-OwnGcaddoc([string[]]$names, [string]$nl) {
    $lines = @(
        ';;; ============================================================'
        ";;; gcaddoc.lsp  - $OwnTag  (installed by install.ps1)"
        ';;; ASCII only on purpose (loads regardless of LISPSYS/encoding setting)'
        ';;; Other LISP files may be added to *SPART-FILES*: install.ps1 and'
        ';;; uninstall.ps1 change only the SPart names in that list.'
        ';;; ============================================================'
        '(vl-load-com)'
        '(princ "\n[SPart] gcaddoc.lsp start")'
    ) + (Get-LoaderLines $names) + @(
        '(princ "\n[SPart] gcaddoc.lsp end")'
        '(princ)'
    )
    return (($lines -join $nl) + $nl)
}
function New-SPartBlock([string[]]$names, [string]$nl) {
    $lines = @(
        $BeginMarker
        ';;; Added by SPart install.ps1. uninstall.ps1 removes everything from the'
        ';;; line above to the end marker below - do not edit inside.'
        '(vl-load-com)'
        '(princ "\n[SPart] loading SPart LISP")'
    ) + (Get-LoaderLines $names) + @(
        '(princ)'
        $EndMarker
    )
    return (($lines -join $nl) + $nl)
}
# own = gcaddoc.lsp written by this installer, block = someone else's gcaddoc.lsp with our block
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

# ----------------------------------------------------------
# 0. GstarCAD must be closed
# ----------------------------------------------------------
$InstallDir = Get-NormPath $InstallDir
Wait-GstarClosed

# ----------------------------------------------------------
# 1. Copy SP*.lsp / SP*.dcl files
# ----------------------------------------------------------
Write-Step "Copying LISP files to $InstallDir"
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null

$patterns = @('SPPipe.lsp','SPPipe.dcl','SPProfile.lsp','SPProfile.dcl',
              'SPBolt.lsp','SPBolt.dcl','SPTap.lsp','SPTap.dcl',
              'SPGear.lsp','SPGear.dcl','SPSprocket.lsp','SPSprocket.dcl',
              'SPBearing.lsp','SPBearing.dcl','SPChain.lsp','SPChain.dcl',
              'SPart.lsp','SPart.dcl','SPPreview.lsp')
# SPPreview.lsp (View Type preview) is copied but not auto-loaded: each module loads it on demand
$SPartLsp = @($patterns | Where-Object { $_ -like '*.lsp' -and $_ -ne 'SPPreview.lsp' })
$copied = @()
foreach ($f in $patterns) {
    $p = Join-Path $Src $f
    if (Test-Path -LiteralPath $p) {
        $dest = Join-Path $InstallDir $f
        if (Test-SamePath $p $dest) {
            Write-Ok "$f (already in the install folder)"
        } else {
            Copy-Item -LiteralPath $p -Destination $dest -Force
            Write-Ok $f
        }
        $copied += $f
    } else {
        Write-Warn2 "$f not found next to installer, skipped"
    }
}
if ($copied.Count -eq 0) {
    Write-Warn2 "No SPart files were found next to install.ps1. Nothing to install."
    exit 1
}
# files gcaddoc.lsp loads = copied SPart modules only (SPPreview.lsp is copied but loaded on demand by the modules)
$loadNames = @($copied | Where-Object { $SPartLsp -contains $_ })

# ----------------------------------------------------------
# 2. gcaddoc.lsp
# ----------------------------------------------------------
Write-Step "Setting up gcaddoc.lsp (auto-load on every drawing open)"

$profiles = @(Get-GstarProfiles)
if ($profiles.Count -eq 0) {
    Write-Warn2 "No GstarCAD profile with a support path (GCAD/ACAD value) found under $RegistryRoot. Is GstarCAD installed under this Windows user account?"
}

# Our own folder first; otherwise the first gcaddoc.lsp on any support path
$ownFile = Join-Path $InstallDir 'gcaddoc.lsp'
$target = $null
if (Test-Path -LiteralPath $ownFile) { $target = $ownFile }
else {
    foreach ($p in $profiles) {
        foreach ($folder in ($p.Raw -split ';')) {
            if (-not $folder.Trim() -or (Test-SamePath $folder $InstallDir)) { continue }
            try { $cand = Join-Path (Get-NormPath $folder) 'gcaddoc.lsp' } catch { continue }
            if (Test-Path -LiteralPath $cand) { $target = $cand; break }
        }
        if ($target) { break }
    }
}

$gcPath = $null; $gcMode = 'none'; $gcCreated = $false
try {
    if (-not $target) {
        Write-Raw $ownFile (New-OwnGcaddoc $loadNames "`r`n")
        Write-Ok "Created $ownFile"
        $gcPath = $ownFile; $gcMode = 'own'; $gcCreated = $true
    } else {
        $text = Read-Raw $target
        if ($text.StartsWith([string][char]0xFF + [char]0xFE) -or $text.StartsWith([string][char]0xFE + [char]0xFF)) {
            throw "$target is saved as UTF-16"
        }
        $nl = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
        $kind = Get-GcaddocKind $text
        if ($kind -eq 'own') {
            $cur = Get-ListNames $text
            if ($null -eq $cur) { throw "the *SPART-FILES* list in $target is not in the (list ""..."") form install.ps1 writes" }
            $new = @()
            foreach ($n in $SPartLsp) { if (($loadNames -contains $n) -or ($cur -contains $n)) { $new += $n } }
            foreach ($n in $cur) { if (($SPartLsp -notcontains $n) -and ($new -notcontains $n)) { $new += $n } }
            if ((@($new) -join '|') -ceq (@($cur) -join '|')) {
                Write-Ok "$target already loads every SPart file - left as is"
            } else {
                $bak = Backup-File $target
                Write-Raw $target (Set-ListNames $text $new)
                Write-Ok "Completed the SPart file list in $target (copy of the old file: $bak)"
            }
            $others = @($new | Where-Object { $SPartLsp -notcontains $_ })
            if ($others.Count) { Write-Ok ("Other files in the list were kept: " + ($others -join ', ')) }
        } else {
            $block = New-SPartBlock $loadNames $nl
            if ($kind -eq 'foreign') {
                Write-Warn2 "Another gcaddoc.lsp is used: $target"
                $sep = if ($text.Length -eq 0 -or $text.EndsWith("`n")) { '' } else { $nl }
                $newText = $text + $sep + $block
            } else {
                $rx = if ($kind -eq 'block') { $BlockRegex } else { $LegacyBlockRegex }
                $m = [regex]::Match($text, $rx)
                if (-not $m.Success) { throw "found the SPart start marker in $target but not the end of the block" }
                $newText = $text.Substring(0, $m.Index) + $block + $text.Substring($m.Index + $m.Length)
            }
            if ($newText -ceq $text) {
                Write-Ok "$target already has the current SPart block - left as is"
            } else {
                $bak = Backup-File $target
                Write-Raw $target $newText
                Write-Ok "Wrote the SPart block into $target (copy of the old file: $bak)"
            }
        }
        $gcPath = $target; $gcMode = $(if ($kind -eq 'own') { 'own' } else { 'block' })
    }
} catch {
    Write-Warn2 "gcaddoc.lsp was not changed: $($_.Exception.Message)"
    Write-Warn2 "Load the SPart files another way (APPLOAD > Startup Suite), or add their names to gcaddoc.lsp by hand."
}

# ----------------------------------------------------------
# 3. Registry: add $InstallDir to every profile's support path
# ----------------------------------------------------------
Write-Step "Registering $InstallDir in GstarCAD Support File Search Path"

$touched = @()
foreach ($p in $profiles) {
    try {
        $already = @($p.Raw -split ';' | Where-Object { Test-SamePath $_ $InstallDir })
        if ($already.Count) {
            Write-Ok "$(Get-KeyLabel $p) - already registered"
            continue
        }
        $new = if ($p.Raw) { "$InstallDir;$($p.Raw)" } else { $InstallDir }
        Set-ItemProperty -LiteralPath $p.Path -Name $p.Value -Value $new -Type $p.Kind
        $touched += [PSCustomObject]@{ Path = [string]$p.Path; Value = [string]$p.Value }
        Write-Ok "$(Get-KeyLabel $p) - added"
    } catch {
        Write-Warn2 "$(Get-KeyLabel $p) - failed: $($_.Exception.Message)"
    }
}

# ----------------------------------------------------------
# 4. Log for uninstall (merged with the log of an earlier install)
# ----------------------------------------------------------
$logPath = Join-Path $InstallDir 'install-log.json'
$old = $null
if (Test-Path -LiteralPath $logPath) {
    try { $old = Get-Content -LiteralPath $logPath -Raw | ConvertFrom-Json }
    catch { Write-Warn2 "The old install-log.json could not be read; a new one is written." }
}
$allTouched = @()
$oldTouched = @(); if ($old -and $old.TouchedRegistry) { $oldTouched = @($old.TouchedRegistry) }
foreach ($t in ($oldTouched + $touched)) {
    if ($null -eq $t) { continue }
    if ($t -is [string]) { $t = [PSCustomObject]@{ Path = $t; Value = 'ACAD' } }   # v1 log
    $dup = @($allTouched | Where-Object { $_.Path -eq $t.Path -and $_.Value -eq $t.Value })
    if ($dup.Count -eq 0) { $allTouched += [PSCustomObject]@{ Path = [string]$t.Path; Value = [string]$t.Value } }
}
$files = @($copied)
if ($old -and $old.InstalledFiles) { foreach ($f in @($old.InstalledFiles)) { if ($files -notcontains $f) { $files += [string]$f } } }
if ($old -and $old.GcaddocCreated -and (Test-SamePath ([string]$old.GcaddocPath) $gcPath)) { $gcCreated = $true }
$first = (Get-Date).ToString('s')
if ($old) { if ($old.FirstInstallDate) { $first = [string]$old.FirstInstallDate } elseif ($old.InstallDate) { $first = [string]$old.InstallDate } }

$log = [PSCustomObject]@{
    LogVersion       = 2
    InstallDir       = $InstallDir
    InstalledFiles   = $files
    GcaddocPath      = $gcPath
    GcaddocMode      = $gcMode
    GcaddocCreated   = $gcCreated
    TouchedRegistry  = $allTouched
    InstallDate      = (Get-Date).ToString('s')
    FirstInstallDate = $first
}
$log | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $logPath -Encoding UTF8

Write-Step "Done"
Write-Host "  Installed to : $InstallDir"
Write-Host "  Commands     : SPPIPE / SPPROFILE / SPBOLT / SPTAP / SPGEAR / SPSPROCKET / SPBEARING / SPCHAIN / SPART"
Write-Host "  Start GstarCAD (or open a new drawing) and check the command line for:"
Write-Host "    [SPart] gcaddoc.lsp start ... [SPart] gcaddoc.lsp end"
Write-Host ""
