# No switch means diagnosis only. -InstallMissing requires the user's choice of the repository.
[CmdletBinding(DefaultParameterSetName='Plan')]
param(
    [Parameter(ParameterSetName='Plan')][ValidateSet('x64','x86')][string]$Arch='x64',
    [Parameter(ParameterSetName='Plan')][ValidateSet('Desktop','Software')][string]$Graphics='Desktop',
    [Parameter(ParameterSetName='Plan')][ValidateSet('Shared','Static')][string]$Linkage='Shared',
    [Parameter(ParameterSetName='Plan')][ValidateSet('v143','v142')][string]$Toolset='v143',
    [Parameter(ParameterSetName='Plan')][switch]$InstallMissing,
    [Parameter(Mandatory,ParameterSetName='Parts')][string[]]$Component,
    [Parameter(Mandatory,ParameterSetName='Audit')][switch]$All,
    [Parameter(ParameterSetName='Parts')][Parameter(Mandatory,ParameterSetName='Audit')][switch]$VerifyOnly,
    [string]$Source,[string]$Destination
)
$ErrorActionPreference='Stop'
$dev="$PSScriptRoot/../skills/cpp-qt-windows-development/scripts"
$installer="$dev/Install-Dependencies.ps1"
if ($PSCmdlet.ParameterSetName -ne 'Plan') {
    & $installer @PSBoundParameters
    return
}
. "$dev/Toolchain.ps1"
$profile=@{Arch=$Arch;Graphics=$Graphics;Linkage=$Linkage;Toolset=$Toolset;SdkRoot=$Destination}
$empty=$Destination -and !(Test-Path -LiteralPath "$Destination/manifest.json")
$plan=Get-QtRequirements @profile -Fresh:$empty
if ($InstallMissing -and $plan.Components.Count) {
    $null=& $installer -Source $Source -Destination $Destination -Component $plan.Components
    $plan=Get-QtRequirements @profile
}
$plan | ConvertTo-Json -Depth 5
if ($InstallMissing -and !$plan.Ready) {
    throw "Manual setup still required: $($plan.Missing -join ', '). See c++_win_qt_req/README.md and repeat sdk/Doctor.cmd."
}
