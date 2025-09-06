# ===================================================================
# 智能磁盘管家 - 自动化构建脚本
# ===================================================================
# 
# 功能：自动化构建、测试、打包和签名
# 作者：智能磁盘管家开发团队
# 版本：1.0.0
# 
# 使用方法：
#   .\build.ps1                                    # 基本构建
#   .\build.ps1 -Configuration Release -SignCode   # 发布版本构建+签名
#   .\build.ps1 -CreateInstaller -Version "1.0.0"  # 创建安装包
# 
# ===================================================================

param(
    [Parameter(HelpMessage="构建配置：Debug 或 Release")]
    [ValidateSet("Debug", "Release")]
    [string]$Configuration = "Release",
    
    [Parameter(HelpMessage="目标平台：win-x64, win-x86, win-arm64")]
    [ValidateSet("win-x64", "win-x86", "win-arm64")]
    [string]$Platform = "win-x64",
    
    [Parameter(HelpMessage="版本号")]
    [string]$Version = "1.0.0.0",
    
    [Parameter(HelpMessage="是否进行代码签名")]
    [switch]$SignCode,
    
    [Parameter(HelpMessage="是否创建安装包")]
    [switch]$CreateInstaller,
    
    [Parameter(HelpMessage="是否运行单元测试")]
    [switch]$RunTests = $true,
    
    [Parameter(HelpMessage="是否清理输出目录")]
    [switch]$Clean = $true,
    
    [Parameter(HelpMessage="代码签名证书路径")]
    [string]$CertificatePath = ".\certificates\codesign.pfx",
    
    [Parameter(HelpMessage="代码签名证书密码")]
    [string]$CertificatePassword = $env:CERT_PASSWORD,
    
    [Parameter(HelpMessage="输出目录")]
    [string]$OutputPath = ".\publish"
)

# ===================================================================
# 脚本初始化
# ===================================================================

$ErrorActionPreference = "Stop"
$StartTime = Get-Date

# 颜色输出函数
function Write-ColorOutput {
    param([string]$Message, [string]$Color = "White")
    Write-Host $Message -ForegroundColor $Color
}

function Write-Header {
    param([string]$Title)
    Write-Host ""
    Write-Host "=" * 60 -ForegroundColor Cyan
    Write-Host $Title -ForegroundColor Yellow
    Write-Host "=" * 60 -ForegroundColor Cyan
    Write-Host ""
}

function Write-Step {
    param([string]$Message)
    Write-Host "🔄 $Message" -ForegroundColor Green
}

function Write-Success {
    param([string]$Message)
    Write-Host "✅ $Message" -ForegroundColor Green
}

function Write-Error {
    param([string]$Message)
    Write-Host "❌ $Message" -ForegroundColor Red
}

function Write-Warning {
    param([string]$Message)
    Write-Host "⚠️ $Message" -ForegroundColor Yellow
}

# ===================================================================
# 环境验证
# ===================================================================

Write-Header "智能磁盘管家自动化构建脚本 v1.0.0"

Write-Step "验证构建环境..."

# 检查.NET SDK
$dotnetVersion = dotnet --version 2>$null
if ($LASTEXITCODE -ne 0) {
    Write-Error ".NET SDK 未安装或不在 PATH 中"
    exit 1
}
Write-ColorOutput "✓ .NET SDK 版本: $dotnetVersion" "Green"

# 检查项目文件
$projectFile = "SmartDiskManager.csproj"
if (-not (Test-Path $projectFile)) {
    Write-Error "未找到项目文件: $projectFile"
    exit 1
}
Write-ColorOutput "✓ 项目文件: $projectFile" "Green"

# 检查代码签名证书
if ($SignCode) {
    if (-not (Test-Path $CertificatePath)) {
        Write-Warning "代码签名证书未找到: $CertificatePath"
        Write-Warning "将跳过代码签名步骤"
        $SignCode = $false
    } elseif (-not $CertificatePassword) {
        Write-Warning "未提供证书密码，将跳过代码签名步骤"
        $SignCode = $false
    } else {
        Write-ColorOutput "✓ 代码签名证书: $CertificatePath" "Green"
    }
}

