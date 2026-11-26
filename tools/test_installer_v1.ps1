# Reproduces the v1 installer defects in the same sandbox as test_installer.ps1.
# The v1 copies are patched so they can only see the FAKE registry tree and can
# never fall back to the real D:\...\LISP install-log.json.
param([string]$Work = 'C:\Users\이지평\AppData\Local\Temp\claude\74c2889fc5cd43fa\81508079-3559-46ee-88ba-61b2e43206b8\scratchpad\insttest-v1')
$ErrorActionPreference = 'Stop'
$Proj = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$TestKey = 'HKCU:\Software\SPartInstallerTest'
$RegRoot = "$TestKey\Gstarsoft"
$KPro = "$RegRoot\GstarMechStd\R26\ko-KR\Profiles\GstarMech2026Pro\General"
function RegRaw($k, $n) { (Get-Item -LiteralPath $k).GetValue($n, $null, 'DoNotExpandEnvironmentNames') }
function Txt($p) { [System.Text.Encoding]::GetEncoding(28591).GetString([System.IO.File]::ReadAllBytes($p)) }
try {
    if (Test-Path -LiteralPath $TestKey) { Remove-Item -LiteralPath $TestKey -Recurse -Force }
    if (Test-Path -LiteralPath $Work) { Remove-Item -LiteralPath $Work -Recurse -Force }
    $pkg = Join-Path $Work 'pkg'; $Dir = Join-Path $Work 'LISP'
    New-Item -ItemType Directory -Force -Path $pkg, $Dir | Out-Null
    New-Item -Path $KPro -Force | Out-Null
    New-ItemProperty -LiteralPath $KPro -Name GCAD -Value 'C:\X\Support' -PropertyType String | Out-Null
    $inst = (Get-Content -LiteralPath (Join-Path $Proj 'installer\orig\install.ps1') -Raw).Replace("'HKCU:\Software\Gstarsoft'", "'$RegRoot'")
    $unin = Get-Content -LiteralPath (Join-Path $Proj 'installer\orig\uninstall.ps1') -Raw
    $unin = $unin.Replace('Join-Path "D:\$preferred\LISP" ''install-log.json''', 'Join-Path $Here ''NO_SUCH_1.json''')
    $unin = $unin.Replace("Join-Path (Join-Path `$env:LOCALAPPDATA 'SPart\LISP') 'install-log.json'", "Join-Path `$Here 'NO_SUCH_2.json'")
    if ($unin -notmatch 'NO_SUCH_1' -or $unin -notmatch 'NO_SUCH_2' -or $unin.Contains("'SPart\LISP') 'install-log.json'") -or $unin.Contains('"D:\$preferred\LISP" ''install-log.json''')) { throw 'v1 uninstall fallback paths were not patched - stop' }
    Set-Content -LiteralPath (Join-Path $pkg 'install.ps1') -Value $inst -Encoding ASCII
    Set-Content -LiteralPath (Join-Path $Dir 'uninstall.ps1') -Value $unin -Encoding ASCII
    foreach ($s in 'SPPipe','SPProfile','SPBolt','SPTap','SPGear','SPSprocket','SPBearing','SPChain','SPart') {
        foreach ($e in 'lsp','dcl') { Copy-Item -LiteralPath (Join-Path $Proj "orig\$s.$e") -Destination $pkg }
    }

    "== v1 install on a GstarCAD 2026 style profile (GCAD value)"
    $o = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $pkg 'install.ps1') -InstallDir $Dir 2>&1 | Out-String
    "  registry after v1 install : " + (RegRaw $KPro 'GCAD')
    "  v1 said                   : " + (($o -split "`r?`n") | Where-Object { $_ -match 'No GstarCAD profile' })

    "== v1 re-install after BOSSPLATE.lsp was added to gcaddoc.lsp"
    $gc = Join-Path $Dir 'gcaddoc.lsp'
    $t = (Txt $gc).Replace('"SPart.lsp"))', '"SPart.lsp" "BOSSPLATE.lsp"))')
    [System.IO.File]::WriteAllText($gc, $t, [System.Text.Encoding]::ASCII)
    "  list before re-install    : " + ([regex]::Match((Txt $gc), '\(list[^)]*\)').Value)
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $pkg 'install.ps1') -InstallDir $Dir 2>&1 | Out-Null
    "  list after re-install     : " + ([regex]::Match((Txt $gc), '\(list[^)]*\)').Value)
    "  backups made              : " + @(Get-ChildItem -LiteralPath $Dir | Where-Object { $_.Name -like 'gcaddoc.lsp?*' }).Count

    "== v1 install started from inside the install folder"
    Copy-Item -LiteralPath (Join-Path $pkg 'install.ps1') -Destination $Dir
    foreach ($f in Get-ChildItem -LiteralPath $pkg -Filter 'SP*') { Copy-Item -LiteralPath $f.FullName -Destination $Dir -Force }
    $ErrorActionPreference = 'Continue'   # v1 writes its error to stderr
    $o = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Dir 'install.ps1') -InstallDir $Dir 2>&1 | Out-String
    $ErrorActionPreference = 'Stop'
    "  exit code $LASTEXITCODE; " + (($o -split "`r?`n") | Where-Object { $_ -match 'with itself' } | Select-Object -First 1)

    "== v1 uninstall -RemoveFiles with other files in the folder"
    Set-Content -LiteralPath (Join-Path $Dir 'BOSSPLATE.lsp') -Value '(princ)'
    Set-Content -LiteralPath (Join-Path $Dir 'manual.pptx') -Value 'x'
    if (-not (Test-Path -LiteralPath (Join-Path $Dir 'install-log.json'))) { throw 'no sandbox log next to the v1 uninstall copy - stop' }
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Dir 'uninstall.ps1') -RemoveFiles 2>&1 | Out-Null
    "  folder still exists       : " + (Test-Path -LiteralPath $Dir) + "  (BOSSPLATE.lsp, manual.pptx were in it)"
} finally {
    if (Test-Path -LiteralPath $TestKey) { Remove-Item -LiteralPath $TestKey -Recurse -Force }
    "registry test key removed: $(-not (Test-Path -LiteralPath $TestKey))"
}
