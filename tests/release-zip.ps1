# Exercise the actual GitHub asset decoder offline using locally packed ZIP files.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Archives)
$ErrorActionPreference='Stop'
$repo=(Resolve-Path -LiteralPath "$PSScriptRoot/..").ProviderPath
$fixture=Join-Path $repo ('.local/z-'+[guid]::NewGuid().ToString('N').Substring(0,8))
$packs=(Resolve-Path -LiteralPath $Archives).ProviderPath
[void][IO.Directory]::CreateDirectory($fixture)
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
. "$repo/skills/cpp-qt-windows-development/scripts/Manage-Skills.ps1" -Destination "$fixture/skills" -Action Status | Out-Null
$client=[pscustomobject]@{Data=$null}
$client | Add-Member -MemberType ScriptMethod -Name GetByteArrayAsync -Value {
    param($Url)
    if ($Url -notmatch '^https://github\.com/sovenov/c--_win_qt_skills/releases/download/v1\.0\.0/cpp-qt-windows-.*\.zip$') {throw 'Wrong URL'}
    [Threading.Tasks.Task]::FromResult($this.Data)
}
foreach ($item in $names) {
    $file="$packs/$item.zip"
    $client.Data=[IO.File]::ReadAllBytes($file)
    $asset=[pscustomobject]@{name="$item.zip";size=$client.Data.Length;digest='sha256:'+(Get-FileHash -LiteralPath $file).Hash.ToLowerInvariant()}
    $release=[pscustomobject]@{tag_name='v1.0.0';assets=@($asset)}
    $folder=Join-Path $fixture $item
    Get-PublishedSkill $release $item $folder
    if ((Get-SkillVersion $folder $item) -ne '1.0.0' -or (Get-SkillDigest $folder) -ne (Get-SkillDigest (Join-Path "$repo/skills" $item))) {
        throw "ZIP verification mismatch for $item"
    }
    $client.Data[2]=$client.Data[2] -bxor 1
    $failure=$false
    try {Get-PublishedSkill $release $item "$folder-invalid"} catch {$failure=$_.Exception.Message -match 'SHA256 mismatch'}
    if (!$failure -or (Test-Path -LiteralPath "$folder-invalid")) {throw 'Damaged asset accepted'}
}
'All skill ZIPs, release URLs and digest rejection verified'