Write-Success "环境验证完成"

# ===================================================================
# 构建准备
# ===================================================================

Write-Header "构建准备"

# 清理输出目录
if ($Clean) {
    Write-Step "清理输出目录..."
    if (Test-Path $OutputPath) {
        Remove-Item $OutputPath -Recurse -Force -ErrorAction SilentlyContinue
        Write-ColorOutput "✓ 已清理输出目录: $OutputPath" "Green"
    }
}

# 创建输出目录结构
Write-Step "创建输出目录结构..."
$Directories = @(
    "$OutputPath\singlefile",
    "$OutputPath\framework-dependent", 
    "$OutputPath\installer",
    "$OutputPath\logs"
)

foreach ($dir in $Directories) {
    New-Item -ItemType Directory -Path $dir -Force | Out-Null
}
Write-Success "输出目录结构创建完成"

# 设置版本信息
Write-Step "设置版本信息..."
$VersionParts = $Version.Split('.')
if ($VersionParts.Count -lt 4) {
    $Version = "$Version.0" * (4 - $VersionParts.Count)
    $Version = $Version -replace '\.+$', ''
    $Version = "$($VersionParts -join '.').$('0' * (4 - $VersionParts.Count))"
}

Write-ColorOutput "✓ 构建版本: $Version" "Green"
Write-ColorOutput "✓ 构建配置: $Configuration" "Green"
Write-ColorOutput "✓ 目标平台: $Platform" "Green"

# ===================================================================
# 依赖项还原
# ===================================================================

Write-Header "依赖项还原"

Write-Step "还原 NuGet 包..."
$restoreResult = dotnet restore $projectFile --verbosity normal 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Error "NuGet 包还原失败"
    Write-Host $restoreResult
    exit 1
}
Write-Success "NuGet 包还原完成"

# ===================================================================
# 代码编译
# ===================================================================

Write-Header "代码编译"

Write-Step "编译项目..."
$buildArgs = @(
    "build",
    $projectFile,
    "--configuration", $Configuration,
    "--no-restore",
    "--verbosity", "normal",
    "/p:Version=$Version",
    "/p:AssemblyVersion=$Version",
    "/p:FileVersion=$Version"
)

$buildResult = & dotnet $buildArgs 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Error "项目编译失败"
    Write-Host $buildResult
    exit 1
}
Write-Success "项目编译完成"

# ===================================================================
# 单元测试
# ===================================================================

if ($RunTests) {
    Write-Header "单元测试"
    
    Write-Step "运行单元测试..."
    $testArgs = @(
        "test",
        "--configuration", $Configuration,
        "--no-build",
        "--logger", "trx",
        "--logger", "console;verbosity=normal",
        "--results-directory", "$OutputPath\logs",
        "--collect", "XPlat Code Coverage"
    )
    
    $testResult = & dotnet $testArgs 2>&1
    if ($LASTEXITCODE -ne 0) {
        Write-Error "单元测试失败"
        Write-Host $testResult
        exit 1
    }
    Write-Success "单元测试完成"
} else {
    Write-Warning "跳过单元测试"
}

# ===================================================================
# 发布构建
# ===================================================================

Write-Header "发布构建"

# 单文件自包含发布
Write-Step "创建单文件自包含版本..."
$publishArgs = @(
    "publish",
    $projectFile,
    "--configuration", $Configuration,
    "--runtime", $Platform,
    "--self-contained", "true",
    "/p:PublishSingleFile=true",
    "/p:PublishTrimmed=true",
    "/p:TrimMode=link",
    "/p:EnableCompressionInSingleFile=true",
    "/p:IncludeNativeLibrariesForSelfExtract=true",
    "/p:Version=$Version",
    "/p:AssemblyVersion=$Version",
    "/p:FileVersion=$Version",
    "--output", "$OutputPath\singlefile\$Platform",
    "--verbosity", "normal"
)

$publishResult = & dotnet $publishArgs 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Error "单文件发布失败"
    Write-Host $publishResult
    exit 1
}

