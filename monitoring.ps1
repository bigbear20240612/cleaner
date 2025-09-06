# ============================================================================
# 智能磁盘管家监控脚本
# 用于监控应用程序性能、健康状态和资源使用情况
# ============================================================================

param(
    [Parameter(Mandatory=$false)]
    [string]$Mode = "Monitor", # Monitor, Report, Alert, Cleanup
    
    [Parameter(Mandatory=$false)]
    [string]$ConfigPath = ".\monitoring-config.json",
    
    [Parameter(Mandatory=$false)]
    [int]$IntervalSeconds = 60,
    
    [Parameter(Mandatory=$false)]
    [string]$ReportPath = ".\Reports",
    
    [Parameter(Mandatory=$false)]
    [switch]$SendAlerts,
    
    [Parameter(Mandatory=$false)]
    [switch]$Continuous
)

$ErrorActionPreference = "Continue"
$ProgressPreference = "SilentlyContinue"

# 全局配置
$Global:MonitoringConfig = @{
    ApplicationName = "SmartDiskManager"
    ServiceName = "SmartDiskManagerService"
    ProcessName = "SmartDiskManager"
    LogPath = "$env:LOCALAPPDATA\SmartDiskManager\Logs"
    DataPath = "$env:LOCALAPPDATA\SmartDiskManager\Data"
    
    # 性能阈值
    Thresholds = @{
        CpuPercent = 80
        MemoryMB = 500
        DiskSpaceGB = 5
        ResponseTimeMs = 5000
        ErrorRate = 5
    }
    
    # 监控指标
    Metrics = @{
        System = @("CPU", "Memory", "Disk", "Network")
        Application = @("ProcessStatus", "MemoryUsage", "ThreadCount", "HandleCount")
        Performance = @("ResponseTime", "RequestCount", "ErrorCount")
        Custom = @("CleanupJobs", "UserSessions", "DatabaseSize")
    }
}

# 日志函数
function Write-MonitorLog {
    param(
        [string]$Message,
        [string]$Level = "INFO",
        [string]$Component = "Monitor"
    )
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logMessage = "[$timestamp] [$Level] [$Component] $Message"
    
    # 控制台输出
    $color = switch ($Level) {
        "ERROR" { "Red" }
        "WARN"  { "Yellow" }
        "SUCCESS" { "Green" }
        "INFO"  { "Cyan" }
        default { "White" }
    }
    Write-Host $logMessage -ForegroundColor $color
    
    # 写入监控日志文件
    $logFile = ".\Monitoring\monitor-$(Get-Date -Format 'yyyyMMdd').log"
    if (!(Test-Path (Split-Path $logFile))) {
        New-Item -ItemType Directory -Force -Path (Split-Path $logFile) | Out-Null
    }
    $logMessage | Add-Content -Path $logFile -Encoding UTF8
}

# 加载配置
function Get-MonitoringConfiguration {
    if (Test-Path $ConfigPath) {
        try {
            $config = Get-Content $ConfigPath -Raw | ConvertFrom-Json
            
            # 合并配置
            foreach ($key in $config.PSObject.Properties.Name) {
                if ($Global:MonitoringConfig.ContainsKey($key)) {
                    $Global:MonitoringConfig[$key] = $config.$key
                }
            }
            
            Write-MonitorLog "已加载监控配置: $ConfigPath"
        } catch {
            Write-MonitorLog "配置文件加载失败，使用默认配置: $($_.Exception.Message)" "WARN"
        }
    } else {
        # 创建默认配置文件
        $Global:MonitoringConfig | ConvertTo-Json -Depth 5 | Out-File $ConfigPath -Encoding UTF8
        Write-MonitorLog "已创建默认配置文件: $ConfigPath"
    }
}

