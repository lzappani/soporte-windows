Unicode True
RequestExecutionLevel user
!include "MUI2.nsh"
!include "nsDialogs.nsh"
!ifndef BRAND
  !error "Defina BRAND (BiblioTech o Yvotyhub)"
!endif
!ifndef ASSISTANT_EXE
  !error "Defina ASSISTANT_EXE con el asistente generado para el grupo de esa marca"
!endif
!ifndef PRODUCT_VERSION
  !error "Defina PRODUCT_VERSION con cuatro números"
!endif
!define MUI_ICON "build/${BRAND}/marca.ico"
!define MUI_UNICON "build/${BRAND}/marca.ico"
ManifestDPIAware true
BrandingText " "
SetFont "Segoe UI" 10
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_RIGHT
!define MUI_HEADERIMAGE_BITMAP "build/${BRAND}/cabecera.bmp"
!define MUI_HEADERIMAGE_UNBITMAP "build/${BRAND}/cabecera.bmp"
Name "Soporte ${BRAND}"
VIProductVersion "${PRODUCT_VERSION}"
VIAddVersionKey "ProductName" "Soporte Windows"
VIAddVersionKey "ProductVersion" "${PRODUCT_VERSION}"
VIAddVersionKey "FileVersion" "${PRODUCT_VERSION}"
VIAddVersionKey "FileDescription" "Instalador de Soporte ${BRAND}"
VIAddVersionKey "OriginalFilename" "Soporte-${BRAND}-Windows.exe"
VIAddVersionKey "LegalCopyright" "Copyright 2026 Leandro Zappani"
OutFile "dist/Soporte-${BRAND}-Windows.exe"
; SIGN_TOOL_COMMAND must sign and verify the file passed as its last argument.
!ifdef SIGN_TOOL_COMMAND
  !uninstfinalize '${SIGN_TOOL_COMMAND} "%1"' = 0
  !finalize '${SIGN_TOOL_COMMAND} "%1"' = 0
!endif
InstallDir "$LOCALAPPDATA\Soporte-${BRAND}"
!define UNINSTALL_KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\Soporte-${BRAND}"
Var Organization
Var OrganizationInput
Var LabelFont
Page custom OrganizationPage OrganizationLeave
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Spanish"

Function .onInit
  CreateFont $LabelFont "Segoe UI" 11 600
  ReadRegStr $Organization HKCU "${UNINSTALL_KEY}" "Organization"
FunctionEnd

Function OrganizationPage
  !insertmacro MUI_HEADER_TEXT "Instalá Soporte ${BRAND}" "Asistencia remota para tu equipo"
  nsDialogs::Create 1018
  Pop $0
  ${If} $0 == error
    Abort
  ${EndIf}
  SetCtlColors $0 SYSCLR:8 SYSCLR:5
  ${NSD_CreateLabel} 10u 10u 90% 16u "Nombre de la empresa o institución"
  Pop $0
  SendMessage $0 ${WM_SETFONT} $LabelFont 1
  SetCtlColors $0 SYSCLR:8 SYSCLR:5
  ${NSD_CreateText} 10u 30u 92% 18u "$Organization"
  Pop $OrganizationInput
  SendMessage $OrganizationInput ${EM_SETLIMITTEXT} 80 0
  ${NSD_CreateLabel} 10u 55u 92% 22u "Usamos este nombre para reconocer tu solicitud de soporte."
  Pop $0
  SetCtlColors $0 SYSCLR:8 SYSCLR:5
  ${NSD_CreateLabel} 10u 84u 92% 36u "Abrí el asistente desde Inicio cuando necesites ayuda. Vas a poder aceptar o rechazar el acceso a tu escritorio."
  Pop $0
  SetCtlColors $0 SYSCLR:8 SYSCLR:5
  ${NSD_SetFocus} $OrganizationInput
  nsDialogs::Show
FunctionEnd

Function OrganizationLeave
  ${NSD_GetText} $OrganizationInput $Organization
  StrCpy $0 0
  StrCpy $2 ""
  scan:
    StrCpy $1 $Organization 1 $0
    StrCmp $1 "" done
    ; These characters would change argument boundaries/escaping in a Windows shortcut.
    StrCmp $1 '"' invalid
    StrCmp $1 "\" invalid
    StrCmp $1 "<" invalid
    StrCmp $1 ">" invalid
    StrCmp $1 " " next
    StrCmp $1 "$\t" next
    StrCpy $2 "text"
  next:
    IntOp $0 $0 + 1
    Goto scan
  invalid:
    MessageBox MB_OK|MB_ICONEXCLAMATION "Usá un nombre sin comillas dobles rectas, barras invertidas ni signos de mayor o menor."
    Abort
  done:
    StrCmp $2 "" 0 valid
    MessageBox MB_OK|MB_ICONEXCLAMATION "Ingresá un nombre para que podamos identificar tu solicitud."
    Abort
  valid:
FunctionEnd

Section
  StrCmp $Organization "" 0 +2
    Abort "Ingresá el nombre de la biblioteca, empresa o persona desde el instalador."
  SetShellVarContext current
  SetOutPath "$INSTDIR"
  File /oname=Soporte.exe "build/${BRAND}/Soporte.exe"
  IfErrors 0 +2
    Abort "No se pudo instalar el iniciador de soporte."
  ExecWait '"$INSTDIR\Soporte.exe" --prepare' $0
  StrCmp $0 "0" +2
    Abort "No se pudo preparar la identidad de la marca. Revisá los permisos del usuario y .NET Framework 4.8."
  File /oname=Asistente.exe "${ASSISTANT_EXE}"
  IfErrors 0 +2
    Abort "Cerrá el asistente y volvé a ejecutar el instalador."
  File /oname=Asistente.msh "build/${BRAND}/Asistente.msh"
  IfErrors 0 +2
    Abort "No se pudo instalar el perfil de soporte."
  File /oname=marca.ico "build/${BRAND}/marca.ico"
  File /oname=LICENSE.txt "LICENSE"
  File /oname=NOTICE.txt "NOTICE"
  WriteUninstaller "$INSTDIR\Desinstalar.exe"
  CreateShortcut "$SMPROGRAMS\Soporte ${BRAND}.lnk" "$INSTDIR\Soporte.exe" '"${BRAND} - $Organization"' "$INSTDIR\marca.ico"
  IfErrors 0 +2
    Abort "No se pudo crear el acceso en Inicio. Volvé a ejecutar el instalador."
  WriteRegStr HKCU "${UNINSTALL_KEY}" "Organization" "$Organization"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayName" "Soporte ${BRAND}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "UninstallString" '"$INSTDIR\Desinstalar.exe"'
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayVersion" "${PRODUCT_VERSION}"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "Publisher" "Leandro Zappani"
  WriteRegStr HKCU "${UNINSTALL_KEY}" "DisplayIcon" "$INSTDIR\marca.ico"
SectionEnd
Section "Uninstall"
  SetShellVarContext current
  Delete "$SMPROGRAMS\Soporte ${BRAND}.lnk"
  Delete "$INSTDIR\Soporte.exe"
  Delete "$INSTDIR\Asistente.p12"
  Delete "$INSTDIR\Asistente.exe"
  Delete "$INSTDIR\Asistente.msh"
  Delete "$INSTDIR\LICENSE.txt"
  Delete "$INSTDIR\NOTICE.txt"
  Delete "$INSTDIR\marca.ico"
  Delete "$INSTDIR\Desinstalar.exe"
  RMDir "$INSTDIR"
  DeleteRegKey HKCU "${UNINSTALL_KEY}"
SectionEnd