# 检查发布的文件
$executablePath = "$OutputPath\singlefile\$Platform\SmartDiskManager.exe"
if (Test-Path $executablePath) {
    $fileInfo = Get-Item $executablePath
    $fileSizeMB = [math]::Round($fileInfo.Length / 1MB, 2)
    Write-Success "单文件发布完成 - 文件大小: ${fileSizeMB}MB"
} else {
    Write-Error "发布的可执行文件未找到: $executablePath"
    exit 1
}

# Framework-dependent 发布 (可选)
Write-Step "创建 Framework-dependent 版本..."
$fdPublishArgs = @(
    "publish",
    $projectFile,
    "--configuration", $Configuration,
    "--runtime", $Platform,
    "--self-contained", "false",
    "/p:Version=$Version",
    "/p:AssemblyVersion=$Version",
    "/p:FileVersion=$Version",
    "--output", "$OutputPath\framework-dependent\$Platform",
    "--verbosity", "quiet"
)

$fdResult = & dotnet $fdPublishArgs 2>&1
if ($LASTEXITCODE -eq 0) {
    Write-Success "Framework-dependent 版本创建完成"
} else {
    Write-Warning "Framework-dependent 版本创建失败，继续构建过程"
}

# ===================================================================
# 代码签名
# ===================================================================

if ($SignCode) {
    Write-Header "代码签名"
    
    Write-Step "对可执行文件进行数字签名..."
    
    try {
        # 查找 signtool.exe
        $signtoolPaths = @(
            "${env:ProgramFiles(x86)}\Windows Kits\10\bin\*\x64\signtool.exe",
            "${env:ProgramFiles}\Windows Kits\10\bin\*\x64\signtool.exe",
            "${env:ProgramFiles(x86)}\Microsoft SDKs\Windows\*\bin\signtool.exe"
        )
        
        $signtool = $null
        foreach ($path in $signtoolPaths) {
            $found = Get-ChildItem $path -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($found) {
                $signtool = $found.FullName
                break
            }
        }
        
        if (-not $signtool) {
            Write-Error "signtool.exe 未找到，请安装 Windows SDK"
            exit 1
        }
        
        Write-ColorOutput "✓ 找到 signtool: $signtool" "Green"
        
        # 签名命令
        $signArgs = @(
            "sign",
            "/f", $CertificatePath,
            "/p", $CertificatePassword,
            "/t", "http://timestamp.digicert.com",
            "/d", "智能磁盘管家",
            "/du", "https://smartdiskmanager.com",
            $executablePath
        )
        
        $signResult = & $signtool $signArgs 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Success "代码签名完成"
        } else {
            Write-Error "代码签名失败: $signResult"
            exit 1
        }
        
        # 验证签名
        Write-Step "验证数字签名..."
        $verifyResult = & $signtool "verify" "/pa" $executablePath 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Success "数字签名验证成功"
        } else {
            Write-Warning "数字签名验证失败: $verifyResult"
        }
        
    } catch {
        Write-Error "代码签名过程出现异常: $_"
        exit 1
    }
}

# ===================================================================
# 创建安装包
# ===================================================================

