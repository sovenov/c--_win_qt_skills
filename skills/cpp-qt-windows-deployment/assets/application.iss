[Setup]
AppId={#StableId}
AppName={#Product}
AppVersion={#Release}
DefaultDirName={localappdata}\Programs\{#StableId}
PrivilegesRequired=lowest
MinVersion=10.0.14393
#if Target == "x64"
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
#endif
OutputBaseFilename={#StableId}-{#Release}
Compression=lzma2
SolidCompression=yes
UninstallDisplayIcon={app}\{#Entry}
CloseApplications=no
#ifdef IsolatedTest
CreateUninstallRegKey=no
UsePreviousAppDir=no
UsePreviousGroup=no
AllowNoIcons=yes
#endif

[Files]
Source: "{#Payload}\*"; DestDir: "{app}"; Flags: recursesubdirs createallsubdirs ignoreversion

#ifndef IsolatedTest
[Icons]
Name: "{autoprograms}\{#Product}"; Filename: "{app}\{#Entry}"
#endif