# 获取系统性能指标
function Get-SystemMetrics {
    $metrics = @{}
    
    try {
        # CPU 使用率
        $cpu = Get-WmiObject -Class Win32_Processor | 
               Measure-Object -Property LoadPercentage -Average |
               Select-Object -ExpandProperty Average
        $metrics.CpuUsage = [math]::Round($cpu, 2)
        
        # 内存使用情况
        $totalMemory = (Get-WmiObject -Class Win32_ComputerSystem).TotalPhysicalMemory / 1GB
        $availableMemory = (Get-WmiObject -Class Win32_OperatingSystem).FreePhysicalMemory / 1MB
        $usedMemory = $totalMemory - ($availableMemory / 1024)
        $memoryPercent = ($usedMemory / $totalMemory) * 100
        
        $metrics.MemoryTotal = [math]::Round($totalMemory, 2)
        $metrics.MemoryUsed = [math]::Round($usedMemory, 2)
        $metrics.MemoryPercent = [math]::Round($memoryPercent, 2)
        
        # 磁盘空间
        $disk = Get-WmiObject -Class Win32_LogicalDisk -Filter "DriveType=3" | Where-Object { $_.DeviceID -eq "C:" }
        if ($disk) {
            $diskFreeGB = $disk.FreeSpace / 1GB
            $diskTotalGB = $disk.Size / 1GB
            $diskUsedPercent = (($diskTotalGB - $diskFreeGB) / $diskTotalGB) * 100
            
            $metrics.DiskFreeGB = [math]::Round($diskFreeGB, 2)
            $metrics.DiskTotalGB = [math]::Round($diskTotalGB, 2)
            $metrics.DiskUsedPercent = [math]::Round($diskUsedPercent, 2)
        }
        
        # 网络统计
        $networkAdapter = Get-WmiObject -Class Win32_PerfRawData_Tcpip_NetworkInterface | 
                         Where-Object { $_.Name -notlike "*Loopback*" -and $_.Name -notlike "*isatap*" } |
                         Select-Object -First 1
        
        if ($networkAdapter) {
            $metrics.NetworkBytesReceived = [math]::Round($networkAdapter.BytesReceivedPerSec / 1MB, 2)
            $metrics.NetworkBytesSent = [math]::Round($networkAdapter.BytesSentPerSec / 1MB, 2)
        }
        
        Write-MonitorLog "系统指标收集完成" "SUCCESS"
    } catch {
        Write-MonitorLog "系统指标收集失败: $($_.Exception.Message)" "ERROR"
    }
    
    return $metrics
}

# 获取应用程序指标
function Get-ApplicationMetrics {
    $metrics = @{}
    
    try {
        # 查找应用程序进程
        $processes = Get-Process -Name $Global:MonitoringConfig.ProcessName -ErrorAction SilentlyContinue
        
        if ($processes) {
            $totalCpu = 0
            $totalMemory = 0
            $totalThreads = 0
            $totalHandles = 0
            
            foreach ($process in $processes) {
                $totalCpu += $process.CPU
                $totalMemory += $process.WorkingSet64
                $totalThreads += $process.Threads.Count
                $totalHandles += $process.HandleCount
            }
            
            $metrics.ProcessCount = $processes.Count
            $metrics.CpuTime = [math]::Round($totalCpu, 2)
            $metrics.MemoryUsageMB = [math]::Round($totalMemory / 1MB, 2)
            $metrics.ThreadCount = $totalThreads
            $metrics.HandleCount = $totalHandles
            
            # 获取启动时间
            $oldestProcess = $processes | Sort-Object StartTime | Select-Object -First 1
            $uptime = (Get-Date) - $oldestProcess.StartTime
            $metrics.UptimeHours = [math]::Round($uptime.TotalHours, 2)
            
        } else {
            $metrics.ProcessCount = 0
            $metrics.Status = "NotRunning"
        }
        
        # 检查 Windows 服务状态
        $service = Get-Service -Name $Global:MonitoringConfig.ServiceName -ErrorAction SilentlyContinue
        if ($service) {
            $metrics.ServiceStatus = $service.Status.ToString()
        }
        
        Write-MonitorLog "应用程序指标收集完成" "SUCCESS"
    } catch {
        Write-MonitorLog "应用程序指标收集失败: $($_.Exception.Message)" "ERROR"
    }
    
    return $metrics
}

