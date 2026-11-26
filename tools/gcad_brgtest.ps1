# GstarCAD live test for SPBearing v3.4 unit-bearing views.
# Opens a NEW drawing in the running GstarCAD (the user's open drawing is not touched),
# builds one block per (unit, view) with BRG:DrawByType, inserts them, then reads each
# block definition back through COM and compares the view extents (centre lines excluded).
param([string]$OutDwg)
$ErrorActionPreference = 'Stop'

$app = $null
foreach ($pid_ in 'GStarCAD.Application.26', 'GStarCAD.Application') {
    try { $app = [Runtime.InteropServices.Marshal]::GetActiveObject($pid_); break } catch {}
}
if (-not $app) { throw 'GstarCAD COM object not reachable' }
"GstarCAD: $($app.Name) $($app.Version)"
$userDoc = $app.ActiveDocument.Name

$doc = $app.Documents.Add()
Start-Sleep -Milliseconds 1500
"test doc: $($doc.Name) (user doc kept: $userDoc)"

function Send($s) { $doc.SendCommand($s + "`n"); Start-Sleep -Milliseconds 400 }

Send '(load "SPBearing.lsp")'
Send '(setq T34:ver (if BRG:FlangeProfile "v3.4" "OLD"))'
$lisp = @'
(defun T34:Make (kind nm dims vt x y / bn)
  (setq bn (strcat "T34-" nm "-" vt))
  (entmake (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin") (cons 2 bn) '(70 . 0) '(10 0.0 0.0 0.0) (cons 3 bn) '(1 . "")))
  (BRG:DrawByType kind vt dims)
  (entmake (list '(0 . "ENDBLK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockEnd")))
  (entmake (list '(0 . "INSERT") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockReference") (cons 2 bn) (list 10 x y 0.0) '(41 . 1.0) '(42 . 1.0) '(43 . 1.0) '(50 . 0.0)))
)
'@
Send ($lisp -replace "`r?`n", ' ')
$run = @'
(progn
 (setq T34:x 0.0)
 (foreach c (list (list "UCP" *BRG-UCP*) (list "UCF" *BRG-UCF*) (list "UCFL" *BRG-UCFL*))
  (foreach row (cadr c)
   (T34:Make (car c) (car row) (cdr row) "F" T34:x 0.0)
   (T34:Make (car c) (car row) (cdr row) "S2" (+ T34:x 400.0) 0.0)
   (T34:Make (car c) (car row) (cdr row) "T2" T34:x 400.0)
   (setq T34:x (+ T34:x 1000.0))))
 (princ))
'@
Send ($run -replace "`r?`n", ' ')
Start-Sleep -Seconds 3
$ver = $doc.GetVariable('USERS1')
Send '(setvar "USERS1" T34:ver)'
"loaded version flag: $($doc.GetVariable('USERS1'))"

# read back block definitions
$res = @{}
foreach ($blk in $doc.Blocks) {
    $n = $blk.Name
    if ($n -notlike 'T34-*') { continue }
    $minx = 1e9; $miny = 1e9; $maxx = -1e9; $maxy = -1e9; $cnt = 0; $circ = 0
    foreach ($e in $blk) {
        if ($e.Color -eq 1) { continue }   # centre lines
        $mn = $null; $mx = $null
        $e.GetBoundingBox([ref]$mn, [ref]$mx)
        $minx = [Math]::Min($minx, $mn[0]); $miny = [Math]::Min($miny, $mn[1])
        $maxx = [Math]::Max($maxx, $mx[0]); $maxy = [Math]::Max($maxy, $mx[1]); $cnt++
        if ($e.ObjectName -eq 'AcDbCircle') { $circ++ }
    }
    $res[$n] = [pscustomobject]@{ minx = $minx; miny = $miny; maxx = $maxx; maxy = $maxy; n = $cnt; circles = $circ }
}
"blocks read: $($res.Count)"

$fail = 0; $checked = 0
$names = $res.Keys | Where-Object { $_ -like '*-F' } | ForEach-Object { $_.Substring(4, $_.Length - 6) } | Sort-Object
foreach ($nm in $names) {
    $F = $res["T34-$nm-F"]; $S = $res["T34-$nm-S2"]; $T = $res["T34-$nm-T2"]
    $checked++
    $msgs = @()
    if ([Math]::Abs($F.maxy - $S.maxy) -gt 0.05 -or [Math]::Abs($F.miny - $S.miny) -gt 0.05) { $msgs += ("height F {0:N1}~{1:N1} vs S {2:N1}~{3:N1}" -f $F.miny, $F.maxy, $S.miny, $S.maxy) }
    if ([Math]::Abs($F.maxx - $T.maxx) -gt 0.05 -or [Math]::Abs($F.minx - $T.minx) -gt 0.05) { $msgs += ("width F {0:N1}~{1:N1} vs T {2:N1}~{3:N1}" -f $F.minx, $F.maxx, $T.minx, $T.maxx) }
    if ([Math]::Abs(($S.maxx - $S.minx) - ($T.maxy - $T.miny)) -gt 0.05) { $msgs += ("depth S {0:N1} vs T {1:N1}" -f ($S.maxx - $S.minx), ($T.maxy - $T.miny)) }
    if ($S.circles -gt 0) { $msgs += "side has $($S.circles) circles" }
    if ($msgs.Count) { $fail++; "FAIL $nm : " + ($msgs -join '; ') }
    if ($nm -in 'UCP205', 'UCF205', 'UCFL205') {
        "{0,-8} F {1,7:N1} {2,7:N1} {3,7:N1} {4,7:N1} | S {5,7:N1} {6,7:N1} {7,7:N1} {8,7:N1} | T {9,7:N1} {10,7:N1} {11,7:N1} {12,7:N1}" -f $nm, $F.minx, $F.miny, $F.maxx, $F.maxy, $S.minx, $S.miny, $S.maxx, $S.maxy, $T.minx, $T.miny, $T.maxx, $T.maxy
    }
}
"checked $checked units, failed $fail"

$doc.SendCommand("_.ZOOM _E`n"); Start-Sleep -Milliseconds 500
$doc.SaveAs($OutDwg)
"saved $OutDwg"
$doc.Close($false)
"closed test doc; active now: $($app.ActiveDocument.Name)"
