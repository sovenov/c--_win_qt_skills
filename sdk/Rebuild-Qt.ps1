# Optional source rebuild. The ready-to-use kits are installed by Setup.ps1.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Root,
      [ValidateSet('Desktop','Software')][string]$Graphics='Desktop',
      [ValidateSet('Shared','Static')][string]$Linkage='Shared',
      [ValidateSet('x64','x86')][string]$Arch='x64',
      [ValidateRange(1,64)][int]$Jobs=4,
      [switch]$ConfirmLicense,[switch]$Resume,[switch]$DebugAndRelease)
$ErrorActionPreference='Stop'
$build="$PSScriptRoot/../skills/cpp-qt-windows-development/scripts/Build-Qt.ps1"
& $build -Root $Root -Arch $Arch -Graphics $Graphics -Linkage $Linkage -Jobs $Jobs -SourceCache "$PSScriptRoot/sources" -Offline -UseNMake -ConfirmLicense:$ConfirmLicense -Resume:$Resume -DebugAndRelease:$DebugAndRelease
