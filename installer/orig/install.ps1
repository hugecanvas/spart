# ============================================================
# install.ps1  -  SPart (SPPipe/SPProfile/SPBolt/SPTap) auto-installer
#                  for GstarCAD Mechanical
#
# What it does (no administrator rights required):
#   1. Copies all SP*.lsp / SP*.dcl files next to this script into
#      an install folder (default: D:\SetGyeJaRyo\LISP  == D:\[Korean: 설계자료]\LISP)
#   2. Creates gcaddoc.lsp there (or appends to an existing one found
#      on the GstarCAD support search path, if any)
#   3. Adds the install folder to every GstarCAD profile's
#      "Support File Search Path" in the registry (HKCU), for every
#      GstarCAD product/version found on this PC
#   4. Writes install-log.json so uninstall.ps1 can cleanly reverse
#      only what THIS installer changed
#
# Usage:  double-click install.bat   (recommended)
#     or: powershell -ExecutionPolicy Bypass -File install.ps1
#     or: powershell -ExecutionPolicy Bypass -File install.ps1 -InstallDir "C:\OtherFolder"
#
# Default install folder: D:\[Korean: 설계자료]\LISP  -  the folder already
# used/verified on the company PC's GstarCAD Support File Search Path.
# If drive D: does not exist on this PC, the script automatically falls back
# to %LOCALAPPDATA%\SPart\LISP.
# ============================================================

