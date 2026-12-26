# Use the built static desktop starter and the optional matching translation tools.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Template,[Parameter(Mandatory)][string]$Tools)
$ErrorActionPreference='Stop'
$root=(Resolve-Path -LiteralPath $Template).ProviderPath
$dir=Join-Path $root ('translation-'+[guid]::NewGuid().ToString('N'))
[void][IO.Directory]::CreateDirectory($dir)
$ts=Join-Path $dir 'test.ts'
$qm=Join-Path $dir 'test.qm'
foreach ($tool in 'lupdate','lrelease') {
    $version=& "$Tools/$tool.exe" -version
    if ($LASTEXITCODE -or "$version" -notmatch '\b5\.15\.19$') {throw "Wrong $tool version"}
}
& "$Tools/lupdate.exe" "$root/source/src/window.h" -ts $ts
if ($LASTEXITCODE) {throw 'lupdate failed'}
[xml]$doc=[IO.File]::ReadAllText($ts)
if ($doc.TS.context.name -ne 'Window') {throw 'Missing Window translation context'}
$translations=@{Application='Test title';Welcome='Test heading'}
foreach ($item in $doc.TS.context.message) {
    $node=$item.SelectSingleNode('translation')
    $node.RemoveAttribute('type')
    $node.InnerText=$translations[$item.source]
}
$doc.Save($ts)
& "$Tools/lrelease.exe" $ts -qm $qm
if ($LASTEXITCODE) {throw 'lrelease failed'}
& "$root/build/window_test.exe" --translation $qm
if ($LASTEXITCODE) {throw "Translated window test failed ($LASTEXITCODE)"}
'Verified translated title and heading in a real Qt window'
