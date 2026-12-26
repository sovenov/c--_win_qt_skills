[CmdletBinding()]
param([Parameter(Mandatory)][string]$Stage,[Parameter(Mandatory)][string]$Output,
      [Parameter(Mandatory)][ValidatePattern('^[a-zA-Z0-9_.-]+\.exe$')][string]$Entry,
      [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9][A-Za-z0-9_.-]+$')][string]$StableId,
      [Parameter(Mandatory)][ValidatePattern('^[\p{L}0-9 _.-]+$')][string]$Product,
      [Parameter(Mandatory)][ValidatePattern('^\d+(\.\d+){1,3}$')][string]$Release,
      [ValidateSet('x64','x86')][string]$Arch='x64',[string]$Compiler,[switch]$IsolatedTest)
$ErrorActionPreference='Stop'
$Stage=(Resolve-Path -LiteralPath $Stage).ProviderPath
if ($Stage -eq [IO.Path]::GetPathRoot($Stage)) {throw 'Use a dedicated application folder'}
$Stage=$Stage.TrimEnd('\','/')
$Output=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Output)
if (!(Test-Path -LiteralPath "$Stage\$Entry" -PathType Leaf)) {throw 'Missing entry EXE'}
if ((Test-Path -LiteralPath $Output) -or $Output.StartsWith("$Stage\",[StringComparison]::OrdinalIgnoreCase)) {throw 'Use a fresh output outside the stage'}
if (!$Compiler) {
    $Compiler=(Get-Command ISCC.exe -ErrorAction SilentlyContinue).Source
    if (!$Compiler) {
        $Compiler=Get-Item -Path "$env:ProgramFiles\Inno Setup *\ISCC.exe","${env:ProgramFiles(x86)}\Inno Setup *\ISCC.exe" -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
    }
}
if (!$Compiler) {throw 'Supply the path to the installed Inno Setup compiler with -Compiler'}
[void][IO.Directory]::CreateDirectory($Output)
Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.Compression.ZipFile]::CreateFromDirectory($Stage,"$Output\$StableId-$Release.zip")
$flags=@()
if ($IsolatedTest) {$flags+='/DIsolatedTest=1'}
& $Compiler @flags "/O$Output" "/DStableId=$StableId" "/DProduct=$Product" "/DRelease=$Release" "/DPayload=$Stage" "/DEntry=$Entry" "/DTarget=$Arch" "$PSScriptRoot\..\assets\application.iss"
if ($LASTEXITCODE) {throw "Inno Setup failed with $LASTEXITCODE"}
Get-ChildItem -LiteralPath $Output -File | Get-FileHash | Select-Object Path,Hash | ConvertTo-Json
