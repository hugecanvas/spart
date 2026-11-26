# Live GstarCAD check of SPChain v1.1: loads an SPChain.lsp (CP949) in a NEW drawing of the background GstarCAD,
# builds the section and a 4-pitch side view of every standard chain (plus one custom chain whose roller is larger
# than its plates) with the module's own CHN:DrawByType, the same BLOCK/ENDBLK records as CHN:MakeBlockAndInsert,
# then reads every block back through COM and compares it with the Tsubaki RS values below.
param([string]$Lsp = '')
$ErrorActionPreference = 'Stop'
if (-not $Lsp) { $Lsp = ((Resolve-Path (Join-Path $PSScriptRoot '..\build\SPChain.lsp')).Path -replace '\\', '/') }
function Send($s) { $doc.SendCommand($s + "`n"); Start-Sleep -Milliseconds 400 }
function Near($a, $b) { [Math]::Abs($a - $b) -lt 1e-4 }
# No: p, d1 (roller/bush), d2 (pin), plate height, inner width b1, plate thickness, pin length (2 x L1)
# PowerShell names are case-insensitive: keep every variable name distinct ($tk for thickness, not $t/$T)
$REF = @{ '25' = @(6.35, 3.30, 2.31, 5.84, 3.18, 0.74, 7.6); '35' = @(9.525, 5.08, 3.59, 9.00, 4.78, 1.25, 11.7)
  '40' = @(12.70, 7.92, 3.97, 12.00, 7.95, 1.50, 16.5); '50' = @(15.875, 10.16, 5.09, 15.00, 9.53, 2.00, 20.6)
  '60' = @(19.05, 11.91, 5.96, 18.10, 12.70, 2.40, 25.7); '80' = @(25.40, 15.88, 7.94, 24.10, 15.88, 3.20, 32.5)
  '100' = @(31.75, 19.05, 9.54, 30.10, 19.05, 4.00, 39.5); '120' = @(38.10, 22.23, 11.11, 36.20, 25.40, 4.80, 49.8)
  '140' = @(44.45, 25.40, 12.71, 42.20, 25.40, 5.60, 53.8); 'BIG' = @(50.0, 40.0, 10.0, 30.0, 20.0, 4.0, 40.0) }
