using CommunityToolkit.Mvvm.ComponentModel;
using CommunityToolkit.Mvvm.Input;
using Microsoft.Extensions.Logging;
using SmartDiskManager.Models;
using SmartDiskManager.Services;
using System.Collections.ObjectModel;
using System.Windows.Input;

namespace SmartDiskManager.ViewModels;

/// <summary>
/// 主窗口视图模型
/// </summary>
public partial class MainViewModel : ObservableObject
{
    private readonly ILogger<MainViewModel> _logger;
    private readonly IDiskScanService _diskScanService;
    private readonly ICleanupService _cleanupService;

    [ObservableProperty]
    private ObservableCollection<DriveInfoModel> availableDrives = new();

    [ObservableProperty]
    private DriveInfoModel? selectedDrive;

    [ObservableProperty]
    private ScanResultModel? currentScanResult;

    [ObservableProperty]
    private ObservableCollection<CleanupSuggestionGroup> suggestionGroups = new();

    [ObservableProperty]
    private bool isScanning;

    [ObservableProperty]
    private bool isAnalyzing;

    [ObservableProperty]
    private bool isCleaning;

    [ObservableProperty]
    private string scanProgress = string.Empty;

    [ObservableProperty]
    private double scanPercentage;

    [ObservableProperty]
    private string statusMessage = "就绪";

    [ObservableProperty]
    private bool showVisualization = true;

    [ObservableProperty]
    private bool showFileList;

    [ObservableProperty]
    private bool showSuggestions;

    [ObservableProperty]
    private ObservableCollection<OperationHistory> operationHistory = new();

    [ObservableProperty]
    private string selectedViewMode = "Visualization";

    public ICommand ScanDriveCommand { get; }
    public ICommand CancelScanCommand { get; }
    public ICommand AnalyzeDriveCommand { get; }
    public ICommand ExecuteCleanupCommand { get; }
    public ICommand RefreshDrivesCommand { get; }
    public ICommand ChangeViewModeCommand { get; }

    public MainViewModel(
        ILogger<MainViewModel> logger,
        IDiskScanService diskScanService,
        ICleanupService cleanupService)
    {
        _logger = logger;
        _diskScanService = diskScanService;
        _cleanupService = cleanupService;

        // 初始化命令
        ScanDriveCommand = new AsyncRelayCommand<DriveInfoModel>(ScanDriveAsync, CanScanDrive);
        CancelScanCommand = new RelayCommand(CancelScan, () => IsScanning);
        AnalyzeDriveCommand = new AsyncRelayCommand(AnalyzeDriveAsync, CanAnalyzeDrive);
        ExecuteCleanupCommand = new AsyncRelayCommand(ExecuteCleanupAsync, CanExecuteCleanup);
        RefreshDrivesCommand = new AsyncRelayCommand(RefreshDrivesAsync);
        ChangeViewModeCommand = new RelayCommand<string>(ChangeViewMode);

        // 订阅扫描进度事件
        _diskScanService.ScanProgressChanged += OnScanProgressChanged;

        // 初始化
        _ = InitializeAsync();
    }

    private async Task InitializeAsync()
    {
        try
        {
            await RefreshDrivesAsync();
            StatusMessage = "已就绪 - 请选择磁盘开始扫描";
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to initialize main view model");
            StatusMessage = "初始化失败";
        }
    }

    [RelayCommand]
    private async Task RefreshDrivesAsync()
    {
        try
        {
            StatusMessage = "正在刷新磁盘列表...";
            var drives = await _diskScanService.GetAvailableDrivesAsync();
            
            AvailableDrives.Clear();
            foreach (var drive in drives)
            {
                AvailableDrives.Add(drive);
            }

            StatusMessage = $"发现 {AvailableDrives.Count} 个磁盘驱动器";
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to refresh drives");
            StatusMessage = "刷新磁盘列表失败";
        }
    }

    private async Task ScanDriveAsync(DriveInfoModel? drive)
    {
        if (drive == null) return;

        try
        {
            IsScanning = true;
            SelectedDrive = drive;
            drive.IsScanning = true;
            StatusMessage = $"正在扫描 {drive.DisplayName}...";
            
            // 清除之前的结果
            CurrentScanResult = null;
            SuggestionGroups.Clear();

            var progress = new Progress<ScanProgress>(OnScanProgressChanged);
            var cancellationToken = new CancellationTokenSource().Token;

            CurrentScanResult = await _diskScanService.ScanDriveAsync(
                drive.DriveLetter, progress, cancellationToken);

            drive.LastScanTime = DateTime.Now;
            StatusMessage = $"扫描完成 - 用时 {CurrentScanResult.ScanDurationText}";

            // 自动切换到可视化视图
            ChangeViewMode("Visualization");
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Scan failed for drive {DriveLetter}", drive?.DriveLetter);
            StatusMessage = $"扫描失败: {ex.Message}";
        }
        finally
        {
            IsScanning = false;
            if (drive != null)
                drive.IsScanning = false;
        }
    }

