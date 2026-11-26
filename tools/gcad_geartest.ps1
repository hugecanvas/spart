# Live GstarCAD check of SPGear v1.1: loads the deployed SPGear.lsp/.dcl in a NEW drawing of the
# background GstarCAD, builds front and side blocks for every table module and z = 12/20/40, and
# reads the entities back through COM (circles and line colours per ISO 2203 simplified form).
$ErrorActionPreference = 'Stop'
$app = [Runtime.InteropServices.Marshal]::GetActiveObject('GStarCAD.Application')
$doc = $app.Documents.Add(); Start-Sleep -Milliseconds 1500
function Send($s) { $doc.SendCommand($s + "`n"); Start-Sleep -Milliseconds 400 }
try {
Send '(load "SPGear.lsp")'
Send '(setvar "USERS1" (if *GER-THNCOLOR* "v1.1" "OLD"))'
"loaded: $($doc.GetVariable('USERS1'))"
Send '(setvar "USERS2" (itoa (load_dialog "SPGear.dcl")))'
"load_dialog SPGear.dcl -> $($doc.GetVariable('USERS2'))"
$mk = @'
(defun G34:Blk (bn vt dims)
  (entmake (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin") (cons 2 bn) '(70 . 0) '(10 0.0 0.0 0.0) (cons 3 bn) '(1 . "")))
  (GER:DrawByType vt dims)
  (entmake (list '(0 . "ENDBLK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockEnd"))))
'@
Send ($mk -replace "`r?`n", ' ')
$run = @'
(progn (setq G34:i 0)
 (foreach row *GER-MODULE*
  (foreach z '(12 20 40)
   (setq G34:d (list (cadr row) z (* 10.0 (cadr row)) 0.0))
   (G34:Blk (strcat "G34F-" (itoa G34:i) "-" (itoa z)) "F" G34:d)
   (G34:Blk (strcat "G34S-" (itoa G34:i) "-" (itoa z)) "S2" G34:d))
  (setq G34:i (1+ G34:i))) (princ))
'@
Send ($run -replace "`r?`n", ' ')
Start-Sleep -Seconds 2
$mods = 0.5, 0.8, 1.0, 1.25, 1.5, 2.0, 2.5, 3.0, 4.0, 5.0, 6.0, 8.0, 10.0, 12.0, 16.0, 20.0
$bad = 0; $nF = 0; $nS = 0
foreach ($blk in $doc.Blocks) {
    $nm = $blk.Name
    if ($nm -notlike 'G34?-*') { continue }
    $parts = $nm.Split('-'); $m = $mods[[int]$parts[1]]; $z = [int]$parts[2]
    $d = $m * $z; $da = $d + 2 * $m; $df = $d - 2.5 * $m
    $ents = @(foreach ($e in $blk) { $e })
    if ($parts[0] -eq 'G34F') {
        $nF++
        $circ = @($ents | Where-Object { $_.ObjectName -eq 'AcDbCircle' })
        $tip = @($circ | Where-Object { $_.Color -ne 1 -and $_.Color -ne 3 -and [Math]::Abs($_.Radius - $da / 2) -lt 1e-6 })
        $pitch = @($circ | Where-Object { $_.Color -eq 1 -and [Math]::Abs($_.Radius - $d / 2) -lt 1e-6 })
        $root = @($circ | Where-Object { $_.Color -eq 3 -and [Math]::Abs($_.Radius - $df / 2) -lt 1e-6 })
        if ($tip.Count -ne 1 -or $pitch.Count -ne 1 -or $root.Count -ne 1) { $bad++; "FAIL $nm tip=$($tip.Count) pitch=$($pitch.Count) root=$($root.Count)" }
        if ($nm -eq 'G34F-5-20') { "{0} (m2 z20): tip circle {1} thick, pitch circle {2} red, root circle {3} green" -f $nm, ($tip[0].Radius * 2), ($pitch[0].Radius * 2), ($root[0].Radius * 2) }
    } else {
        $nS++
        $lines = @($ents | Where-Object { $_.ObjectName -eq 'AcDbLine' })
        $pl = @($lines | Where-Object { $_.Color -eq 1 -and [Math]::Abs([Math]::Abs($_.StartPoint[1]) - $d / 2) -lt 1e-6 })
        $up = @($pl | Where-Object { $_.StartPoint[1] -gt 0 }).Count; $dn = @($pl | Where-Object { $_.StartPoint[1] -lt 0 }).Count
        $rl = @($lines | Where-Object { [Math]::Abs([Math]::Abs($_.StartPoint[1]) - $df / 2) -lt 1e-6 -and [Math]::Abs($_.StartPoint[1] - $_.EndPoint[1]) -lt 1e-9 })
        $rlGreen = @($rl | Where-Object { $_.Color -eq 3 }).Count
        $poly = @($ents | Where-Object { $_.ObjectName -eq 'AcDbPolyline' })[0]
        $mn = $null; $mx = $null
        $poly.GetBoundingBox([ref]$mn, [ref]$mx); $hgt = $mx[1] - $mn[1]
        if ($up -lt 1 -or $dn -lt 1 -or $rl.Count -ne 2 -or $rlGreen -ne 2 -or [Math]::Abs($hgt - $da) -gt 1e-6) { $bad++; "FAIL $nm pitch up/down=$up/$dn root=$($rl.Count) green=$rlGreen height=$hgt" }
        if ($nm -eq 'G34S-5-20') { "{0} (m2 z20): outline height {1}, pitch line pieces up/down {2}/{3} (red), root lines {4} of {5} green" -f $nm, $hgt, $up, $dn, $rlGreen, $rl.Count }
    }
}
"front blocks $nF, side blocks $nS, failures $bad"
} finally { $doc.Close($false); 'closed test doc' }
