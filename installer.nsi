; ============================================================================
; 智能磁盘管家 NSIS 安装脚本
; 用于创建专业的 Windows 安装包
; ============================================================================

!define APP_NAME "智能磁盘管家"
!define APP_FILENAME "SmartDiskManager"
!define APP_VERSION "1.0.0"
!define APP_COMPANY "SmartDisk Tech"
!define APP_COPYRIGHT "Copyright © 2025 SmartDisk Tech. All rights reserved."
!define APP_WEBSITE "https://smartdisk.tech"
!define APP_SUPPORT "support@smartdisk.tech"
!define APP_EXE "SmartDiskManager.exe"
!define APP_GUID "{12345678-1234-1234-1234-123456789ABC}"

; 版本信息
VIProductVersion "${APP_VERSION}.0"
VIAddVersionKey "ProductName" "${APP_NAME}"
VIAddVersionKey "CompanyName" "${APP_COMPANY}"
VIAddVersionKey "LegalCopyright" "${APP_COPYRIGHT}"
VIAddVersionKey "FileDescription" "${APP_NAME}安装程序"
VIAddVersionKey "FileVersion" "${APP_VERSION}"
VIAddVersionKey "ProductVersion" "${APP_VERSION}"
VIAddVersionKey "InternalName" "${APP_FILENAME}"
VIAddVersionKey "OriginalFilename" "${APP_FILENAME}-Setup.exe"

; 编译器设置
SetCompressor /SOLID lzma
SetDatablockOptimize on
CRCCheck on
XPStyle on

; 安装程序设置
Name "${APP_NAME}"
Caption "${APP_NAME} ${APP_VERSION} 安装向导"
BrandingText "${APP_NAME} by ${APP_COMPANY}"
Icon "Assets\icon.ico"
UninstallIcon "Assets\uninstall.ico"

; 输出文件
OutFile "${APP_FILENAME}-Setup-v${APP_VERSION}.exe"

; 安装目录
InstallDir "$PROGRAMFILES64\${APP_COMPANY}\${APP_NAME}"
InstallDirRegKey HKLM "SOFTWARE\${APP_COMPANY}\${APP_NAME}" "InstallPath"

; 权限要求
RequestExecutionLevel admin

; 显示设置
ShowInstDetails show
ShowUninstDetails show
AutoCloseWindow false
WindowIcon on

; 导入现代UI
!include "MUI2.nsh"
!include "WinVer.nsh"
!include "x64.nsh"
!include "FileFunc.nsh"
!include "LogicLib.nsh"
!include "WinMessages.nsh"

; 插入宏
!insertmacro GetSize
!insertmacro GetTime

; MUI 设置
!define MUI_ABORTWARNING
!define MUI_UNABORTWARNING

; 图标设置
!define MUI_ICON "Assets\icon.ico"
!define MUI_UNICON "Assets\uninstall.ico"

; 头部图片
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_RIGHT
!define MUI_HEADERIMAGE_BITMAP "Assets\header.bmp"
!define MUI_HEADERIMAGE_UNBITMAP "Assets\header.bmp"

; 欢迎页面图片
!define MUI_WELCOMEFINISHPAGE_BITMAP "Assets\wizard.bmp"
!define MUI_UNWELCOMEFINISHPAGE_BITMAP "Assets\wizard.bmp"

; 完成页面设置
!define MUI_FINISHPAGE_RUN "$INSTDIR\${APP_EXE}"
!define MUI_FINISHPAGE_RUN_TEXT "启动 ${APP_NAME}"
!define MUI_FINISHPAGE_LINK "访问 ${APP_COMPANY} 官网"
!define MUI_FINISHPAGE_LINK_LOCATION "${APP_WEBSITE}"

; 安装页面
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "LICENSE.txt"
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

; 卸载页面
!insertmacro MUI_UNPAGE_WELCOME
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_UNPAGE_FINISH

; 语言文件
!insertmacro MUI_LANGUAGE "SimpChinese"
!insertmacro MUI_LANGUAGE "English"

; 语言字符串
LangString DESC_SecMain ${LANG_SIMPCHINESE} "安装 ${APP_NAME} 的核心文件。"
LangString DESC_SecDesktop ${LANG_SIMPCHINESE} "在桌面创建快捷方式。"
LangString DESC_SecStartMenu ${LANG_SIMPCHINESE} "在开始菜单创建程序组。"
LangString DESC_SecAutoStart ${LANG_SIMPCHINESE} "开机自动启动程序。"
LangString DESC_SecVCRedist ${LANG_SIMPCHINESE} "安装 Microsoft Visual C++ 可再发行组件包。"

LangString DESC_SecMain ${LANG_ENGLISH} "Install the core files of ${APP_NAME}."
LangString DESC_SecDesktop ${LANG_ENGLISH} "Create a desktop shortcut."
LangString DESC_SecStartMenu ${LANG_ENGLISH} "Create a start menu folder."
LangString DESC_SecAutoStart ${LANG_ENGLISH} "Start automatically with Windows."
LangString DESC_SecVCRedist ${LANG_ENGLISH} "Install Microsoft Visual C++ Redistributable Package."