# 获取自定义业务指标
function Get-CustomMetrics {
    $metrics = @{}
    
    try {
        # 数据库大小
        $dbPath = "$($Global:MonitoringConfig.DataPath)\smartdisk.db"
        if (Test-Path $dbPath) {
            $dbSize = (Get-Item $dbPath).Length / 1MB
            $metrics.DatabaseSizeMB = [math]::Round($dbSize, 2)
        }
        
        # 日志文件大小和数量
        $logPath = $Global:MonitoringConfig.LogPath
        if (Test-Path $logPath) {
            $logFiles = Get-ChildItem $logPath -Filter "*.txt" -ErrorAction SilentlyContinue
            $totalLogSize = ($logFiles | Measure-Object -Property Length -Sum).Sum
            
            $metrics.LogFileCount = $logFiles.Count
            $metrics.LogSizeMB = [math]::Round($totalLogSize / 1MB, 2)
            
            # 分析最新日志中的错误
            $latestLog = $logFiles | Sort-Object CreationTime -Descending | Select-Object -First 1
            if ($latestLog) {
                $errorCount = (Select-String -Path $latestLog.FullName -Pattern "\[ERROR\]" | Measure-Object).Count
                $warningCount = (Select-String -Path $latestLog.FullName -Pattern "\[WARN\]" | Measure-Object).Count
                
                $metrics.RecentErrors = $errorCount
                $metrics.RecentWarnings = $warningCount
            }
        }
        
        # 临时文件统计
        $tempPath = $env:TEMP
        $tempFiles = Get-ChildItem $tempPath -Filter "*smartdisk*" -ErrorAction SilentlyContinue
        if ($tempFiles) {
            $tempSize = ($tempFiles | Measure-Object -Property Length -Sum).Sum
            $metrics.TempFileCount = $tempFiles.Count
            $metrics.TempSizeMB = [math]::Round($tempSize / 1MB, 2)
        }
        
        Write-MonitorLog "自定义指标收集完成" "SUCCESS"
    } catch {
        Write-MonitorLog "自定义指标收集失败: $($_.Exception.Message)" "ERROR"
    }
    
    return $metrics
}

# 检查健康状态
function Test-ApplicationHealth {
    $healthStatus = @{
        Overall = "Healthy"
        Issues = @()
        Recommendations = @()
    }
    
    # 获取所有指标
    $systemMetrics = Get-SystemMetrics
    $appMetrics = Get-ApplicationMetrics
    $customMetrics = Get-CustomMetrics
    
    # 检查系统资源
    if ($systemMetrics.CpuUsage -gt $Global:MonitoringConfig.Thresholds.CpuPercent) {
        $healthStatus.Issues += "CPU 使用率过高: $($systemMetrics.CpuUsage)%"
        $healthStatus.Overall = "Warning"
    }
    
    if ($systemMetrics.MemoryPercent -gt 90) {
        $healthStatus.Issues += "内存使用率过高: $($systemMetrics.MemoryPercent)%"
        $healthStatus.Overall = "Critical"
    }
    
    if ($systemMetrics.DiskFreeGB -lt $Global:MonitoringConfig.Thresholds.DiskSpaceGB) {
        $healthStatus.Issues += "磁盘空间不足: $($systemMetrics.DiskFreeGB)GB"
        $healthStatus.Overall = "Critical"
    }
    
    # 检查应用程序状态
    if ($appMetrics.ProcessCount -eq 0) {
        $healthStatus.Issues += "应用程序未运行"
        $healthStatus.Overall = "Critical"
    }
    
    if ($appMetrics.MemoryUsageMB -gt $Global:MonitoringConfig.Thresholds.MemoryMB) {
        $healthStatus.Issues += "应用程序内存使用过高: $($appMetrics.MemoryUsageMB)MB"
        $healthStatus.Overall = "Warning"
    }
    
    if ($appMetrics.ServiceStatus -eq "Stopped") {
        $healthStatus.Issues += "Windows 服务已停止"
        $healthStatus.Overall = "Critical"
    }
    
    # 检查自定义指标
    if ($customMetrics.RecentErrors -gt $Global:MonitoringConfig.Thresholds.ErrorRate) {
        $healthStatus.Issues += "最近错误数量过多: $($customMetrics.RecentErrors)"
        $healthStatus.Overall = "Warning"
    }
    
    # 生成建议
    if ($healthStatus.Issues.Count -eq 0) {
        $healthStatus.Recommendations += "系统运行正常，继续保持监控"
    } else {
        if ($systemMetrics.CpuUsage -gt 70) {
            $healthStatus.Recommendations += "考虑优化应用程序性能或升级硬件"
        }
        if ($systemMetrics.DiskFreeGB -lt 10) {
            $healthStatus.Recommendations += "清理磁盘空间或增加存储容量"
        }
        if ($customMetrics.LogSizeMB -gt 100) {
            $healthStatus.Recommendations += "清理或归档旧日志文件"
        }
    }
    
    return $healthStatus
}

