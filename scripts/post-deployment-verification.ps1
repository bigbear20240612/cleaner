# ============================================================================
# 智能磁盘管家部署后验证脚本
# 验证部署是否成功，应用程序是否正常运行
# ============================================================================

param(
    [Parameter(Mandatory=$false)]
    [string]$DeploymentPath = "C:\Deploy\SmartDiskManager",
    
    [Parameter(Mandatory=$false)]
    [string]$ServiceName = "SmartDiskManagerService",
    
    [Parameter(Mandatory=$false)]
    [string]$IISSiteName = "SmartDiskManagerAPI",
    
    [Parameter(Mandatory=$false)]
    [string]$DatabasePath = "",
    
    [Parameter(Mandatory=$false)]
    [string]$ReportPath = ".\VerificationReports",
    
    [Parameter(Mandatory=$false)]
    [switch]$CheckService,
    
    [Parameter(Mandatory=$false)]
    [switch]$CheckIIS,
    
    [Parameter(Mandatory=$false)]
    [switch]$CheckDatabase,
    
    [Parameter(Mandatory=$false)]
    [switch]$GenerateReport,
    
    [Parameter(Mandatory=$false)]
    [switch]$SendNotifications
)

$ErrorActionPreference = "Continue"

# 验证配置
$VerificationConfig = @{
    RequiredFiles = @(
        "SmartDiskManager.exe",
        "appsettings.json", 
        "SmartDiskManager.dll"
    )
    RequiredFolders = @(
        "Logs",
        "Config",
        "Data"
    )
    MaxStartupTime = 10000    # 最大启动时间(毫秒)
    MaxResponseTime = 5000    # 最大API响应时间(毫秒)
    RequiredPorts = @(8080, 8081)
    HealthCheckEndpoints = @(
        "/health",
        "/api/system/status"
    )
}

# 日志函数
function Write-VerificationLog {
    param([string]$Message, [string]$Level = "INFO")
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logMessage = "[$timestamp] [$Level] $Message"
    
    switch ($Level) {
        "ERROR"   { Write-Host $logMessage -ForegroundColor Red }
        "WARN"    { Write-Host $logMessage -ForegroundColor Yellow }
        "SUCCESS" { Write-Host $logMessage -ForegroundColor Green }
        "INFO"    { Write-Host $logMessage -ForegroundColor Cyan }
        default   { Write-Host $logMessage }
    }
    
    # 写入日志文件
    $logFile = "$ReportPath\verification-$(Get-Date -Format 'yyyyMMdd').log"
    if (!(Test-Path (Split-Path $logFile))) {
        New-Item -ItemType Directory -Force -Path (Split-Path $logFile) | Out-Null
    }
    $logMessage | Add-Content -Path $logFile -Encoding UTF8
}

# 检查文件完整性
function Test-FileIntegrity {
    Write-VerificationLog "检查文件完整性..."
    
    $results = @{
        MissingFiles = @()
        MissingFolders = @()
        Success = $true
    }
    
    # 检查必需文件
    foreach ($file in $VerificationConfig.RequiredFiles) {
        $filePath = Join-Path $DeploymentPath $file
        if (Test-Path $filePath) {
            $fileSize = (Get-Item $filePath).Length
            Write-VerificationLog "✅ 文件存在: $file ($fileSize bytes)" "SUCCESS"
        } else {
            Write-VerificationLog "❌ 文件缺失: $file" "ERROR"
            $results.MissingFiles += $file
            $results.Success = $false
        }
    }
    
    # 检查必需文件夹
    foreach ($folder in $VerificationConfig.RequiredFolders) {
        $folderPath = Join-Path $DeploymentPath $folder
        if (Test-Path $folderPath) {
            Write-VerificationLog "✅ 文件夹存在: $folder" "SUCCESS"
        } else {
            Write-VerificationLog "❌ 文件夹缺失: $folder" "ERROR"
            $results.MissingFolders += $folder
            $results.Success = $false
        }
    }
    
    return $results
}