if ($CreateInstaller) {
    Write-Header "创建安装包"
    
    Write-Step "检查 NSIS 环境..."
    $nsisPath = "${env:ProgramFiles(x86)}\NSIS\makensis.exe"
    if (-not (Test-Path $nsisPath)) {
        $nsisPath = "${env:ProgramFiles}\NSIS\makensis.exe"
    }
    
    if (Test-Path $nsisPath) {
        Write-ColorOutput "✓ 找到 NSIS: $nsisPath" "Green"
        
        # 创建 NSIS 安装脚本（如果不存在）
        $nsisScript = "installer.nsi"
        if (-not (Test-Path $nsisScript)) {
            Write-Step "创建 NSIS 安装脚本..."
            
            $nsisContent = @"
; 智能磁盘管家 NSIS 安装脚本
!include "MUI2.nsh"

Name "智能磁盘管家"
OutFile "$OutputPath\installer\SmartDiskManager-Setup-$Version-$Platform.exe"
InstallDir `$PROGRAMFILES64\SmartDiskManager
RequestExecutionLevel admin

!define MUI_ABORTWARNING
!define MUI_ICON ".\Assets\app-icon.ico"
!define MUI_UNICON ".\Assets\app-icon.ico"

!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_LICENSE "LICENSE.txt"
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_WELCOME
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_UNPAGE_FINISH

!insertmacro MUI_LANGUAGE "SimpChinese"

Section "主程序" SecMain
    SetOutPath `$INSTDIR
    File "$OutputPath\singlefile\$Platform\SmartDiskManager.exe"
    
    CreateDirectory "`$SMPROGRAMS\智能磁盘管家"
    CreateShortCut "`$SMPROGRAMS\智能磁盘管家\智能磁盘管家.lnk" "`$INSTDIR\SmartDiskManager.exe"
    CreateShortCut "`$DESKTOP\智能磁盘管家.lnk" "`$INSTDIR\SmartDiskManager.exe"
    
    WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\SmartDiskManager" "DisplayName" "智能磁盘管家"
    WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\SmartDiskManager" "UninstallString" "`$INSTDIR\Uninstall.exe"
    WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\SmartDiskManager" "DisplayVersion" "$Version"
    WriteRegStr HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\SmartDiskManager" "Publisher" "智能磁盘管家团队"
    
    WriteUninstaller "`$INSTDIR\Uninstall.exe"
SectionEnd

Section "Uninstall"
    Delete "`$INSTDIR\SmartDiskManager.exe"
    Delete "`$INSTDIR\Uninstall.exe"
    Delete "`$SMPROGRAMS\智能磁盘管家\智能磁盘管家.lnk"
    Delete "`$DESKTOP\智能磁盘管家.lnk"
    RMDir "`$SMPROGRAMS\智能磁盘管家"
    RMDir "`$INSTDIR"
    
    DeleteRegKey HKLM "Software\Microsoft\Windows\CurrentVersion\Uninstall\SmartDiskManager"
SectionEnd
"@
            Set-Content -Path $nsisScript -Value $nsisContent -Encoding UTF8
            Write-Success "NSIS 安装脚本创建完成"
        }
        
        # 运行 NSIS
        Write-Step "生成安装包..."
        $nsisResult = & $nsisPath "/DVERSION=$Version" $nsisScript 2>&1
        if ($LASTEXITCODE -eq 0) {
            $installerPath = "$OutputPath\installer\SmartDiskManager-Setup-$Version-$Platform.exe"
            if (Test-Path $installerPath) {
                Write-Success "安装包创建完成: $installerPath"
                
                # 对安装包进行签名
                if ($SignCode -and $signtool) {
                    Write-Step "对安装包进行数字签名..."
                    $installerSignArgs = @(
                        "sign",
                        "/f", $CertificatePath,
                        "/p", $CertificatePassword,
                        "/t", "http://timestamp.digicert.com",
                        "/d", "智能磁盘管家安装程序",
                        "/du", "https://smartdiskmanager.com",
                        $installerPath
                    )
                    
                    $installerSignResult = & $signtool $installerSignArgs 2>&1
                    if ($LASTEXITCODE -eq 0) {
                        Write-Success "安装包签名完成"
                    } else {
                        Write-Warning "安装包签名失败: $installerSignResult"
                    }
                }
            } else {
                Write-Error "安装包文件未找到: $installerPath"
            }
        } else {
            Write-Error "安装包生成失败: $nsisResult"
        }
    } else {
        Write-Warning "NSIS 未安装，跳过安装包创建"
    }
}

# ===================================================================
# 构建后处理
# ===================================================================

Write-Header "构建后处理"

# 生成版本信息文件
Write-Step "生成版本信息文件..."
$versionInfo = @{
    Version = $Version
    Configuration = $Configuration
    Platform = $Platform
    BuildTime = $StartTime.ToString("yyyy-MM-dd HH:mm:ss")
    GitCommit = (git rev-parse HEAD 2>$null)
    GitBranch = (git branch --show-current 2>$null)
    BuildMachine = $env:COMPUTERNAME
    BuildUser = $env:USERNAME
} | ConvertTo-Json -Depth 10

