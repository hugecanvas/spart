# Live GstarCAD check for spart-7c2m : SPBolt v1.4 threaded rod (TR, "중길이볼트" - no head, full thread, 1 m).
# Starts a NEW hidden GstarCAD instance (never the user's windows), loads SPBolt (+ SPPreview) from -Dir
# (default ..\build, CP949), builds blocks with BLT:DrawByType and reads them back through COM.
#   - TR Front : one closed outline 0..L (chamfers to the root radius), two thin root lines over the full length,
#                no thread-end line, centre line beyond both ends; Top : outer circle + 3/4 root arc
#   - block names (BLT:BuildBlockName) and dialog arguments (BLT:DrawArgs, BLT:TypeInfo)
#   - the hex bolt block is the same as with -Old <dir of the previous build> (regression), when given
#   - the preview capture of a TR Front gives vectors (SPV:Capture)
# The test drawing is closed without saving and the instance is quit.
param([string]$Dir = '', [string]$Old = '')
$ErrorActionPreference = 'Stop'
if (-not $Dir) { $Dir = (Resolve-Path (Join-Path $PSScriptRoot '..\build')).Path }
$Dir = $Dir -replace '\\', '/'

$before = @(Get-Process gcad -ErrorAction SilentlyContinue | ForEach-Object Id)
$app = New-Object -ComObject GStarCAD.Application.26
Start-Sleep -Seconds 8
$newPid = @(Get-Process gcad -ErrorAction SilentlyContinue | ForEach-Object Id | Where-Object { $before -notcontains $_ })
if ($newPid.Count -ne 1 -or $app.Visible) { throw "no new hidden gcad process (new: $newPid, visible: $($app.Visible)) - stopping" }
foreach ($d in @($app.Documents)) {
    if ($d.FullName -or $d.ModelSpace.Count -gt 0) { throw "start drawing '$($d.Name)' is not an empty new drawing - stopping" }
    $d.Close($false)
}

$script:nChk = 0; $script:nFail = 0
function Check($ok, $msg) { $script:nChk++; if (-not $ok) { $script:nFail++; "FAIL  $msg" } }
function Near($a, $b, $tol = 0.001) { [math]::Abs([double]$a - [double]$b) -le $tol }

function Geo($doc, $bn) {
    $g = @{ lines = @(); polys = @(); circles = @(); arcs = @(); n = 0; sig = @() }
    $blk = $doc.Blocks.Item($bn)
    foreach ($e in $blk) {
        $g.n++
        switch ($e.ObjectName) {
            'AcDbLine' { $sp = $e.StartPoint; $ep = $e.EndPoint; $g.lines += , @($sp[0], $sp[1], $ep[0], $ep[1], $e.Color, $e.Layer)
                $g.sig += ('L {0:N3} {1:N3} {2:N3} {3:N3} {4} {5}' -f $sp[0], $sp[1], $ep[0], $ep[1], $e.Color, $e.Layer) }
            'AcDbPolyline' { $co = [double[]]$e.Coordinates; $g.polys += , @($co, $e.Closed)
                $g.sig += ('P ' + (($co | ForEach-Object { '{0:N3}' -f $_ }) -join ' ') + " $($e.Closed)") }
            'AcDbCircle' { $g.circles += , @($e.Radius, $e.Color); $g.sig += ('C {0:N3} {1}' -f $e.Radius, $e.Color) }
            'AcDbArc' { $g.arcs += , @($e.Radius, $e.StartAngle, $e.EndAngle, $e.Color); $g.sig += ('A {0:N3} {1:N3} {2:N3} {3}' -f $e.Radius, $e.StartAngle, $e.EndAngle, $e.Color) }
        }
    }
    $g
}