# 检查配置文件
function Test-ConfigurationFiles {
    Write-VerificationLog "检查配置文件..."
    
    $configFile = Join-Path $DeploymentPath "appsettings.json"
    $results = @{ Success = $true; Issues = @() }
    
    if (Test-Path $configFile) {
        try {
            $config = Get-Content $configFile -Raw | ConvertFrom-Json
            
            # 验证关键配置项
            $requiredSections = @("AppSettings", "Database", "Logging")
            foreach ($section in $requiredSections) {
                if ($config.PSObject.Properties.Name -contains $section) {
                    Write-VerificationLog "✅ 配置节存在: $section" "SUCCESS"
                } else {
                    Write-VerificationLog "❌ 配置节缺失: $section" "ERROR"
                    $results.Issues += "缺失配置节: $section"
                    $results.Success = $false
                }
            }
            
            # 验证数据库连接字符串
            if ($config.Database -and $config.Database.ConnectionString) {
                Write-VerificationLog "✅ 数据库连接字符串已配置" "SUCCESS"
            } else {
                Write-VerificationLog "⚠️ 数据库连接字符串未配置" "WARN"
                $results.Issues += "数据库连接字符串未配置"
            }
            
        } catch {
            Write-VerificationLog "❌ 配置文件格式错误: $($_.Exception.Message)" "ERROR"
            $results.Success = $false
            $results.Issues += "配置文件格式错误"
        }
    } else {
        Write-VerificationLog "❌ 配置文件不存在" "ERROR"
        $results.Success = $false
        $results.Issues += "配置文件不存在"
    }
    
    return $results
}

# 检查应用程序启动
function Test-ApplicationStartup {
    Write-VerificationLog "测试应用程序启动..."
    
    $appPath = Join-Path $DeploymentPath "SmartDiskManager.exe"
    
    if (!(Test-Path $appPath)) {
        Write-VerificationLog "❌ 应用程序文件不存在: $appPath" "ERROR"
        return @{ Success = $false }
    }
    
    try {
        $startTime = Get-Date
        $process = Start-Process -FilePath $appPath -PassThru -WindowStyle Hidden
        
        # 等待应用程序启动
        $timeout = $VerificationConfig.MaxStartupTime
        $elapsed = 0
        
        while (!$process.Responding -and $elapsed -lt $timeout) {
            Start-Sleep -Milliseconds 100
            $elapsed += 100
            $process.Refresh()
        }
        
        $startupTime = ((Get-Date) - $startTime).TotalMilliseconds
        
        if ($process.Responding) {
            Write-VerificationLog "✅ 应用程序启动成功，用时: $([math]::Round($startupTime, 2)) ms" "SUCCESS"
            
            # 检查内存使用
            $memoryUsage = [math]::Round($process.WorkingSet64 / 1MB, 2)
            Write-VerificationLog "内存使用: $memoryUsage MB" "INFO"
            
            # 检查进程健康状态
            if ($process.HasExited) {
                Write-VerificationLog "❌ 应用程序已退出" "ERROR"
                return @{ Success = $false }
            } else {
                Write-VerificationLog "✅ 应用程序运行正常" "SUCCESS"
                
                # 关闭应用程序
                $process.CloseMainWindow()
                if (!$process.WaitForExit(5000)) {
                    $process.Kill()
                }
                
                return @{ 
                    Success = $true
                    StartupTime = $startupTime
                    MemoryUsage = $memoryUsage
                }
            }
        } else {
            Write-VerificationLog "❌ 应用程序启动超时" "ERROR"
            $process.Kill()
            return @{ Success = $false }
        }
        
    } catch {
        Write-VerificationLog "❌ 应用程序启动失败: $($_.Exception.Message)" "ERROR"
        return @{ Success = $false }
    }
}

# 检查Windows服务
function Test-WindowsService {
    if (!$CheckService) { return @{ Success = $true; Skipped = $true } }
    
    Write-VerificationLog "检查Windows服务..."
    
    try {
        $service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
        
        if ($service) {
            Write-VerificationLog "✅ 服务存在: $ServiceName" "SUCCESS"
            
            if ($service.Status -eq "Running") {
                Write-VerificationLog "✅ 服务运行正常" "SUCCESS"
                
                # 检查服务启动类型
                $serviceConfig = Get-WmiObject -Class Win32_Service -Filter "Name='$ServiceName'"
                if ($serviceConfig.StartMode -eq "Auto") {
                    Write-VerificationLog "✅ 服务启动类型: 自动" "SUCCESS"
                } else {
                    Write-VerificationLog "⚠️ 服务启动类型: $($serviceConfig.StartMode)" "WARN"
                }
                
                return @{ Success = $true; Status = $service.Status }
            } else {
                Write-VerificationLog "❌ 服务状态异常: $($service.Status)" "ERROR"
                
                # 尝试启动服务
                try {
                    Start-Service -Name $ServiceName
                    Write-VerificationLog "✅ 服务启动成功" "SUCCESS"
                    return @{ Success = $true; Status = "Started" }
                } catch {
                    Write-VerificationLog "❌ 服务启动失败: $($_.Exception.Message)" "ERROR"
                    return @{ Success = $false; Status = $service.Status }
                }
            }
        } else {
            Write-VerificationLog "❌ 服务不存在: $ServiceName" "ERROR"
            return @{ Success = $false; Status = "NotFound" }
        }
        
    } catch {
        Write-VerificationLog "❌ 服务检查失败: $($_.Exception.Message)" "ERROR"
        return @{ Success = $false }
    }
}