$app = [Runtime.InteropServices.Marshal]::GetActiveObject('GStarCAD.Application')
# only the invisible automation instance has no drawing open; never touch a session with drawings
if ($app.Documents.Count -ne 0) { throw "GstarCAD instance has $($app.Documents.Count) drawing(s) open - not the background instance, stopping" }
$doc = $null
try {
$doc = $app.Documents.Add(); Start-Sleep -Milliseconds 1500
Send "(load `"$Lsp`")"
Send '(setvar "USERS1" (if (= (length (car *CHN-CHAIN*)) 8) (strcat "v1.1 table, No.40 = " (vl-princ-to-string (assoc "40" *CHN-CHAIN*))) "OLD 4-value table"))'
"loaded $Lsp : $($doc.GetVariable('USERS1'))"
$run = @'
(progn
 (defun C11:Blk (nm vt dims L)
  (entmake (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin")
    (cons 2 nm) '(70 . 0) '(10 0.0 0.0 0.0) (cons 3 nm) '(1 . "")))
  (CHN:DrawByType vt dims L)
  (entmake (list '(0 . "ENDBLK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockEnd"))))
 (foreach r *CHN-CHAIN*
  (C11:Blk (strcat "C11-" (car r) "-SEC") "S2" (cdr r) 0.0)
  (C11:Blk (strcat "C11-" (car r) "-SIDE") "T2" (cdr r) (* 4.0 (cadr r))))
 (C11:Blk "C11-BIG-SEC" "S2" (list 50.0 40.0 10.0 30.0 20.0 4.0 40.0) 0.0)
 (princ))
'@
Send ($run -replace "`r?`n", ' ')
Start-Sleep -Seconds 3
$bad = 0; $nsec = 0; $nside = 0
foreach ($blk in $doc.Blocks) {
    $nm = $blk.Name
    if ($nm -notlike 'C11-*') { continue }
    $parts = $nm.Split('-'); $no = $parts[1]; $kind = $parts[2]; $v = $REF[$no]
    $ents = @(foreach ($e in $blk) { $e })
    $pitch = $v[0]; $rr = $v[1] / 2; $rp = $v[2] / 2; $hh = $v[3] / 2; $a1 = $v[4] / 2; $tk = $v[5]; $a2 = $a1 + $tk; $a3 = $a2 + $tk; $lp = $v[6] / 2
    $out = @($ents | Where-Object { $_.ObjectName -eq 'AcDbLine' -and $_.Color -eq 256 })
    if ($kind -eq 'SEC') {
        $nsec++
        $hat = @($ents | Where-Object { $_.ObjectName -eq 'AcDbLine' -and $_.Color -eq 8 })
        $ctr = @($ents | Where-Object { $_.ObjectName -eq 'AcDbLine' -and $_.Color -eq 1 })
        $xs = @($out | ForEach-Object { $_.StartPoint[0]; $_.EndPoint[0] } | Sort-Object); $ys = @($out | ForEach-Object { $_.StartPoint[1]; $_.EndPoint[1] } | Sort-Object)
        $width = $xs[-1] - $xs[0]; $height = $ys[-1] - $ys[0]
        # plate side faces: a vertical outline line at |x| = a1 / a2 / a3 from |y| = rp to hh, above and below the pin, both sides
        $faces = 0
        foreach ($sx in 1, -1) { foreach ($xx in $a1, $a2, $a3) { foreach ($sy in 1, -1) {
            if (@($out | Where-Object { (Near $_.StartPoint[0] ($sx * $xx)) -and (Near $_.EndPoint[0] ($sx * $xx)) -and
                 (Near ([Math]::Min($sy * $_.StartPoint[1], $sy * $_.EndPoint[1])) $rp) -and (Near ([Math]::Max($sy * $_.StartPoint[1], $sy * $_.EndPoint[1])) $hh) }).Count -eq 1) { $faces++ } } } }
        $roller = @($out | Where-Object { (Near ([Math]::Abs($_.StartPoint[1])) $rr) -and (Near $_.StartPoint[1] $_.EndPoint[1]) -and (Near ([Math]::Abs($_.EndPoint[0] - $_.StartPoint[0])) (2 * $a1)) }).Count
        $pinl = @($out | Where-Object { (Near ([Math]::Abs($_.StartPoint[1])) $rp) -and (Near $_.StartPoint[1] $_.EndPoint[1]) -and (Near ([Math]::Abs($_.EndPoint[0] - $_.StartPoint[0])) (2 * $lp)) }).Count
        $inpin = @($hat | Where-Object { [Math]::Abs($_.StartPoint[1]) -lt $rp - 1e-6 -or [Math]::Abs($_.EndPoint[1]) -lt $rp - 1e-6 }).Count
        $wantH = 2 * [Math]::Max($hh, $rr)
        $ok = (Near $width (2 * $lp)) -and (Near $height $wantH) -and $faces -eq 12 -and $roller -eq 2 -and $pinl -eq 2 -and $hat.Count -ge 10 -and $inpin -eq 0 -and $ctr.Count -ge 4
        if ($no -eq '40' -or $no -eq '140' -or $no -eq 'BIG') { "{0}: {1:N2} x {2:N2} (pin length {3}, plate height {4}), plate faces {5}/12, roller lines {6}, pin lines {7}, hatch lines {8} (none inside the pin), centre pieces {9}" -f $nm, $width, $height, (2 * $lp), (2 * $hh), $faces, $roller, $pinl, $hat.Count, $ctr.Count }
        if (-not $ok) { $bad++; "FAIL $nm width $width height $height faces $faces roller $roller pin $pinl hatch $($hat.Count) inpin $inpin centre $($ctr.Count)" }
    } else {
        $nside++
        $circ = @($ents | Where-Object { $_.ObjectName -eq 'AcDbCircle' })
        $ys = @($out | ForEach-Object { $_.StartPoint[1] } | Sort-Object)
        $ok = $circ.Count -eq 5 -and @($circ | Where-Object { Near $_.Radius $rr }).Count -eq 5 -and $out.Count -eq 2 -and (Near $ys[0] (-$hh)) -and (Near $ys[-1] $hh)
        if ($no -eq '40') { "{0}: rollers {1} x dia {2}, plate lines at y = {3} / {4}" -f $nm, $circ.Count, (2 * $circ[0].Radius), $ys[0], $ys[-1] }
        if (-not $ok) { $bad++; "FAIL $nm circles $($circ.Count) lines $($out.Count) y $($ys -join ',')" }
    }
}
if ($nsec -ne 10 -or $nside -ne 9) { $bad++; "FAIL block count: sections $nsec (want 10), sides $nside (want 9)" }
"blocks: sections $nsec, side views $nside; failures $bad"
} finally { if ($doc) { $doc.Close($false); 'closed test doc' } }
