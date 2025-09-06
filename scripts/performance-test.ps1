# ============================================================================
# 智能磁盘管家性能测试脚本
# 用于自动化性能基准测试和回归检测
# ============================================================================

param(
    [Parameter(Mandatory=$true)]
    [string]$AppPath,
    
    [Parameter(Mandatory=$false)]
    [string]$TestDataPath = ".\TestData",
    
    [Parameter(Mandatory=$false)]
    [string]$ReportPath = ".\PerformanceReports",
    
    [Parameter(Mandatory=$false)]
    [int]$TimeoutMinutes = 10,
    
    [Parameter(Mandatory=$false)]
    [switch]$GenerateReport,
    
    [Parameter(Mandatory=$false)]
    [switch]$CompareBaseline
)

$ErrorActionPreference = "Stop"

# 性能基准值
$PerformanceBaselines = @{
    StartupTime = 3000      # 启动时间 (毫秒)
    MemoryUsage = 150       # 初始内存使用 (MB)
    ScanSpeed = 1000        # 扫描速度 (MB/秒)
    UIResponseTime = 100    # UI 响应时间 (毫秒)
}

# 日志函数
function Write-TestLog {
    param([string]$Message, [string]$Level = "INFO")
    
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    $logMessage = "[$timestamp] [$Level] $Message"
    
    switch ($Level) {
        "ERROR" { Write-Host $logMessage -ForegroundColor Red }
        "WARN"  { Write-Host $logMessage -ForegroundColor Yellow }
        "INFO"  { Write-Host $logMessage -ForegroundColor Green }
        default { Write-Host $logMessage }
    }
}

# 创建测试数据
function New-TestData {
    Write-TestLog "创建测试数据..."
    
    if (!(Test-Path $TestDataPath)) {
        New-Item -ItemType Directory -Path $TestDataPath -Force | Out-Null
    }
    
    # 创建不同大小的测试文件
    $testFiles = @{
        "small_files" = @{ Count = 1000; Size = 1KB }
        "medium_files" = @{ Count = 100; Size = 1MB }
        "large_files" = @{ Count = 10; Size = 100MB }
    }
    
    foreach ($category in $testFiles.Keys) {
        $categoryPath = "$TestDataPath\$category"
        if (!(Test-Path $categoryPath)) {
            New-Item -ItemType Directory -Path $categoryPath -Force | Out-Null
            
            $fileConfig = $testFiles[$category]
            for ($i = 1; $i -le $fileConfig.Count; $i++) {
                $fileName = "$categoryPath\test_file_$i.dat"
                $content = "X" * $fileConfig.Size
                Set-Content -Path $fileName -Value $content -NoNewline
            }
            Write-TestLog "创建 $($fileConfig.Count) 个 $category 文件"
        }
    }
    
    Write-TestLog "测试数据创建完成"
}

# 启动性能测试
function Test-StartupPerformance {
    Write-TestLog "开始启动性能测试..."
    
    $results = @()
    
    for ($i = 1; $i -le 5; $i++) {
        Write-TestLog "启动测试 #$i"
        
        $startTime = Get-Date
        
        # 启动应用程序
        $process = Start-Process -FilePath $AppPath -PassThru -WindowStyle Hidden
        
        # 等待进程完全启动
        do {
            Start-Sleep -Milliseconds 100
            $elapsed = (Get-Date) - $startTime
        } while (!$process.Responding -and $elapsed.TotalMilliseconds -lt 10000)
        
        $startupTime = $elapsed.TotalMilliseconds
        $results += $startupTime
        
        Write-TestLog "启动时间: $([math]::Round($startupTime, 2)) ms"
        
        # 测量内存使用
        $memoryUsage = [math]::Round($process.WorkingSet64 / 1MB, 2)
        Write-TestLog "内存使用: $memoryUsage MB"
        
        # 关闭应用程序
        $process.CloseMainWindow()
        if (!$process.WaitForExit(5000)) {
            $process.Kill()
        }
        
        Start-Sleep -Seconds 2
    }
    
    $avgStartupTime = ($results | Measure-Object -Average).Average
    Write-TestLog "平均启动时间: $([math]::Round($avgStartupTime, 2)) ms"
    
    # 性能基准检查
    if ($avgStartupTime -gt $PerformanceBaselines.StartupTime) {
        Write-TestLog "⚠️ 启动时间超过基准值 ($($PerformanceBaselines.StartupTime) ms)" "WARN"
        return $false
    } else {
        Write-TestLog "✅ 启动性能符合基准" "INFO"
        return $true
    }
}