Set-Content -Path "$OutputPath\version.json" -Value $versionInfo -Encoding UTF8
Write-Success "版本信息文件已生成"

# 复制重要文件
Write-Step "复制重要文件..."
$filesToCopy = @(
    @{ Source = "README.md"; Destination = "$OutputPath\README.md" },
    @{ Source = "LICENSE"; Destination = "$OutputPath\LICENSE.txt" },
    @{ Source = "CHANGELOG.md"; Destination = "$OutputPath\CHANGELOG.md" }
)

foreach ($file in $filesToCopy) {
    if (Test-Path $file.Source) {
        Copy-Item $file.Source $file.Destination -Force
        Write-ColorOutput "✓ 已复制: $($file.Source)" "Green"
    }
}

# 计算文件哈希
Write-Step "计算文件哈希..."
if (Test-Path $executablePath) {
    $hash = Get-FileHash $executablePath -Algorithm SHA256
    $hashInfo = @{
        File = "SmartDiskManager.exe"
        SHA256 = $hash.Hash
        Size = (Get-Item $executablePath).Length
    } | ConvertTo-Json
    
    Set-Content -Path "$OutputPath\checksums.json" -Value $hashInfo -Encoding UTF8
    Write-ColorOutput "✓ SHA256: $($hash.Hash)" "Green"
}

# 创建发布归档
Write-Step "创建发布归档..."
$archiveName = "SmartDiskManager-$Version-$Platform.zip"
$archivePath = "$OutputPath\$archiveName"

try {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [System.IO.Compression.ZipFile]::CreateFromDirectory("$OutputPath\singlefile\$Platform", $archivePath)
    Write-Success "发布归档创建完成: $archiveName"
} catch {
    Write-Warning "创建发布归档失败: $_"
}

# ===================================================================
# 构建总结
# ===================================================================

Write-Header "构建总结"

$EndTime = Get-Date
$BuildDuration = $EndTime - $StartTime

Write-ColorOutput "🎉 构建成功完成!" "Green"
Write-ColorOutput ""
Write-ColorOutput "📋 构建信息:" "Yellow"
Write-ColorOutput "   版本号: $Version" "White"
Write-ColorOutput "   配置: $Configuration" "White"
Write-ColorOutput "   平台: $Platform" "White"
Write-ColorOutput "   构建时间: $($BuildDuration.ToString('hh\:mm\:ss'))" "White"
Write-ColorOutput "   输出目录: $(Resolve-Path $OutputPath)" "White"
Write-ColorOutput ""

Write-ColorOutput "📦 生成的文件:" "Yellow"
if (Test-Path $executablePath) {
    $fileSize = [math]::Round((Get-Item $executablePath).Length / 1MB, 2)
    Write-ColorOutput "   ✓ 单文件版本: SmartDiskManager.exe (${fileSize}MB)" "Green"
}

if (Test-Path $archivePath) {
    $archiveSize = [math]::Round((Get-Item $archivePath).Length / 1MB, 2)
    Write-ColorOutput "   ✓ 发布归档: $archiveName (${archiveSize}MB)" "Green"
}

$installerPath = "$OutputPath\installer\SmartDiskManager-Setup-$Version-$Platform.exe"
if (Test-Path $installerPath) {
    $installerSize = [math]::Round((Get-Item $installerPath).Length / 1MB, 2)
    Write-ColorOutput "   ✓ 安装包: SmartDiskManager-Setup-$Version-$Platform.exe (${installerSize}MB)" "Green"
}

Write-ColorOutput ""
Write-ColorOutput "🚀 部署建议:" "Yellow"
Write-ColorOutput "   1. 测试可执行文件: $executablePath" "White"
Write-ColorOutput "   2. 验证数字签名 (如已启用)" "White"
Write-ColorOutput "   3. 在不同Windows版本上测试兼容性" "White"
Write-ColorOutput "   4. 上传到发布平台或内部服务器" "White"

Write-ColorOutput ""
Write-Success "构建脚本执行完毕 ✨"

# ===================================================================
# 脚本结束
# ===================================================================