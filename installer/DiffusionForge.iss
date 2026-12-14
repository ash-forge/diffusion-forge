; Copyright (C) 2026 Daniel Elliott / Barrer Software. All rights reserved.
; SPDX-License-Identifier: AGPL-3.0-only OR LicenseRef-DiffusionForge-Commercial
;
; Diffusion Forge Windows Desktop Installer (Inno Setup 6.6+ / 7.x)
; Build via:
;   pwsh -File installer\build-installer-license.ps1
;   iscc /DAppVersion=0.5.0 /DStageDir=..\dist\win-x64 /DOutDir=..\dist installer\DiffusionForge.iss

#ifndef AppVersion
  #define AppVersion "0.5.0"
#endif
#ifndef StageDir
  #define StageDir "..\dist\win-x64"
#endif
#ifndef OutDir
  #define OutDir "..\dist"
#endif

[Setup]
AppId={{8E3F2D4A-9B1C-4E7A-A6D5-1F8C3B9E2A05}
AppName=Diffusion Forge
AppVersion={#AppVersion}
AppVerName=Diffusion Forge {#AppVersion}
AppPublisher=Barrer Software (Ash Forge)
AppPublisherURL=https://ash-forge.com
AppSupportURL=https://github.com/ash-forge/diffusion-forge/issues
AppUpdatesURL=https://github.com/ash-forge/diffusion-forge/releases
VersionInfoCompany=Barrer Software (Ash Forge)
VersionInfoDescription=Diffusion Forge Setup - From-Scratch Image Diffusion Model Creation Studio
VersionInfoCopyright=Copyright (C) 2026 Daniel Elliott / Barrer Software. All rights reserved.
VersionInfoProductName=Diffusion Forge
VersionInfoProductTextVersion={#AppVersion}
VersionInfoVersion={#AppVersion}.0
DefaultDirName={autopf}\Diffusion Forge
DefaultGroupName=Diffusion Forge
AllowNoIcons=yes
DisableWelcomePage=no
LicenseFile=INSTALLER_LICENSE.txt
OutputDir={#OutDir}
OutputBaseFilename=DiffusionForge-Setup-v{#AppVersion}-win-x64
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern dark
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
ChangesEnvironment=yes
ChangesAssociations=yes
SetupIconFile=..\assets\diffusion-forge.ico
UninstallDisplayIcon={app}\DiffusionForge.exe

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Messages]
BeveledLabel=Ash Forge | Barrer Software (ash-forge.com)
WelcomeLabel1=Welcome to [name] Setup
WelcomeLabel2=This will install [name/ver] by Barrer Software on your computer.%n%nDiffusion Forge is a zero-NuGet .NET 10 From-Scratch Image Model Creation Studio featuring Clean-Room KL-VAE (4-ch & 16-ch FLUX-grade), PatchGAN + Laplacian sharpness, .dflat FP16 latent caching, CUDA/cuBLAS + Vulkan SPIR-V + AVX2 training, WD14 ONNX tagging, HavenBundle .safetensors & GGUF v3 Q8_0 export.%n%nNo external .NET or Python installation is required.

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked
Name: "addtopath"; Description: "Add diffusion-forge CLI & server to PATH"; GroupDescription: "System Integration:"
Name: "associateproj"; Description: "Associate .dfproj.json project files with Diffusion Forge"; GroupDescription: "System Integration:"

[Files]
Source: "{#StageDir}\DiffusionForge.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\diffusion-forge.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\README.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\NOTICE"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\COMMERCIAL_LICENSE.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\RESELL_COMMERCIAL_LICENSE.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#StageDir}\SECURITY.md"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{group}\Diffusion Forge"; Filename: "{app}\DiffusionForge.exe"; Comment: "Diffusion Forge From-Scratch Image Model Creation Studio"
Name: "{group}\Uninstall Diffusion Forge"; Filename: "{uninstallexe}"
Name: "{autodesktop}\Diffusion Forge"; Filename: "{app}\DiffusionForge.exe"; Tasks: desktopicon

[Registry]
Root: HKA; Subkey: "Software\Classes\.dfproj.json"; ValueType: string; ValueName: ""; ValueData: "DiffusionForge.Project"; Flags: uninsdeletevalue; Tasks: associateproj
Root: HKA; Subkey: "Software\Classes\DiffusionForge.Project"; ValueType: string; ValueName: ""; ValueData: "Diffusion Forge Project"; Flags: uninsdeletekey; Tasks: associateproj
Root: HKA; Subkey: "Software\Classes\DiffusionForge.Project\DefaultIcon"; ValueType: string; ValueName: ""; ValueData: "{app}\DiffusionForge.exe,0"; Tasks: associateproj
Root: HKA; Subkey: "Software\Classes\DiffusionForge.Project\shell\open\command"; ValueType: string; ValueName: ""; ValueData: """{app}\DiffusionForge.exe"" ""%1"""; Tasks: associateproj

[Run]
Filename: "{app}\DiffusionForge.exe"; Description: "Launch Diffusion Forge Studio"; Flags: nowait postinstall skipifsilent

[Code]
procedure EnvAddPath(PathToAdd: string);
var
  RootKey: Integer;
  SubKey, Paths: string;
begin
  if IsAdminInstallMode then begin
    RootKey := HKEY_LOCAL_MACHINE;
    SubKey := 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment';
  end else begin
    RootKey := HKEY_CURRENT_USER;
    SubKey := 'Environment';
  end;
  if not RegQueryStringValue(RootKey, SubKey, 'Path', Paths) then Paths := '';
  if Pos(';' + Uppercase(PathToAdd) + ';', ';' + Uppercase(Paths) + ';') > 0 then Exit;
  if (Length(Paths) > 0) and (Paths[Length(Paths)] <> ';') then Paths := Paths + ';';
  Paths := Paths + PathToAdd;
  RegWriteExpandStringValue(RootKey, SubKey, 'Path', Paths);
end;

procedure EnvRemovePath(PathToRemove: string);
var
  RootKey, P: Integer;
  SubKey, Paths, UpperPath, UpperTarget: string;
begin
  if IsAdminInstallMode then begin
    RootKey := HKEY_LOCAL_MACHINE;
    SubKey := 'SYSTEM\CurrentControlSet\Control\Session Manager\Environment';
  end else begin
    RootKey := HKEY_CURRENT_USER;
    SubKey := 'Environment';
  end;
  if not RegQueryStringValue(RootKey, SubKey, 'Path', Paths) then Exit;
  UpperPath := ';' + Uppercase(Paths) + ';';
  UpperTarget := ';' + Uppercase(PathToRemove) + ';';
  P := Pos(UpperTarget, UpperPath);
  if P = 0 then Exit;
  Delete(Paths, P, Length(PathToRemove) + 1);
  if (Length(Paths) > 0) and (Paths[Length(Paths)] = ';') then Delete(Paths, Length(Paths), 1);
  if (Length(Paths) > 0) and (Paths[1] = ';') then Delete(Paths, 1, 1);
  RegWriteExpandStringValue(RootKey, SubKey, 'Path', Paths);
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if (CurStep = ssPostInstall) and WizardIsTaskSelected('addtopath') then
    EnvAddPath(ExpandConstant('{app}'));
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep = usPostUninstall then
    EnvRemovePath(ExpandConstant('{app}'));
end;
