# Live GstarCAD check for spart-kozf : SPBolt v1.1 (spring washer M3-M5 outer dia), SPBearing v3.5 (unit tables,
# 21 cells), SPPipe v3.2 (250A / 300A wall thickness).
# Loads SPBolt / SPBearing / SPPipe .lsp from -Dir (default ..\build, CP949) into a NEW drawing of the background
# GstarCAD instance, builds blocks with each module's own draw function, reads them back through COM and compares
# the geometry with the table values that GstarCAD loaded. Stops when the attached instance already has a drawing
# open (then it is not the background instance). The test drawing is closed without saving.
param([string]$Dir = '')
$ErrorActionPreference = 'Stop'
if (-not $Dir) { $Dir = (Resolve-Path (Join-Path $PSScriptRoot '..\build')).Path }
$Dir = $Dir -replace '\\', '/'

$app = $null
foreach ($progId in 'GStarCAD.Application.26', 'GStarCAD.Application') {
    try { $app = [Runtime.InteropServices.Marshal]::GetActiveObject($progId); break } catch {}
}
if (-not $app) { throw 'GstarCAD COM object not reachable' }
if ($app.Documents.Count -ne 0) { throw "GstarCAD instance has $($app.Documents.Count) drawing(s) open - not the background instance, stopping" }

$script:nChk = 0; $script:nFail = 0
function Check($ok, $msg) { $script:nChk++; if (-not $ok) { $script:nFail++; "FAIL  $msg" } }
function Near($a, $b, $tol = 0.01) { [math]::Abs([double]$a - [double]$b) -le $tol }

