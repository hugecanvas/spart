# End-to-end check of the built SPart package (v1.1 moai spart-0ftk.y7g, v1.2 moai spart-3wpt). ASCII only on purpose.
#  1. dist\SPart-Installer.zip expands (Expand-Archive) to exactly the staged files, byte for byte
#  2. install.ps1 started from the staged folder - the folder SPart_Setup.exe extracts and runs - copies the
#     19 SPart files into a sandbox folder, writes gcaddoc.lsp (9 modules, SPPreview.lsp not auto-loaded) and
#     adds the folder to a FAKE GstarCAD profile (HKCU:\Software\SPartInstallerTest, deleted at the end)
#  3. uninstall.ps1 -RemoveFiles takes everything back
# The real registry and D:\...\LISP are never used: every run names the sandbox and the fake registry root.
param([Parameter(Mandatory = $true)][string]$Work)
$ErrorActionPreference = 'Stop'
$Proj = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$Stage = Join-Path $Proj 'dist\SPart-Installer-v1.2'   # = VERSION in tools/build_package.py
$Zip = Join-Path $Proj 'dist\SPart-Installer.zip'
$TestKey = 'HKCU:\Software\SPartInstallerTest'
$RegRoot = "$TestKey\Gstarsoft"
$KPro = "$RegRoot\GstarMechStd\R26\ko-KR\Profiles\GstarMech2026Pro\General"
$script:fails = 0; $script:passes = 0
function Check($cond, [string]$msg) { if ($cond) { $script:passes++; "  PASS $msg" } else { $script:fails++; "  FAIL $msg" } }
function Hash($p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash }
$Modules = @()
foreach ($m in 'SPPipe','SPProfile','SPBolt','SPTap','SPGear','SPSprocket','SPBearing','SPChain','SPart') { $Modules += "$m.lsp"; $Modules += "$m.dcl" }
$Modules += 'SPPreview.lsp'

if (Test-Path -LiteralPath $TestKey) { Remove-Item -LiteralPath $TestKey -Recurse -Force }
if (Test-Path -LiteralPath $Work) { Remove-Item -LiteralPath $Work -Recurse -Force }
New-Item -ItemType Directory -Force -Path $Work | Out-Null
try {
    "== 1. zip"
    $unzip = Join-Path $Work 'unzip'
    Expand-Archive -LiteralPath $Zip -DestinationPath $unzip
    $staged = @(Get-ChildItem -LiteralPath $Stage -File | ForEach-Object { $_.Name } | Sort-Object)
    $got = @(Get-ChildItem -LiteralPath $unzip -File | ForEach-Object { $_.Name } | Sort-Object)
    Check (($staged -join '|') -eq ($got -join '|')) "zip names = staged names ($($got.Count) files)"
    $same = @($staged | Where-Object { (Test-Path -LiteralPath (Join-Path $unzip $_)) -and ((Hash (Join-Path $unzip $_)) -eq (Hash (Join-Path $Stage $_))) })
    Check ($same.Count -eq $staged.Count) "zip bytes = staged bytes ($($same.Count)/$($staged.Count))"

    "== 2. install from the staged folder (what the exe runs)"
    New-Item -Path $KPro -Force | Out-Null
    New-ItemProperty -LiteralPath $KPro -Name GCAD -Value 'C:\X\Support' -PropertyType String | Out-Null
    $inst = Join-Path $Work 'inst'
    $o = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Stage 'install.ps1') -InstallDir $inst -RegistryRoot $RegRoot -Force 2>&1
    Check ($LASTEXITCODE -eq 0) "install.ps1 exit code $LASTEXITCODE"
    $copied = @($Modules | Where-Object { (Test-Path -LiteralPath (Join-Path $inst $_)) -and ((Hash (Join-Path $inst $_)) -eq (Hash (Join-Path $Stage $_))) })
    Check ($copied.Count -eq 19) "19 SPart files installed byte for byte ($($copied.Count))"
    $gc = Join-Path $inst 'gcaddoc.lsp'
    $txt = if (Test-Path -LiteralPath $gc) { [IO.File]::ReadAllText($gc) } else { '' }
    $m = [regex]::Match($txt, '\(setq\s+\*SPART-FILES\*\s+\(list((?:\s*"[^"]*")*)\s*\)\s*\)')
    $names = @([regex]::Matches($m.Groups[1].Value, '"([^"]*)"') | ForEach-Object { $_.Groups[1].Value })
    Check ($names.Count -eq 9 -and ($names -notcontains 'SPPreview.lsp')) "gcaddoc.lsp loads the 9 modules, not SPPreview.lsp ($($names -join ','))"
    $raw = (Get-Item -LiteralPath $KPro).GetValue('GCAD', $null, 'DoNotExpandEnvironmentNames')
    Check ($raw -eq "$inst;C:\X\Support") "fake profile GCAD = install folder first ($raw)"
    Check (Test-Path -LiteralPath (Join-Path $inst 'install-log.json')) 'install-log.json written'

    "== 3. uninstall -RemoveFiles"
    $o2 = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Stage 'uninstall.ps1') -RemoveFiles -InstallDir $inst -RegistryRoot $RegRoot -Force 2>&1
    Check ($LASTEXITCODE -eq 0) "uninstall.ps1 exit code $LASTEXITCODE"
    $raw2 = (Get-Item -LiteralPath $KPro).GetValue('GCAD', $null, 'DoNotExpandEnvironmentNames')
    Check ($raw2 -eq 'C:\X\Support') "fake profile GCAD restored ($raw2)"
    Check (-not (Test-Path -LiteralPath $inst)) 'install folder removed (nothing else was in it)'
    if ($script:fails) { "---- install output"; $o | Out-String; "---- uninstall output"; $o2 | Out-String }
}
finally {
    if (Test-Path -LiteralPath $TestKey) { Remove-Item -LiteralPath $TestKey -Recurse -Force }
    if (Test-Path -LiteralPath $Work) { Remove-Item -LiteralPath $Work -Recurse -Force }
    "fake registry key left: $(Test-Path -LiteralPath $TestKey), sandbox left: $(Test-Path -LiteralPath $Work)"
}
"RESULT: $($script:passes) passed, $($script:fails) failed"
