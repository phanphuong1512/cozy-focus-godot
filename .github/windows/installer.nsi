; Bộ cài Windows. Dựng: makensis -DVERSION=1.0.0 -DGAME_EXE=<đường dẫn tuyệt đối> -DOUT_FILE=<đường dẫn tuyệt đối> installer.nsi
; Cài cho riêng người dùng (không cần quyền quản trị) vì game tự thay file .exe của mình khi cập nhật.
Unicode true
ManifestDPIAware true
SetCompressor /SOLID lzma
RequestExecutionLevel user

!define APP "Deskmates"
!define EXE "Deskmates.exe"
!define OLD "Cozy Focus Room" ; tên game tới bản 1.0.39
!define UNINST "Software\Microsoft\Windows\CurrentVersion\Uninstall\DeskmatesPixel"
!define OLD_UNINST "Software\Microsoft\Windows\CurrentVersion\Uninstall\CozyFocusRoom" ; khóa tới bản 1.0.49

Name "${APP}"
OutFile "${OUT_FILE}"
InstallDir "$LOCALAPPDATA\Programs\Deskmates"
InstallDirRegKey HKCU "${UNINST}" "InstallLocation"
BrandingText "${APP} ${VERSION}"
VIProductVersion "${VERSION}.0"
VIAddVersionKey "ProductName" "${APP}"
VIAddVersionKey "FileDescription" "Bộ cài ${APP}"
VIAddVersionKey "FileVersion" "${VERSION}"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "LegalCopyright" "${APP}"

!include "MUI2.nsh"
!include "FileFunc.nsh"

!define MUI_ICON "..\..\icon.ico"
!define MUI_UNICON "..\..\icon.ico"
!define MUI_WELCOMEFINISHPAGE_BITMAP "side.bmp"
!define MUI_ABORTWARNING

!define MUI_WELCOMEPAGE_TITLE "Cài ${APP}"
!define MUI_WELCOMEPAGE_TEXT "Phòng học lo-fi trên máy tính, có bạn ngồi cùng.$\r$\n$\r$\nỞ bước sau bạn chọn được thư mục cài. Nếu game đang mở, hãy đóng lại trước khi tiếp tục."
!insertmacro MUI_PAGE_WELCOME

!define MUI_PAGE_CUSTOMFUNCTION_LEAVE CheckFolder
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES

!define MUI_FINISHPAGE_TITLE "Đã cài xong"
!define MUI_FINISHPAGE_TEXT "Lần sau mở game bằng lối tắt ngoài desktop, hoặc tìm $\"${APP}$\" trong Start Menu."
!define MUI_FINISHPAGE_SHOWREADME ""
!define MUI_FINISHPAGE_SHOWREADME_TEXT "Tạo lối tắt ngoài desktop"
!define MUI_FINISHPAGE_SHOWREADME_FUNCTION DesktopShortcut
!define MUI_FINISHPAGE_RUN "$INSTDIR\${EXE}"
!define MUI_FINISHPAGE_RUN_TEXT "Mở game ngay"
!define MUI_FINISHPAGE_RUN_NOTCHECKED
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
; bản dịch đi kèm NSIS viết dấu rời nên hiện vỡ chữ; hai file Vietnamese.* là bản đó đã chuẩn hóa (NFC)
!insertmacro MUI_LANGUAGEEX "." "Vietnamese"

; Game đang chạy thì Windows khóa file của nó.
!macro StopIfRunning FILE
  IfFileExists "$INSTDIR\${FILE}" 0 +7
  ClearErrors
  FileOpen $0 "$INSTDIR\${FILE}" a
  IfErrors 0 +3
  MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "${APP} đang mở. Hãy đóng game rồi bấm Thử lại." /SD IDCANCEL IDRETRY -3
  Abort
  FileClose $0
!macroend

; Cài đè lên bản mang tên cũ thì dọn file và lối tắt cũ.
!macro RemoveOld
  Delete "$INSTDIR\${OLD}.exe"
  Delete "$INSTDIR\${OLD}.exe.old"
  Delete "$SMPROGRAMS\${OLD}.lnk"
  Delete "$DESKTOP\${OLD}.lnk"
!macroend

; Bản 1.0.49 trở về trước ghi thư mục cài ở khóa cũ; không đọc thì cài thành hai bản.
Function .onInit
  ReadRegStr $0 HKCU "${UNINST}" "InstallLocation"
  StrCmp $0 "" 0 done
  ReadRegStr $0 HKCU "${OLD_UNINST}" "InstallLocation"
  StrCmp $0 "" done
  StrCmp $INSTDIR "$LOCALAPPDATA\Programs\Deskmates" 0 done ; đã chọn thư mục bằng /D=
  StrCpy $INSTDIR $0
  done:
FunctionEnd

Function CheckFolder
  CreateDirectory "$INSTDIR"
  ClearErrors
  FileOpen $0 "$INSTDIR\.thu-ghi" w
  IfErrors 0 ok
    MessageBox MB_OK|MB_ICONEXCLAMATION "Không ghi được vào thư mục này, nên game cũng sẽ không tự cập nhật được. Hãy chọn thư mục khác, ví dụ trong ổ D hoặc thư mục cá nhân của bạn."
    Abort
  ok:
  FileClose $0
  Delete "$INSTDIR\.thu-ghi"
FunctionEnd

Function DesktopShortcut
  CreateShortcut "$DESKTOP\${APP}.lnk" "$INSTDIR\${EXE}"
FunctionEnd

Section
  !insertmacro StopIfRunning "${EXE}"
  !insertmacro StopIfRunning "${OLD}.exe"
  SetOutPath "$INSTDIR"
  File "/oname=${EXE}" "${GAME_EXE}"
  !insertmacro RemoveOld
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  DeleteRegKey HKCU "${OLD_UNINST}"
  CreateShortcut "$SMPROGRAMS\${APP}.lnk" "$INSTDIR\${EXE}"
  ; không ghi DisplayVersion: game tự cập nhật nên số này sẽ sai ngay
  WriteRegStr HKCU "${UNINST}" "DisplayName" "${APP}"
  WriteRegStr HKCU "${UNINST}" "DisplayIcon" "$INSTDIR\${EXE}"
  WriteRegStr HKCU "${UNINST}" "Publisher" "${APP}"
  WriteRegStr HKCU "${UNINST}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${UNINST}" "UninstallString" "$\"$INSTDIR\Uninstall.exe$\""
  WriteRegStr HKCU "${UNINST}" "QuietUninstallString" "$\"$INSTDIR\Uninstall.exe$\" /S"
  WriteRegDWORD HKCU "${UNINST}" "NoModify" 1
  WriteRegDWORD HKCU "${UNINST}" "NoRepair" 1
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  IntFmt $0 "0x%08X" $0
  WriteRegDWORD HKCU "${UNINST}" "EstimatedSize" $0
SectionEnd

; Chỉ xóa đúng những gì bộ cài tạo ra. Nhân vật và cài đặt nằm trong AppData, cài lại vẫn còn.
Section "Uninstall"
  !insertmacro StopIfRunning "${EXE}"
  !insertmacro StopIfRunning "${OLD}.exe"
  Delete "$INSTDIR\${EXE}"
  Delete "$INSTDIR\${EXE}.old"
  !insertmacro RemoveOld
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  Delete "$SMPROGRAMS\${APP}.lnk"
  Delete "$DESKTOP\${APP}.lnk"
  DeleteRegKey HKCU "${UNINST}"
SectionEnd
