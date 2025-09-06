# 智能磁盘管家部署指导文档

## 目录
- [概述](#概述)
- [系统要求](#系统要求)
- [开发环境搭建](#开发环境搭建)
- [构建和打包](#构建和打包)
- [部署方式](#部署方式)
- [配置管理](#配置管理)
- [监控和维护](#监控和维护)
- [故障排除](#故障排除)
- [升级指南](#升级指南)

## 概述

智能磁盘管家是基于 C# WinUI 3 和 .NET 8 开发的 Windows 桌面应用程序，提供磁盘清理和优化功能。本文档详细描述了从开发环境搭建到生产部署的完整流程。

### 技术栈
- **前端**: WinUI 3
- **后端**: .NET 8
- **数据库**: SQLite
- **部署**: 单文件自包含发布
- **CI/CD**: GitHub Actions
- **监控**: PowerShell + 自定义脚本

## 系统要求

### 开发环境
- Windows 10 版本 1903 (18362) 或更高版本
- Visual Studio 2022 版本 17.4 或更高版本
- .NET 8 SDK
- Windows App SDK 1.4
- Git for Windows

### 运行环境
- **最低要求**: Windows 10 版本 1809 (17763)
- **推荐**: Windows 10 版本 21H2 或 Windows 11
- **架构支持**: x64, x86, ARM64
- **内存**: 最少 4GB RAM，推荐 8GB
- **磁盘空间**: 最少 100MB 可用空间
- **权限**: 管理员权限（用于磁盘清理功能）

## 开发环境搭建

### 1. 安装必要工具

#### 安装 Visual Studio 2022
```bash
# 下载并安装 Visual Studio 2022 Community/Professional/Enterprise
# 必须包含以下工作负载：
# - .NET 桌面开发
# - 通用 Windows 平台开发
```

#### 安装 .NET 8 SDK
```powershell
# 方式一：通过官方安装程序
Invoke-WebRequest -Uri "https://dot.net/v1/dotnet-install.ps1" -OutFile "dotnet-install.ps1"
.\dotnet-install.ps1 -Channel 8.0 -InstallDir "$env:ProgramFiles\dotnet"

# 方式二：通过 Chocolatey
choco install dotnet-8.0-sdk

# 验证安装
dotnet --version
```

#### 安装 Windows App SDK
```powershell
# 通过 Visual Studio Installer 或直接下载
# https://docs.microsoft.com/en-us/windows/apps/windows-app-sdk/downloads
```

### 2. 克隆项目
```bash
git clone https://github.com/your-org/smart-disk-manager.git
cd smart-disk-manager
```

### 3. 恢复依赖包
```bash
dotnet restore SmartDiskManager.csproj
```

### 4. 构建项目
```bash
dotnet build --configuration Debug
```

## 构建和打包

### 自动化构建

使用提供的 PowerShell 构建脚本：

```powershell
# 基本构建（所有平台）
.\build.ps1

# 指定参数构建
.\build.ps1 -Configuration Release -Version "1.0.1" -CreateInstaller -SignCode

# 仅构建特定平台
.\build.ps1 -Platform x64 -Configuration Release

# 跳过测试的快速构建
.\build.ps1 -SkipTests -Configuration Release
```

### 手动构建

#### 1. 清理环境
```bash
dotnet clean
rmdir /s /q bin obj publish artifacts
```

#### 2. 恢复依赖
```bash
dotnet restore
```

#### 3. 发布单文件应用
```bash
# x64 版本
dotnet publish -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -o publish\win-x64

# x86 版本  
dotnet publish -c Release -r win-x86 --self-contained true -p:PublishSingleFile=true -o publish\win-x86

# ARM64 版本
dotnet publish -c Release -r win-arm64 --self-contained true -p:PublishSingleFile=true -o publish\win-arm64
```

### Docker 构建

使用 Docker 进行一致的构建环境：

```bash
# 构建 Docker 镜像
docker build -t smartdiskmanager-build .

# 使用 Docker Compose 构建所有平台
docker-compose -f docker-compose.build.yml up
```

## 部署方式

### 1. 绿色版部署（推荐）

绿色版无需安装，解压即用：

```powershell
# 使用部署脚本
.\deploy.ps1 -Environment Production -Version "1.0.0"

# 手动部署
Copy-Item "publish\win-x64\*" -Destination "C:\Apps\SmartDiskManager" -Recurse
```

**优势：**
- 无需管理员权限安装
- 不污染系统注册表
- 便于企业批量部署
- 支持 U盘便携使用

### 2. MSI 安装包部署

使用 NSIS 创建的专业安装包：

```bash
# 编译安装包
makensis installer.nsi

# 安装
SmartDiskManager-Setup-v1.0.0.exe /S
```

**特性：**
- 自动创建桌面快捷方式
- 注册到添加/删除程序
- 支持静默安装/卸载
- 自动安装依赖组件

### 3. Microsoft Store 部署

打包为 MSIX 格式上传到 Microsoft Store：

```bash
# 创建 MSIX 包
makeappx pack /d publish\win-x64 /p SmartDiskManager.msix /l
```

### 4. 企业内网部署

#### 4.1 文件服务器部署
```powershell
# 部署到网络共享
robocopy "publish\win-x64" "\\fileserver\apps\SmartDiskManager" /MIR
```

#### 4.2 组策略部署
```bash
# 创建 MSI 包并通过组策略分发
# 1. 将 MSI 包放置到网络共享位置
# 2. 在组策略中配置软件安装
# 3. 设置自动更新策略
```

## 配置管理

### 应用程序配置

主配置文件：`appsettings.json`

```json
{
  "AppSettings": {
    "ApplicationName": "智能磁盘管家",
    "Version": "1.0.0",
    "Environment": "Production",
    "Features": {
      "AutoUpdate": true,
      "CrashReporting": true,
      "Analytics": false
    }
  },
  "Database": {
    "ConnectionString": "Data Source=Data\\smartdisk.db;Version=3;"
  },
  "Logging": {
    "LogLevel": "Information",
    "LogPath": "%LOCALAPPDATA%\\SmartDiskManager\\Logs"
  }
}
```

### 环境特定配置

支持多环境配置：
- `appsettings.Development.json` - 开发环境
- `appsettings.Testing.json` - 测试环境
- `appsettings.Production.json` - 生产环境

### 用户配置

用户个人设置保存位置：
```
%LOCALAPPDATA%\SmartDiskManager\
├── Config\
│   ├── user-settings.json
│   └── preferences.json
├── Data\
│   └── smartdisk.db
└── Logs\
    └── app-yyyymmdd.txt
```

## 监控和维护

### 应用程序监控

使用提供的监控脚本：

```powershell
# 单次健康检查
.\monitoring.ps1 -Mode Monitor

# 连续监控
.\monitoring.ps1 -Mode Monitor -Continuous -IntervalSeconds 300

# 生成报告
.\monitoring.ps1 -Mode Report

# 发送告警
.\monitoring.ps1 -Mode Alert -SendAlerts
```

### 性能指标

监控以下关键指标：
- **系统资源**: CPU、内存、磁盘空间使用率
- **应用程序**: 进程状态、内存占用、线程数
- **业务指标**: 清理作业数量、用户会话数、数据库大小
- **错误指标**: 错误日志数量、崩溃次数

### 日志管理

#### 日志级别
- **Error**: 错误信息，需要立即关注
- **Warning**: 警告信息，建议关注
- **Information**: 一般信息
- **Debug**: 调试信息（仅开发环境）

#### 日志轮转
```json
{
  "Serilog": {
    "WriteTo": [{
      "Name": "File",
      "Args": {
        "path": "Logs/app-.txt",
        "rollingInterval": "Day",
        "retainedFileCountLimit": 7,
        "fileSizeLimitBytes": 10485760
      }
    }]
  }
}
```

### 自动备份

配置自动数据备份：

```powershell
# 创建备份任务
$action = New-ScheduledTaskAction -Execute "PowerShell.exe" -Argument "-File C:\Apps\SmartDiskManager\backup.ps1"
$trigger = New-ScheduledTaskTrigger -Daily -At "02:00AM"
$principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
Register-ScheduledTask -TaskName "SmartDiskManager-Backup" -Action $action -Trigger $trigger -Principal $principal
```

## 故障排除

### 常见问题

#### 1. 应用程序无法启动

**症状**: 双击执行文件无响应或立即退出

**排查步骤**:
```powershell
# 检查 .NET 运行时
dotnet --version

# 检查事件日志
Get-EventLog -LogName Application -Source "SmartDiskManager" -Newest 10

# 检查应用程序日志
Get-Content "$env:LOCALAPPDATA\SmartDiskManager\Logs\app-*.txt" -Tail 50
```

**解决方案**:
- 安装 .NET 8 Desktop Runtime
- 检查应用程序清单和依赖项
- 验证文件完整性

#### 2. 权限不足错误

**症状**: 功能受限或出现权限错误

**解决方案**:
```powershell
# 以管理员身份运行
Start-Process -FilePath "SmartDiskManager.exe" -Verb RunAs

# 检查 UAC 设置
Get-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "EnableLUA"
```

#### 3. 数据库连接失败

**症状**: 应用程序启动时提示数据库错误

**排查步骤**:
```powershell
# 检查数据库文件
Test-Path "$env:LOCALAPPDATA\SmartDiskManager\Data\smartdisk.db"

# 检查文件权限
Get-Acl "$env:LOCALAPPDATA\SmartDiskManager\Data"

# 重建数据库
Remove-Item "$env:LOCALAPPDATA\SmartDiskManager\Data\smartdisk.db"
# 重启应用程序将自动创建新数据库
```

#### 4. 内存使用过高

**症状**: 应用程序占用内存持续增长

**排查工具**:
```powershell
# 监控内存使用
Get-Process -Name "SmartDiskManager" | Select-Object Name, WorkingSet, VirtualMemorySize

# 使用 Performance Toolkit
# dotMemory, PerfView 等工具进行内存分析
```

### 调试模式

启用详细日志记录：

```json
{
  "Serilog": {
    "MinimumLevel": {
      "Default": "Debug"
    }
  }
}
```

### 诊断工具

#### 1. 性能计数器
```powershell
# 查看应用程序性能计数器
Get-Counter "\Process(SmartDiskManager)\*"
```

#### 2. ETW 跟踪
```powershell
# 启动 ETW 会话
wpr -start CPU -start Heap -filemode

# 停止并保存跟踪
wpr -stop trace.etl
```

#### 3. 崩溃转储
配置自动崩溃转储收集：
```powershell
# 注册表设置
New-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps\SmartDiskManager.exe" -Name "DumpType" -Value 1 -PropertyType DWORD
New-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\Windows Error Reporting\LocalDumps\SmartDiskManager.exe" -Name "DumpFolder" -Value "C:\CrashDumps" -PropertyType ExpandString
```

## 升级指南

### 自动更新机制

应用程序内置自动更新功能：

```json
{
  "AutoUpdate": {
    "Enabled": true,
    "CheckInterval": "Daily",
    "UpdateChannel": "Stable",
    "AutoDownload": true,
    "AutoInstall": false
  }
}
```

### 手动升级步骤

#### 1. 绿色版升级
```powershell
# 备份现有数据
Copy-Item "$env:LOCALAPPDATA\SmartDiskManager" -Destination "C:\Backup\SmartDiskManager-$(Get-Date -Format 'yyyyMMdd')" -Recurse

# 停止应用程序
Stop-Process -Name "SmartDiskManager" -Force

# 替换程序文件
Copy-Item "NewVersion\*" -Destination "C:\Apps\SmartDiskManager" -Recurse -Force

# 启动应用程序
Start-Process "C:\Apps\SmartDiskManager\SmartDiskManager.exe"
```

#### 2. 安装包升级
```bash
# 下载新版本安装包
SmartDiskManager-Setup-v1.1.0.exe

# 运行安装程序（自动处理升级）
SmartDiskManager-Setup-v1.1.0.exe /UPGRADE
```

### 数据迁移

处理不兼容的数据格式变更：

```powershell
# 数据库迁移脚本
.\migrate-database.ps1 -FromVersion "1.0.0" -ToVersion "1.1.0"
```

### 回滚计划

如果升级失败，执行回滚：

```powershell
# 使用备份恢复
.\deploy.ps1 -RestoreBackup

# 或手动恢复
Stop-Process -Name "SmartDiskManager" -Force
Remove-Item "C:\Apps\SmartDiskManager" -Recurse -Force
Copy-Item "C:\Backup\SmartDiskManager-20241201" -Destination "C:\Apps\SmartDiskManager" -Recurse
```

## 安全考虑

### 代码签名

确保所有可执行文件都经过数字签名：

```powershell
# 验证签名
Get-AuthenticodeSignature "SmartDiskManager.exe"

# 签名文件
Set-AuthenticodeSignature -FilePath "SmartDiskManager.exe" -Certificate $cert -TimestampServer "http://timestamp.digicert.com"
```

### 防病毒白名单

将应用程序添加到企业防病毒软件白名单：
- 可执行文件路径
- 数据文件夹路径
- 注册表键值

### 网络安全

- 所有网络通信使用 HTTPS
- 验证服务器证书
- 实施证书固定（Certificate Pinning）

## 性能优化

### 启动性能
- 使用 ReadyToRun 镜像
- 延迟加载非关键组件
- 减少启动时的文件 I/O

### 运行时性能
- 启用垃圾收集优化
- 使用对象池减少内存分配
- 异步处理耗时操作

### 资源管理
```xml
<PropertyGroup>
  <ServerGarbageCollection>false</ServerGarbageCollection>
  <ConcurrentGarbageCollection>true</ConcurrentGarbageCollection>
  <RetainVMGarbageCollection>false</RetainVMGarbageCollection>
</PropertyGroup>
```

## 总结

本部署指南涵盖了智能磁盘管家从开发到生产的完整部署流程。通过遵循这些最佳实践，可以确保应用程序的稳定性、安全性和可维护性。

如有问题或建议，请联系开发团队：
- 邮箱: support@smartdisk.tech
- 文档更新: https://github.com/your-org/smart-disk-manager/wiki