# 内存使用测试
function Test-MemoryUsage {
    Write-TestLog "开始内存使用测试..."
    
    $process = Start-Process -FilePath $AppPath -PassThru -WindowStyle Hidden
    Start-Sleep -Seconds 3
    
    $initialMemory = [math]::Round($process.WorkingSet64 / 1MB, 2)
    Write-TestLog "初始内存使用: $initialMemory MB"
    
    # 模拟长时间运行
    $memoryReadings = @()
    for ($i = 1; $i -le 10; $i++) {
        Start-Sleep -Seconds 30
        $process.Refresh()
        $currentMemory = [math]::Round($process.WorkingSet64 / 1MB, 2)
        $memoryReadings += $currentMemory
        Write-TestLog "第 $i 次测量内存使用: $currentMemory MB"
    }
    
    $maxMemory = ($memoryReadings | Measure-Object -Maximum).Maximum
    $avgMemory = ($memoryReadings | Measure-Object -Average).Average
    
    Write-TestLog "最大内存使用: $maxMemory MB"
    Write-TestLog "平均内存使用: $([math]::Round($avgMemory, 2)) MB"
    
    # 关闭应用程序
    $process.CloseMainWindow()
    if (!$process.WaitForExit(5000)) {
        $process.Kill()
    }
    
    # 内存泄露检查
    $memoryGrowth = $maxMemory - $initialMemory
    if ($memoryGrowth -gt 50) {
        Write-TestLog "⚠️ 检测到可能的内存泄露，增长: $([math]::Round($memoryGrowth, 2)) MB" "WARN"
        return $false
    } else {
        Write-TestLog "✅ 内存使用正常" "INFO"
        return $true
    }
}

# 扫描性能测试
function Test-ScanPerformance {
    Write-TestLog "开始扫描性能测试..."
    
    # 确保测试数据存在
    New-TestData
    
    $totalSize = (Get-ChildItem $TestDataPath -Recurse -File | Measure-Object -Property Length -Sum).Sum / 1MB
    Write-TestLog "测试数据总大小: $([math]::Round($totalSize, 2)) MB"
    
    $process = Start-Process -FilePath $AppPath -PassThru -WindowStyle Hidden
    Start-Sleep -Seconds 3
    
    # 这里需要根据实际应用的API来实现扫描测试
    # 由于这是一个演示脚本，我们模拟扫描过程
    
    $startTime = Get-Date
    
    # 模拟扫描过程 - 在实际实现中，这里应该调用应用程序的扫描API
    # 或通过UI自动化工具触发扫描操作
    Start-Sleep -Seconds 10  # 模拟扫描时间
    
    $scanTime = (Get-Date) - $startTime
    $scanSpeed = $totalSize / $scanTime.TotalSeconds
    
    Write-TestLog "扫描时间: $($scanTime.TotalSeconds) 秒"
    Write-TestLog "扫描速度: $([math]::Round($scanSpeed, 2)) MB/秒"
    
    # 关闭应用程序
    $process.CloseMainWindow()
    if (!$process.WaitForExit(5000)) {
        $process.Kill()
    }
    
    # 性能基准检查
    if ($scanSpeed -lt $PerformanceBaselines.ScanSpeed) {
        Write-TestLog "⚠️ 扫描速度低于基准值 ($($PerformanceBaselines.ScanSpeed) MB/秒)" "WARN"
        return $false
    } else {
        Write-TestLog "✅ 扫描性能符合基准" "INFO"
        return $true
    }
}

# CPU使用率测试
function Test-CPUUsage {
    Write-TestLog "开始CPU使用率测试..."
    
    $process = Start-Process -FilePath $AppPath -PassThru -WindowStyle Hidden
    Start-Sleep -Seconds 3
    
    $cpuReadings = @()
    
    for ($i = 1; $i -le 10; $i++) {
        $cpuBefore = $process.TotalProcessorTime
        Start-Sleep -Seconds 1
        $process.Refresh()
        $cpuAfter = $process.TotalProcessorTime
        
        $cpuUsage = ($cpuAfter - $cpuBefore).TotalMilliseconds / 10  # 转换为百分比
        $cpuReadings += $cpuUsage
        Write-TestLog "第 $i 次CPU使用率: $([math]::Round($cpuUsage, 2))%"
    }
    
    $avgCPU = ($cpuReadings | Measure-Object -Average).Average
    $maxCPU = ($cpuReadings | Measure-Object -Maximum).Maximum
    
    Write-TestLog "平均CPU使用率: $([math]::Round($avgCPU, 2))%"
    Write-TestLog "最大CPU使用率: $([math]::Round($maxCPU, 2))%"
    
    # 关闭应用程序
    $process.CloseMainWindow()
    if (!$process.WaitForExit(5000)) {
        $process.Kill()
    }
    
    # CPU使用率基准检查
    if ($maxCPU -gt 80) {
        Write-TestLog "⚠️ CPU使用率过高: $([math]::Round($maxCPU, 2))%" "WARN"
        return $false
    } else {
        Write-TestLog "✅ CPU使用率正常" "INFO"
        return $true
    }
}