param(
    [string]$InstallDir = $(
        $preferred = [System.Text.Encoding]::UTF8.GetString([byte[]](0xEC,0x84,0xA4,0xEA,0xB3,0x84,0xEC,0x9E,0x90,0xEB,0xA3,0x8C))
        $preferredPath = "D:\$preferred\LISP"
        if (Test-Path -LiteralPath 'D:\') { $preferredPath }
        else { Join-Path $env:LOCALAPPDATA "SPart\LISP" }
    )
)

$ErrorActionPreference = 'Stop'
$Src = Split-Path -Parent $MyInvocation.MyCommand.Path

function Write-Step($msg) { Write-Host "`n== $msg ==" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "  [OK] $msg" -ForegroundColor Green }
function Write-Warn2($msg){ Write-Host "  [WARN] $msg" -ForegroundColor Yellow }

# ----------------------------------------------------------
# 1. Copy SP*.lsp / SP*.dcl files
# ----------------------------------------------------------
Write-Step "Copying LISP files to $InstallDir"
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null

$patterns = @('SPPipe.lsp','SPPipe.dcl','SPProfile.lsp','SPProfile.dcl',
              'SPBolt.lsp','SPBolt.dcl','SPTap.lsp','SPTap.dcl',
              'SPGear.lsp','SPGear.dcl','SPSprocket.lsp','SPSprocket.dcl',
              'SPBearing.lsp','SPBearing.dcl','SPChain.lsp','SPChain.dcl',
              'SPart.lsp','SPart.dcl')
$copied = @()
foreach ($f in $patterns) {
    $p = Join-Path $Src $f
    if (Test-Path -LiteralPath $p) {
        Copy-Item -LiteralPath $p -Destination $InstallDir -Force
        $copied += $f
        Write-Ok $f
    } else {
        Write-Warn2 "$f not found next to installer, skipped"
    }
}
if ($copied.Count -eq 0) {
    Write-Warn2 "No SPart files were found next to install.ps1. Nothing to install."
    exit 1
}

# ----------------------------------------------------------
# 2. gcaddoc.lsp - our standard loader content
# ----------------------------------------------------------
$loadLines = ($copied | Where-Object { $_ -like '*.lsp' -and $_ -ne 'gcaddoc.lsp' } |
              ForEach-Object { "`"$_`"" }) -join ' '
$gcaddocBody = @"
;;; ============================================================
;;; gcaddoc.lsp  - SPart auto loader for GstarCAD  (installed by install.ps1)
;;; ASCII only on purpose (loads regardless of LISPSYS/encoding setting)
;;; ============================================================
(vl-load-com)
(princ "`n[SPart] gcaddoc.lsp start")
(setq *SPART-FILES* (list $loadLines))
(defun SPART:LoadOne (fname / f r)
  (setq f (findfile fname))
  (cond
    ((not f)
     (princ (strcat "`n[SPart] NOT FOUND : " fname))
     nil)
    ((vl-catch-all-error-p (setq r (vl-catch-all-apply 'load (list f))))
     (princ (strcat "`n[SPart] LOAD ERROR : " fname " -> " (vl-catch-all-error-message r)))
     nil)
    (T T)
  )
)
(foreach fn *SPART-FILES* (SPART:LoadOne fn))
(princ "`n[SPart] gcaddoc.lsp end")
(princ)
"@

Write-Step "Setting up gcaddoc.lsp (auto-load on every drawing open)"

# Find every GstarCAD support path already configured, and check whether
# a gcaddoc.lsp already exists somewhere else in it.
function Get-GstarSupportPaths {
    $result = @()
    if (Test-Path 'HKCU:\Software\Gstarsoft') {
        Get-ChildItem 'HKCU:\Software\Gstarsoft' -Recurse -ErrorAction SilentlyContinue |
            Where-Object { $_.PSChildName -eq 'General' -and $_.Property -contains 'ACAD' } |
            ForEach-Object {
                $paths = (Get-ItemProperty -LiteralPath $_.PSPath).ACAD -split ';' |
                          Where-Object { $_ -and (Test-Path -LiteralPath $_) }
                $result += [PSCustomObject]@{ RegPath = $_.PSPath; Folders = $paths }
            }
    }
    $result
}

$profiles = Get-GstarSupportPaths
if ($profiles.Count -eq 0) {
    Write-Warn2 "No GstarCAD profile registry key found. Is GstarCAD installed under this Windows user account?"
}

$existingGcaddoc = $null
foreach ($p in $profiles) {
    foreach ($folder in $p.Folders) {
        $cand = Join-Path $folder 'gcaddoc.lsp'
        if ((Test-Path -LiteralPath $cand) -and ($folder -ne $InstallDir)) {
            $existingGcaddoc = $cand
            break
        }
    }
    if ($existingGcaddoc) { break }
}

$gcaddocCreatedFresh = $false
if ($existingGcaddoc) {
    Write-Warn2 "Existing gcaddoc.lsp found at: $existingGcaddoc"
    $marker = ';;; ==== SPart auto-added block (install.ps1) ===='
    $content = Get-Content -LiteralPath $existingGcaddoc -Raw -ErrorAction SilentlyContinue
    if ($content -notmatch [regex]::Escape($marker)) {
        try {
            Add-Content -LiteralPath $existingGcaddoc -Value "`n$marker`n$gcaddocBody`n"
            Write-Ok "Appended SPart load lines to existing gcaddoc.lsp"
        } catch {
            Write-Warn2 "Could not write to $existingGcaddoc ($($_.Exception.Message)). Creating our own gcaddoc.lsp in $InstallDir instead - make sure $InstallDir is listed ABOVE the other gcaddoc.lsp folder in Support File Search Path."
            Set-Content -LiteralPath (Join-Path $InstallDir 'gcaddoc.lsp') -Value $gcaddocBody -Encoding ASCII
            $gcaddocCreatedFresh = $true
        }
    } else {
        Write-Ok "Existing gcaddoc.lsp already contains the SPart block, left as is"
    }
} else {
    Set-Content -LiteralPath (Join-Path $InstallDir 'gcaddoc.lsp') -Value $gcaddocBody -Encoding ASCII
    Write-Ok "Created gcaddoc.lsp in $InstallDir"
    $gcaddocCreatedFresh = $true
}

# ----------------------------------------------------------
# 3. Registry: add $InstallDir to every profile's support path
# ----------------------------------------------------------
Write-Step "Registering $InstallDir in GstarCAD Support File Search Path"

$touchedKeys = @()
foreach ($p in $profiles) {
    try {
        $cur = (Get-ItemProperty -LiteralPath $p.RegPath).ACAD
        $list = $cur -split ';'
        $already = $list | Where-Object { $_.TrimEnd('\') -ieq $InstallDir.TrimEnd('\') }
        if ($already) {
            Write-Ok "$($p.RegPath) - already registered"
        } else {
            $new = "$InstallDir;$cur"
            Set-ItemProperty -LiteralPath $p.RegPath -Name 'ACAD' -Value $new
            $touchedKeys += $p.RegPath
            Write-Ok "$($p.RegPath) - added"
        }
    } catch {
        Write-Warn2 "$($p.RegPath) - failed: $($_.Exception.Message)"
    }
}

# ----------------------------------------------------------
# 4. Log for uninstall
# ----------------------------------------------------------
$log = [PSCustomObject]@{
    InstallDir      = $InstallDir
    InstalledFiles  = $copied
    GcaddocCreated  = $gcaddocCreatedFresh
    GcaddocPath     = (Join-Path $InstallDir 'gcaddoc.lsp')
    TouchedRegistry = $touchedKeys
    InstallDate     = (Get-Date).ToString('s')
}
$log | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $InstallDir 'install-log.json') -Encoding UTF8

Write-Step "Done"
Write-Host "  Installed to : $InstallDir"
Write-Host "  Commands     : SPPIPE / SPPROFILE / SPBOLT / SPTAP / SPGEAR / SPSPROCKET / SPBEARING / SPCHAIN / SPART"
Write-Host "  Restart GstarCAD (or open a new drawing) and check the command line for:"
Write-Host "    [SPart] gcaddoc.lsp start ... [SPart] gcaddoc.lsp end"
Write-Host ""
