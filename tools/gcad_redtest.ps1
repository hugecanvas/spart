# Live GstarCAD check of SPPipe v3.1 reducers and reducing tees: loads an SPPipe.lsp (CP949) in a NEW drawing of
# the background GstarCAD, builds RED / ERED side views for every KS/JIS reducer combination and RT side + front
# views for every KS/JIS reducing-tee combination with the module's own PIPE:CreateBlockDef and its own tables,
# then reads every block back through COM and compares it with the catalogue values below.
param([string]$Lsp = '')
$ErrorActionPreference = 'Stop'
if (-not $Lsp) { $Lsp = ((Resolve-Path (Join-Path $PSScriptRoot '..\build\SPPipe.lsp')).Path -replace '\\', '/') }
function Send($s) { $doc.SendCommand($s + "`n"); Start-Sleep -Milliseconds 400 }
function MkMap($vals, $keys) { $m = @{}; for ($i = 0; $i -lt $keys.Count; $i++) { $m[$keys[$i]] = $vals[$i] }; $m }
function Near($a, $b) { [Math]::Abs($a - $b) -lt 1e-4 }
$sz = '15A','20A','25A','32A','40A','50A','65A','80A','90A','100A','125A','150A','200A','250A','300A'
$OD = MkMap @(21.7,27.2,34.0,42.7,48.6,60.5,76.3,89.1,101.6,114.3,139.8,165.2,216.3,267.4,318.5) $sz
$TH = MkMap @(2.65,2.65,3.25,3.25,3.25,3.65,3.65,4.05,4.05,4.5,4.85,4.85,5.85,6.6,6.9) $sz
$TEEC = MkMap @(25.4,28.6,38.1,47.6,57.2,63.5,76.2,85.7,95.3,104.8,123.8,142.9,177.8,215.9,254.0) $sz
# Awaji catalogue (KS/JIS series): reducer H by large size, reducing tee M by run x branch
$REDH = MkMap @(38.1,50.8,50.8,63.5,76.2,88.9,88.9,101.6,101.6,127.0,139.7,152.4,177.8,203.2) $sz[1..14]
$RTM = @{ '20Ax15A'=28.6; '25Ax20A'=38.1; '25Ax15A'=38.1; '32Ax25A'=47.6; '32Ax20A'=47.6; '32Ax15A'=47.6
  '40Ax32A'=57.2; '40Ax25A'=57.2; '40Ax20A'=57.2; '40Ax15A'=57.2; '50Ax40A'=60.3; '50Ax32A'=57.2; '50Ax25A'=50.8; '50Ax20A'=44.5
  '65Ax50A'=69.9; '65Ax40A'=66.7; '65Ax32A'=63.5; '65Ax25A'=57.2; '80Ax65A'=82.6; '80Ax50A'=76.2; '80Ax40A'=73.0; '80Ax32A'=69.9
  '90Ax80A'=92.1; '90Ax65A'=88.9; '90Ax50A'=82.6; '90Ax40A'=79.4
  '100Ax90A'=101.6; '100Ax80A'=98.4; '100Ax65A'=95.3; '100Ax50A'=88.9; '100Ax40A'=85.7
  '125Ax100A'=117.5; '125Ax90A'=114.3; '125Ax80A'=111.1; '125Ax65A'=108.0; '125Ax50A'=104.8
  '150Ax125A'=136.5; '150Ax100A'=130.2; '150Ax90A'=127.0; '150Ax80A'=123.8; '150Ax65A'=120.7
  '200Ax150A'=168.3; '200Ax125A'=161.9; '200Ax100A'=155.6; '200Ax90A'=152.4
  '250Ax200A'=203.2; '250Ax150A'=193.7; '250Ax125A'=190.5; '250Ax100A'=184.2
  '300Ax250A'=241.3; '300Ax200A'=228.6; '300Ax150A'=219.1; '300Ax125A'=215.9 }