# 发送告警
function Send-Alert {
    param(
        [string]$Title,
        [string]$Message,
        [string]$Severity = "Warning"
    )
    
    if (!$SendAlerts) { return }
    
    Write-MonitorLog "发送告警: $Title - $Message" "WARN"
    
    # 这里可以添加各种告警方式
    try {
        # 1. 系统事件日志
        Write-EventLog -LogName "Application" -Source "SmartDiskManager" -EventID 1001 -EntryType Warning -Message "$Title`n$Message" -ErrorAction SilentlyContinue
        
        # 2. 邮件告警（需要配置SMTP）
        # Send-MailMessage -To "admin@example.com" -Subject $Title -Body $Message -SmtpServer "smtp.example.com"
        
        # 3. Slack/Teams 通知
        # Invoke-WebRequest -Uri "https://hooks.slack.com/services/YOUR/SLACK/WEBHOOK" -Method POST -Body @{text=$Message} | ConvertTo-Json
        
        # 4. Windows 通知
        if (Get-Command New-BurntToastNotification -ErrorAction SilentlyContinue) {
            New-BurntToastNotification -Text $Title, $Message
        }
        
        Write-MonitorLog "告警发送完成" "SUCCESS"
    } catch {
        Write-MonitorLog "告警发送失败: $($_.Exception.Message)" "ERROR"
    }
}

