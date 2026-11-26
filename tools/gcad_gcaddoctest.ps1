# Live check that the gcaddoc.lsp text written by installer/install.ps1 v1.1 loads in GstarCAD:
#  1. builds an own gcaddoc.lsp and a foreign gcaddoc.lsp + SPart block in a sandbox
#     (fake registry tree, deleted again right away)
#  2. in a NEW drawing of the running background GstarCAD: undefines the SPart commands,
#     loads each generated file and checks the commands come back without load errors.
# Saved as UTF-8 with BOM (Korean literals).
$ErrorActionPreference = 'Stop'
$Proj = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$Work = 'C:\Users\이지평\AppData\Local\Temp\claude\74c2889fc5cd43fa\81508079-3559-46ee-88ba-61b2e43206b8\scratchpad\gcaddoc-live'
$TestKey = 'HKCU:\Software\SPartInstallerTest'
$RegRoot = "$TestKey\Gstarsoft"
$KPro = "$RegRoot\GstarMechStd\R26\ko-KR\Profiles\P\General"
try {
    if (Test-Path -LiteralPath $Work) { Remove-Item -LiteralPath $Work -Recurse -Force }
    $pkg = Join-Path $Work 'pkg'; $sup = Join-Path $Work 'sup'
    New-Item -ItemType Directory -Force -Path $pkg, $sup | Out-Null
    Copy-Item -LiteralPath (Join-Path $Proj 'installer\install.ps1') -Destination $pkg
    foreach ($s in 'SPPipe','SPProfile','SPBolt','SPTap','SPGear','SPSprocket','SPBearing','SPChain','SPart') {
        foreach ($e in 'lsp','dcl') { Copy-Item -LiteralPath (Join-Path $Proj "orig\$s.$e") -Destination $pkg }
    }
    # own file
    New-Item -Path $KPro -Force | Out-Null
    New-ItemProperty -LiteralPath $KPro -Name GCAD -Value 'C:\X' -PropertyType String | Out-Null
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $pkg 'install.ps1') -InstallDir (Join-Path $Work 'own') -Force -RegistryRoot $RegRoot | Out-Null
    # foreign file + block
    [System.IO.File]::WriteAllBytes((Join-Path $sup 'gcaddoc.lsp'), [System.Text.Encoding]::GetEncoding(949).GetBytes(";; 회사 공용 로더`r`n(setq SPT:FOREIGN-OK T)`r`n"))
    Set-ItemProperty -LiteralPath $KPro -Name GCAD -Value $sup
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $pkg 'install.ps1') -InstallDir (Join-Path $Work 'blk') -Force -RegistryRoot $RegRoot | Out-Null
} finally {
    if (Test-Path -LiteralPath $TestKey) { Remove-Item -LiteralPath $TestKey -Recurse -Force }
}
$own = Join-Path $Work 'own\gcaddoc.lsp'; $blk = Join-Path $sup 'gcaddoc.lsp'
"own file  : $own exists=$(Test-Path -LiteralPath $own)"
"block file: $blk has block=$((Get-Content -LiteralPath $blk -Raw).Contains('end of SPart auto-added block'))"

$app = [Runtime.InteropServices.Marshal]::GetActiveObject('GStarCAD.Application')
$doc = $app.Documents.Add(); Start-Sleep -Milliseconds 1500
function Send($s) { $doc.SendCommand($s + "`n"); Start-Sleep -Milliseconds 600 }
function Get1($expr) { Send "(setvar `"USERS1`" (vl-princ-to-string $expr))"; $doc.GetVariable('USERS1') }
$cmds = "'(C:SPPIPE C:SPPROFILE C:SPBOLT C:SPTAP C:SPGEAR C:SPSPROCKET C:SPBEARING C:SPCHAIN C:SPART)"
$undef = "(foreach s $cmds (set s nil))"
$count = "(length (vl-remove-if-not 'eval $cmds))"
foreach ($case in @(@('own', $own), @('block', $blk))) {
    $path = $case[1].Replace('\', '/')
    Send $undef
    Send '(setq SPT:FOREIGN-OK nil *SPART-FILES* nil)'
    $before = Get1 $count
    Send "(setq SPT:R (vl-catch-all-apply 'load (list `"$path`")))"
    $err = Get1 '(if (vl-catch-all-error-p SPT:R) (vl-catch-all-error-message SPT:R) "no error")'
    $after = Get1 $count
    $each = Get1 "(mapcar 'SPART:LoadOne *SPART-FILES*)"
    $foreign = Get1 'SPT:FOREIGN-OK'
    "{0,-5}: commands defined before load {1}/9, after {2}/9; load: {3}; SPART:LoadOne per file {4}; foreign line ran: {5}" -f $case[0], $before, $after, $err, $each, $foreign
}
$doc.Close($false)
'closed test doc'
