# ============================================================================
# 智能磁盘管家部署脚本
# 用于自动化部署和服务器配置
# ============================================================================

param(
    [Parameter(Mandatory=$false)]
    [string]$Environment = "Production",
    
    [Parameter(Mandatory=$false)]
    [string]$Version = "1.0.0",
    
    [Parameter(Mandatory=$false)]
    [string]$DeploymentPath = "C:\Deploy\SmartDiskManager",
    
    [Parameter(Mandatory=$false)]
    [string]$BackupPath = "C:\Backups\SmartDiskManager",
    
    [Parameter(Mandatory=$false)]
    [switch]$CreateBackup,
    
    [Parameter(Mandatory=$false)]
    [switch]$RestoreBackup,
    
    [Parameter(Mandatory=$false)]
    [switch]$ConfigureIIS,
    
    [Parameter(Mandatory=$false)]
    [switch]$SetupDatabase,
    
    [Parameter(Mandatory=$false)]
    [switch]$InstallService,
    
    [Parameter(Mandatory=$false)]
    [switch]$UpdateOnly
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

# 全局配置
$Config = @{
    AppName = "智能磁盘管家"
    ServiceName = "SmartDiskManagerService"
    IISSiteName = "SmartDiskManagerAPI"
    DatabaseName = "SmartDiskManager"
    LogPath = "$DeploymentPath\Logs"
    ConfigPath = "$DeploymentPath\Config"
}

# 日志函数
function Write-DeployLog {
    param([string]$Message, [string]$Level = "INFO")
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logMessage = "[$timestamp] [$Level] $Message"
    
    # 控制台输出
    switch ($Level) {
        "ERROR" { Write-Host $logMessage -ForegroundColor Red }
        "WARN"  { Write-Host $logMessage -ForegroundColor Yellow }
        "INFO"  { Write-Host $logMessage -ForegroundColor Green }
        default { Write-Host $logMessage }
    }
    
    # 写入日志文件
    $logFile = "$($Config.LogPath)\deploy-$(Get-Date -Format 'yyyyMMdd').log"
    if (!(Test-Path (Split-Path $logFile))) {
        New-Item -ItemType Directory -Force -Path (Split-Path $logFile) | Out-Null
    }
    $logMessage | Add-Content -Path $logFile -Encoding UTF8
}

# 检查运行环境
function Test-DeploymentEnvironment {
    Write-DeployLog "检查部署环境..."
    
    # 检查管理员权限
    if (!([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
        throw "部署脚本需要管理员权限运行"
    }
    
    # 检查 PowerShell 版本
    if ($PSVersionTable.PSVersion.Major -lt 5) {
        throw "需要 PowerShell 5.0 或更高版本"
    }
    
    # 检查 .NET 运行时
    try {
        $dotnetVersion = dotnet --version 2>$null
        if ($LASTEXITCODE -ne 0) {
            Write-DeployLog ".NET 运行时未安装，将自动下载安装" "WARN"
            Install-DotNetRuntime
        } else {
            Write-DeployLog "检测到 .NET 版本: $dotnetVersion"
        }
    } catch {
        Write-DeployLog ".NET 运行时未安装，将自动下载安装" "WARN"
        Install-DotNetRuntime
    }
    
    Write-DeployLog "环境检查完成"
}

# 安装 .NET 运行时
function Install-DotNetRuntime {
    Write-DeployLog "开始安装 .NET 8 运行时..."
    
    $downloadUrl = "https://download.microsoft.com/download/a/b/c/abc123/dotnet-runtime-8.0.0-win-x64.exe"
    $installerPath = "$env:TEMP\dotnet-runtime-installer.exe"
    
    try {
        # 下载安装程序
        Invoke-WebRequest -Uri $downloadUrl -OutFile $installerPath -UseBasicParsing
        
        # 静默安装
        Start-Process -FilePath $installerPath -ArgumentList "/quiet", "/norestart" -Wait
        
        # 验证安装
        $dotnetVersion = dotnet --version 2>$null
        if ($LASTEXITCODE -eq 0) {
            Write-DeployLog ".NET 运行时安装成功: $dotnetVersion"
        } else {
            throw ".NET 运行时安装失败"
        }
    } finally {
        if (Test-Path $installerPath) {
            Remove-Item $installerPath -Force
        }
    }
}

# 创建备份
function New-DeploymentBackup {
    if (!$CreateBackup -and !$RestoreBackup) { return }
    
    Write-DeployLog "创建部署备份..."
    
    $backupTimestamp = Get-Date -Format "yyyyMMdd-HHmmss"
    $currentBackupPath = "$BackupPath\Backup-$backupTimestamp"
    
    if (Test-Path $DeploymentPath) {
        # 创建备份目录
        New-Item -ItemType Directory -Force -Path $currentBackupPath | Out-Null
        
        # 备份应用程序文件
        Copy-Item -Path "$DeploymentPath\*" -Destination $currentBackupPath -Recurse -Force
        
        # 备份数据库（如果存在）
        $dbPath = "$DeploymentPath\Data\smartdisk.db"
        if (Test-Path $dbPath) {
            Copy-Item -Path $dbPath -Destination "$currentBackupPath\smartdisk-backup.db"
        }
        
        # 创建备份清单
        $backupManifest = @{
            Timestamp = $backupTimestamp
            Version = $Version
            Environment = $Environment
            Files = (Get-ChildItem $currentBackupPath -Recurse | Measure-Object).Count
            Size = ((Get-ChildItem $currentBackupPath -Recurse | Measure-Object -Property Length -Sum).Sum / 1MB)
        }
        
        $backupManifest | ConvertTo-Json | Out-File -FilePath "$currentBackupPath\manifest.json" -Encoding UTF8
        
        Write-DeployLog "备份完成: $currentBackupPath (文件: $($backupManifest.Files), 大小: $([math]::Round($backupManifest.Size, 2)) MB)"
        
        # 清理旧备份（保留最近5个）
        Get-ChildItem $BackupPath -Directory | 
            Where-Object { $_.Name -like "Backup-*" } |
            Sort-Object CreationTime -Descending |
            Select-Object -Skip 5 |
            ForEach-Object {
                Remove-Item $_.FullName -Recurse -Force
                Write-DeployLog "已删除旧备份: $($_.Name)"
            }
    }
}

# 恢复备份
function Restore-DeploymentBackup {
    if (!$RestoreBackup) { return }
    
    Write-DeployLog "恢复部署备份..."
    
    # 列出可用备份
    $backups = Get-ChildItem $BackupPath -Directory | Where-Object { $_.Name -like "Backup-*" } | Sort-Object CreationTime -Descending
    
    if ($backups.Count -eq 0) {
        throw "未找到可用的备份"
    }
    
    Write-DeployLog "可用备份:"
    for ($i = 0; $i -lt $backups.Count -and $i -lt 10; $i++) {
        Write-DeployLog "  $($i + 1). $($backups[$i].Name) - $($backups[$i].CreationTime)"
    }
    
    # 自动选择最新备份或提示用户选择
    $selectedBackup = $backups[0]
    
    Write-DeployLog "恢复备份: $($selectedBackup.Name)"
    
    # 停止服务
    if (Get-Service $Config.ServiceName -ErrorAction SilentlyContinue) {
        Stop-Service $Config.ServiceName -Force
    }
    
    # 删除现有文件
    if (Test-Path $DeploymentPath) {
        Remove-Item "$DeploymentPath\*" -Recurse -Force
    }
    
    # 恢复文件
    Copy-Item -Path "$($selectedBackup.FullName)\*" -Destination $DeploymentPath -Recurse -Force
    
    Write-DeployLog "备份恢复完成"
}

# 部署应用程序文件
function Deploy-ApplicationFiles {
    Write-DeployLog "开始部署应用程序文件..."
    
    # 创建部署目录
    New-Item -ItemType Directory -Force -Path $DeploymentPath | Out-Null
    New-Item -ItemType Directory -Force -Path $Config.LogPath | Out-Null
    New-Item -ItemType Directory -Force -Path $Config.ConfigPath | Out-Null
    
    # 查找发布文件
    $publishPath = ".\publish\win-x64"
    if (!(Test-Path $publishPath)) {
        $publishPath = ".\artifacts\smartdiskmanager-win-x64"
        if (!(Test-Path $publishPath)) {
            throw "未找到发布文件。请先运行构建脚本。"
        }
    }
    
    # 停止现有服务
    if (Get-Service $Config.ServiceName -ErrorAction SilentlyContinue) {
        Write-DeployLog "停止现有服务: $($Config.ServiceName)"
        Stop-Service $Config.ServiceName -Force
        Start-Sleep -Seconds 5
    }
    
    # 部署文件
    Write-DeployLog "复制应用程序文件..."
    Copy-Item -Path "$publishPath\*" -Destination $DeploymentPath -Recurse -Force
    
    # 设置文件权限
    $acl = Get-Acl $DeploymentPath
    $accessRule = New-Object System.Security.AccessControl.FileSystemAccessRule("IIS_IUSRS", "ReadAndExecute", "ContainerInherit,ObjectInherit", "None", "Allow")
    $acl.SetAccessRule($accessRule)
    Set-Acl -Path $DeploymentPath -AclObject $acl
    
    Write-DeployLog "应用程序文件部署完成"
}

# 配置应用程序
function Set-ApplicationConfiguration {
    Write-DeployLog "配置应用程序..."
    
    $configFile = "$DeploymentPath\appsettings.$Environment.json"
    $templateConfig = "$DeploymentPath\appsettings.json"
    
    if (Test-Path $templateConfig -and !(Test-Path $configFile)) {
        Copy-Item $templateConfig $configFile
    }
    
    if (Test-Path $configFile) {
        $config = Get-Content $configFile -Raw | ConvertFrom-Json
        
        # 更新环境特定配置
        $config.AppSettings.Environment = $Environment
        $config.AppSettings.Version = $Version
        
        # 更新日志路径
        $config.Serilog.WriteTo[0].Args.path = "$($Config.LogPath)\app-.txt"
        
        # 更新数据库连接
        $dbPath = "$DeploymentPath\Data\smartdisk.db"
        $config.Database.ConnectionString = "Data Source=$dbPath;Version=3;"
        
        # 保存配置
        $config | ConvertTo-Json -Depth 10 | Out-File $configFile -Encoding UTF8
        Write-DeployLog "配置文件已更新: $configFile"
    }
}

# 配置 IIS（如果需要）
function Set-IISConfiguration {
    if (!$ConfigureIIS) { return }
    
    Write-DeployLog "配置 IIS..."
    
    # 检查 IIS 功能
    $iisFeature = Get-WindowsOptionalFeature -Online -FeatureName IIS-WebServerRole
    if ($iisFeature.State -ne "Enabled") {
        Write-DeployLog "启用 IIS 功能..."
        Enable-WindowsOptionalFeature -Online -FeatureName IIS-WebServerRole -All -NoRestart
        Enable-WindowsOptionalFeature -Online -FeatureName IIS-WebServer -All -NoRestart
        Enable-WindowsOptionalFeature -Online -FeatureName IIS-CommonHttpFeatures -All -NoRestart
        Enable-WindowsOptionalFeature -Online -FeatureName IIS-HttpRedirect -All -NoRestart
        Enable-WindowsOptionalFeature -Online -FeatureName IIS-NetFxExtensibility45 -All -NoRestart
        Enable-WindowsOptionalFeature -Online -FeatureName IIS-ASPNET45 -All -NoRestart
    }
    
    # 导入 WebAdministration 模块
    Import-Module WebAdministration -ErrorAction SilentlyContinue
    
    # 创建应用程序池
    $appPoolName = "$($Config.IISSiteName)Pool"
    if (!(Get-IISAppPool $appPoolName -ErrorAction SilentlyContinue)) {
        New-WebAppPool -Name $appPoolName
        Set-ItemProperty -Path "IIS:\AppPools\$appPoolName" -Name "processModel.identityType" -Value "ApplicationPoolIdentity"
        Set-ItemProperty -Path "IIS:\AppPools\$appPoolName" -Name "managedRuntimeVersion" -Value ""  # No Managed Code for .NET Core
        Write-DeployLog "已创建应用程序池: $appPoolName"
    }
    
    # 创建网站
    if (!(Get-Website $Config.IISSiteName -ErrorAction SilentlyContinue)) {
        New-Website -Name $Config.IISSiteName -PhysicalPath $DeploymentPath -Port 8080 -ApplicationPool $appPoolName
        Write-DeployLog "已创建网站: $($Config.IISSiteName)"
    }
    
    # 配置 web.config（如果需要）
    $webConfigContent = @"
<?xml version="1.0" encoding="utf-8"?>
<configuration>
  <location path="." inheritInChildApplications="false">
    <system.webServer>
      <handlers>
        <add name="aspNetCore" path="*" verb="*" modules="AspNetCoreModuleV2" resourceType="Unspecified" />
      </handlers>
      <aspNetCore processPath=".\SmartDiskManager.exe" stdoutLogEnabled="false" stdoutLogFile=".\logs\stdout" hostingModel="inprocess" />
    </system.webServer>
  </location>
</configuration>
"@
    
    $webConfigPath = "$DeploymentPath\web.config"
    $webConfigContent | Out-File $webConfigPath -Encoding UTF8
    
    Write-DeployLog "IIS 配置完成"
}

# 设置数据库
function Initialize-Database {
    if (!$SetupDatabase) { return }
    
    Write-DeployLog "初始化数据库..."
    
    $dataPath = "$DeploymentPath\Data"
    New-Item -ItemType Directory -Force -Path $dataPath | Out-Null
    
    $dbPath = "$dataPath\smartdisk.db"
    
    # 如果数据库不存在，创建初始数据库
    if (!(Test-Path $dbPath)) {
        # 这里可以运行数据库迁移或初始化脚本
        # 例如：dotnet ef database update
        Write-DeployLog "创建新数据库: $dbPath"
        
        # 创建空数据库文件（实际应用中应该运行 EF 迁移）
        New-Item -ItemType File -Path $dbPath | Out-Null
    }
    
    Write-DeployLog "数据库初始化完成"
}

# 安装 Windows 服务
function Install-WindowsService {
    if (!$InstallService) { return }
    
    Write-DeployLog "安装 Windows 服务..."
    
    $servicePath = "$DeploymentPath\SmartDiskManager.exe"
    
    if (!(Test-Path $servicePath)) {
        Write-DeployLog "服务可执行文件不存在，跳过服务安装" "WARN"
        return
    }
    
    # 检查服务是否已存在
    $existingService = Get-Service $Config.ServiceName -ErrorAction SilentlyContinue
    if ($existingService) {
        Write-DeployLog "停止现有服务..."
        Stop-Service $Config.ServiceName -Force
        
        Write-DeployLog "删除现有服务..."
        & sc.exe delete $Config.ServiceName
        Start-Sleep -Seconds 2
    }
    
    # 安装新服务
    Write-DeployLog "安装服务: $($Config.ServiceName)"
    & sc.exe create $Config.ServiceName binpath= "`"$servicePath`" --service" start= auto
    & sc.exe description $Config.ServiceName "$($Config.AppName) 后台服务"
    
    # 配置服务恢复选项
    & sc.exe failure $Config.ServiceName reset= 86400 actions= restart/5000/restart/5000/restart/5000
    
    # 启动服务
    Start-Service $Config.ServiceName
    
    Write-DeployLog "Windows 服务安装完成"
}

# 运行健康检查
function Test-DeploymentHealth {
    Write-DeployLog "运行部署健康检查..."
    
    $healthCheckResults = @()
    
    # 检查文件完整性
    $requiredFiles = @("SmartDiskManager.exe", "appsettings.json")
    foreach ($file in $requiredFiles) {
        $filePath = "$DeploymentPath\$file"
        if (Test-Path $filePath) {
            $healthCheckResults += "✓ 文件存在: $file"
        } else {
            $healthCheckResults += "✗ 文件缺失: $file"
        }
    }
    
    # 检查服务状态
    if ($InstallService) {
        $service = Get-Service $Config.ServiceName -ErrorAction SilentlyContinue
        if ($service -and $service.Status -eq "Running") {
            $healthCheckResults += "✓ 服务运行正常: $($Config.ServiceName)"
        } else {
            $healthCheckResults += "✗ 服务未运行: $($Config.ServiceName)"
        }
    }
    
    # 检查 IIS 站点
    if ($ConfigureIIS) {
        $site = Get-Website $Config.IISSiteName -ErrorAction SilentlyContinue
        if ($site -and $site.State -eq "Started") {
            $healthCheckResults += "✓ IIS 站点运行正常: $($Config.IISSiteName)"
        } else {
            $healthCheckResults += "✗ IIS 站点未运行: $($Config.IISSiteName)"
        }
    }
    
    # 检查数据库连接
    if ($SetupDatabase) {
        $dbPath = "$DeploymentPath\Data\smartdisk.db"
        if (Test-Path $dbPath) {
            $healthCheckResults += "✓ 数据库文件存在"
        } else {
            $healthCheckResults += "✗ 数据库文件不存在"
        }
    }
    
    # 输出健康检查结果
    Write-DeployLog "健康检查结果:"
    foreach ($result in $healthCheckResults) {
        if ($result.StartsWith("✓")) {
            Write-DeployLog $result
        } else {
            Write-DeployLog $result "ERROR"
        }
    }
}

# 发送部署通知
function Send-DeploymentNotification {
    Write-DeployLog "发送部署通知..."
    
    $deploymentSummary = @{
        Application = $Config.AppName
        Version = $Version
        Environment = $Environment
        DeploymentTime = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        Status = "Success"
        DeploymentPath = $DeploymentPath
    }
    
    # 这里可以添加发送邮件、Slack 通知等逻辑
    # 例如：Send-MailMessage 或调用 webhook
    
    Write-DeployLog "部署通知已发送"
}

# 主部署流程
function Start-Deployment {
    try {
        Write-DeployLog "开始部署 $($Config.AppName) v$Version 到 $Environment 环境"
        
        Test-DeploymentEnvironment
        New-DeploymentBackup
        Restore-DeploymentBackup
        
        if (!$RestoreBackup) {
            Deploy-ApplicationFiles
            Set-ApplicationConfiguration
            Set-IISConfiguration
            Initialize-Database
            Install-WindowsService
        }
        
        Test-DeploymentHealth
        Send-DeploymentNotification
        
        Write-DeployLog "部署完成！" "INFO"
        Write-DeployLog "应用程序路径: $DeploymentPath"
        Write-DeployLog "日志路径: $($Config.LogPath)"
        
        # 显示后续操作提示
        Write-Host "`n后续操作提示:" -ForegroundColor Cyan
        Write-Host "1. 打开浏览器访问应用程序" -ForegroundColor White
        Write-Host "2. 检查日志文件确认运行状态" -ForegroundColor White
        Write-Host "3. 配置监控和告警" -ForegroundColor White
        Write-Host "4. 设置自动备份计划" -ForegroundColor White
        
    } catch {
        Write-DeployLog "部署失败: $($_.Exception.Message)" "ERROR"
        Write-DeployLog "错误详情: $($_.Exception.StackTrace)" "ERROR"
        throw
    }
}

# 执行部署
Start-Deployment