# 智能磁盘管家运维手册

## 目录
- [概述](#概述)
- [部署架构](#部署架构)
- [日常运维](#日常运维)
- [监控和告警](#监控和告警)
- [备份和恢复](#备份和恢复)
- [性能优化](#性能优化)
- [故障排除](#故障排除)
- [安全管理](#安全管理)
- [版本升级](#版本升级)
- [应急响应](#应急响应)

---

## 概述

### 系统信息
- **产品名称**: 智能磁盘管家
- **技术栈**: C# WinUI 3 + .NET 8
- **部署方式**: 单文件自包含发布
- **数据库**: SQLite
- **操作系统**: Windows 10/11
- **架构支持**: x64, x86, ARM64

### 关键文件路径
```
部署目录结构:
C:\Deploy\SmartDiskManager\
├── SmartDiskManager.exe          # 主程序
├── appsettings.json              # 配置文件
├── Config\                       # 配置目录
├── Data\                         # 数据目录
│   └── smartdisk.db              # SQLite数据库
├── Logs\                         # 日志目录
└── Backup\                       # 备份目录

用户数据目录:
%LOCALAPPDATA%\SmartDiskManager\
├── Config\                       # 用户配置
├── Data\                         # 用户数据
└── Logs\                         # 应用日志
```

---

## 部署架构

### 部署模式

#### 1. 绿色版部署 (推荐)
- **特点**: 解压即用，无需安装
- **优势**: 
  - 不污染系统注册表
  - 便于批量部署
  - 支持U盘便携使用
- **部署脚本**: `deploy.ps1`

#### 2. MSI安装包部署
- **特点**: 标准Windows安装体验
- **优势**:
  - 自动创建开始菜单快捷方式
  - 注册到系统程序列表
  - 支持静默安装/卸载
- **生成**: `build.ps1 -CreateInstaller`

#### 3. Microsoft Store部署
- **特点**: 通过应用商店分发
- **优势**:
  - 自动更新机制
  - 沙箱安全环境
  - 用户信任度高
- **配置**: `Package.appxmanifest`

### 网络架构
```
用户设备
    ↓
本地应用程序 (SmartDiskManager.exe)
    ↓
SQLite数据库 (本地存储)
    ↓
系统磁盘访问 (扫描和清理)
```

---

## 日常运维

### 日常检查清单

#### 每日检查 (自动化)
- [ ] 应用程序进程状态检查
- [ ] 内存使用情况监控
- [ ] 日志文件大小检查
- [ ] 磁盘空间使用监控
- [ ] 错误日志数量统计

**执行脚本**:
```powershell
# 每日自动检查
.\monitoring.ps1 -Mode Monitor -Continuous -IntervalSeconds 3600
```

#### 每周检查 (手动)
- [ ] 性能基准测试
- [ ] 数据库完整性检查
- [ ] 备份文件验证
- [ ] 系统更新检查
- [ ] 用户反馈处理

**执行脚本**:
```powershell
# 性能测试
.\scripts\performance-test.ps1 -AppPath "C:\Deploy\SmartDiskManager\SmartDiskManager.exe" -GenerateReport

# 集成测试
.\scripts\integration-test.ps1 -AppPath "C:\Deploy\SmartDiskManager\SmartDiskManager.exe" -GenerateReport
```

#### 每月检查 (手动)
- [ ] 版本更新评估
- [ ] 安全补丁应用
- [ ] 配置优化审查
- [ ] 容量规划评估
- [ ] 灾难恢复演练

### 维护任务

#### 日志维护
```powershell
# 日志轮转和清理
$LogPath = "C:\Deploy\SmartDiskManager\Logs"
Get-ChildItem $LogPath -Filter "*.txt" | 
    Where-Object { $_.CreationTime -lt (Get-Date).AddDays(-30) } |
    Remove-Item -Force

# 压缩旧日志
Get-ChildItem $LogPath -Filter "*.txt" | 
    Where-Object { $_.CreationTime -lt (Get-Date).AddDays(-7) } |
    ForEach-Object {
        Compress-Archive -Path $_.FullName -DestinationPath "$($_.FullName).zip"
        Remove-Item $_.FullName
    }
```

#### 数据库维护
```powershell
# 数据库备份
$DbPath = "C:\Deploy\SmartDiskManager\Data\smartdisk.db"
$BackupPath = "C:\Deploy\SmartDiskManager\Backup\smartdisk-backup-$(Get-Date -Format 'yyyyMMdd').db"
Copy-Item $DbPath $BackupPath

# 数据库优化 (SQLite VACUUM)
# 注意：需要应用程序支持或在应用程序停止时执行
```

#### 临时文件清理
```powershell
# 清理临时文件
$TempPaths = @(
    "$env:TEMP\SmartDisk*",
    "$env:LOCALAPPDATA\SmartDiskManager\Temp\*"
)

foreach ($path in $TempPaths) {
    if (Test-Path $path) {
        Remove-Item $path -Recurse -Force -ErrorAction SilentlyContinue
    }
}
```

---

## 监控和告警

### 监控指标

#### 系统级指标
| 指标 | 阈值 | 检查频率 | 告警级别 |
|------|------|----------|----------|
| CPU使用率 | >80% | 5分钟 | 警告 |
| 内存使用率 | >90% | 5分钟 | 严重 |
| 磁盘空间 | <5GB | 15分钟 | 严重 |
| 网络连接 | 连接失败 | 1分钟 | 严重 |

#### 应用级指标
| 指标 | 阈值 | 检查频率 | 告警级别 |
|------|------|----------|----------|
| 进程状态 | 未运行 | 1分钟 | 严重 |
| 内存占用 | >500MB | 5分钟 | 警告 |
| 响应时间 | >5秒 | 5分钟 | 警告 |
| 错误率 | >5% | 10分钟 | 警告 |

#### 业务指标
| 指标 | 阈值 | 检查频率 | 告警级别 |
|------|------|----------|----------|
| 扫描失败率 | >10% | 30分钟 | 警告 |
| 数据库大小 | >1GB | 1小时 | 信息 |
| 用户会话 | 异常终止 | 实时 | 警告 |

### 告警配置

#### PowerShell监控脚本
```powershell
# 设置监控任务
$action = New-ScheduledTaskAction -Execute "PowerShell.exe" -Argument "-File C:\Deploy\SmartDiskManager\monitoring.ps1 -Mode Monitor -SendAlerts"
$trigger = New-ScheduledTaskTrigger -RepetitionInterval (New-TimeSpan -Minutes 5) -RepetitionDuration (New-TimeSpan -Days 365) -Once -At (Get-Date)
$principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest

Register-ScheduledTask -TaskName "SmartDiskManager-Monitoring" -Action $action -Trigger $trigger -Principal $principal -Description "智能磁盘管家监控任务"
```

#### 告警通道配置
```powershell
# 邮件告警配置示例
$SmtpConfig = @{
    SmtpServer = "smtp.company.com"
    Port = 587
    UseSsl = $true
    From = "monitor@company.com"
    To = @("admin@company.com", "ops@company.com")
}

# Slack/Teams Webhook配置
$WebhookUrl = "https://hooks.slack.com/services/YOUR/SLACK/WEBHOOK"

# 系统事件日志配置
New-EventLog -LogName "Application" -Source "SmartDiskManager" -ErrorAction SilentlyContinue
```

---

## 备份和恢复

### 备份策略

#### 自动备份配置
```powershell
# 创建自动备份任务
$BackupScript = @"
# 备份脚本
param([string]$BackupPath = "C:\Backup\SmartDiskManager")

$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$backupDir = "$BackupPath\Backup-$timestamp"

New-Item -ItemType Directory -Path $backupDir -Force

# 备份程序文件
Copy-Item "C:\Deploy\SmartDiskManager\*" -Destination "$backupDir\App" -Recurse -Force

# 备份用户数据
$userDataPath = "$env:LOCALAPPDATA\SmartDiskManager"
if (Test-Path $userDataPath) {
    Copy-Item $userDataPath -Destination "$backupDir\UserData" -Recurse -Force
}

# 创建备份清单
$manifest = @{
    Timestamp = $timestamp
    BackupType = "Full"
    Files = (Get-ChildItem $backupDir -Recurse | Measure-Object).Count
    Size = [math]::Round((Get-ChildItem $backupDir -Recurse | Measure-Object -Property Length -Sum).Sum / 1MB, 2)
}

$manifest | ConvertTo-Json | Out-File "$backupDir\manifest.json" -Encoding UTF8

# 清理旧备份（保留最近7个）
Get-ChildItem $BackupPath -Directory | Sort-Object CreationTime -Descending | Select-Object -Skip 7 | Remove-Item -Recurse -Force
"@

# 保存备份脚本
$BackupScript | Out-File "C:\Deploy\SmartDiskManager\backup.ps1" -Encoding UTF8

# 创建计划任务
$action = New-ScheduledTaskAction -Execute "PowerShell.exe" -Argument "-File C:\Deploy\SmartDiskManager\backup.ps1"
$trigger = New-ScheduledTaskTrigger -Daily -At "02:00AM"
$principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest

Register-ScheduledTask -TaskName "SmartDiskManager-Backup" -Action $action -Trigger $trigger -Principal $principal -Description "智能磁盘管家自动备份"
```

#### 手动备份流程
```powershell
# 完整备份
.\deploy.ps1 -CreateBackup -BackupPath "C:\Backup\SmartDiskManager"

# 增量备份（仅数据文件）
$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$backupPath = "C:\Backup\SmartDiskManager\Incremental-$timestamp"

# 备份数据库
Copy-Item "C:\Deploy\SmartDiskManager\Data\smartdisk.db" "$backupPath\smartdisk-$timestamp.db"

# 备份配置文件
Copy-Item "C:\Deploy\SmartDiskManager\Config\*" "$backupPath\Config" -Recurse
```

### 恢复流程

#### 完整系统恢复
```powershell
# 1. 停止应用程序
Get-Process "SmartDiskManager" -ErrorAction SilentlyContinue | Stop-Process -Force

# 2. 备份当前状态
$emergencyBackup = "C:\Backup\Emergency-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
Copy-Item "C:\Deploy\SmartDiskManager" $emergencyBackup -Recurse -Force

# 3. 恢复备份
.\deploy.ps1 -RestoreBackup -BackupPath "C:\Backup\SmartDiskManager\Backup-20241201-120000"

# 4. 验证恢复
.\scripts\post-deployment-verification.ps1 -DeploymentPath "C:\Deploy\SmartDiskManager" -GenerateReport
```

#### 数据库恢复
```powershell
# 停止应用程序
Get-Process "SmartDiskManager" -ErrorAction SilentlyContinue | Stop-Process -Force

# 恢复数据库文件
$dbBackupPath = "C:\Backup\SmartDiskManager\Backup-20241201-120000\smartdisk.db"
$dbCurrentPath = "C:\Deploy\SmartDiskManager\Data\smartdisk.db"

# 备份当前数据库
Copy-Item $dbCurrentPath "$dbCurrentPath.emergency-$(Get-Date -Format 'yyyyMMdd-HHmmss')"

# 恢复备份
Copy-Item $dbBackupPath $dbCurrentPath -Force

# 验证数据库完整性
# 启动应用程序测试
```

---

## 性能优化

### 应用程序优化

#### 启动性能优化
```xml
<!-- SmartDiskManager.csproj 配置 -->
<PropertyGroup>
    <!-- 启用 ReadyToRun 提升启动速度 -->
    <PublishReadyToRun>true</PublishReadyToRun>
    
    <!-- 启用组件预编译 -->
    <PublishTrimmed>true</PublishTrimmed>
    <TrimMode>link</TrimMode>
    
    <!-- 单文件压缩 -->
    <EnableCompressionInSingleFile>true</EnableCompressionInSingleFile>
    
    <!-- 垃圾收集优化 -->
    <ServerGarbageCollection>false</ServerGarbageCollection>
    <ConcurrentGarbageCollection>true</ConcurrentGarbageCollection>
</PropertyGroup>
```

#### 内存使用优化
```json
{
  "AppSettings": {
    "MemoryOptimization": {
      "EnableObjectPooling": true,
      "MaxCacheSize": "100MB",
      "GCMode": "Interactive",
      "LargeObjectHeapThreshold": "85KB"
    }
  }
}
```

#### 扫描性能优化
```json
{
  "ScanSettings": {
    "ParallelismDegree": 4,
    "BatchSize": 1000,
    "CacheEnabled": true,
    "MaxScanDepth": 10,
    "SkipSystemFolders": true,
    "UseBackgroundScanning": true
  }
}
```

### 系统级优化

#### Windows系统优化
```powershell
# 优化Windows搜索索引
Set-Service -Name "WSearch" -StartupType Manual

# 关闭不必要的服务
$ServicesToDisable = @("Fax", "TabletInputService", "WerSvc")
foreach ($service in $ServicesToDisable) {
    Set-Service -Name $service -StartupType Disabled -ErrorAction SilentlyContinue
}

# 配置虚拟内存
$pagefile = Get-WmiObject -Class Win32_ComputerSystem
$totalRAM = [math]::Round($pagefile.TotalPhysicalMemory / 1GB)
$initialSize = $totalRAM * 1024
$maximumSize = $totalRAM * 2048

# 设置页面文件大小（需要重启）
# wmic pagefileset where name="C:\\pagefile.sys" set InitialSize=$initialSize,MaximumSize=$maximumSize
```

#### 磁盘性能优化
```powershell
# 启用磁盘写缓存
Get-WmiObject -Class Win32_DiskDrive | ForEach-Object {
    $drive = $_
    $policy = Get-WmiObject -Class Win32_DiskDrivePhysicalMedia | Where-Object { $_.DeviceID -eq $drive.DeviceID }
    if ($policy) {
        # 启用写缓存
        Set-WmiInstance -Class Win32_DiskDrive -Filter "DeviceID='$($drive.DeviceID)'" -Arguments @{WriteCacheEnabled=$true}
    }
}

# 优化SSD设置
fsutil behavior set DisableLastAccess 1
fsutil behavior set EncryptPagingFile 0
```

---

## 故障排除

### 常见问题和解决方案

#### 1. 应用程序无法启动

**症状**: 双击程序无响应或立即退出

**诊断步骤**:
```powershell
# 检查依赖项
dotnet --info

# 检查事件日志
Get-EventLog -LogName Application -Source "SmartDiskManager" -Newest 10

# 检查应用程序日志
Get-Content "$env:LOCALAPPDATA\SmartDiskManager\Logs\app-*.txt" -Tail 50
```

**解决方案**:
1. 安装 .NET 8 Runtime
2. 检查文件权限
3. 清理应用程序数据
4. 重新部署应用程序

#### 2. 扫描性能问题

**症状**: 磁盘扫描速度慢或卡死

**诊断步骤**:
```powershell
# 监控进程资源使用
Get-Process "SmartDiskManager" | Select-Object Name, CPU, WorkingSet, Threads

# 检查磁盘I/O
Get-Counter "\LogicalDisk(*)\Disk Read Bytes/sec"
Get-Counter "\LogicalDisk(*)\Disk Write Bytes/sec"

# 检查内存使用
Get-Counter "\Memory\Available MBytes"
```

**解决方案**:
1. 调整并行度设置
2. 排除系统文件夹
3. 优化磁盘性能
4. 增加系统内存

#### 3. 数据库连接问题

**症状**: 数据保存失败或数据丢失

**诊断步骤**:
```powershell
# 检查数据库文件
$dbPath = "$env:LOCALAPPDATA\SmartDiskManager\Data\smartdisk.db"
if (Test-Path $dbPath) {
    $dbFile = Get-Item $dbPath
    Write-Host "数据库大小: $($dbFile.Length) bytes"
    Write-Host "最后修改: $($dbFile.LastWriteTime)"
} else {
    Write-Host "数据库文件不存在"
}

# 检查文件权限
Get-Acl $dbPath | Select-Object Owner, AccessToString
```

**解决方案**:
1. 重新创建数据库
2. 修复文件权限
3. 从备份恢复
4. 迁移到新位置

#### 4. 内存泄露问题

**症状**: 内存使用持续增长

**诊断步骤**:
```powershell
# 长期监控内存使用
$process = Get-Process "SmartDiskManager"
while ($process) {
    $memoryMB = [math]::Round($process.WorkingSet64 / 1MB, 2)
    Write-Host "$(Get-Date -Format 'HH:mm:ss') - 内存使用: $memoryMB MB"
    Start-Sleep -Seconds 60
    $process.Refresh()
}
```

**解决方案**:
1. 重启应用程序
2. 调整垃圾收集设置
3. 减少缓存大小
4. 升级到新版本

### 日志分析

#### 日志级别说明
- **TRACE**: 最详细的调试信息
- **DEBUG**: 调试信息
- **INFO**: 一般信息
- **WARN**: 警告信息
- **ERROR**: 错误信息
- **FATAL**: 严重错误

#### 关键错误模式
```powershell
# 搜索常见错误
$logPath = "$env:LOCALAPPDATA\SmartDiskManager\Logs"
$patterns = @{
    "OutOfMemoryException" = "内存不足"
    "UnauthorizedAccessException" = "权限问题"
    "FileNotFoundException" = "文件缺失"
    "SqliteException" = "数据库错误"
    "TimeoutException" = "超时错误"
}

foreach ($pattern in $patterns.Keys) {
    $matches = Select-String -Path "$logPath\*.txt" -Pattern $pattern
    if ($matches) {
        Write-Host "$($patterns[$pattern]): $($matches.Count) 次"
        $matches | Select-Object -First 5 | ForEach-Object { Write-Host "  $($_.Line)" }
    }
}
```

---

## 安全管理

### 安全检查清单

#### 文件系统安全
```powershell
# 检查文件权限
$appPath = "C:\Deploy\SmartDiskManager"
$acl = Get-Acl $appPath
Write-Host "文件所有者: $($acl.Owner)"
$acl.Access | ForEach-Object {
    Write-Host "  $($_.IdentityReference): $($_.FileSystemRights)"
}

# 验证数字签名
$exePath = "$appPath\SmartDiskManager.exe"
$signature = Get-AuthenticodeSignature $exePath
Write-Host "签名状态: $($signature.Status)"
Write-Host "签名者: $($signature.SignerCertificate.Subject)"
```

#### 网络安全
```powershell
# 检查开放端口
netstat -an | Where-Object { $_ -match ":8080|:8081" }

# 防火墙规则检查
Get-NetFirewallRule -DisplayName "*SmartDiskManager*" | Select-Object DisplayName, Enabled, Action
```

#### 数据安全
```powershell
# 检查数据加密状态
$dbPath = "$env:LOCALAPPDATA\SmartDiskManager\Data\smartdisk.db"
if (Test-Path $dbPath) {
    # 检查文件头，确认是否加密
    $header = (Get-Content $dbPath -Encoding Byte -TotalCount 16) -join ","
    if ($header -match "53,51,76,105,116,101,32,102,111,114,109,97,116") {
        Write-Host "数据库未加密" -ForegroundColor Yellow
    } else {
        Write-Host "数据库可能已加密" -ForegroundColor Green
    }
}
```

### 安全配置

#### 应用程序安全设置
```json
{
  "Security": {
    "RequireElevation": false,
    "AllowRemoteConnections": false,
    "EncryptLocalData": true,
    "LogSensitiveData": false,
    "MaxLoginAttempts": 3,
    "SessionTimeout": 30
  }
}
```

#### Windows安全策略
```powershell
# 配置用户账户控制
Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System" -Name "EnableLUA" -Value 1

# 配置审计策略
auditpol /set /category:"Object Access" /success:enable /failure:enable

# 配置软件限制策略
# 仅允许已签名的应用程序运行
```

---

## 版本升级

### 升级策略

#### 蓝绿部署
```powershell
# 蓝绿部署脚本
param(
    [string]$NewVersion,
    [string]$BlueEnv = "C:\Deploy\SmartDiskManager",
    [string]$GreenEnv = "C:\Deploy\SmartDiskManager-Green"
)

# 1. 部署到绿色环境
Copy-Item ".\artifacts\SmartDiskManager-$NewVersion-win-x64\*" $GreenEnv -Recurse -Force

# 2. 验证绿色环境
.\scripts\post-deployment-verification.ps1 -DeploymentPath $GreenEnv

# 3. 切换流量（更新快捷方式指向绿色环境）
$shortcutPath = "$env:PUBLIC\Desktop\智能磁盘管家.lnk"
$shell = New-Object -ComObject WScript.Shell
$shortcut = $shell.CreateShortcut($shortcutPath)
$shortcut.TargetPath = "$GreenEnv\SmartDiskManager.exe"
$shortcut.Save()

# 4. 验证切换成功
Start-Sleep -Seconds 30
.\scripts\integration-test.ps1 -AppPath "$GreenEnv\SmartDiskManager.exe"

# 5. 清理蓝色环境（可选）
# Remove-Item $BlueEnv -Recurse -Force
```

#### 滚动升级
```powershell
# 滚动升级脚本
param([string]$NewVersion)

$deployPath = "C:\Deploy\SmartDiskManager"
$backupPath = "C:\Backup\SmartDiskManager\Pre-Upgrade-$(Get-Date -Format 'yyyyMMdd-HHmmss')"

# 1. 创建升级前备份
Copy-Item $deployPath $backupPath -Recurse

# 2. 停止应用程序
Get-Process "SmartDiskManager" -ErrorAction SilentlyContinue | Stop-Process -Force

# 3. 增量更新文件
$newFiles = ".\artifacts\SmartDiskManager-$NewVersion-win-x64"
robocopy $newFiles $deployPath /MIR /XD Logs Data Config /XF "appsettings.*.json"

# 4. 数据库迁移（如需要）
# .\scripts\migrate-database.ps1 -Version $NewVersion

# 5. 启动应用程序
Start-Process "$deployPath\SmartDiskManager.exe"

# 6. 验证升级成功
Start-Sleep -Seconds 10
.\scripts\post-deployment-verification.ps1 -DeploymentPath $deployPath
```

### 版本回滚

#### 快速回滚
```powershell
# 快速回滚脚本
param([string]$BackupPath)

$deployPath = "C:\Deploy\SmartDiskManager"

# 1. 停止当前版本
Get-Process "SmartDiskManager" -ErrorAction SilentlyContinue | Stop-Process -Force

# 2. 恢复备份版本
Remove-Item "$deployPath\*" -Recurse -Force
Copy-Item "$BackupPath\*" $deployPath -Recurse -Force

# 3. 启动回滚版本
Start-Process "$deployPath\SmartDiskManager.exe"

# 4. 验证回滚成功
.\scripts\post-deployment-verification.ps1 -DeploymentPath $deployPath -GenerateReport
```

---

## 应急响应

### 应急响应流程

#### 1. 事件分级
- **P0 - 严重**: 系统完全不可用
- **P1 - 高**: 主要功能不可用
- **P2 - 中**: 部分功能不可用
- **P3 - 低**: 性能问题或小功能问题

#### 2. 应急联系人
```
技术负责人: tech-lead@company.com (24/7)
运维团队: ops@company.com (工作时间)
产品经理: product@company.com (工作时间)
安全团队: security@company.com (如涉及安全问题)
```

#### 3. 应急处理脚本

**系统健康快速检查**:
```powershell
# emergency-check.ps1
Write-Host "=== 应急健康检查 ===" -ForegroundColor Red

# 检查进程状态
$process = Get-Process "SmartDiskManager" -ErrorAction SilentlyContinue
if ($process) {
    Write-Host "✅ 应用程序进程运行中" -ForegroundColor Green
    Write-Host "   内存使用: $([math]::Round($process.WorkingSet64 / 1MB, 2)) MB"
    Write-Host "   CPU时间: $($process.TotalProcessorTime)"
} else {
    Write-Host "❌ 应用程序进程未运行" -ForegroundColor Red
}

# 检查系统资源
$cpu = (Get-WmiObject -Class Win32_Processor | Measure-Object -Property LoadPercentage -Average).Average
$memory = Get-WmiObject -Class Win32_OperatingSystem
$memoryUsage = [math]::Round((($memory.TotalVisibleMemorySize - $memory.FreePhysicalMemory) / $memory.TotalVisibleMemorySize) * 100, 2)

Write-Host "CPU使用率: $cpu%"
Write-Host "内存使用率: $memoryUsage%"

# 检查磁盘空间
$disk = Get-WmiObject -Class Win32_LogicalDisk -Filter "DeviceID='C:'"
$freeSpaceGB = [math]::Round($disk.FreeSpace / 1GB, 2)
Write-Host "C盘可用空间: $freeSpaceGB GB"

# 检查最近错误
$errors = Get-EventLog -LogName Application -Source "SmartDiskManager" -EntryType Error -Newest 5 -ErrorAction SilentlyContinue
if ($errors) {
    Write-Host "最近错误:" -ForegroundColor Red
    $errors | ForEach-Object { Write-Host "  $($_.TimeGenerated): $($_.Message)" }
}

Write-Host "=== 检查完成 ===" -ForegroundColor Red
```

**应急重启脚本**:
```powershell
# emergency-restart.ps1
Write-Host "执行应急重启..." -ForegroundColor Yellow

# 1. 强制停止进程
Get-Process "SmartDiskManager" -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Seconds 5

# 2. 清理临时文件
Remove-Item "$env:TEMP\SmartDisk*" -Recurse -Force -ErrorAction SilentlyContinue

# 3. 检查文件完整性
$appPath = "C:\Deploy\SmartDiskManager\SmartDiskManager.exe"
if (Test-Path $appPath) {
    Write-Host "✅ 主程序文件存在"
} else {
    Write-Host "❌ 主程序文件缺失，需要重新部署" -ForegroundColor Red
    exit 1
}

# 4. 重新启动应用程序
Start-Process $appPath
Write-Host "应用程序已重启" -ForegroundColor Green

# 5. 等待启动完成
Start-Sleep -Seconds 10

# 6. 验证启动成功
$process = Get-Process "SmartDiskManager" -ErrorAction SilentlyContinue
if ($process -and $process.Responding) {
    Write-Host "✅ 应急重启成功" -ForegroundColor Green
} else {
    Write-Host "❌ 应急重启失败" -ForegroundColor Red
    exit 1
}
```

### 灾难恢复

#### 完整系统恢复
```powershell
# disaster-recovery.ps1
param(
    [Parameter(Mandatory=$true)]
    [string]$RecoveryPoint  # 格式: "yyyyMMdd-HHmmss"
)

Write-Host "开始灾难恢复，恢复点: $RecoveryPoint" -ForegroundColor Red

# 1. 创建当前状态快照
$emergencySnapshot = "C:\Backup\Emergency-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
if (Test-Path "C:\Deploy\SmartDiskManager") {
    Copy-Item "C:\Deploy\SmartDiskManager" $emergencySnapshot -Recurse -Force
    Write-Host "当前状态快照已保存: $emergencySnapshot"
}

# 2. 从备份恢复
$backupPath = "C:\Backup\SmartDiskManager\Backup-$RecoveryPoint"
if (!(Test-Path $backupPath)) {
    Write-Host "❌ 恢复点不存在: $backupPath" -ForegroundColor Red
    exit 1
}

# 3. 停止所有相关服务
Get-Process "SmartDiskManager" -ErrorAction SilentlyContinue | Stop-Process -Force

# 4. 恢复程序文件
Remove-Item "C:\Deploy\SmartDiskManager" -Recurse -Force -ErrorAction SilentlyContinue
Copy-Item "$backupPath\App\*" "C:\Deploy\SmartDiskManager" -Recurse -Force

# 5. 恢复用户数据
$userDataBackup = "$backupPath\UserData"
if (Test-Path $userDataBackup) {
    Remove-Item "$env:LOCALAPPDATA\SmartDiskManager" -Recurse -Force -ErrorAction SilentlyContinue
    Copy-Item $userDataBackup "$env:LOCALAPPDATA\SmartDiskManager" -Recurse -Force
}

# 6. 验证恢复
.\scripts\post-deployment-verification.ps1 -DeploymentPath "C:\Deploy\SmartDiskManager" -GenerateReport

Write-Host "灾难恢复完成" -ForegroundColor Green
```

### 联系方式和升级路径

#### 技术支持联系方式
- **紧急热线**: +86-XXX-XXXX-XXXX (24/7)
- **技术支持邮箱**: support@smartdisk.tech
- **在线文档**: https://docs.smartdisk.tech
- **GitHub Issues**: https://github.com/your-org/smart-disk-manager/issues

#### 社区支持
- **用户论坛**: https://forum.smartdisk.tech  
- **微信群**: 扫描二维码加入技术交流群
- **QQ群**: 123456789

---

**文档版本**: 1.0.0  
**最后更新**: 2024年12月6日  
**维护人员**: 智能磁盘管家运维团队

如有任何问题或建议，请联系运维团队：ops@smartdisk.tech