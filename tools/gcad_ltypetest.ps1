# Live GstarCAD check for spart-g1co : hidden / centre lines drawn as ONE entity each with linetype HIDDEN / CENTER,
# on layers 03_HIDDEN / 02_CENTER with colour and linetype ByLayer and linetype scale 0.2 (0.03 until 2026-12-29). Missing layers are made
# with linetype CENTER / HIDDEN; existing layers (company template: 02_CENTER = CENTER2) are left as they are.
# -Template <copy.dwg> : run in a COPY of a drawing instead of a new one (opened, closed without saving).
# Loads the 8 modules from -Dir (default ..\build, CP949) into a NEW drawing of the background GstarCAD instance,
# runs each module's LtLoad (what the command does first), builds blocks with each module's DrawByType and reads
# them back through COM. Stops when the attached instance already has a drawing open (then it is not the
# background instance). The test drawing is closed without saving.
# -Create : start a NEW hidden instance (New-Object), check it is a new gcad process, close its empty start drawing,
#           and quit it at the end (use when only the user's GstarCAD windows are running).
param([string]$Dir = '', [switch]$Create, [string]$Template = '')
$ErrorActionPreference = 'Stop'
if (-not $Dir) { $Dir = (Resolve-Path (Join-Path $PSScriptRoot '..\build')).Path }
$Dir = $Dir -replace '\\', '/'

$app = $null; $newPid = $null
if ($Create) {
    $before = @(Get-Process gcad -ErrorAction SilentlyContinue | ForEach-Object Id)
    $app = New-Object -ComObject GStarCAD.Application.26
    Start-Sleep -Seconds 8
    $newPid = @(Get-Process gcad -ErrorAction SilentlyContinue | ForEach-Object Id | Where-Object { $before -notcontains $_ })
    if ($newPid.Count -ne 1 -or $app.Visible) { throw "no new hidden gcad process (new: $newPid, visible: $($app.Visible)) - stopping" }
    foreach ($d in @($app.Documents)) {
        if ($d.FullName -or $d.ModelSpace.Count -gt 0) { throw "start drawing '$($d.Name)' is not an empty new drawing - stopping" }
        $d.Close($false)
    }
}
else {
    foreach ($progId in 'GStarCAD.Application.26', 'GStarCAD.Application') {
        try { $app = [Runtime.InteropServices.Marshal]::GetActiveObject($progId); break } catch {}
    }
}
if (-not $app) { throw 'GstarCAD COM object not reachable' }
if ($app.Documents.Count -ne 0) { throw "GstarCAD instance has $($app.Documents.Count) drawing(s) open - not the background instance, stopping" }
if ($app.Visible) { throw 'GstarCAD instance is visible - not the background instance, stopping' }

$script:nChk = 0; $script:nFail = 0
function Check($ok, $msg) { $script:nChk++; if (-not $ok) { $script:nFail++; "FAIL  $msg" } }

