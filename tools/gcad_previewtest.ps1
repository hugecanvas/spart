# Live GstarCAD replay of the View Type preview cases (spart-75bv).
# tools/preview/harness.py writes <round>/live_cases.lsp : it loads SPPreview.lsp and the 8 modules from the build
# folder, and for every case sets the context the preview reads, opens the View Type dialog with new_dialog (never
# start_dialog, so no window appears), sets the tiles, calls the module's preview, appends the vectors GstarCAD
# drew to <round>/live_vecs.txt and closes the dialog with term_dialog. The last line "# END <blocks before>
# <blocks after>" shows the temporary blocks were all deleted. harness.py --add-live <round> then compares the
# GstarCAD vectors with the simulated ones.
# Runs only in a NEW drawing of the background GstarCAD instance: stops if the attached instance has a drawing open.
param([Parameter(Mandatory = $true)][string]$Cases, [Parameter(Mandatory = $true)][string]$Vecs, [int]$TimeoutSec = 180)
$ErrorActionPreference = 'Stop'
$app = $null
foreach ($progId in 'GStarCAD.Application.26', 'GStarCAD.Application') {
    try { $app = [Runtime.InteropServices.Marshal]::GetActiveObject($progId); break } catch {}
}
if (-not $app) { throw 'GstarCAD COM object not reachable' }
if ($app.Documents.Count -ne 0) { throw "GstarCAD instance has $($app.Documents.Count) drawing(s) open - not the background instance, stopping" }
# a visible instance is someone's GstarCAD on screen (2026-11-14 the background process got a window title) - never use it
if ($app.Visible) { throw 'GstarCAD instance is visible on screen - someone may be using it, stopping' }
if (Test-Path $Vecs) { Remove-Item $Vecs }
$doc = $app.Documents.Add()
Start-Sleep -Milliseconds 1500
try {
    $doc.SendCommand('(load "' + ($Cases -replace '\\', '/') + '")' + "`n")
    $t0 = Get-Date
    while ($true) {
        if ((Test-Path $Vecs) -and (Select-String -Path $Vecs -Pattern '^# END' -Quiet)) { break }
        if (((Get-Date) - $t0).TotalSeconds -gt $TimeoutSec) { throw "no '# END' line in $Vecs after $TimeoutSec s" }
        Start-Sleep -Milliseconds 500
    }
    $n = (Select-String -Path $Vecs -Pattern '^# ' | Measure-Object).Count - 1
    $end = (Select-String -Path $Vecs -Pattern '^# END').Line
    "cases written: $n, $end (blocks before / after)"
}
finally {
    $doc.Close($false)
    'closed test doc (not saved)'
}