$doc = $app.Documents.Add()
Start-Sleep -Milliseconds 1500
try {
    function Send($s) { $doc.SendCommand($s + "`n"); Start-Sleep -Milliseconds 400 }
    function Get1($expr) { Send "(setvar `"USERS1`" (vl-princ-to-string $expr))"; $doc.GetVariable('USERS1') }
    $mk = '(defun T7:Blk (bn args) (entmake (list (quote (0 . "BLOCK")) (quote (100 . "AcDbEntity")) (quote (8 . "0")) (quote (100 . "AcDbBlockBegin")) (cons 2 bn) (quote (70 . 0)) (quote (10 0.0 0.0 0.0)) (cons 3 bn) (quote (1 . "")))) (apply (quote BLT:DrawByType) args) (entmake (list (quote (0 . "ENDBLK")) (quote (100 . "AcDbEntity")) (quote (8 . "0")) (quote (100 . "AcDbBlockEnd")))))'

    # ---- regression : hex bolt / wrench bolt / nut / washers with the OLD build, signatures kept ----
    $oldSig = @{}
    $reg = [ordered]@{
        'R-HB-F' = '(list "HB" "F" (cdr (assoc "M12" *BLT-HEXBOLT*)) 50.0 nil)'
        'R-HB-S2' = '(list "HB" "S2" (cdr (assoc "M12" *BLT-HEXBOLT*)) 80.0 T)'
        'R-HB-T2' = '(list "HB" "T2" (cdr (assoc "M12" *BLT-HEXBOLT*)) nil nil)'
        'R-WB-F' = '(list "WB" "F" (cdr (assoc "M10" *BLT-WRENCH*)) 40.0 nil)'
        'R-HN-T2' = '(list "HN" "T2" (cdr (assoc "M16" *BLT-HEXNUT*)) nil nil)'
        'R-SW-T2' = '(list "SW" "T2" (cdr (assoc "M8" *BLT-SWASHER*)) nil nil)'
    }
    if ($Old) {
        Send "(load `"$($Old -replace '\\','/')/SPBolt.lsp`")"
        Send '(BLT:LtLoad)'
        Send $mk
        foreach ($k in $reg.Keys) { Send "(T7:Blk `"OLD-$k`" $($reg[$k]))" }
        foreach ($k in $reg.Keys) { $oldSig[$k] = ((Geo $doc "OLD-$k").sig | Sort-Object) -join '|' }
        "old build loaded: $(Get1 '(if BLT:DrawThreadRod "has TR" "no TR")')"
    }

    Send "(load `"$Dir/SPPreview.lsp`")"
    Send "(load `"$Dir/SPBolt.lsp`")"
    Send '(BLT:LtLoad)'
    Send $mk
    Check ((Get1 '(if BLT:DrawThreadRod 1 0)') -eq '1') 'BLT:DrawThreadRod not defined (new build not loaded)'
    foreach ($k in $reg.Keys) { Send "(T7:Blk `"NEW-$k`" $($reg[$k]))" }
    if ($Old) {
        foreach ($k in $reg.Keys) {
            $ns = ((Geo $doc "NEW-$k").sig | Sort-Object) -join '|'
            Check ($ns -eq $oldSig[$k]) "$k differs from the old build"
        }
        "regression blocks compared: $($reg.Count)"
    }

    # ---- table ----
    $rows = (Get1 '(length *BLT-THDROD*)')
    Check ($rows -eq '16') "THDROD rows $rows"
    # metric rows that the hex bolt table also has must carry the same d and P (M33/M36 and W rows are TR only)
    $same = Get1 '(vl-every (quote (lambda (r) (or (not (assoc (car r) *BLT-HEXBOLT*)) (equal (list (nth 1 r) (nth 2 r)) (list (nth 1 (assoc (car r) *BLT-HEXBOLT*)) (nth 2 (assoc (car r) *BLT-HEXBOLT*))))))) *BLT-THDROD*)'
    Check ($same -eq 'T') "THDROD d/P differ from HEXBOLT table"

    # ---- TR geometry ----
    foreach ($nm in 'M6', 'M10', 'M24', 'M36', 'W3/8', 'W1/2') {
        foreach ($L in 1000.0, 2000.0, 350.0) {
            $bn = "TR-$($nm.Replace("/","-"))-$L"
            Send "(T7:Blk `"$bn`" (list `"TR`" `"F`" (cdr (assoc `"$nm`" *BLT-THDROD*)) $L T))"
            $dp = (Get1 "(cdr (assoc `"$nm`" *BLT-THDROD*))").Trim('(', ')') -split '\s+' | ForEach-Object { [double]$_ }
            $dia = $dp[0]; $pch = $dp[1]; $r = $dia / 2; $r3 = ($dia - 1.22687 * $pch) / 2; $c = $r - $r3
            $g = Geo $doc $bn
            Check ($g.polys.Count -eq 1 -and $g.polys[0][1]) "$bn closed outlines: $($g.polys.Count)"
            if ($g.polys.Count -eq 1) {
                $co = $g.polys[0][0]
                $xs = @(); $ys = @(); for ($i = 0; $i -lt $co.Count; $i += 2) { $xs += $co[$i]; $ys += $co[$i + 1] }
                Check ((Near ($xs | Measure-Object -Minimum).Minimum 0) -and (Near ($xs | Measure-Object -Maximum).Maximum $L)) "$bn outline x range"
                Check (Near ($ys | Measure-Object -Maximum).Maximum $r) "$bn outline top = r"
                $endY = @(for ($i = 0; $i -lt $xs.Count; $i++) { if ((Near $xs[$i] 0) -or (Near $xs[$i] $L)) { [math]::Abs($ys[$i]) } })
                Check (@($endY | Where-Object { -not (Near $_ $r3) }).Count -eq 0 -and $endY.Count -eq 4) "$bn end faces at root radius ($($endY -join ','))"
                $chx = @($xs | Where-Object { (Near $_ $c) -or (Near $_ ($L - $c)) }).Count
                Check ($chx -eq 4) "$bn 45 deg chamfer points: $chx"
            }
            $thin = @($g.lines | Where-Object { $_[4] -eq 3 })
            Check ($thin.Count -eq 2) "$bn thin root lines: $($thin.Count)"
            foreach ($ln in $thin) {
                Check ((Near ([math]::Min($ln[0], $ln[2])) 0) -and (Near ([math]::Max($ln[0], $ln[2])) $L) -and (Near ([math]::Abs($ln[1])) $r3)) "$bn root line not full length at r3"
            }
            $vert = @($g.lines | Where-Object { (Near $_[0] $_[2]) -and $_[5] -eq '0' })
            Check ($vert.Count -eq 0) "$bn has a thread-end (vertical) line"
            $ctr = @($g.lines | Where-Object { $_[5] -eq '02_CENTER' })
            Check ($ctr.Count -eq 1 -and ([math]::Min($ctr[0][0], $ctr[0][2])) -lt 0 -and ([math]::Max($ctr[0][0], $ctr[0][2])) -gt $L) "$bn centre line beyond both ends"
            Check ($g.n -eq 4) "$bn entity count $($g.n)"
        }
        $bt = "TR-$($nm.Replace("/","-"))-T2"
        Send "(T7:Blk `"$bt`" (list `"TR`" `"T2`" (cdr (assoc `"$nm`" *BLT-THDROD*)) nil nil))"
        $g = Geo $doc $bt
        Check ($g.circles.Count -eq 1 -and (Near $g.circles[0][0] $r)) "$bt outer circle"
        Check ($g.arcs.Count -eq 1 -and (Near $g.arcs[0][0] $r3) -and $g.arcs[0][3] -eq 3 -and (Near ($g.arcs[0][2] - $g.arcs[0][1]) (1.5 * [math]::PI) 0.001)) "$bt 3/4 root arc"
        Check (@($g.lines | Where-Object { $_[5] -eq '02_CENTER' }).Count -eq 2) "$bt cross centre lines"
        "{0,-5} d {1} P {2} : r {3:N3} r3 {4:N3} chamfer {5:N3} - checked F x3 lengths + T2" -f $nm, $dia, $pch, $r, $r3, $c
    }

    # ---- names and dialog arguments ----
    $nmF = Get1 '(BLT:BuildBlockName "TR" "M10" "F" 1000.0 T)'
    $nmT = Get1 '(BLT:BuildBlockName "TR" "M10" "T2" nil nil)'
    $nmH = Get1 '(BLT:BuildBlockName "HB" "M10" "F" 40.0 nil)'
    $nmW = Get1 '(BLT:BuildBlockName "TR" "W3/8" "F" 2000.0 T)'
    Check ($nmW -eq 'TROD-W3-8x2000-F') "TR inch name $nmW"
    "names: $nmF / $nmT / $nmH"
    Check ($nmF -eq 'TROD-M10x1000-F') "TR front name $nmF"
    Check ($nmT -eq 'TROD-M10-T') "TR top name $nmT"
    Check ($nmH -eq 'HBOLT-M10x40-PT-F') "hex bolt name changed: $nmH"
    Check ((Get1 '(BLT:DrawArgs "TR" "F" (quote (10 1.5)) 1000.0 nil)') -eq '(TR F (10 1.5) 1000.0 T)') 'DrawArgs TR F'
    Check ((Get1 '(BLT:DrawArgs "TR" "T2" (quote (10 1.5)) 1000.0 nil)') -eq '(TR T2 (10 1.5) nil nil)') 'DrawArgs TR T2'
    Check ((Get1 '(BLT:DrawArgs "HB" "F" (quote (10 1.5 16 6.4)) 40.0 nil)') -eq '(HB F (10 1.5 16 6.4) 40.0 nil)') 'DrawArgs HB F changed'
    Check ((Get1 '(car (BLT:TypeInfo "TR"))') -eq '3-6 THREADED ROD (1 m)') 'TypeInfo TR'
    Check ((Get1 '(if (BLT:HasLength "TR") 1 0)') -eq '1' -and (Get1 '(if (BLT:IsBolt "TR") 1 0)') -eq '0') 'HasLength/IsBolt TR'

    # ---- preview capture (same draw function as the block) ----
    $pv = Get1 '(length (SPV:Capture (quote BLT:DrawByType) (list "TR" "F" (cdr (assoc "M10" *BLT-THDROD*)) 1000.0 T)))'
    Check ([int]$pv -eq 4) "preview polylines for TR front: $pv"
    $pc = Get1 '(mapcar (quote car) (SPV:Capture (quote BLT:DrawByType) (list "TR" "F" (cdr (assoc "M10" *BLT-THDROD*)) 1000.0 T)))'
    "preview colours: $pc"
}
finally {
    $doc.Close($false)
    'closed test doc (not saved)'
    try { $app.Quit() } catch {}
    Start-Sleep -Seconds 3
    Stop-Process -Id $newPid[0] -Force -ErrorAction SilentlyContinue
    "test instance $($newPid[0]) closed"
}
"checks $script:nChk, failures $script:nFail"