    private bool CanScanDrive(DriveInfoModel? drive)
    {
        return !IsScanning && drive != null && drive.IsReady;
    }

    private void CancelScan()
    {
        _diskScanService.CancelScan();
        StatusMessage = "正在取消扫描...";
    }

    private async Task AnalyzeDriveAsync()
    {
        if (CurrentScanResult == null) return;

        try
        {
            IsAnalyzing = true;
            StatusMessage = "正在分析并生成清理建议...";

            var progress = new Progress<string>(message => StatusMessage = message);
            var cancellationToken = new CancellationTokenSource().Token;

            var suggestions = await _cleanupService.AnalyzeAndGenerateSuggestionsAsync(
                CurrentScanResult, progress, cancellationToken);

            SuggestionGroups.Clear();
            foreach (var group in suggestions)
            {
                SuggestionGroups.Add(group);
            }

            StatusMessage = $"分析完成 - 发现 {suggestions.Count} 类清理建议";

            // 自动切换到建议视图
            ChangeViewMode("Suggestions");
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Analysis failed");
            StatusMessage = $"分析失败: {ex.Message}";
        }
        finally
        {
            IsAnalyzing = false;
        }
    }

    private bool CanAnalyzeDrive()
    {
        return !IsAnalyzing && CurrentScanResult != null && CurrentScanResult.IsComplete;
    }

    private async Task ExecuteCleanupAsync()
    {
        var selectedSuggestions = SuggestionGroups
            .SelectMany(g => g.Suggestions)
            .Where(s => s.IsSelected)
            .ToList();

        if (selectedSuggestions.Count == 0)
        {
            StatusMessage = "请选择要执行的清理建议";
            return;
        }

        try
        {
            IsCleaning = true;
            StatusMessage = "正在执行清理操作...";

            var progress = new Progress<CleanupProgress>(OnCleanupProgressChanged);
            var cancellationToken = new CancellationTokenSource().Token;

            var result = await _cleanupService.ExecuteCleanupAsync(
                selectedSuggestions, progress, cancellationToken);

            if (result.Success)
            {
                StatusMessage = $"清理完成 - 释放空间 {FormatBytes(result.TotalSpaceSaved)}";
                
                // 更新操作历史
                if (result.OperationHistory != null)
                {
                    OperationHistory.Add(result.OperationHistory);
                }

                // 清除已执行的建议
                foreach (var suggestion in selectedSuggestions)
                {
                    foreach (var group in SuggestionGroups)
                    {
                        group.Suggestions.Remove(suggestion);
                    }
                }
            }
            else
            {
                StatusMessage = $"清理失败: {result.Message}";
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Cleanup execution failed");
            StatusMessage = $"清理执行失败: {ex.Message}";
        }
        finally
        {
            IsCleaning = false;
        }
    }

    private bool CanExecuteCleanup()
    {
        return !IsCleaning && SuggestionGroups.Any(g => g.Suggestions.Any(s => s.IsSelected));
    }

    private void ChangeViewMode(string? mode)
    {
        if (string.IsNullOrEmpty(mode)) return;

        SelectedViewMode = mode;
        ShowVisualization = mode == "Visualization";
        ShowFileList = mode == "FileList";
        ShowSuggestions = mode == "Suggestions";
    }

    private void OnScanProgressChanged(object? sender, ScanProgress progress)
    {
        ScanProgress = progress.Status;
        ScanPercentage = progress.ProgressPercentage;
    }

    private void OnCleanupProgressChanged(CleanupProgress progress)
    {
        StatusMessage = progress.Status;
        ScanPercentage = progress.ProgressPercentage;
    }

    private static string FormatBytes(long bytes)
    {
        if (bytes == 0) return "0 B";
        
        string[] sizes = { "B", "KB", "MB", "GB", "TB", "PB" };
        int order = 0;
        double size = bytes;
        
        while (size >= 1024 && order < sizes.Length - 1)
        {
            order++;
            size = size / 1024;
        }
        
        return $"{size:0.##} {sizes[order]}";
    }

    // 属性变化通知
    partial void OnSelectedDriveChanged(DriveInfoModel? value)
    {
        ((AsyncRelayCommand<DriveInfoModel>)ScanDriveCommand).NotifyCanExecuteChanged();
    }

    partial void OnCurrentScanResultChanged(ScanResultModel? value)
    {
        ((AsyncRelayCommand)AnalyzeDriveCommand).NotifyCanExecuteChanged();
    }

    partial void OnIsScanningChanged(bool value)
    {
        ((AsyncRelayCommand<DriveInfoModel>)ScanDriveCommand).NotifyCanExecuteChanged();
        ((RelayCommand)CancelScanCommand).NotifyCanExecuteChanged();
    }

    partial void OnIsAnalyzingChanged(bool value)
    {
        ((AsyncRelayCommand)AnalyzeDriveCommand).NotifyCanExecuteChanged();
    }

    partial void OnIsCleaningChanged(bool value)
    {
        ((AsyncRelayCommand)ExecuteCleanupCommand).NotifyCanExecuteChanged();
    }
}