# 检查IIS站点
function Test-IISSite {
    if (!$CheckIIS) { return @{ Success = $true; Skipped = $true } }
    
    Write-VerificationLog "检查IIS站点..."
    
    try {
        Import-Module WebAdministration -ErrorAction SilentlyContinue
        
        $site = Get-Website -Name $IISSiteName -ErrorAction SilentlyContinue
        
        if ($site) {
            Write-VerificationLog "✅ IIS站点存在: $IISSiteName" "SUCCESS"
            
            if ($site.State -eq "Started") {
                Write-VerificationLog "✅ IIS站点运行正常" "SUCCESS"
                
                # 检查端口绑定
                $bindings = $site.Bindings.Collection
                foreach ($binding in $bindings) {
                    Write-VerificationLog "站点绑定: $($binding.protocol)://$($binding.bindingInformation)" "INFO"
                }
                
                # 检查应用程序池
                $appPool = Get-IISAppPool -Name $site.ApplicationPool
                if ($appPool -and $appPool.State -eq "Started") {
                    Write-VerificationLog "✅ 应用程序池运行正常: $($site.ApplicationPool)" "SUCCESS"
                } else {
                    Write-VerificationLog "❌ 应用程序池状态异常: $($appPool.State)" "ERROR"
                }
                
                return @{ Success = $true; Status = $site.State }
            } else {
                Write-VerificationLog "❌ IIS站点状态异常: $($site.State)" "ERROR"
                
                # 尝试启动站点
                try {
                    Start-Website -Name $IISSiteName
                    Write-VerificationLog "✅ IIS站点启动成功" "SUCCESS"
                    return @{ Success = $true; Status = "Started" }
                } catch {
                    Write-VerificationLog "❌ IIS站点启动失败: $($_.Exception.Message)" "ERROR"
                    return @{ Success = $false; Status = $site.State }
                }
            }
        } else {
            Write-VerificationLog "❌ IIS站点不存在: $IISSiteName" "ERROR"
            return @{ Success = $false; Status = "NotFound" }
        }
        
    } catch {
        Write-VerificationLog "❌ IIS站点检查失败: $($_.Exception.Message)" "ERROR"
        return @{ Success = $false }
    }
}

# 检查数据库连接
function Test-DatabaseConnection {
    if (!$CheckDatabase) { return @{ Success = $true; Skipped = $true } }
    
    Write-VerificationLog "检查数据库连接..."
    
    try {
        # 确定数据库路径
        $dbPath = if ($DatabasePath) { 
            $DatabasePath 
        } else { 
            "$DeploymentPath\Data\smartdisk.db" 
        }
        
        if (Test-Path $dbPath) {
            Write-VerificationLog "✅ 数据库文件存在: $dbPath" "SUCCESS"
            
            # 检查文件大小和权限
            $dbFile = Get-Item $dbPath
            Write-VerificationLog "数据库文件大小: $($dbFile.Length) bytes" "INFO"
            Write-VerificationLog "最后修改时间: $($dbFile.LastWriteTime)" "INFO"
            
            # 简单的SQLite连接测试
            try {
                Add-Type -AssemblyName System.Data.SQLite -ErrorAction SilentlyContinue
                $connectionString = "Data Source=$dbPath;Version=3;"
                $connection = New-Object System.Data.SQLite.SQLiteConnection($connectionString)
                $connection.Open()
                
                # 执行简单查询
                $command = $connection.CreateCommand()
                $command.CommandText = "SELECT name FROM sqlite_master WHERE type='table';"
                $result = $command.ExecuteReader()
                
                $tableCount = 0
                while ($result.Read()) {
                    $tableCount++
                }
                
                $connection.Close()
                
                Write-VerificationLog "✅ 数据库连接成功，表数量: $tableCount" "SUCCESS"
                return @{ Success = $true; TableCount = $tableCount }
                
            } catch {
                Write-VerificationLog "❌ 数据库连接失败: $($_.Exception.Message)" "ERROR"
                return @{ Success = $false }
            }
        } else {
            Write-VerificationLog "❌ 数据库文件不存在: $dbPath" "ERROR"
            return @{ Success = $false }
        }
        
    } catch {
        Write-VerificationLog "❌ 数据库检查失败: $($_.Exception.Message)" "ERROR"
        return @{ Success = $false }
    }
}

