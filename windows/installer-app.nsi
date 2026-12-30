; SPDX-License-Identifier: GPL-3.0-or-later
; oncord-installer.exe, the one file people download. It puts the installer app into
; %LOCALAPPDATA%\oncord-installer, opens its window, and removes that folder when the window is closed.
Unicode true
Name "oncord installer"
!ifndef VERSION
  !define VERSION "0.0.0"
!endif
!ifndef NUMBERS
  !define NUMBERS "0.0.0.0"
!endif
OutFile "oncord-installer.exe"
Icon "app.ico"
RequestExecutionLevel user
ManifestDPIAware true
SilentInstall silent   ; the app has the window
SetCompressor /SOLID lzma

; what Windows shows in Properties > Details. NUMBERS: four of them, 0.2.9.0
VIProductVersion "${NUMBERS}"
VIAddVersionKey "ProductName" "oncord"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "FileDescription" "oncord installer"
VIAddVersionKey "CompanyName" "orqz"
VIAddVersionKey "LegalCopyright" "GNU GPL, version 3 or later"
VIAddVersionKey "OriginalFilename" "oncord-installer.exe"
VIAddVersionKey "Comments" "https://github.com/orqz/oncord"

!include "FileFunc.nsh"
!include "LogicLib.nsh"
!define APP "$LOCALAPPDATA\oncord-installer"

Section
  ; Opened twice: the window that is there comes to the front. One that is just closing still removes its
  ; files: at most 30 s. Windows frees the mutex of one that was ended.
  System::Call 'kernel32::CreateMutexW(p 0, i 0, w "Local\oncord-installer") p.R8'
  StrCpy $R9 0
  ${Do}
    FindWindow $R7 "" "oncord Installer"
    ${If} $R7 <> 0
      System::Call 'user32::IsIconic(p R7) i.R6'
      ${If} $R6 <> 0
        ShowWindow $R7 9   ; SW_RESTORE
      ${EndIf}
      System::Call 'user32::SetForegroundWindow(p R7)'
      SetErrorLevel 0
      Quit
    ${EndIf}
    System::Call 'kernel32::WaitForSingleObject(p R8, i 500) i.R6'
    ${If} $R6 = 0
    ${OrIf} $R6 = 0x80
      ${ExitDo}
    ${EndIf}
    IntOp $R9 $R9 + 1
    ${If} $R9 >= 60
      Quit
    ${EndIf}
  ${Loop}

  RMDir /r "${APP}"   ; of one that was ended
  ClearErrors
  SetOverwrite try   ; a file that can't be written sets the error flag
  SetOutPath "${APP}"
  File /r "oncord-installer\*.*"
  SetOutPath "$LOCALAPPDATA"   ; where the programs it opens start: nothing may keep its folder open
  ${If} ${Errors}
    MessageBox MB_OK|MB_ICONEXCLAMATION|MB_TOPMOST|MB_SETFOREGROUND "oncord's installer couldn't write its files to ${APP}. The disk may be full, or your antivirus may be checking them. Open it again in a minute."
    StrCpy $R7 1
  ${Else}
    ${GetParameters} $R0
    StrCpy $R9 0
    ${Do}   ; an antivirus that is still checking the new files refuses them for a moment
      ClearErrors
      ExecWait '"${APP}\oncord-installer.exe" $R0' $R7
      ${IfNot} ${Errors}
        ${ExitDo}
      ${EndIf}
      StrCpy $R7 1
      IntOp $R9 $R9 + 1
      ${If} $R9 >= 5
        MessageBox MB_OK|MB_ICONEXCLAMATION|MB_TOPMOST|MB_SETFOREGROUND "Windows didn't let oncord's installer open. An antivirus or Smart App Control may be checking or blocking it. Open it again in a minute. If this comes back, ask in #help on our Discord server."
        ${ExitDo}
      ${EndIf}
      Sleep 1000
    ${Loop}
  ${EndIf}

  StrCpy $R9 0
  ${Do}   ; parts of its window can take a moment to close: at most 10 s
    RMDir /r "${APP}"
    ${IfNot} ${FileExists} "${APP}\*.*"
      ${ExitDo}
    ${EndIf}
    IntOp $R9 $R9 + 1
    Sleep 200
  ${LoopUntil} $R9 >= 50
  SetErrorLevel $R7
SectionEnd
