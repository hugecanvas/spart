# Live GstarCAD check of SPTap v1.2: loads the deployed SPTap.lsp/.dcl in a NEW drawing of the
# background GstarCAD, builds blind/thru/end-view blocks for every table size, and reads the
# entities back through COM (cone angle, thread-limit line, hatch start, end-view circles).
$ErrorActionPreference = 'Stop'
$app = [Runtime.InteropServices.Marshal]::GetActiveObject('GStarCAD.Application')
$doc = $app.Documents.Add(); Start-Sleep -Milliseconds 1500
function Send($s) { $doc.SendCommand($s + "`n"); Start-Sleep -Milliseconds 400 }
Send '(load "SPTap.lsp")'
Send '(setvar "USERS1" (if TAP:AutoEngage "v1.2" "OLD"))'
"loaded: $($doc.GetVariable('USERS1'))"
Send '(setvar "USERS2" (itoa (load_dialog "SPTap.dcl")))'
"load_dialog SPTap.dcl -> $($doc.GetVariable('USERS2'))"
$mk = @'
(defun T34:TapBlk (bn vt dims L blind eng)
  (entmake (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin") (cons 2 bn) '(70 . 0) '(10 0.0 0.0 0.0) (cons 3 bn) '(1 . "")))
  (TAP:DrawByType vt dims L blind eng T T)
  (entmake (list '(0 . "ENDBLK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockEnd"))))
'@
Send ($mk -replace "`r?`n", ' ')
$run = @'
(progn (setq T34:i 0)
 (foreach c (list (list "MC" *TAP-MC*) (list "MF" *TAP-MF*) (list "G" *TAP-G*) (list "RC" *TAP-RC*))
  (foreach row (cadr c)
   (setq T34:d (if (member (car c) (list "MC" "MF")) (list (nth 1 row) (nth 2 row) (nth 3 row))
                 (list (nth 2 row) (/ 25.4 (float (nth 1 row))) (nth 3 row) (nth 4 row))))
   (setq T34:e (TAP:AutoEngage (car T34:d) (nth 3 T34:d)))
   (T34:TapBlk (strcat "T34B-" (itoa T34:i)) "S2" T34:d 30.0 T T34:e)
   (T34:TapBlk (strcat "T34T-" (itoa T34:i)) "T2" T34:d 30.0 T T34:e)
   (T34:TapBlk (strcat "T34H-" (itoa T34:i)) "S2" T34:d (* 3.0 (car T34:d)) nil T34:e)
   (setq T34:i (1+ T34:i)))) (princ))
'@
Send ($run -replace "`r?`n", ' ')
Start-Sleep -Seconds 2
$bad = 0; $n = 0
foreach ($blk in $doc.Blocks) {
  $nm = $blk.Name
  if ($nm -like 'T34B-*') {
    $n++
    $lines = @(foreach ($e in $blk) { if ($e.ObjectName -eq 'AcDbLine') { $e } })
    # cone lines end on the axis at the deepest x
    $tip = ($lines | Where-Object { $_.Color -ne 1 -and $_.Color -ne 8 } | ForEach-Object { [Math]::Max($_.StartPoint[0], $_.EndPoint[0]) } | Measure-Object -Maximum).Maximum
    $cone = @($lines | Where-Object { $_.Color -ne 1 -and [Math]::Abs($_.EndPoint[1]) -lt 1e-6 -and [Math]::Abs($_.EndPoint[0] - $tip) -lt 1e-6 })
    $ang = if ($cone.Count) { $c = $cone[0]; 2 * [Math]::Atan2([Math]::Abs($c.StartPoint[1]), $c.EndPoint[0] - $c.StartPoint[0]) * 180 / [Math]::PI } else { 0 }
    $limit = @($lines | Where-Object { $_.Color -ne 1 -and $_.Color -ne 8 -and [Math]::Abs($_.StartPoint[0] - $_.EndPoint[0]) -lt 1e-6 -and [Math]::Abs($_.StartPoint[1] - $_.EndPoint[1]) -gt 0.1 })
    $hatch = @($lines | Where-Object { $_.Color -eq 8 })
    $hmin = ($hatch | ForEach-Object { [Math]::Min([Math]::Abs($_.StartPoint[1]), [Math]::Abs($_.EndPoint[1])) } | Measure-Object -Minimum).Minimum
    if ([Math]::Abs($ang - 118) -gt 2 -or $limit.Count -lt 1) { $bad++; "FAIL $nm angle=$([Math]::Round($ang,1)) limitLines=$($limit.Count)" }
    if ($n -le 2) { "$nm : cone angle {0:N1} deg, thread-limit lines {1}, hatch starts at |y|={2:N3}" -f $ang, $limit.Count, $hmin }
  }
  if ($nm -like 'T34T-*') {
    $full = @(foreach ($e in $blk) { if ($e.ObjectName -eq 'AcDbCircle') { $e } }).Count
    $arcs = @(foreach ($e in $blk) { if ($e.ObjectName -eq 'AcDbArc') { $e } }).Count
    if ($full -ne 1 -or $arcs -ne 1) { $bad++; "FAIL $nm circles=$full arcs=$arcs" }
  }
}
"blind sections checked: $n, failures: $bad"
$doc.Close($false); 'closed test doc'