# 检查网络端口
function Test-NetworkPorts {
    Write-VerificationLog "检查网络端口..."
    
    $results = @{ Success = $true; OpenPorts = @(); ClosedPorts = @() }
    
    foreach ($port in $VerificationConfig.RequiredPorts) {
        try {
            $connection = Test-NetConnection -ComputerName "localhost" -Port $port -WarningAction SilentlyContinue
            
            if ($connection.TcpTestSucceeded) {
                Write-VerificationLog "✅ 端口开放: $port" "SUCCESS"
                $results.OpenPorts += $port
            } else {
                Write-VerificationLog "❌ 端口未开放: $port" "ERROR"
                $results.ClosedPorts += $port
                $results.Success = $false
            }
        } catch {
            Write-VerificationLog "⚠️ 端口检查失败: $port - $($_.Exception.Message)" "WARN"
            $results.ClosedPorts += $port
        }
    }
    
    return $results
}

# 健康检查API测试
function Test-HealthCheckEndpoints {
    Write-VerificationLog "测试健康检查端点..."
    
    $results = @{ Success = $true; WorkingEndpoints = @(); FailedEndpoints = @() }
    
    foreach ($endpoint in $VerificationConfig.HealthCheckEndpoints) {
        $url = "http://localhost:8080$endpoint"
        
        try {
            $response = Invoke-WebRequest -Uri $url -TimeoutSec 10 -UseBasicParsing
            
            if ($response.StatusCode -eq 200) {
                Write-VerificationLog "✅ 端点响应正常: $endpoint" "SUCCESS"
                $results.WorkingEndpoints += $endpoint
            } else {
                Write-VerificationLog "⚠️ 端点响应异常: $endpoint (状态码: $($response.StatusCode))" "WARN"
                $results.FailedEndpoints += $endpoint
            }
        } catch {
            Write-VerificationLog "❌ 端点不可访问: $endpoint - $($_.Exception.Message)" "ERROR"
            $results.FailedEndpoints += $endpoint
            $results.Success = $false
        }
    }
    
    return $results
}

