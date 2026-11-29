Unicode true
!define MUI_ICON "dtvplus.ico"
!define MUI_UNICON "dtvplus.ico"
!include "MUI2.nsh"

!ifndef DIST
  !define DIST "..\fork-build\dist"
!endif
!ifndef OUTFILE
  !define OUTFILE "..\fork-build\dtvplus-player-setup.exe"
!endif

Name "DTVPlus Player"
Icon "dtvplus.ico"
UninstallIcon "dtvplus.ico"
OutFile "${OUTFILE}"
VIProductVersion "0.42.0.0"
VIAddVersionKey "ProductName" "DTVPlus Player"
VIAddVersionKey "FileDescription" "DTVPlus Player - instalador"
VIAddVersionKey "FileVersion" "0.42.0"
VIAddVersionKey "CompanyName" "DTVPlus"
VIAddVersionKey "LegalCopyright" "GPLv3 + componentes nonfree"
InstallDir "$PROGRAMFILES64\DTVPlus Player"
InstallDirRegKey HKLM "Software\DTVPlusPlayer" "InstallDir"
RequestExecutionLevel admin
SetCompressor /SOLID lzma

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "PortugueseBR"
!insertmacro MUI_LANGUAGE "English"

Section "Install"
  SetOutPath "$INSTDIR"
  File /r "${DIST}\*.*"
  WriteUninstaller "$INSTDIR\uninstall.exe"
  WriteRegStr HKLM "Software\DTVPlusPlayer" "InstallDir" "$INSTDIR"
  CreateDirectory "$SMPROGRAMS\DTVPlus Player"
  CreateShortcut "$SMPROGRAMS\DTVPlus Player\DTVPlus Player.lnk" "$INSTDIR\dtvplus.exe"
  CreateShortcut "$SMPROGRAMS\DTVPlus Player\Desinstalar.lnk" "$INSTDIR\uninstall.exe"
  WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\DTVPlusPlayer" "DisplayName" "DTVPlus Player"
  WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\DTVPlusPlayer" "DisplayIcon" "$INSTDIR\dtvplus.exe"
  WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\DTVPlusPlayer" "UninstallString" "$INSTDIR\uninstall.exe"
  WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\DTVPlusPlayer" "InstallLocation" "$INSTDIR"
  WriteRegDWORD HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\DTVPlusPlayer" "NoModify" 1
SectionEnd

Section "Uninstall"
  RMDir /r "$INSTDIR"
  RMDir /r "$SMPROGRAMS\DTVPlus Player"
  DeleteRegKey HKLM "Software\DTVPlusPlayer"
  DeleteRegKey HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\DTVPlusPlayer"
SectionEnd
