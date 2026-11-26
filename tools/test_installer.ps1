# Self-test of installer/install.ps1 + uninstall.ps1 v1.1.
# Uses a FAKE registry tree (HKCU:\Software\SPartInstallerTest, deleted at the end)
# and folders under the scratchpad. The real GstarCAD profile is never touched.
# Saved as UTF-8 with BOM (Korean literals).
param([string]$Work = 'C:\Users\이지평\AppData\Local\Temp\claude\74c2889fc5cd43fa\81508079-3559-46ee-88ba-61b2e43206b8\scratchpad\insttest')
$ErrorActionPreference = 'Stop'
$Proj = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$TestKey = 'HKCU:\Software\SPartInstallerTest'
$RegRoot = "$TestKey\Gstarsoft"
$KPro = "$RegRoot\GstarMechStd\R26\ko-KR\Profiles\GstarMech2026Pro\General"
$KUnn = "$RegRoot\GstarMechStd\R26\ko-KR\Profiles\<<미지정 프로파일>>\General"
$KFix = "$RegRoot\GstarMechStd\R26\ko-KR\FixedProfile\General"
$KOld = "$RegRoot\GstarCAD\R20\Profiles\Old\General"
$script:fails = 0; $script:passes = 0
function Check($cond, [string]$msg) { if ($cond) { $script:passes++; "  PASS $msg" } else { $script:fails++; "  FAIL $msg" } }
function RegRaw($k, $n) { (Get-Item -LiteralPath $k).GetValue($n, $null, 'DoNotExpandEnvironmentNames') }
function RegKind($k, $n) { [string](Get-Item -LiteralPath $k).GetValueKind($n) }
function Bytes($p) { [System.IO.File]::ReadAllBytes($p) }
function SameBytes($a, $b) { [System.Linq.Enumerable]::SequenceEqual([byte[]]$a, [byte[]]$b) }
function Txt($p) { [System.Text.Encoding]::GetEncoding(28591).GetString([System.IO.File]::ReadAllBytes($p)) }
function Baks($dir) { @(Get-ChildItem -LiteralPath $dir -Filter 'gcaddoc.lsp.bak-*' -ErrorAction SilentlyContinue) }
function ListOf($p) {
    $m = [regex]::Match((Txt $p), '\(setq\s+\*SPART-FILES\*\s+\(list((?:\s*"[^"]*")*)\s*\)\s*\)')
    if (-not $m.Success) { return '<no list>' }
    (@([regex]::Matches($m.Groups[1].Value, '"([^"]*)"') | ForEach-Object { $_.Groups[1].Value }) -join ',')
}
function Run([string]$file, [string[]]$a, $stdin) {
    # Safety: every run must name a sandbox folder, so the real D:\...\LISP install is never used
    $i = [array]::IndexOf($a, '-InstallDir')
    if ($i -lt 0 -or -not $a[$i + 1].StartsWith($Work)) { throw "test run without a sandbox -InstallDir: $file $a" }
    $r = [array]::IndexOf($a, '-RegistryRoot')
    if ($r -lt 0 -or $a[$r + 1] -ne $RegRoot) { throw "test run without the fake -RegistryRoot: $file $a" }
    $argv = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $file) + $a
    if ($PSBoundParameters.ContainsKey('stdin')) { $o = $stdin | & powershell.exe @argv 2>&1 } else { $o = & powershell.exe @argv 2>&1 }
    $script:out = ($o | Out-String)
    return $LASTEXITCODE
}
$SP = @('SPPipe','SPProfile','SPBolt','SPTap','SPGear','SPSprocket','SPBearing','SPChain','SPart')
$SPFiles = @(); foreach ($s in $SP) { $SPFiles += "$s.lsp"; $SPFiles += "$s.dcl" }
$Nine = ($SP | ForEach-Object { "$_.lsp" }) -join ','

