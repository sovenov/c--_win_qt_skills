[CmdletBinding()]
param([Parameter(Mandatory)][string]$VM,[Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9_-]+$')][string]$ShareName,
      [Parameter(Mandatory)][string]$Stage,[Parameter(Mandatory)][string[]]$Programs,
      [switch]$CompileRunner,[string]$VBoxManage="$env:ProgramFiles\Oracle\VirtualBox\VBoxManage.exe")
$ErrorActionPreference='Stop'
$info=& $VBoxManage showvminfo $VM --machinereadable
if ($LASTEXITCODE -or $info -notcontains 'VMState="running"') {throw 'Expected an approved, running test VM'}
$shares=@{}
foreach ($line in $info) {
    if ($line -match '^SharedFolder(Name|Path)((?:Global|Machine|Transient)Mapping\d+)="(.*)"$') {
        $key=$Matches[1]+$Matches[2]
        if ($shares.ContainsKey($key)) {throw 'Ambiguous mapping'}
        $shares[$key]=$Matches[3].Replace('\\','\')
    }
}
$names=@($shares.Keys | Where-Object {$_ -like 'Name*' -and $shares[$_] -ceq $ShareName})
if ($names.Count -ne 1) {throw 'Expected one existing share'}
$root=Get-Item -LiteralPath $shares[$names[0].Replace('Name','Path')]
$Stage=(Resolve-Path -LiteralPath $Stage).ProviderPath
if ($Stage -eq [IO.Path]::GetPathRoot($Stage)) {throw 'Use a dedicated application folder'}
$Stage=$Stage.TrimEnd('\','/')
if ($root.FullName.StartsWith("$Stage\",[StringComparison]::OrdinalIgnoreCase) -or $root.FullName -eq $Stage) {throw 'The share must be outside the stage'}
foreach ($app in $Programs) {
    if ($app -notmatch '^[a-z0-9_-]+\.exe$' -or !(Test-Path -LiteralPath "$Stage\$app" -PathType Leaf)) {throw "Invalid smoke program $app"}
}
if (Get-ChildItem -LiteralPath $Stage -Recurse -Force -Attributes ReparsePoint) {throw 'Use an ordinary staging tree'}
$files=@(Get-ChildItem -LiteralPath $Stage -Recurse -Force -File | ForEach-Object {
    [pscustomobject]@{Name=$_.FullName.Substring($Stage.Length+1);SHA256=(Get-FileHash -LiteralPath $_.FullName).Hash}
})
$tag='qt-'+[guid]::NewGuid().ToString('N').Substring(0,12)
$out=(New-Item -ItemType Directory -Path (Join-Path $root.FullName $tag)).FullName
Copy-Item -LiteralPath $Stage -Destination "$out\payload" -Recurse
foreach ($script in 'Test-Application.ps1','Guest.ps1') {Copy-Item -LiteralPath "$PSScriptRoot/$script" -Destination $out}
@{Files=$files;Programs=$Programs} | ConvertTo-Json -Depth 4 | Set-Content "$out\manifest.json" -Encoding UTF8
$runner='Guest.ps1'
if ($CompileRunner) {
    $csc=Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319\csc.exe'
    $source=(Resolve-Path "$PSScriptRoot/../assets/Guest.cs").ProviderPath
    & $csc /nologo /target:exe /r:System.Web.Extensions.dll /out:"$out\Guest.exe" $source | Out-Host
    if ($LASTEXITCODE) {throw 'Guest runner compilation failed'}
    $runner='Guest.exe'
}
[pscustomobject]@{Path=$out;Guest="\\VBOXSVR\$ShareName\$tag\$runner";Result="$out\result.json"}