$doc = $app.Documents.Add()
Start-Sleep -Milliseconds 1500
try {
    function Send($s) { $doc.SendCommand($s + "`n"); Start-Sleep -Milliseconds 400 }
    function Get1($expr) { Send "(setvar `"USERS1`" (vl-princ-to-string $expr))"; $doc.GetVariable('USERS1') }
    function Row($expr) {
        # "(UCF205 25 95 27.0 ...)" -> name + doubles
        $txt = (Get1 $expr).Trim('(', ')', ' ')
        $parts = $txt -split '\s+'
        return , (@($parts[0]) + @($parts[1..($parts.Count - 1)] | ForEach-Object { [double]$_ }))
    }

    foreach ($f in 'SPBolt', 'SPBearing', 'SPPipe') { Send "(load `"$Dir/$f.lsp`")" }
    "loaded from $Dir"

    $lisp = @'
(defun KZ:Blk (bn expr)
  (entmake (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin") (cons 2 bn) '(70 . 0) '(10 0.0 0.0 0.0) (cons 3 bn) '(1 . "")))
  (eval expr)
  (entmake (list '(0 . "ENDBLK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockEnd"))))
'@
    Send ($lisp -replace "`r?`n", ' ')
    $run = @'
(progn
 (foreach nm '("M3" "M4" "M5" "M6")
   (KZ:Blk (strcat "KZ-SW-" nm "-F") (list 'BLT:DrawByType "SW" "F" (list 'quote (cdr (assoc nm *BLT-SWASHER*))) 40.0 nil)))
 (foreach c (list (list "UCP" *BRG-UCP*) (list "UCF" *BRG-UCF*) (list "UCFL" *BRG-UCFL*))
   (foreach row (cadr c)
     (foreach vt '("F" "S2" "T2")
       (KZ:Blk (strcat "KZ-" (car row) "-" vt) (list 'BRG:DrawByType (car c) vt (list 'quote (cdr row)))))))
 (foreach nm '("250A" "300A")
   (KZ:Blk (strcat "KZ-P-" nm "-S2") (list 'PIPE:DrawByType "P" "S2" (list 'quote (cdr (assoc nm *PIPE-DATA*))) 300.0))
   (KZ:Blk (strcat "KZ-EL-" nm "-T2") (list 'PIPE:DrawByType "EL90L" "T2" (list 'quote (cdr (assoc nm *PIPE-ELBOW-90LR*))) 0.0)))
 (princ))
'@
    Send ($run -replace "`r?`n", ' ')
    Start-Sleep -Seconds 3

    function Geo($bn) {
        $g = @{ circles = @(); lines = @(); polys = @(); n = 0; minx = 1e9; miny = 1e9; maxx = -1e9; maxy = -1e9 }
        $blk = $null
        try { $blk = $doc.Blocks.Item($bn) } catch { return $null }
        foreach ($e in $blk) {
            $g.n++
            $col = $e.Color
            switch ($e.ObjectName) {
                'AcDbCircle'   { $ctr = $e.Center; $g.circles += , @($ctr[0], $ctr[1], $e.Radius, $col) }
                'AcDbArc'      { $ctr = $e.Center; $g.circles += , @($ctr[0], $ctr[1], $e.Radius, $col) }
                'AcDbLine'     { $sp = $e.StartPoint; $ep = $e.EndPoint; $g.lines += , @($sp[0], $sp[1], $ep[0], $ep[1], $col) }
                'AcDbPolyline' { $g.polys += , @([double[]]$e.Coordinates) }
            }
            if ($col -ne 1 -and $col -ne 8) {
                $mn = $null; $mx = $null; $e.GetBoundingBox([ref]$mn, [ref]$mx)
                if ($mn[0] -lt $g.minx) { $g.minx = $mn[0] }; if ($mn[1] -lt $g.miny) { $g.miny = $mn[1] }
                if ($mx[0] -gt $g.maxx) { $g.maxx = $mx[0] }; if ($mx[1] -gt $g.maxy) { $g.maxy = $mx[1] }
            }
        }
        $g
    }
    # is there a closed polyline whose x-set is {x1,x2} and y-set is {y1,y2} (a rectangle)?
    function HasRect($g, $x1, $y1, $x2, $y2) {
        foreach ($co in $g.polys) {
            if ($co.Count -ne 8) { continue }
            $xs = @($co[0], $co[2], $co[4], $co[6]); $ys = @($co[1], $co[3], $co[5], $co[7])
            $okx = ($xs | Where-Object { (Near $_ $x1) -or (Near $_ $x2) }).Count -eq 4
            $oky = ($ys | Where-Object { (Near $_ $y1) -or (Near $_ $y2) }).Count -eq 4
            if ($okx -and $oky) { return $true }
        }
        $false
    }

    # ---- 1. spring washer: front height = outer dia D ----
    $expD = @{ M3 = 5.9; M4 = 7.6; M5 = 9.2; M6 = 12.2 }
    foreach ($nm in 'M3', 'M4', 'M5', 'M6') {
        $r = Row "(assoc `"$nm`" *BLT-SWASHER*)"
        Check (Near $r[2] $expD[$nm]) "SW $nm table D $($r[2]) <> $($expD[$nm])"
        $g = Geo "KZ-SW-$nm-F"
        Check ($null -ne $g -and (Near ($g.maxy - $g.miny) $expD[$nm] 0.02)) "SW $nm front height $($g.maxy - $g.miny) <> D $($expD[$nm])"
        "SW $nm : table D $($r[2]), front height {0:N2}" -f ($g.maxy - $g.miny)
    }

    # ---- 2. unit bearings: every row, 3 views ----
    # cells changed in v3.5 (unit, field index in the row incl. name, new value)
    $changed = @(
        @('UCP205', 5, 16), @('UCP206', 3, 48), @('UCP206', 4, 121),
        @('UCF205', 6, 16), @('UCF205', 7, 12), @('UCF206', 7, 12), @('UCF208', 3, 36), @('UCF208', 7, 16),
        @('UCF209', 5, 18), @('UCF209', 6, 22), @('UCF209', 7, 16), @('UCF210', 7, 16), @('UCF215', 7, 19),
        @('UCF216', 3, 58), @('UCF216', 7, 23),
        @('UCFL205', 8, 16), @('UCFL209', 6, 18), @('UCFL215', 8, 23), @('UCFL216', 6, 24), @('UCFL217', 8, 25), @('UCFL218', 8, 25))
    $tables = @{ UCP = '*BRG-UCP*'; UCF = '*BRG-UCF*'; UCFL = '*BRG-UCFL*' }
    $rows = @{}
    foreach ($kind in 'UCP', 'UCF', 'UCFL') {
        $names = (Get1 "(mapcar 'car $($tables[$kind]))").Trim('(', ')') -split '\s+'
        foreach ($nm in $names) { $rows[$nm] = @{ kind = $kind; v = (Row "(assoc `"$nm`" $($tables[$kind]))") } }
    }
    "unit rows loaded: $($rows.Count)"
    foreach ($ch in $changed) {
        $v = $rows[$ch[0]].v
        Check (Near $v[$ch[1]] $ch[2]) "$($ch[0]) field $($ch[1]) = $($v[$ch[1]]) (expected $($ch[2]))"
    }
    $blocks = 0
    foreach ($nm in ($rows.Keys | Sort-Object)) {
        $kind = $rows[$nm].kind; $v = $rows[$nm].v
        $gf = Geo "KZ-$nm-F"; $gs = Geo "KZ-$nm-S2"; $gt = Geo "KZ-$nm-T2"
        foreach ($pair in @(@('F', $gf), @('S2', $gs), @('T2', $gt))) {
            Check ($null -ne $pair[1] -and $pair[1].n -gt 0) "$nm $($pair[0]) block missing or empty"
            if ($null -ne $pair[1] -and $pair[1].n -gt 0) { $blocks++ }
        }
        if ($kind -eq 'UCP') {
            # (name bore L A J H1 H N N1 H2 B S)
            $L = $v[2]; $A = $v[3]; $J = $v[4]; $H1 = $v[5]; $N = $v[7]; $N1 = $v[8]
            Check (HasRect $gf (-$L / 2) 0 ($L / 2) $H1) "$nm F base L x H1 = $L x $H1 not found"
            $hx = @($gf.lines | Where-Object { $_[4] -eq 2 -and (Near $_[0] $_[2]) } | ForEach-Object { [math]::Round([math]::Abs($_[0]), 2) } | Sort-Object -Unique)
            $want = @([math]::Round($J / 2 - $N1 / 2, 2), [math]::Round($J / 2 + $N1 / 2, 2)) | Sort-Object
            Check (($hx -join ',') -eq ($want -join ',')) "$nm F slot hidden lines |x| = $($hx -join ',') (expected $($want -join ','))"
            Check (HasRect $gs (-$A / 2) 0 ($A / 2) $H1) "$nm S2 base A x H1 = $A x $H1 not found"
            # hidden lines are drawn as dash segments -> compare the set of x positions, not the count
            $sx = @($gs.lines | Where-Object { $_[4] -eq 2 -and (Near $_[0] $_[2]) } | ForEach-Object { [math]::Round($_[0], 2) } | Sort-Object -Unique)
            $wantS = @([math]::Round(-$N / 2, 2), [math]::Round($N / 2, 2))
            Check (($sx -join ',') -eq ($wantS -join ',')) "$nm S2 slot-width hidden lines x = $($sx -join ',') (expected $($wantS -join ','))"
        }
        else {
            if ($kind -eq 'UCF') { $L = $v[2]; $A = $v[3]; $J = $v[4]; $A1 = $v[5]; $N = $v[7]; $lat = $L / 2 }
            else { $Hs = $v[2]; $A = $v[4]; $J = $v[5]; $A1 = $v[6]; $N = $v[8]; $lat = $Hs / 2 }   # UCFL (name bore H L A J A1 A2 N A6 B S)
            # bolt holes = circles of radius N/2 off the shaft centre (201~204: bore 12 = N 12, the bore circle is not a hole)
            $holes = @($gf.circles | Where-Object { (Near $_[2] ($N / 2)) -and -not ((Near $_[0] 0) -and (Near $_[1] 0)) })
            if ($kind -eq 'UCF') {
                $okPos = @($holes | Where-Object { (Near ([math]::Abs($_[0])) ($J / 2)) -and (Near ([math]::Abs($_[1])) ($J / 2)) }).Count
                Check ($holes.Count -eq 4 -and $okPos -eq 4) "$nm F bolt holes r=N/2=$($N / 2): $($holes.Count) found, $okPos at (+-J/2,+-J/2)"
            }
            else {
                $okPos = @($holes | Where-Object { (Near ([math]::Abs($_[0])) ($J / 2)) -and (Near $_[1] 0) }).Count
                Check ($holes.Count -eq 2 -and $okPos -eq 2) "$nm F bolt holes r=N/2=$($N / 2): $($holes.Count) found, $okPos at (+-J/2,0)"
            }
            Check (HasRect $gs 0 (-$lat) $A1 $lat) "$nm S2 flange plate 0..A1=$A1 x +-$lat not found"
            if ($A -gt $A1) {
                $boss = @($gs.polys | Where-Object { $_.Count -eq 8 -and ((@($_[0], $_[2], $_[4], $_[6]) | Where-Object { (Near $_ $A1) -or (Near $_ $A) }).Count -eq 4) }).Count
                Check ($boss -ge 1) "$nm S2 housing boss A1..A = $A1..$A not found"
            }
        }
    }
    "unit blocks checked: $blocks"

    # ---- 3. pipe 250A / 300A : section circles OD/2 and OD/2 - t ----
    foreach ($nm in '250A', '300A') {
        $r = Row "(assoc `"$nm`" *PIPE-DATA*)"
        $exp = @{ '250A' = 6.4; '300A' = 7.0 }[$nm]
        Check (Near $r[2] $exp) "PIPE $nm table t $($r[2]) <> $exp"
        foreach ($bn in "KZ-P-$nm-S2", "KZ-EL-$nm-T2") {
            $g = Geo $bn
            $radii = @($g.circles | ForEach-Object { [math]::Round($_[2], 3) } | Sort-Object -Unique)
            $ro = [math]::Round($r[1] / 2, 3); $ri = [math]::Round($r[1] / 2 - $r[2], 3)
            Check (($radii -contains $ro) -and ($radii -contains $ri)) "$bn radii $($radii -join ',') (expected $ro and $ri)"
            "$bn : radii $($radii -join ', ')"
        }
    }
}
finally {
    $doc.Close($false)
    'closed test doc (not saved)'
}
"checks $script:nChk, failures $script:nFail"