# 生成验证报告
function New-VerificationReport {
    param([hashtable]$Results)
    
    if (!$GenerateReport) { return }
    
    Write-VerificationLog "生成验证报告..."
    
    if (!(Test-Path $ReportPath)) {
        New-Item -ItemType Directory -Path $ReportPath -Force | Out-Null
    }
    
    $reportFile = "$ReportPath\post-deployment-verification-$(Get-Date -Format 'yyyyMMdd-HHmmss').json"
    
    $report = @{
        Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        DeploymentPath = $DeploymentPath
        VerificationResults = $Results
        SystemInfo = @{
            ComputerName = $env:COMPUTERNAME
            OS = (Get-CimInstance Win32_OperatingSystem).Caption
            PowerShellVersion = $PSVersionTable.PSVersion.ToString()
        }
        Configuration = $VerificationConfig
    }
    
    $report | ConvertTo-Json -Depth 10 | Out-File $reportFile -Encoding UTF8
    Write-VerificationLog "验证报告已生成: $reportFile"
    
    # 生成HTML报告
    $htmlContent = @"
<!DOCTYPE html>
<html>
<head>
    <title>智能磁盘管家部署验证报告</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; }
        .header { background: #f8f9fa; padding: 20px; border-radius: 5px; margin-bottom: 20px; }
        .test-result { margin: 15px 0; padding: 15px; border-radius: 5px; }
        .success { background: #d4edda; border-left: 4px solid #28a745; }
        .failure { background: #f8d7da; border-left: 4px solid #dc3545; }
        .warning { background: #fff3cd; border-left: 4px solid #ffc107; }
        .summary { background: #e9ecef; padding: 15px; border-radius: 5px; margin: 20px 0; }
    </style>
</head>
<body>
    <div class="header">
        <h1>智能磁盘管家部署验证报告</h1>
        <p>验证时间: $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")</p>
        <p>部署路径: $DeploymentPath</p>
    </div>
    
    <div class="summary">
        <h2>验证摘要</h2>
        <p>总验证项: $($Results.Keys.Count)</p>
        <p>通过项数: $(($Results.Values | Where-Object { $_.Success -eq $true }).Count)</p>
        <p>失败项数: $(($Results.Values | Where-Object { $_.Success -eq $false }).Count)</p>
    </div>
    
    $(foreach ($testName in $Results.Keys) {
        $test = $Results[$testName]
        $cssClass = if ($test.Success) { 'success' } else { 'failure' }
        $status = if ($test.Success) { '✅ 通过' } else { '❌ 失败' }
        
        "<div class='test-result $cssClass'>
            <h3>$testName</h3>
            <p>状态: $status</p>
        </div>"
    })
</body>
</html>
"@
    
    $htmlReportFile = "$ReportPath\post-deployment-verification-$(Get-Date -Format 'yyyyMMdd-HHmmss').html"
    $htmlContent | Out-File $htmlReportFile -Encoding UTF8
    Write-VerificationLog "HTML报告已生成: $htmlReportFile"
}

# 发送通知
function Send-VerificationNotification {
    param([hashtable]$Results, [bool]$OverallSuccess)
    
    if (!$SendNotifications) { return }
    
    Write-VerificationLog "发送验证通知..."
    
    $passedCount = ($Results.Values | Where-Object { $_.Success -eq $true }).Count
    $totalCount = $Results.Count
    
    $notification = @{
        Title = if ($OverallSuccess) { "✅ 部署验证成功" } else { "❌ 部署验证失败" }
        Message = "智能磁盘管家部署验证完成`n通过项: $passedCount/$totalCount`n验证时间: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
        Severity = if ($OverallSuccess) { "Success" } else { "Error" }
    }
    
    try {
        # 系统事件日志
        Write-EventLog -LogName "Application" -Source "SmartDiskManager" -EventID 2001 -EntryType Information -Message $notification.Message -ErrorAction SilentlyContinue
        
        # 这里可以添加其他通知方式，如邮件、Slack、Teams等
        Write-VerificationLog "验证通知已发送" "SUCCESS"
        
    } catch {
        Write-VerificationLog "通知发送失败: $($_.Exception.Message)" "ERROR"
    }
}

# 主验证函数
function Start-PostDeploymentVerification {
    Write-VerificationLog "=========================================="
    Write-VerificationLog "开始部署后验证"
    Write-VerificationLog "=========================================="
    
    $verificationResults = @{}
    
    try {
        # 1. 检查文件完整性
        $verificationResults.FileIntegrity = Test-FileIntegrity
        
        # 2. 检查配置文件
        $verificationResults.Configuration = Test-ConfigurationFiles
        
        # 3. 测试应用程序启动
        $verificationResults.ApplicationStartup = Test-ApplicationStartup
        
        # 4. 检查Windows服务
        $verificationResults.WindowsService = Test-WindowsService
        
        # 5. 检查IIS站点
        $verificationResults.IISSite = Test-IISSite
        
        # 6. 检查数据库连接
        $verificationResults.Database = Test-DatabaseConnection
        
        # 7. 检查网络端口
        $verificationResults.NetworkPorts = Test-NetworkPorts
        
        # 8. 健康检查端点测试
        $verificationResults.HealthCheck = Test-HealthCheckEndpoints
        
        # 生成报告
        New-VerificationReport -Results $verificationResults
        
        # 计算总体结果
        $successCount = 0
        $totalCount = 0
        
        foreach ($result in $verificationResults.Values) {
            if (-not $result.Skipped) {
                $totalCount++
                if ($result.Success) {
                    $successCount++
                }
            }
        }
        
        $overallSuccess = ($successCount -eq $totalCount)
        
        Write-VerificationLog "=========================================="
        Write-VerificationLog "部署后验证完成"
        Write-VerificationLog "通过验证: $successCount/$totalCount"
        Write-VerificationLog "=========================================="
        
        # 发送通知
        Send-VerificationNotification -Results $verificationResults -OverallSuccess $overallSuccess
        
        if ($overallSuccess) {
            Write-VerificationLog "🎉 部署验证全部通过！" "SUCCESS"
            return $true
        } else {
            Write-VerificationLog "⚠️ 部分验证项未通过，请检查部署" "WARN"
            return $false
        }
        
    } catch {
        Write-VerificationLog "验证过程中出现异常: $($_.Exception.Message)" "ERROR"
        return $false
    }
}

# 执行部署后验证
try {
    $verificationResult = Start-PostDeploymentVerification
    
    if ($verificationResult) {
        exit 0
    } else {
        exit 1
    }
    
} catch {
    Write-VerificationLog "验证脚本执行失败: $($_.Exception.Message)" "ERROR"
    exit 1
}