$REDN = 54   # reducer combinations in the catalogue (20A..300A)
$app = [Runtime.InteropServices.Marshal]::GetActiveObject('GStarCAD.Application')
# only the invisible automation instance has no drawing open; never touch a session with drawings
if ($app.Documents.Count -ne 0) { throw "GstarCAD instance has $($app.Documents.Count) drawing(s) open - not the background instance, stopping" }
$doc = $null
try {
$doc = $app.Documents.Add(); Start-Sleep -Milliseconds 1500
Send "(load `"$Lsp`")"
Send '(setvar "USERS1" (if PIPE:ApproxTeeCM (strcat (rtos (PIPE:ApproxReducerHL 60.3) 2 1) "/" (rtos (PIPE:ApproxTeeC 60.3) 2 1) "/" (rtos (car (PIPE:ApproxTeeCM 114.3 60.3)) 2 1) "," (rtos (cadr (PIPE:ApproxTeeCM 114.3 60.3)) 2 1)) "OLD"))'
"loaded $Lsp : auto reducer H(60.3) / tee C(60.3) / reducing tee C,M(114.3 x 60.3) = $($doc.GetVariable('USERS1'))"
$run = @'
(progn
 (foreach r *PIPE-REDUCER*
  (foreach sm (cddr r)
   (PIPE:CreateBlockDef (strcat "P31-RED-" (car r) "x" sm "-S") "RED" "S2"
     (list (cadr (assoc (car r) *PIPE-DATA*)) (caddr (assoc (car r) *PIPE-DATA*))
           (cadr (assoc sm *PIPE-DATA*)) (caddr (assoc sm *PIPE-DATA*)) (cadr r)) nil)
   (PIPE:CreateBlockDef (strcat "P31-ERED-" (car r) "x" sm "-S") "ERED" "S2"
     (list (cadr (assoc (car r) *PIPE-DATA*)) (caddr (assoc (car r) *PIPE-DATA*))
           (cadr (assoc sm *PIPE-DATA*)) (caddr (assoc sm *PIPE-DATA*)) (cadr r)) nil)))
 (foreach r *PIPE-TEE-REDUCING*
  (foreach b (cdr r)
   (PIPE:CreateBlockDef (strcat "P31-RT-" (car r) "x" (car b) "-S") "RT" "S2"
     (append (cdr (assoc (car r) *PIPE-TEE-EQUAL*)) (list (cadr (assoc (car b) *PIPE-TEE-EQUAL*)) (cadr b))) nil)
   (PIPE:CreateBlockDef (strcat "P31-RT-" (car r) "x" (car b) "-F") "RT" "F"
     (append (cdr (assoc (car r) *PIPE-TEE-EQUAL*)) (list (cadr (assoc (car b) *PIPE-TEE-EQUAL*)) (cadr b))) nil)))
 (princ))
'@
Send ($run -replace "`r?`n", ' ')
Start-Sleep -Seconds 4
$bad = 0; $n = @{ 'RED-S' = 0; 'ERED-S' = 0; 'RT-S' = 0; 'RT-F' = 0 }; $seen = @{}
foreach ($blk in $doc.Blocks) {
    $nm = $blk.Name
    if ($nm -notlike 'P31-*') { continue }
    $p = $nm.Split('-'); $kind = $p[1]; $combo = $p[2]; $v = $p[3]
    $big = $combo.Split('x')[0]; $sm = $combo.Split('x')[1]
    $n["$kind-$v"]++; $seen["$kind-$combo"] = 1
    $ents = @(foreach ($e in $blk) { $e })
    $poly = @($ents | Where-Object { $_.ObjectName -eq 'AcDbPolyline' })
    $hid = @($ents | Where-Object { $_.ObjectName -eq 'AcDbLine' -and $_.Color -eq 2 }).Count
    if ($kind -eq 'RED' -or $kind -eq 'ERED') {
        $H = $REDH[$big]; $ro1 = $OD[$big] / 2; $ro2 = $OD[$sm] / 2
        $ok = $poly.Count -eq 1 -and $hid -ge 2 -and $REDH.ContainsKey($big)
        if ($ok) {
            # PowerShell names are case-insensitive: never call this $c (it would overwrite the tee $C)
            $xy = $poly[0].Coordinates; $pts = @(for ($i = 0; $i -lt $xy.Count; $i += 2) { ,@($xy[$i], $xy[$i + 1]) })
            $L = @($pts | Where-Object { Near $_[0] 0 } | ForEach-Object { $_[1] } | Sort-Object)
            $R = @($pts | Where-Object { Near $_[0] $H } | ForEach-Object { $_[1] } | Sort-Object)
            $wantR = if ($kind -eq 'RED') { @(-$ro2, $ro2) } else { @(-$ro1, (2 * $ro2 - $ro1)) }
            $ok = $pts.Count -eq 4 -and $L.Count -eq 2 -and $R.Count -eq 2 -and (Near $L[0] (-$ro1)) -and (Near $L[1] $ro1) -and (Near $R[0] $wantR[0]) -and (Near $R[1] $wantR[1])
            if ($combo -eq '50Ax40A' -or $combo -eq '300Ax250A') { "{0}: length H {1} (KS/JIS {2}), large end y {3:N2}..{4:N2}, small end y {5:N2}..{6:N2}, hidden pieces {7}" -f $nm, ($pts | ForEach-Object { $_[0] } | Measure-Object -Maximum).Maximum, $H, $L[0], $L[1], $R[0], $R[1], $hid }
        }
        if (-not $ok) { $bad++; "FAIL $nm polylines=$($poly.Count) hidden=$hid" }
    } elseif ($kind -eq 'RT') {
        $C = $TEEC[$big]; $M = $RTM[$combo]; $rb = $OD[$sm] / 2
        if ($null -eq $M) { $bad++; "FAIL $nm not a KS/JIS reducing tee"; continue }
        if ($v -eq 'S') {
            $mn = $null; $mx = $null; $poly[0].GetBoundingBox([ref]$mn, [ref]$mx)
            $xy = $poly[0].Coordinates; $top = @(@(for ($i = 0; $i -lt $xy.Count; $i += 2) { if (Near $xy[$i + 1] $M) { $xy[$i] } }) | Sort-Object)
            $ok = $poly.Count -eq 1 -and (Near $mn[0] (-$C)) -and (Near $mx[0] $C) -and (Near $mx[1] $M) -and $top.Count -eq 2 -and (Near $top[0] (-$rb)) -and (Near $top[1] $rb)
            if ($combo -eq '100Ax50A' -or $combo -eq '300Ax125A') { "{0}: run {1:N1} (2C), branch end {2} (KS/JIS M {3}), branch width {4:N1}" -f $nm, ($mx[0] - $mn[0]), $mx[1], $M, ($top[1] - $top[0]) }
            if (-not $ok) { $bad++; "FAIL $nm bbox x $($mn[0])..$($mx[0]) top $($mx[1]) vs C $C M $M" }
        } else {
            $circ = @($ents | Where-Object { $_.ObjectName -eq 'AcDbCircle' })
            $ln = @($ents | Where-Object { $_.ObjectName -eq 'AcDbLine' -and $_.Color -eq 256 })
            $xs = @($ln | ForEach-Object { $_.StartPoint[0]; $_.EndPoint[0] } | Sort-Object)
            $ok = $circ.Count -eq 1 -and (Near $circ[0].Radius $rb) -and $ln.Count -eq 4 -and (Near $xs[0] (-$C)) -and (Near $xs[-1] $C)
            if (-not $ok) { $bad++; "FAIL $nm front circles=$($circ.Count) lines=$($ln.Count)" }
        }
    }
}
$missing = @($RTM.Keys | Where-Object { -not $seen.ContainsKey("RT-$_") })
if ($n['RED-S'] -ne $REDN -or $n['ERED-S'] -ne $REDN -or $n['RT-S'] -ne $RTM.Count -or $missing.Count) { $bad++; "FAIL block count: expected $REDN reducer combos and $($RTM.Count) reducing tees, missing RT: $($missing -join ',')" }
"blocks: " + (($n.GetEnumerator() | Sort-Object Name | ForEach-Object { "$($_.Name) $($_.Value)" }) -join ', ') + "; failures $bad"
} finally { if ($doc) { $doc.Close($false); 'closed test doc' } }