$doc = if ($Template) { $app.Documents.Open($Template) } else { $app.Documents.Add() }
Start-Sleep -Milliseconds 1500
try {
    function Send($s) { $doc.SendCommand($s + "`n"); Start-Sleep -Milliseconds 400 }
    function Get1($expr) { Send "(setvar `"USERS1`" (vl-princ-to-string $expr))"; $doc.GetVariable('USERS1') }

    "before load: LTYPE HIDDEN=$(Get1 '(if (tblsearch "LTYPE" "HIDDEN") 1 0)') CENTER=$(Get1 '(if (tblsearch "LTYPE" "CENTER") 1 0)') layer 02_CENTER=$(Get1 '(if (tblsearch "LAYER" "02_CENTER") 1 0)') MEASUREMENT=$($doc.GetVariable('MEASUREMENT'))"
    $mods = 'SPBearing', 'SPBolt', 'SPChain', 'SPGear', 'SPPipe', 'SPProfile', 'SPSprocket', 'SPTap'
    foreach ($f in $mods) { Send "(load `"$Dir/$f.lsp`")" }
    $pre = @{ SPBearing = 'BRG'; SPBolt = 'BLT'; SPChain = 'CHN'; SPGear = 'GER'; SPPipe = 'PIPE'; SPProfile = 'STL'; SPSprocket = 'SPK'; SPTap = 'TAP' }
    foreach ($f in $mods) {
        $p = $pre[$f]
        $r = Get1 "(if $($p):LtLoad (if ($($p):LtLoad) `"OK`" `"NOLT`") `"NOFN`")"
        Check ($r -eq 'OK') "$f LtLoad -> $r"
    }
    foreach ($lay in @(@('02_CENTER', 'CENTER', 1), @('03_HIDDEN', 'HIDDEN', 2))) {
        $L = $doc.Layers.Item($lay[0])
        "layer $($lay[0]) : color $($L.Color) linetype $($L.Linetype)"
        if (-not $Template) { Check ($L.Linetype -eq $lay[1]) "layer $($lay[0]) linetype $($L.Linetype)" }
    }
    foreach ($lt in 'HIDDEN', 'CENTER') { "linetype $lt : $($doc.Linetypes.Item($lt).Description)" }
    # one dash pattern on screen = pattern length (DXF 40) x LTSCALE x 0.2; a shorter line shows as continuous
    $patLen = @{}
    foreach ($lay in '02_CENTER', '03_HIDDEN') {
        $ltn = $doc.Layers.Item($lay).Linetype
        $patLen[$lay] = [double](Get1 "(cdr (assoc 40 (tblsearch `"LTYPE`" `"$ltn`")))") * [double]$doc.GetVariable('LTSCALE') * 0.2
        "$lay : $ltn, LTSCALE $($doc.GetVariable('LTSCALE')), one pattern = $([math]::Round($patLen[$lay], 2)) drawing units"
    }

    $lisp = @'
(defun LT:Blk (bn fn args)
  (entmake (list '(0 . "BLOCK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockBegin") (cons 2 bn) '(70 . 0) '(10 0.0 0.0 0.0) (cons 3 bn) '(1 . "")))
  (apply fn args)
  (entmake (list '(0 . "ENDBLK") '(100 . "AcDbEntity") '(8 . "0") '(100 . "AcDbBlockEnd"))))