function Reset-All {
    if (Test-Path -LiteralPath $TestKey) { Remove-Item -LiteralPath $TestKey -Recurse -Force }
    if (Test-Path -LiteralPath $Work) { Remove-Item -LiteralPath $Work -Recurse -Force }
    foreach ($d in 'pkg', 'supA', 'supB') { New-Item -ItemType Directory -Force -Path (Join-Path $Work $d) | Out-Null }
    $script:Pkg = Join-Path $Work 'pkg'; $script:SupA = Join-Path $Work 'supA'; $script:SupB = Join-Path $Work 'supB'
    Copy-Item -LiteralPath (Join-Path $Proj 'installer\install.ps1'), (Join-Path $Proj 'installer\uninstall.ps1') -Destination $Pkg
    foreach ($f in $SPFiles) { Copy-Item -LiteralPath (Join-Path $Proj "orig\$f") -Destination $Pkg }
    # View Type preview (2026-11-14): copied by install.ps1 but never auto-loaded (the modules load it on demand)
    Copy-Item -LiteralPath (Join-Path $Proj 'build\SPPreview.lsp') -Destination $Pkg
    foreach ($k in $KPro, $KUnn, $KFix, $KOld) { New-Item -Path $k -Force | Out-Null }
    $script:OrigPro = "C:\X\Support;$SupA"
    $script:OrigUnn = "%APPDATA%\Fake\Support;$SupA;"
    $script:OrigOld = "$SupB"
    New-ItemProperty -LiteralPath $KPro -Name GCAD -Value $OrigPro -PropertyType String | Out-Null
    New-ItemProperty -LiteralPath $KUnn -Name GCAD -Value $OrigUnn -PropertyType ExpandString | Out-Null
    New-ItemProperty -LiteralPath $KFix -Name MaxArray -Value 1 -PropertyType DWord | Out-Null
    New-ItemProperty -LiteralPath $KOld -Name ACAD -Value $OrigOld -PropertyType String | Out-Null
}
function RegIsOriginal([string]$tag) {
    Check ((RegRaw $KPro 'GCAD') -ceq $OrigPro) "$tag Pro GCAD back to original"
    Check ((RegRaw $KUnn 'GCAD') -ceq $OrigUnn -and (RegKind $KUnn 'GCAD') -eq 'ExpandString') "$tag Unnamed GCAD back to original, still REG_EXPAND_SZ"
    Check ((RegRaw $KOld 'ACAD') -ceq $OrigOld) "$tag old-version ACAD back to original"
}
$common = @('-RegistryRoot', $RegRoot)

