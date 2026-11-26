# Live GstarCAD check of SPPipe v3.0: loads build\SPPipe.lsp (CP949, not yet deployed) in a NEW drawing of
# the background GstarCAD, builds EL180L/EL180S front, EL180L side, CAP side and TEE side blocks for every
# table size with the module's own PIPE:CreateBlockDef, and reads the entities back through COM.
param([string]$Lsp = '')
$ErrorActionPreference = 'Stop'
if (-not $Lsp) { $Lsp = ((Resolve-Path (Join-Path $PSScriptRoot '..\build\SPPipe.lsp')).Path -replace '\\', '/') }
function Send($s) { $doc.SendCommand($s + "`n"); Start-Sleep -Milliseconds 400 }
$sz  = '15A','20A','25A','32A','40A','50A','65A','80A','90A','100A','125A','150A','200A','250A','300A'
function MkMap($vals, $keys) { $h = @{}; for ($i = 0; $i -lt $keys.Count; $i++) { $h[$keys[$i]] = $vals[$i] }; $h }
$OD   = MkMap @(21.7,27.2,34.0,42.7,48.6,60.5,76.3,89.1,101.6,114.3,139.8,165.2,216.3,267.4,318.5) $sz
$TH   = MkMap @(2.65,2.65,3.25,3.25,3.25,3.65,3.65,4.05,4.05,4.5,4.85,4.85,5.85,6.6,6.9) $sz
$R90L = MkMap @(38.1,38.1,38.1,47.6,57.2,76.2,95.3,114.3,133.4,152.4,190.5,228.6,304.8,381.0,457.2) $sz
$R90S = MkMap @(25.4,31.8,38.1,50.8,63.5,76.2,88.9,101.6,127.0,152.4,203.2,254.0,304.8) $sz[2..14]
$CAPE = MkMap @(25.4,25.4,38.1,38.1,38.1,38.1,38.1,50.8,63.5,63.5,76.2,88.9,101.6,127.0,152.4) $sz
$TEEC = MkMap @(25.4,28.6,38.1,47.6,57.2,63.5,76.2,85.7,95.3,104.8,123.8,142.9,177.8,215.9,254.0) $sz
function Near($a, $b) { [Math]::Abs($a - $b) -lt 1e-4 }
$app = [Runtime.InteropServices.Marshal]::GetActiveObject('GStarCAD.Application')
# only the invisible automation instance has no drawing open; never touch a session with drawings
if ($app.Documents.Count -ne 0) { throw "GstarCAD instance has $($app.Documents.Count) drawing(s) open - not the background instance, stopping" }
$doc = $null
try {
$doc = $app.Documents.Add(); Start-Sleep -Milliseconds 1500
Send "(load `"$Lsp`")"
Send '(setvar "USERS1" (if PIPE:ApproxCapE (strcat (rtos (PIPE:ApproxCapE 21.3) 2 1) "/" (rtos (PIPE:ApproxCapE 33.4) 2 1) "/" (rtos (PIPE:ApproxCapE 323.8) 2 1)) "OLD"))'
"loaded $Lsp : auto cap E for OD 21.3/33.4/323.8 = $($doc.GetVariable('USERS1'))"
Send '(setvar "USERS2" (itoa (load_dialog "SPPipe.dcl")))'
"load_dialog SPPipe.dcl -> $($doc.GetVariable('USERS2'))"
$run = @'
(progn
 (foreach r *PIPE-ELBOW-90LR*
  (PIPE:CreateBlockDef (strcat "P30-EL180L-" (car r) "-F") "EL180L" "F" (cdr r) nil)
  (PIPE:CreateBlockDef (strcat "P30-EL180L-" (car r) "-S") "EL180L" "S2" (cdr r) nil))
 (foreach r *PIPE-ELBOW-90SR*
  (PIPE:CreateBlockDef (strcat "P30-EL180S-" (car r) "-F") "EL180S" "F" (cdr r) nil))
 (foreach r *PIPE-CAP*
  (PIPE:CreateBlockDef (strcat "P30-CAP-" (car r) "-S") "CAP" "S2" (cdr r) nil))
 (foreach r *PIPE-TEE-EQUAL*
  (PIPE:CreateBlockDef (strcat "P30-TEE-" (car r) "-S") "TE" "S2" (cdr r) nil))
 (princ))
'@
Send ($run -replace "`r?`n", ' ')
Start-Sleep -Seconds 3
$bad = 0; $n = @{ 'EL180L-F' = 0; 'EL180L-S' = 0; 'EL180S-F' = 0; 'CAP-S' = 0; 'TEE-S' = 0 }
foreach ($blk in $doc.Blocks) {
    $nm = $blk.Name
    if ($nm -notlike 'P30-*') { continue }
    $p = $nm.Split('-'); $kind = $p[1]; $s = $p[2]; $v = $p[3]
    $n["$kind-$v"]++
    $ents = @(foreach ($e in $blk) { $e })
    $ro = $OD[$s] / 2; $ri = $ro - $TH[$s]
    if ($kind -like 'EL180?' -and $v -eq 'F') {
        $R = if ($kind -eq 'EL180L') { $R90L[$s] } else { $R90S[$s] }
        $lines = @($ents | Where-Object { $_.ObjectName -eq 'AcDbLine' })
        $out = @($lines | Where-Object { $_.Color -eq 256 -and (Near $_.StartPoint[1] $_.EndPoint[1]) -and (Near ([Math]::Abs($_.StartPoint[1])) $ro) -and (Near ([Math]::Abs($_.EndPoint[0] - $_.StartPoint[0])) (2 * $R)) })
        $up = @($out | Where-Object { $_.StartPoint[1] -gt 0 }).Count; $dn = @($out | Where-Object { $_.StartPoint[1] -lt 0 }).Count
        $hid = @($lines | Where-Object { $_.Color -eq 2 -and (Near $_.StartPoint[1] $_.EndPoint[1]) -and (Near ([Math]::Abs($_.StartPoint[1])) $ri) })
        $hu = @($hid | Where-Object { $_.StartPoint[1] -gt 0 }).Count; $hd = @($hid | Where-Object { $_.StartPoint[1] -lt 0 }).Count
        $circ = @($ents | Where-Object { $_.ObjectName -eq 'AcDbCircle' }).Count
        if ($up -ne 1 -or $dn -ne 1 -or $hu -lt 1 -or $hd -lt 1 -or $circ -ne 4) { $bad++; "FAIL $nm outline up/down=$up/$dn hidden up/down=$hu/$hd circles=$circ" }
        if ($s -eq '50A') { "{0}: bend outline lines top/bottom {1}/{2} (length {3}), bore hidden pieces top/bottom {4}/{5}, circles {6}" -f $nm, $up, $dn, (2 * $R), $hu, $hd, $circ }
    } elseif ($kind -eq 'CAP') {
        $E = $CAPE[$s]; $dd = [Math]::Min($OD[$s] / 4, $E); $st = $E - $dd
        $ell = @($ents | Where-Object { $_.ObjectName -eq 'AcDbEllipse' })
        $dome = @($ell | Where-Object { $_.Color -eq 256 })
        $inner = @($ell | Where-Object { $_.Color -eq 2 }).Count
        $face = @($ents | Where-Object { $_.ObjectName -eq 'AcDbLine' -and $_.Color -eq 256 -and (Near $_.StartPoint[0] 0) -and (Near $_.EndPoint[0] 0) -and (Near ([Math]::Abs($_.EndPoint[1] - $_.StartPoint[1])) (2 * $ro)) }).Count
        $ok = $dome.Count -eq 1 -and $inner -ge 2 -and $face -eq 1
        if ($ok) {
            $d = $dome[0]; $mn = $null; $mx = $null; $d.GetBoundingBox([ref]$mn, [ref]$mx)
            $ok = (Near $d.Center[0] $st) -and (Near $d.MajorRadius $ro) -and (Near $d.MinorRadius $dd) -and (Near $mx[0] $E) -and
                  (Near $d.StartPoint[0] $st) -and (Near ([Math]::Abs($d.StartPoint[1])) $ro) -and (Near $d.EndPoint[0] $st) -and (Near ($d.StartPoint[1] + $d.EndPoint[1]) 0)
            if ($s -eq '15A' -or $s -eq '300A') { "{0}: E {1}, straight {2:N3} + dome {3:N3} (2:1 half ellipse, end x {4:N3}), weld face line {5}, inner hidden pieces {6}" -f $nm, $E, $st, $dd, $mx[0], $face, $inner }
        }
        if (-not $ok) { $bad++; "FAIL $nm dome=$($dome.Count) inner=$inner face=$face" }
    } elseif ($kind -eq 'TEE') {
        $poly = @($ents | Where-Object { $_.ObjectName -eq 'AcDbPolyline' })[0]
        $mn = $null; $mx = $null; $poly.GetBoundingBox([ref]$mn, [ref]$mx)
        $C = $TEEC[$s]
        if (-not ((Near $mx[1] $C) -and (Near $mn[0] (-$C)) -and (Near $mx[0] $C))) { $bad++; "FAIL $nm bbox $($mn[0])..$($mx[0]) top $($mx[1]) vs C $C" }
        if ($s -eq '15A' -or $s -eq '20A') { "{0}: run length {1} (= 2C), branch end {2} (C {3})" -f $nm, ($mx[0] - $mn[0]), $mx[1], $C }
    }
}
"blocks: " + (($n.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Name) $($_.Value)" }) -join ', ') + "; failures $bad"
} finally { if ($doc) { $doc.Close($false); 'closed test doc' } }