# 生成性能报告
function New-PerformanceReport {
    param([hashtable]$Results)
    
    if (!$GenerateReport) { return }
    
    Write-TestLog "生成性能报告..."
    
    if (!(Test-Path $ReportPath)) {
        New-Item -ItemType Directory -Path $ReportPath -Force | Out-Null
    }
    
    $reportFile = "$ReportPath\performance-report-$(Get-Date -Format 'yyyyMMdd-HHmmss').json"
    
    $report = @{
        Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        Application = $AppPath
        TestResults = $Results
        Baselines = $PerformanceBaselines
        SystemInfo = @{
            OS = (Get-CimInstance Win32_OperatingSystem).Caption
            Processor = (Get-CimInstance Win32_Processor).Name
            TotalMemory = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB, 2)
        }
    }
    
    $report | ConvertTo-Json -Depth 10 | Out-File $reportFile -Encoding UTF8
    Write-TestLog "性能报告已生成: $reportFile"
    
    # 生成HTML报告
    $htmlReport = @"
<!DOCTYPE html>
<html>
<head>
    <title>智能磁盘管家性能测试报告</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; }
        .header { background: #f0f0f0; padding: 20px; border-radius: 5px; }
        .test-result { margin: 20px 0; padding: 15px; border-radius: 5px; }
        .pass { background: #d4edda; border-left: 4px solid #28a745; }
        .fail { background: #f8d7da; border-left: 4px solid #dc3545; }
        .metric { display: inline-block; margin: 10px 20px 10px 0; }
        .metric-value { font-weight: bold; font-size: 18px; }
    </style>
</head>
<body>
    <div class="header">
        <h1>智能磁盘管家性能测试报告</h1>
        <p>生成时间: $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")</p>
        <p>应用程序: $AppPath</p>
    </div>
    
    <div class="test-result $(if($Results.StartupTest) { 'pass' } else { 'fail' })">
        <h2>启动性能测试</h2>
        <p>测试结果: $(if($Results.StartupTest) { '✅ 通过' } else { '❌ 失败' })</p>
    </div>
    
    <div class="test-result $(if($Results.MemoryTest) { 'pass' } else { 'fail' })">
        <h2>内存使用测试</h2>
        <p>测试结果: $(if($Results.MemoryTest) { '✅ 通过' } else { '❌ 失败' })</p>
    </div>
    
    <div class="test-result $(if($Results.ScanTest) { 'pass' } else { 'fail' })">
        <h2>扫描性能测试</h2>
        <p>测试结果: $(if($Results.ScanTest) { '✅ 通过' } else { '❌ 失败' })</p>
    </div>
    
    <div class="test-result $(if($Results.CPUTest) { 'pass' } else { 'fail' })">
        <h2>CPU使用率测试</h2>
        <p>测试结果: $(if($Results.CPUTest) { '✅ 通过' } else { '❌ 失败' })</p>
    </div>
</body>
</html>
"@
    
    $htmlReportFile = "$ReportPath\performance-report-$(Get-Date -Format 'yyyyMMdd-HHmmss').html"
    $htmlReport | Out-File $htmlReportFile -Encoding UTF8
    Write-TestLog "HTML报告已生成: $htmlReportFile"
}

# 主测试函数
function Start-PerformanceTests {
    Write-TestLog "=========================================="
    Write-TestLog "开始智能磁盘管家性能测试"
    Write-TestLog "=========================================="
    
    # 检查应用程序文件
    if (!(Test-Path $AppPath)) {
        Write-TestLog "应用程序文件不存在: $AppPath" "ERROR"
        return $false
    }
    
    $testResults = @{
        StartupTest = $false
        MemoryTest = $false  
        ScanTest = $false
        CPUTest = $false
    }
    
    try {
        # 执行性能测试
        $testResults.StartupTest = Test-StartupPerformance
        $testResults.MemoryTest = Test-MemoryUsage
        $testResults.ScanTest = Test-ScanPerformance
        $testResults.CPUTest = Test-CPUUsage
        
        # 生成报告
        New-PerformanceReport -Results $testResults
        
        # 计算总体结果
        $passedTests = ($testResults.Values | Where-Object { $_ -eq $true }).Count
        $totalTests = $testResults.Count
        
        Write-TestLog "=========================================="
        Write-TestLog "性能测试完成"
        Write-TestLog "通过测试: $passedTests/$totalTests"
        Write-TestLog "=========================================="
        
        if ($passedTests -eq $totalTests) {
            Write-TestLog "🎉 所有性能测试通过！" "INFO"
            return $true
        } else {
            Write-TestLog "⚠️ 部分性能测试未通过" "WARN"
            return $false
        }
        
    } catch {
        Write-TestLog "性能测试过程中出现异常: $($_.Exception.Message)" "ERROR"
        return $false
    }
}

# 清理测试数据
function Remove-TestData {
    if (Test-Path $TestDataPath) {
        Remove-Item $TestDataPath -Recurse -Force
        Write-TestLog "测试数据已清理"
    }
}

# 执行性能测试
try {
    $testResult = Start-PerformanceTests
    
    # 清理
    Remove-TestData
    
    # 设置退出代码
    if ($testResult) {
        exit 0
    } else {
        exit 1
    }
    
} catch {
    Write-TestLog "性能测试脚本执行失败: $($_.Exception.Message)" "ERROR"
    Remove-TestData
    exit 1
}