try {
    # ================= A: fresh install, re-install, names added by another tool, uninstall =================
    "== A  fresh install from a package folder"
    Reset-All
    $Dir = Join-Path $Work '설계자료\LISP'
    $code = Run (Join-Path $Pkg 'install.ps1') (@('-InstallDir', $Dir, '-Force') + $common)
    Check ($code -eq 0) "A1 exit 0 ($code)"
    Check (@($SPFiles | Where-Object { Test-Path -LiteralPath (Join-Path $Dir $_) }).Count -eq 18) "A1 18 files copied"
    $gc = Join-Path $Dir 'gcaddoc.lsp'
    Check ((Test-Path -LiteralPath $gc) -and (ListOf $gc) -eq $Nine) "A1 gcaddoc.lsp created with the 9 SPart files"
    Check ((Test-Path -LiteralPath (Join-Path $Dir 'SPPreview.lsp')) -and (Txt $gc) -notmatch 'SPPreview') "A1 SPPreview.lsp copied, not in the auto-load list"
    Check ((Txt $gc) -notmatch '[^\x00-\x7F]' -and (Txt $gc).Contains("`r`n")) "A1 gcaddoc.lsp is ASCII with CRLF"
    Check ((RegRaw $KPro 'GCAD') -ceq "$Dir;$OrigPro") "A1 Pro GCAD gets the folder in front"
    Check ((RegRaw $KUnn 'GCAD') -ceq "$Dir;$OrigUnn" -and (RegKind $KUnn 'GCAD') -eq 'ExpandString') "A1 Unnamed GCAD: folder added, %APPDATA% kept unexpanded, REG_EXPAND_SZ kept"
    Check ((RegRaw $KOld 'ACAD') -ceq "$Dir;$OrigOld") "A1 old-version ACAD value handled"
    Check (@((Get-Item -LiteralPath $KFix).Property) -join ',' -eq 'MaxArray') "A1 FixedProfile untouched"
    $log = Get-Content -LiteralPath (Join-Path $Dir 'install-log.json') -Raw | ConvertFrom-Json
    Check (@($log.TouchedRegistry).Count -eq 3 -and $log.GcaddocMode -eq 'own' -and $log.GcaddocCreated) "A1 log: 3 registry values, gcaddoc own+created"

    "== A2 re-install (nothing should change, log keeps the registry record)"
    $before = Bytes $gc
    $code = Run (Join-Path $Pkg 'install.ps1') (@('-InstallDir', $Dir, '-Force') + $common)
    Check ($code -eq 0) "A2 exit 0"
    Check ((RegRaw $KPro 'GCAD') -ceq "$Dir;$OrigPro") "A2 no second copy of the folder in the path"
    Check (SameBytes $before (Bytes $gc)) "A2 gcaddoc.lsp untouched"
    Check ((Baks $Dir).Count -eq 0) "A2 no backup made when nothing changed"
    $log = Get-Content -LiteralPath (Join-Path $Dir 'install-log.json') -Raw | ConvertFrom-Json
    Check (@($log.TouchedRegistry).Count -eq 3) "A2 log still lists the 3 registry values (v1 emptied this)"

    "== A3 another tool added BOSSPLATE.lsp, an older install lacked SPChain.lsp; re-install"
    $t = Txt $gc
    $t = $t.Replace('"SPChain.lsp" ', '').Replace('"SPart.lsp"))', '"SPart.lsp" "BOSSPLATE.lsp"))')
    [System.IO.File]::WriteAllBytes($gc, [System.Text.Encoding]::GetEncoding(28591).GetBytes($t))
    $code = Run (Join-Path $Pkg 'install.ps1') (@('-InstallDir', $Dir, '-Force') + $common)
    Check ($code -eq 0) "A3 exit 0"
    Check ((ListOf $gc) -eq "$Nine,BOSSPLATE.lsp") "A3 list = 9 SPart files + BOSSPLATE.lsp kept ($(ListOf $gc))"
    Check ((Baks $Dir).Count -eq 1) "A3 one backup of the changed gcaddoc.lsp"

    "== A4 uninstall (files kept)"
    Set-Content -LiteralPath (Join-Path $Dir 'BOSSPLATE.lsp') -Value '(princ)'
    Set-Content -LiteralPath (Join-Path $Dir 'manual.pptx') -Value 'x'
    $code = Run (Join-Path $Pkg 'uninstall.ps1') (@('-InstallDir', $Dir, '-Force') + $common)
    Check ($code -eq 0) "A4 exit 0"
    RegIsOriginal 'A4'
    Check ((Test-Path -LiteralPath $gc) -and (ListOf $gc) -eq 'BOSSPLATE.lsp') "A4 gcaddoc.lsp kept, still loads BOSSPLATE.lsp only ($(ListOf $gc))"
    $log = Get-Content -LiteralPath (Join-Path $Dir 'install-log.json') -Raw | ConvertFrom-Json
    Check (@($log.TouchedRegistry).Count -eq 0 -and @($log.InstalledFiles).Count -eq 19) "A4 log now: nothing in the registry, 19 files (18 + SPPreview.lsp) still installed"

    "== A5 uninstall -RemoveFiles: only SPart files go"
    $code = Run (Join-Path $Pkg 'uninstall.ps1') (@('-InstallDir', $Dir, '-Force', '-RemoveFiles') + $common)
    Check ($code -eq 0) "A5 exit 0"
    Check (@($SPFiles | Where-Object { Test-Path -LiteralPath (Join-Path $Dir $_) }).Count -eq 0) "A5 the 18 SPart files deleted"
    Check ((Test-Path -LiteralPath (Join-Path $Dir 'BOSSPLATE.lsp')) -and (Test-Path -LiteralPath (Join-Path $Dir 'manual.pptx')) -and (Test-Path -LiteralPath $gc)) "A5 BOSSPLATE.lsp, manual.pptx, gcaddoc.lsp kept (v1 deleted the folder)"
    Check (-not (Test-Path -LiteralPath (Join-Path $Dir 'install-log.json'))) "A5 log removed"
    Check (-not (Test-Path -LiteralPath (Join-Path $Dir 'SPPreview.lsp'))) "A5 SPPreview.lsp deleted with the SPart files"
    RegIsOriginal 'A5'

    "== A6 an older install had put SPPreview.lsp in the auto-load list; uninstall must take it out too"
    Reset-All
    $Dir = Join-Path $Work 'A6\LISP'
    $code = Run (Join-Path $Pkg 'install.ps1') (@('-InstallDir', $Dir, '-Force') + $common)
    $gc = Join-Path $Dir 'gcaddoc.lsp'
    $t = (Txt $gc).Replace('"SPart.lsp"))', '"SPart.lsp" "SPPreview.lsp"))')
    [System.IO.File]::WriteAllBytes($gc, [System.Text.Encoding]::GetEncoding(28591).GetBytes($t))
    Check ((ListOf $gc) -eq "$Nine,SPPreview.lsp") "A6 list with the stray SPPreview.lsp ($(ListOf $gc))"
    $code = Run (Join-Path $Pkg 'uninstall.ps1') (@('-InstallDir', $Dir, '-Force', '-RemoveFiles') + $common)
    Check ($code -eq 0) "A6 uninstall exit 0"
    Check (-not (Test-Path -LiteralPath $gc) -or (Txt $gc) -notmatch 'SPPreview') "A6 no gcaddoc.lsp entry left for SPPreview.lsp (v1.1 kept '(list ""SPPreview.lsp"")')"
    RegIsOriginal 'A6'

    # ================= B: this PC's real state (v1 gcaddoc with BOSSPLATE, v1 log, folder added by hand) ==========
    "== B  install started from inside the install folder, v1 leftovers"
    Reset-All
    $Dir = Join-Path $Work 'B\설계자료\LISP'
    New-Item -ItemType Directory -Force -Path $Dir | Out-Null
    foreach ($f in $SPFiles + @('install.ps1', 'uninstall.ps1')) { Copy-Item -LiteralPath (Join-Path $Pkg $f) -Destination $Dir }
    $realLisp = 'D:\설계자료\LISP'
    Copy-Item -LiteralPath (Join-Path $realLisp 'gcaddoc.lsp') -Destination $Dir
    $j = [System.IO.File]::ReadAllText((Join-Path $realLisp 'install-log.json'))
    $j = $j.Replace('D:\\설계자료\\LISP', $Dir.Replace('\', '\\'))
    [System.IO.File]::WriteAllText((Join-Path $Dir 'install-log.json'), $j, (New-Object System.Text.UTF8Encoding($true)))
    Set-ItemProperty -LiteralPath $KPro -Name GCAD -Value "$OrigPro;$Dir"     # registered by hand, at the end
    $script:OrigPro = "$OrigPro;$Dir"
    $gc = Join-Path $Dir 'gcaddoc.lsp'; $before = Bytes $gc
    $code = Run (Join-Path $Dir 'install.ps1') (@('-Force') + $common + @('-InstallDir', $Dir))
    Check ($code -eq 0) "B1 exit 0 when started inside the install folder (v1: 'Cannot overwrite the item with itself')"
    Check (SameBytes $before (Bytes $gc)) "B1 v1 gcaddoc.lsp with BOSSPLATE.lsp left byte-identical"
    Check ((RegRaw $KPro 'GCAD') -ceq $OrigPro) "B1 Pro (registered by hand) unchanged"
    Check ((RegRaw $KUnn 'GCAD') -ceq "$Dir;$OrigUnn") "B1 Unnamed gets the folder"
    $log = Get-Content -LiteralPath (Join-Path $Dir 'install-log.json') -Raw | ConvertFrom-Json
    Check (@($log.TouchedRegistry).Count -eq 2 -and $log.FirstInstallDate -eq '2026-11-07T08:57:28' -and $log.GcaddocCreated) "B1 log merged: 2 values touched now, first install date and 'created' kept"
    $code = Run (Join-Path $Dir 'uninstall.ps1') (@('-InstallDir', $Dir, '-Force', '-RemoveFiles') + $common)
    Check ($code -eq 0) "B2 uninstall -RemoveFiles from inside the folder: exit 0"
    RegIsOriginal 'B2'
    Check ((RegRaw $KPro 'GCAD') -like "*;$Dir") "B2 the hand-made registration stays"
    Check ((ListOf $gc) -eq 'BOSSPLATE.lsp') "B2 gcaddoc.lsp keeps loading BOSSPLATE.lsp ($(ListOf $gc))"
    Check ((Test-Path -LiteralPath (Join-Path $Dir 'install.ps1')) -and -not (Test-Path -LiteralPath (Join-Path $Dir 'SPPipe.lsp'))) "B2 SPart files gone, package scripts kept, folder kept"

    # ================= C: someone else's gcaddoc.lsp on the support path =================
    "== C  foreign gcaddoc.lsp (CP949 Korean comment) in a support folder"
    Reset-All
    $Dir = Join-Path $Work 'C\LISP'
    $fg = Join-Path $SupB 'gcaddoc.lsp'
    $orig = [System.Text.Encoding]::GetEncoding(949).GetBytes(";; 회사 공용 로더`r`n(princ `"\nFOREIGN`")`r`n")
    [System.IO.File]::WriteAllBytes($fg, $orig)
    $code = Run (Join-Path $Pkg 'install.ps1') (@('-InstallDir', $Dir, '-Force') + $common)
    Check ($code -eq 0) "C1 exit 0"
    Check (-not (Test-Path -LiteralPath (Join-Path $Dir 'gcaddoc.lsp'))) "C1 no second gcaddoc.lsp in the install folder (it would hide the other one)"
    $now = Bytes $fg
    Check ((SameBytes $orig ($now[0..($orig.Length - 1)])) -and (Txt $fg).Contains(';;; ==== end of SPart auto-added block ====')) "C1 block appended, original bytes untouched"
    Check ((Baks $SupB).Count -eq 1) "C1 backup of the foreign file"
    Check ((Txt $fg) -notmatch 'SPPreview') "C1 the SPart block in the foreign file does not load SPPreview.lsp"
    $code = Run (Join-Path $Pkg 'install.ps1') (@('-InstallDir', $Dir, '-Force') + $common)
    Check ((SameBytes $now (Bytes $fg)) -and (Baks $SupB).Count -eq 1) "C2 re-install: block not duplicated, no new backup"
    $code = Run (Join-Path $Pkg 'uninstall.ps1') (@('-InstallDir', $Dir, '-Force', '-RemoveFiles') + $common)
    Check ($code -eq 0) "C3 uninstall exit 0"
    Check (SameBytes $orig (Bytes $fg)) "C3 foreign gcaddoc.lsp byte-identical to before the install"
    Check (-not (Test-Path -LiteralPath $Dir)) "C3 install folder held only SPart files -> removed"
    RegIsOriginal 'C3'

    # ================= D: v1 appended block (no end marker) + v1 log =================
    "== D  block appended by v1, v1 log with a string registry entry"
    Reset-All
    $Dir = Join-Path $Work 'D\LISP'
    New-Item -ItemType Directory -Force -Path $Dir | Out-Null
    $fg = Join-Path $SupA 'gcaddoc.lsp'
    $origTxt = "(princ `"\nOTHER`")`r`n"
    $v1body = ";;; ============================================================`n;;; gcaddoc.lsp  - SPart auto loader for GstarCAD  (installed by install.ps1)`n;;; ASCII only on purpose (loads regardless of LISPSYS/encoding setting)`n;;; ============================================================`n(vl-load-com)`n(princ `"`n[SPart] gcaddoc.lsp start`")`n(setq *SPART-FILES* (list `"SPPipe.lsp`"))`n(defun SPART:LoadOne (fname / f r) (findfile fname))`n(foreach fn *SPART-FILES* (SPART:LoadOne fn))`n(princ `"`n[SPart] gcaddoc.lsp end`")`n(princ)"
    $v1 = $origTxt + "`n;;; ==== SPart auto-added block (install.ps1) ====`n" + $v1body + "`n" + "`r`n"
    [System.IO.File]::WriteAllText($fg, $v1, [System.Text.Encoding]::ASCII)
    $pso = (Get-Item -LiteralPath $KOld).PSPath
    Set-ItemProperty -LiteralPath $KOld -Name ACAD -Value "$Dir;$OrigOld"
    $v1log = [PSCustomObject]@{ InstallDir = $Dir; InstalledFiles = @('SPPipe.lsp'); GcaddocCreated = $false; GcaddocPath = (Join-Path $Dir 'gcaddoc.lsp'); TouchedRegistry = @($pso); InstallDate = '2026-01-01T00:00:00' }
    $v1log | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $Dir 'install-log.json') -Encoding UTF8
    $code = Run (Join-Path $Pkg 'uninstall.ps1') (@('-InstallDir', $Dir, '-Force') + $common)
    Check ($code -eq 0) "D1 exit 0"
    Check ((Txt $fg) -ceq $origTxt) "D1 v1 block removed, file equals the original"
    Check ((RegRaw $KOld 'ACAD') -ceq $OrigOld) "D1 v1 string entry understood (old ACAD restored)"

    # ================= E: GstarCAD running -> wait / quit / continue =================
    "== E  GstarCAD running"
    if (@(Get-Process -Name gcad -ErrorAction SilentlyContinue).Count) {
        Reset-All
        $Dir = Join-Path $Work 'E\LISP'
        $code = Run (Join-Path $Pkg 'install.ps1') (@('-InstallDir', $Dir) + $common) 'q'
        Check ($code -eq 2 -and -not (Test-Path -LiteralPath $Dir) -and (RegRaw $KPro 'GCAD') -ceq $OrigPro) "E1 answer Q: exit 2, nothing created or registered"
        Check ($out -match 'GstarCAD is running') "E1 warning shown"
        $code = Run (Join-Path $Pkg 'install.ps1') (@('-InstallDir', $Dir) + $common) 'c'
        Check ($code -eq 0 -and (Test-Path -LiteralPath (Join-Path $Dir 'SPPipe.lsp'))) "E2 answer C: installs"
        $code = Run (Join-Path $Pkg 'uninstall.ps1') (@('-InstallDir', $Dir, '-RemoveFiles') + $common) 'q'
        Check ($code -eq 2 -and (Test-Path -LiteralPath (Join-Path $Dir 'SPPipe.lsp'))) "E3 uninstall answer Q: nothing removed"
    } else { "  SKIP (gcad.exe not running now)" }

    # ================= F: own gcaddoc.lsp with a hand-added line =================
    "== F  hand-added line in SPart's gcaddoc.lsp"
    Reset-All
    $Dir = Join-Path $Work 'F\LISP'
    $code = Run (Join-Path $Pkg 'install.ps1') (@('-InstallDir', $Dir, '-Force') + $common)
    $gc = Join-Path $Dir 'gcaddoc.lsp'
    Add-Content -LiteralPath $gc -Value '(load "my-own.lsp")' -Encoding ASCII
    $code = Run (Join-Path $Pkg 'uninstall.ps1') (@('-InstallDir', $Dir, '-Force', '-RemoveFiles') + $common)
    $bk = Baks $Dir
    Check (-not (Test-Path -LiteralPath $gc) -and $bk.Count -eq 1 -and (Txt $bk[0].FullName).Contains('my-own.lsp')) "F1 file removed, the hand-added line survives in the backup"
    Check ((Test-Path -LiteralPath $Dir) -and @(Get-ChildItem -LiteralPath $Dir).Count -eq 1) "F1 folder kept because the backup is in it"
} finally {
    if (Test-Path -LiteralPath $TestKey) { Remove-Item -LiteralPath $TestKey -Recurse -Force }
    "registry test key removed: $(-not (Test-Path -LiteralPath $TestKey))"
}
""
"PASSED $passes, FAILED $fails"
if ($fails) { "--- last script output ---"; $out }
