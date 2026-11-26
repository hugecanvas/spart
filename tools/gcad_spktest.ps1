# Live GstarCAD check of SPSprocket v1.1: loads the deployed SPSprocket.lsp/.dcl in a NEW drawing
# of the background GstarCAD, builds front and side blocks for every table chain and several tooth
# counts, and reads the entities back through COM (tip circle vs ISO 606, side pitch lines, thin root lines).
$ErrorActionPreference = 'Stop'
$app = [Runtime.InteropServices.Marshal]::GetActiveObject('GStarCAD.Application')
$doc = $app.Documents.Add(); Start-Sleep -Milliseconds 1500
function Send($s) { $doc.SendCommand($s + "`n"); Start-Sleep -Milliseconds 400 }
try {
Send '(load "SPSprocket.lsp")'
Send '(setvar "USERS1" (if *SPK-THNCOLOR* "v1.1" "OLD"))'
"loaded: $($doc.GetVariable('USERS1'))"
Send '(setvar "USERS2" (itoa (load_dialog "SPSprocket.dcl")))'
"load_dialog SPSprocket.dcl -> $($doc.GetVariable('USERS2'))"
$mk = @'
(defun S34:Blk (bn vt dims)
  (entmake (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin") (cons 2 bn) '(70 . 0) '(10 0.0 0.0 0.0) (cons 3 bn) '(1 . "")))
  (SPK:DrawByType vt dims)
  (entmake (list '(0 . "ENDBLK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockEnd"))))
'@
Send ($mk -replace "`r?`n", ' ')
$Ns = 9, 15, 20, 30, 45, 100
$run = @'
(progn
 (foreach row *SPK-CHAIN*
  (foreach N '(9 15 20 30 45 100)
   (setq S34:d (list (nth 1 row) (nth 2 row) N 10.0 0.0))
   (S34:Blk (strcat "S34F-" (car row) "-" (itoa N)) "F" S34:d)
   (S34:Blk (strcat "S34S-" (car row) "-" (itoa N)) "S2" S34:d))) (princ))
'@
Send ($run -replace "`r?`n", ' ')
Start-Sleep -Seconds 2
$chain = @{ '25' = 6.35, 3.30; '35' = 9.525, 5.08; '40' = 12.70, 7.92; '50' = 15.875, 10.16; '60' = 19.05, 11.91
            '80' = 25.40, 15.88; '100' = 31.75, 19.05; '120' = 38.10, 22.23; '140' = 44.45, 25.40 }
$bad = 0; $nF = 0; $nS = 0; $shown = 0
foreach ($blk in $doc.Blocks) {
    $nm = $blk.Name
    if ($nm -notlike 'S34?-*') { continue }
    $parts = $nm.Split('-'); $p = $chain[$parts[1]][0]; $dr = $chain[$parts[1]][1]; $N = [int]$parts[2]
    $th = [Math]::PI / $N
    $D = $p / [Math]::Sin($th); $Df = $D - $dr
    $lo = $D + $p * (1 - 1.6 / $N) - $dr; $hi = $D + 1.25 * $p - $dr
    $Do = $p * (0.6 + [Math]::Cos($th) / [Math]::Sin($th))
    $ents = @(foreach ($e in $blk) { $e })
    if ($parts[0] -eq 'S34F') {
        $nF++
        $circ = @($ents | Where-Object { $_.ObjectName -eq 'AcDbCircle' })
        $tip = ($circ | Where-Object { $_.Color -ne 1 -and $_.Color -ne 3 } | Measure-Object -Property Radius -Maximum).Maximum * 2
        $pitch = @($circ | Where-Object { $_.Color -eq 1 -and [Math]::Abs($_.Radius - $D / 2) -lt 1e-6 })
        $root = @($circ | Where-Object { $_.Color -eq 3 -and [Math]::Abs($_.Radius - $Df / 2) -lt 1e-6 })
        $ok = ($tip -ge $lo - 1e-6) -and ($tip -le $hi + 1e-6) -and ([Math]::Abs($tip - $Do) -lt 1e-6) -and $pitch.Count -eq 1 -and $root.Count -eq 1
        if (-not $ok) { $bad++; "FAIL $nm tip=$tip range=$lo..$hi Do=$Do pitch=$($pitch.Count) root=$($root.Count)" }
        if ($nm -eq 'S34F-40-20') { "{0}: tip circle {1:N2} (ISO 606 {2:N2}~{3:N2}, p(0.6+cot) {4:N2}), pitch circle red, root circle green {5:N2}" -f $nm, $tip, $lo, $hi, $Do, $Df }
    } else {
        $nS++
        $lines = @($ents | Where-Object { $_.ObjectName -eq 'AcDbLine' })
        $pl = @($lines | Where-Object { $_.Color -eq 1 -and [Math]::Abs([Math]::Abs($_.StartPoint[1]) - $D / 2) -lt 1e-6 })
        $up = @($pl | Where-Object { $_.StartPoint[1] -gt 0 }).Count; $dn = @($pl | Where-Object { $_.StartPoint[1] -lt 0 }).Count
        $rl = @($lines | Where-Object { $_.Color -eq 3 -and [Math]::Abs([Math]::Abs($_.StartPoint[1]) - $Df / 2) -lt 1e-6 })
        $poly = @($ents | Where-Object { $_.ObjectName -eq 'AcDbPolyline' })[0]
        $mn = $null; $mx = $null
        $poly.GetBoundingBox([ref]$mn, [ref]$mx); $hgt = $mx[1] - $mn[1]
        $ok = $up -ge 1 -and $dn -ge 1 -and $rl.Count -eq 2 -and [Math]::Abs($hgt - $Do) -lt 1e-6
        if (-not $ok) { $bad++; "FAIL $nm pitch up/down=$up/$dn root=$($rl.Count) height=$hgt" }
        if ($nm -eq 'S34S-40-20') { "{0}: outline height {1:N2}, pitch line pieces up/down {2}/{3} (red), root lines {4} (green)" -f $nm, $hgt, $up, $dn, $rl.Count }
    }
}
"front blocks $nF, side blocks $nS, failures $bad"
} finally { $doc.Close($false); 'closed test doc' }