# 生成监控报告
function New-MonitoringReport {
    param([string]$OutputPath = $ReportPath)
    
    Write-MonitorLog "生成监控报告..."
    
    if (!(Test-Path $OutputPath)) {
        New-Item -ItemType Directory -Force -Path $OutputPath | Out-Null
    }
    
    # 收集所有指标
    $systemMetrics = Get-SystemMetrics
    $appMetrics = Get-ApplicationMetrics
    $customMetrics = Get-CustomMetrics
    $healthStatus = Test-ApplicationHealth
    
    # 生成报告数据
    $reportData = @{
        Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        Application = $Global:MonitoringConfig.ApplicationName
        System = $systemMetrics
        Application = $appMetrics
        Custom = $customMetrics
        Health = $healthStatus
    }
    
    # 保存 JSON 格式报告
    $jsonReportPath = "$OutputPath\monitoring-report-$(Get-Date -Format 'yyyyMMdd-HHmmss').json"
    $reportData | ConvertTo-Json -Depth 5 | Out-File $jsonReportPath -Encoding UTF8
    
    # 生成 HTML 报告
    $htmlContent = @"
<!DOCTYPE html>
<html>
<head>
    <title>智能磁盘管家监控报告</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; background-color: #f5f5f5; }
        .container { max-width: 1200px; margin: 0 auto; background-color: white; padding: 20px; border-radius: 8px; box-shadow: 0 2px 4px rgba(0,0,0,0.1); }
        .header { text-align: center; color: #333; border-bottom: 2px solid #007acc; padding-bottom: 20px; }
        .metrics { display: grid; grid-template-columns: repeat(auto-fit, minmax(300px, 1fr)); gap: 20px; margin: 20px 0; }
        .metric-card { background: #f9f9f9; padding: 15px; border-radius: 5px; border-left: 4px solid #007acc; }
        .metric-title { font-weight: bold; color: #333; margin-bottom: 10px; }
        .metric-value { font-size: 24px; color: #007acc; font-weight: bold; }
        .health-ok { color: #28a745; }
        .health-warning { color: #ffc107; }
        .health-critical { color: #dc3545; }
        .issues { background: #fff3cd; border: 1px solid #ffeaa7; padding: 15px; border-radius: 5px; margin: 10px 0; }
        .recommendations { background: #d1ecf1; border: 1px solid #bee5eb; padding: 15px; border-radius: 5px; margin: 10px 0; }
    </style>
</head>
<body>
    <div class="container">
        <div class="header">
            <h1>智能磁盘管家监控报告</h1>
            <p>生成时间: $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")</p>
        </div>
        
        <div class="metrics">
            <div class="metric-card">
                <div class="metric-title">系统 CPU 使用率</div>
                <div class="metric-value">$($systemMetrics.CpuUsage)%</div>
            </div>
            
            <div class="metric-card">
                <div class="metric-title">内存使用率</div>
                <div class="metric-value">$($systemMetrics.MemoryPercent)%</div>
            </div>
            
            <div class="metric-card">
                <div class="metric-title">磁盘剩余空间</div>
                <div class="metric-value">$($systemMetrics.DiskFreeGB) GB</div>
            </div>
            
            <div class="metric-card">
                <div class="metric-title">应用程序内存</div>
                <div class="metric-value">$($appMetrics.MemoryUsageMB) MB</div>
            </div>
            
            <div class="metric-card">
                <div class="metric-title">运行时间</div>
                <div class="metric-value">$($appMetrics.UptimeHours) 小时</div>
            </div>
            
            <div class="metric-card">
                <div class="metric-title">健康状态</div>
                <div class="metric-value health-$($healthStatus.Overall.ToLower())">$($healthStatus.Overall)</div>
            </div>
        </div>
        
        $(if ($healthStatus.Issues.Count -gt 0) {
            "<div class='issues'><h3>发现的问题:</h3><ul>"
            foreach ($issue in $healthStatus.Issues) {
                "<li>$issue</li>"
            }
            "</ul></div>"
        })
        
        $(if ($healthStatus.Recommendations.Count -gt 0) {
            "<div class='recommendations'><h3>建议:</h3><ul>"
            foreach ($rec in $healthStatus.Recommendations) {
                "<li>$rec</li>"
            }
            "</ul></div>"
        })
    </div>
</body>
</html>
"@
    
    $htmlReportPath = "$OutputPath\monitoring-report-$(Get-Date -Format 'yyyyMMdd-HHmmss').html"
    $htmlContent | Out-File $htmlReportPath -Encoding UTF8
    
    Write-MonitorLog "监控报告已生成:"
    Write-MonitorLog "  JSON: $jsonReportPath"
    Write-MonitorLog "  HTML: $htmlReportPath"
    
    return $htmlReportPath
}

# 清理旧数据
function Clear-MonitoringData {
    Write-MonitorLog "清理监控数据..."
    
    $daysToKeep = 30
    $cutoffDate = (Get-Date).AddDays(-$daysToKeep)
    
    # 清理旧的监控日志
    $monitorLogPath = ".\Monitoring"
    if (Test-Path $monitorLogPath) {
        Get-ChildItem $monitorLogPath -Filter "monitor-*.log" |
        Where-Object { $_.CreationTime -lt $cutoffDate } |
        ForEach-Object {
            Remove-Item $_.FullName -Force
            Write-MonitorLog "已删除旧监控日志: $($_.Name)"
        }
    }
    
    # 清理旧的报告
    if (Test-Path $ReportPath) {
        Get-ChildItem $ReportPath -Filter "monitoring-report-*" |
        Where-Object { $_.CreationTime -lt $cutoffDate } |
        ForEach-Object {
            Remove-Item $_.FullName -Force
            Write-MonitorLog "已删除旧报告: $($_.Name)"
        }
    }
    
    Write-MonitorLog "数据清理完成"
}

# 主监控循环
function Start-MonitoringLoop {
    Write-MonitorLog "启动持续监控模式，间隔: $IntervalSeconds 秒"
    
    while ($true) {
        try {
            # 执行健康检查
            $healthStatus = Test-ApplicationHealth
            
            # 记录当前状态
            Write-MonitorLog "健康状态: $($healthStatus.Overall)" $(if ($healthStatus.Overall -eq "Healthy") { "SUCCESS" } else { "WARN" })
            
            # 发送告警
            if ($healthStatus.Issues.Count -gt 0) {
                $issueList = $healthStatus.Issues -join "; "
                Send-Alert -Title "SmartDiskManager 健康检查告警" -Message $issueList -Severity $healthStatus.Overall
            }
            
            # 生成报告（每小时一次）
            $currentMinute = (Get-Date).Minute
            if ($currentMinute -eq 0) {
                New-MonitoringReport | Out-Null
            }
            
            # 清理数据（每天一次）
            $currentHour = (Get-Date).Hour
            if ($currentHour -eq 2 -and $currentMinute -eq 0) {
                Clear-MonitoringData
            }
            
        } catch {
            Write-MonitorLog "监控循环出错: $($_.Exception.Message)" "ERROR"
        }
        
        if (!$Continuous) { break }
        
        Start-Sleep -Seconds $IntervalSeconds
    }
}

# 主程序入口
function Main {
    Write-MonitorLog "启动智能磁盘管家监控系统"
    Write-MonitorLog "模式: $Mode, 间隔: $IntervalSeconds 秒"
    
    Get-MonitoringConfiguration
    
    switch ($Mode.ToLower()) {
        "monitor" {
            if ($Continuous) {
                Start-MonitoringLoop
            } else {
                $healthStatus = Test-ApplicationHealth
                Write-Host "`n=== 监控结果 ===" -ForegroundColor Cyan
                Write-Host "整体状态: $($healthStatus.Overall)" -ForegroundColor $(if ($healthStatus.Overall -eq "Healthy") { "Green" } else { "Yellow" })
                
                if ($healthStatus.Issues.Count -gt 0) {
                    Write-Host "`n问题列表:" -ForegroundColor Red
                    $healthStatus.Issues | ForEach-Object { Write-Host "  • $_" -ForegroundColor Red }
                }
                
                if ($healthStatus.Recommendations.Count -gt 0) {
                    Write-Host "`n建议:" -ForegroundColor Yellow
                    $healthStatus.Recommendations | ForEach-Object { Write-Host "  • $_" -ForegroundColor Yellow }
                }
            }
        }
        "report" {
            $reportPath = New-MonitoringReport
            Write-Host "报告已生成: $reportPath" -ForegroundColor Green
            
            # 尝试打开报告
            try {
                Start-Process $reportPath
            } catch {
                Write-MonitorLog "无法自动打开报告文件" "WARN"
            }
        }
        "alert" {
            $healthStatus = Test-ApplicationHealth
            if ($healthStatus.Issues.Count -gt 0) {
                $issueList = $healthStatus.Issues -join "`n"
                Send-Alert -Title "智能磁盘管家状态告警" -Message $issueList -Severity $healthStatus.Overall
            } else {
                Write-Host "系统运行正常，无需告警" -ForegroundColor Green
            }
        }
        "cleanup" {
            Clear-MonitoringData
        }
        default {
            Write-Host "未知模式: $Mode" -ForegroundColor Red
            Write-Host "可用模式: Monitor, Report, Alert, Cleanup" -ForegroundColor Yellow
        }
    }
    
    Write-MonitorLog "监控任务完成"
}

# 执行主程序
Main