; 预处理函数
!macro CheckRunning
  ; 检查程序是否正在运行
  loop:
    FindWindow $0 "" "${APP_NAME}"
    IntCmp $0 0 done
    MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION \
      "${APP_NAME} 正在运行中。请关闭程序后再继续安装。" \
      /SD IDCANCEL IDRETRY loop
    Abort
  done:
!macroend

; 安装前检查
Function .onInit
  ; 检查系统要求
  ${If} ${AtMostWin7}
    MessageBox MB_OK|MB_ICONSTOP \
      "${APP_NAME} 需要 Windows 10 或更高版本。" \
      /SD IDOK
    Abort
  ${EndIf}

  ; 检查64位系统
  ${If} ${RunningX64}
    SetRegView 64
  ${Else}
    MessageBox MB_OK|MB_ICONSTOP \
      "${APP_NAME} 需要64位操作系统。" \
      /SD IDOK
    Abort
  ${EndIf}

  ; 检查管理员权限
  UserInfo::GetAccountType
  Pop $0
  ${If} $0 != "admin"
    MessageBox MB_OK|MB_ICONSTOP \
      "安装 ${APP_NAME} 需要管理员权限。" \
      /SD IDOK
    Abort
  ${EndIf}

  ; 检查程序是否已运行
  !insertmacro CheckRunning

  ; 检查是否已安装
  ReadRegStr $0 HKLM "SOFTWARE\${APP_COMPANY}\${APP_NAME}" "InstallPath"
  ${If} $0 != ""
    MessageBox MB_YESNO|MB_ICONQUESTION \
      "检测到已安装 ${APP_NAME}，是否要继续安装并覆盖现有版本？" \
      /SD IDYES IDYES continue
    Abort
    continue:
  ${EndIf}
FunctionEnd

; 主要组件
Section "!${APP_NAME} 核心文件" SecMain
  SectionIn RO

  ; 设置安装目录
  SetOutPath "$INSTDIR"

  ; 停止可能运行的服务
  SimpleSC::StopService "SmartDiskManagerService" 1 30
  Pop $0

  ; 安装文件
  File /r "publish\win-x64\*"

  ; 创建配置目录
  CreateDirectory "$LOCALAPPDATA\SmartDiskManager"
  CreateDirectory "$LOCALAPPDATA\SmartDiskManager\Logs"
  CreateDirectory "$LOCALAPPDATA\SmartDiskManager\Data"
  CreateDirectory "$LOCALAPPDATA\SmartDiskManager\Backups"

  ; 设置文件权限
  AccessControl::GrantOnFile "$INSTDIR" "(S-1-5-32-545)" "FullAccess"
  AccessControl::GrantOnFile "$LOCALAPPDATA\SmartDiskManager" "(S-1-5-32-545)" "FullAccess"

  ; 写入注册表信息
  WriteRegStr HKLM "SOFTWARE\${APP_COMPANY}\${APP_NAME}" "InstallPath" "$INSTDIR"
  WriteRegStr HKLM "SOFTWARE\${APP_COMPANY}\${APP_NAME}" "Version" "${APP_VERSION}"
  WriteRegStr HKLM "SOFTWARE\${APP_COMPANY}\${APP_NAME}" "Publisher" "${APP_COMPANY}"
  WriteRegDWORD HKLM "SOFTWARE\${APP_COMPANY}\${APP_NAME}" "InstallDate" $1

  ; 写入卸载信息
  WriteRegStr HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\${APP_GUID}" \
    "DisplayName" "${APP_NAME}"
  WriteRegStr HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\${APP_GUID}" \
    "DisplayVersion" "${APP_VERSION}"
  WriteRegStr HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\${APP_GUID}" \
    "Publisher" "${APP_COMPANY}"
  WriteRegStr HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\${APP_GUID}" \
    "DisplayIcon" "$INSTDIR\${APP_EXE},0"
  WriteRegStr HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\${APP_GUID}" \
    "UninstallString" "$INSTDIR\Uninstall.exe"
  WriteRegStr HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\${APP_GUID}" \
    "InstallLocation" "$INSTDIR"
  WriteRegStr HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\${APP_GUID}" \
    "HelpLink" "${APP_WEBSITE}"
  WriteRegStr HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\${APP_GUID}" \
    "URLInfoAbout" "${APP_WEBSITE}"
  WriteRegStr HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\${APP_GUID}" \
    "Contact" "${APP_SUPPORT}"
  WriteRegDWORD HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\${APP_GUID}" \
    "NoModify" 1
  WriteRegDWORD HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\${APP_GUID}" \
    "NoRepair" 1

  ; 计算安装大小
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  IntFmt $0 "0x%08X" $0
  WriteRegDWORD HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\${APP_GUID}" \
    "EstimatedSize" "$0"

  ; 创建卸载程序
  WriteUninstaller "$INSTDIR\Uninstall.exe"