'@
    Send ($lisp -replace "`r?`n", ' ')
    # name, (fn args...) as LISP text
    $cases = [ordered]@{
        'BRG-UCP205-F'  = "'BRG:DrawByType (list `"UCP`" `"F`" (cdr (assoc `"UCP205`" *BRG-UCP*)))"
        'BRG-UCP205-T2' = "'BRG:DrawByType (list `"UCP`" `"T2`" (cdr (assoc `"UCP205`" *BRG-UCP*)))"
        'BRG-BALL-F'    = "'BRG:DrawByType (list `"BALL`" `"F`" '(25.0 52.0 15.0))"
        'BLT-HB-T2'     = "'BLT:DrawByType (list `"HB`" `"T2`" (cdr (assoc `"M12`" *BLT-HEXBOLT*)) 50.0 nil)"
        'BLT-HB-F'      = "'BLT:DrawByType (list `"HB`" `"F`" (cdr (assoc `"M12`" *BLT-HEXBOLT*)) 50.0 nil)"
        'CHN-40-F'      = "'CHN:DrawByType (list `"F`" (cdr (assoc `"40`" *CHN-CHAIN*)) 120.0)"
        'GER-S2'        = "'GER:DrawByType (list `"S2`" '(2 20 20 15))"
        'GER-F'         = "'GER:DrawByType (list `"F`" '(2 20 20 15))"
        'PIPE-P-F'      = "'PIPE:DrawByType (list `"P`" `"F`" (cdr (assoc `"50A`" *PIPE-DATA*)) 300.0)"
        'PIPE-EL90-S2'  = "'PIPE:DrawByType (list `"EL90L`" `"S2`" (cdr (assoc `"50A`" *PIPE-ELBOW-90LR*)) 0.0)"
        'PIPE-CAP-S2'   = "'PIPE:DrawByType (list `"CAP`" `"S2`" (cdr (assoc `"50A`" *PIPE-CAP*)) 0.0)"
        'STL-HB-S2'     = "'STL:DrawByType (list `"HB`" `"S2`" '(200 200 8 12) 500.0)"
        'STL-HB-T2'     = "'STL:DrawByType (list `"HB`" `"T2`" '(200 200 8 12) 500.0)"
        'STL-CH-T2'     = "'STL:DrawByType (list `"CH`" `"T2`" '(150 75 6.5 10) 500.0)"
        'SPK-S2'        = "'SPK:DrawByType (list `"S2`" (list 12.70 7.92 20 10.0 20.0))"
        'TAP-M10-S2'    = "'TAP:DrawByType (list `"S2`" '(10 1.5 8.5) 30.0 T 15.0 T T)"
    }
    foreach ($k in $cases.Keys) { Send "(LT:Blk `"LT-$k`" $($cases[$k]))" }
    Start-Sleep -Seconds 2

    foreach ($k in $cases.Keys) {
        $blk = $null
        try { $blk = $doc.Blocks.Item("LT-$k") } catch {}
        Check ($null -ne $blk -and $blk.Count -gt 0) "$k block missing or empty"
        if ($null -eq $blk) { continue }
        $nC = 0; $nH = 0; $kinds = @{}; $bad = @()
        $segs = @()
        foreach ($e in $blk) {
            $lay = $e.Layer; $lt = $e.Linetype; $on = $e.ObjectName
            if ($lay -eq '02_CENTER' -or $lay -eq '03_HIDDEN') {
                if ($lay -eq '02_CENTER') { $nC++ } else { $nH++ }
                $kinds[$on] = 1 + [int]$kinds[$on]
                if ($lt -ne 'ByLayer' -or [math]::Abs($e.LinetypeScale - 0.2) -gt 1e-9 -or $e.Color -ne 256) {
                    $bad += "$on $lay lt=$lt s=$($e.LinetypeScale) c=$($e.Color)"
                }
                if ($on -eq 'AcDbLine') { $sp = $e.StartPoint; $ep = $e.EndPoint; $segs += , @($lay, $sp[0], $sp[1], $ep[0], $ep[1]) }
            }
            elseif ($on -eq 'AcDbLine' -and ($e.Color -eq 1 -or $e.Color -eq 2)) { $bad += "leftover dash LINE layer $lay color $($e.Color)" }
        }
        # two lines of the same layer on one straight line that touch or overlap = still split
        $split = 0
        for ($i = 0; $i -lt $segs.Count; $i++) {
            for ($j = $i + 1; $j -lt $segs.Count; $j++) {
                $a = $segs[$i]; $b = $segs[$j]
                if ($a[0] -ne $b[0]) { continue }
                $dx = $a[3] - $a[1]; $dy = $a[4] - $a[2]; $len = [math]::Sqrt($dx * $dx + $dy * $dy)
                $c1 = [math]::Abs(($b[1] - $a[1]) * $dy - ($b[2] - $a[2]) * $dx) / $len
                $c2 = [math]::Abs(($b[3] - $a[1]) * $dy - ($b[4] - $a[2]) * $dx) / $len
                if ($c1 -gt 1e-6 -or $c2 -gt 1e-6) { continue }
                $t = @((($b[1] - $a[1]) * $dx + ($b[2] - $a[2]) * $dy) / $len, (($b[3] - $a[1]) * $dx + ($b[4] - $a[2]) * $dy) / $len)
                $lo = [math]::Min($t[0], $t[1]); $hi = [math]::Max($t[0], $t[1])
                if ($hi -ge -1e-6 -and $lo -le $len + 1e-6) { $split++ }
            }
        }
        $short = @($segs | Where-Object { [math]::Sqrt([math]::Pow($_[3] - $_[1], 2) + [math]::Pow($_[4] - $_[2], 2)) -lt $patLen[$_[0]] }).Count
        Check ($bad.Count -eq 0) "$k : $($bad -join '; ')"
        Check ($split -eq 0) "$k : $split collinear touching pairs"
        Check (($nC + $nH) -gt 0) "$k : no centre/hidden entities"
        "{0,-14} entities {1,3}  centre {2,2}  hidden {3,2}  shorter than one pattern {5}/{6}  [{4}]" -f $k, $blk.Count, $nC, $nH, (($kinds.Keys | ForEach-Object { "$_ x$($kinds[$_])" }) -join ', '), $short, $segs.Count
    }
}
finally {
    $doc.Close($false)
    'closed test doc (not saved)'
    if ($newPid) {
        try { $app.Quit() } catch {}
        Start-Sleep -Seconds 3
        Stop-Process -Id $newPid[0] -Force -ErrorAction SilentlyContinue
        "test instance $($newPid[0]) closed"
    }
}
"checks $script:nChk, failures $script:nFail"