SectionEnd

; 桌面快捷方式
Section "桌面快捷方式" SecDesktop
  CreateShortCut "$DESKTOP\${APP_NAME}.lnk" "$INSTDIR\${APP_EXE}" "" "$INSTDIR\${APP_EXE}" 0
SectionEnd

; 开始菜单
Section "开始菜单程序组" SecStartMenu
  CreateDirectory "$SMPROGRAMS\${APP_COMPANY}"
  CreateShortCut "$SMPROGRAMS\${APP_COMPANY}\${APP_NAME}.lnk" "$INSTDIR\${APP_EXE}" "" "$INSTDIR\${APP_EXE}" 0
  CreateShortCut "$SMPROGRAMS\${APP_COMPANY}\卸载 ${APP_NAME}.lnk" "$INSTDIR\Uninstall.exe"
  WriteINIStr "$SMPROGRAMS\${APP_COMPANY}\${APP_COMPANY} 官网.url" "InternetShortcut" "URL" "${APP_WEBSITE}"
SectionEnd

; 开机启动
Section /o "开机自动启动" SecAutoStart
  WriteRegStr HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Run" "${APP_FILENAME}" "$INSTDIR\${APP_EXE}"
SectionEnd

; Visual C++ 运行库
Section /o "Visual C++ 可再发行组件包" SecVCRedist
  ; 检查是否已安装
  ReadRegDWORD $0 HKLM "SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\x64" "Installed"
  ${If} $0 != 1
    SetOutPath "$TEMP"
    File "Redistributables\VC_redist.x64.exe"
    ExecWait '"$TEMP\VC_redist.x64.exe" /quiet /norestart' $0
    Delete "$TEMP\VC_redist.x64.exe"
  ${EndIf}
SectionEnd

; 组件描述
!insertmacro MUI_FUNCTION_DESCRIPTION_BEGIN
  !insertmacro MUI_DESCRIPTION_TEXT ${SecMain} $(DESC_SecMain)
  !insertmacro MUI_DESCRIPTION_TEXT ${SecDesktop} $(DESC_SecDesktop)
  !insertmacro MUI_DESCRIPTION_TEXT ${SecStartMenu} $(DESC_SecStartMenu)
  !insertmacro MUI_DESCRIPTION_TEXT ${SecAutoStart} $(DESC_SecAutoStart)
  !insertmacro MUI_DESCRIPTION_TEXT ${SecVCRedist} $(DESC_SecVCRedist)
!insertmacro MUI_FUNCTION_DESCRIPTION_END

; 安装完成回调
Function .onInstSuccess
  ; 启动安装后的配置向导
  ExecShell "open" "$INSTDIR\${APP_EXE}" "/firstrun"
FunctionEnd

; 卸载程序
Section "Uninstall"
  ; 检查程序是否正在运行
  !insertmacro CheckRunning

  ; 停止服务
  SimpleSC::StopService "SmartDiskManagerService" 1 30
  Pop $0

  ; 删除文件和目录
  RMDir /r "$INSTDIR"

  ; 删除用户数据（询问用户）
  MessageBox MB_YESNO|MB_ICONQUESTION \
    "是否删除所有用户数据和配置文件？$\n$\n选择'否'将保留这些文件供将来使用。" \
    /SD IDNO IDNO skip_userdata
  RMDir /r "$LOCALAPPDATA\SmartDiskManager"
  skip_userdata:

  ; 删除快捷方式
  Delete "$DESKTOP\${APP_NAME}.lnk"
  Delete "$SMPROGRAMS\${APP_COMPANY}\${APP_NAME}.lnk"
  Delete "$SMPROGRAMS\${APP_COMPANY}\卸载 ${APP_NAME}.lnk"
  Delete "$SMPROGRAMS\${APP_COMPANY}\${APP_COMPANY} 官网.url"
  RMDir "$SMPROGRAMS\${APP_COMPANY}"

  ; 删除注册表项
  DeleteRegKey HKLM "SOFTWARE\${APP_COMPANY}\${APP_NAME}"
  DeleteRegKey HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\${APP_GUID}"
  DeleteRegValue HKLM "SOFTWARE\Microsoft\Windows\CurrentVersion\Run" "${APP_FILENAME}"

  ; 删除应用程序关联
  DeleteRegKey HKCR ".sdm"
  DeleteRegKey HKCR "SmartDiskManager.Document"

SectionEnd

; 卸载初始化
Function un.onInit
  MessageBox MB_YESNO|MB_ICONQUESTION \
    "确定要完全卸载 ${APP_NAME} 及其所有组件吗？" \
    /SD IDYES IDYES +2
  Abort
FunctionEnd

; 卸载完成
Function un.onUninstSuccess
  MessageBox MB_OK|MB_ICONINFORMATION \
    "${APP_NAME} 已成功从您的计算机中删除。" \
    /SD IDOK
FunctionEnd