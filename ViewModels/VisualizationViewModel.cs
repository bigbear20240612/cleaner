using CommunityToolkit.Mvvm.ComponentModel;
using CommunityToolkit.Mvvm.Input;
using LiveChartsCore;
using LiveChartsCore.SkiaSharpView;
using LiveChartsCore.SkiaSharpView.Painting;
using Microsoft.Extensions.Logging;
using SkiaSharp;
using SmartDiskManager.Models;
using System.Collections.ObjectModel;

namespace SmartDiskManager.ViewModels;

/// <summary>
/// 数据可视化视图模型
/// </summary>
public partial class VisualizationViewModel : ObservableObject
{
    private readonly ILogger<VisualizationViewModel> _logger;

    [ObservableProperty]
    private ScanResultModel? scanResult;

    [ObservableProperty]
    private ObservableCollection<ISeries> driveUsageSeries = new();

    [ObservableProperty]
    private ObservableCollection<ISeries> fileTypeSeries = new();

    [ObservableProperty]
    private ObservableCollection<ISeries> directoryTreeSeries = new();

    [ObservableProperty]
    private ObservableCollection<FileItemModel> largestFiles = new();

    [ObservableProperty]
    private ObservableCollection<FileItemModel> largestDirectories = new();

    [ObservableProperty]
    private string selectedVisualizationType = "DriveUsage";

    [ObservableProperty]
    private bool showDriveUsage = true;

    [ObservableProperty]
    private bool showFileTypes;

    [ObservableProperty]
    private bool showDirectoryTree;

    [ObservableProperty]
    private bool showTopFiles;

    public ICommand ChangeVisualizationCommand { get; }
    public ICommand DrillDownCommand { get; }

    private readonly Dictionary<string, SKColor> _colorPalette = new()
    {
        { "文档", SKColor.Parse("#3B82F6") },    // 蓝色
        { "图片", SKColor.Parse("#10B981") },    // 绿色
        { "视频", SKColor.Parse("#F59E0B") },    // 黄色
        { "音频", SKColor.Parse("#EF4444") },    // 红色
        { "压缩包", SKColor.Parse("#8B5CF6") },  // 紫色
        { "可执行文件", SKColor.Parse("#F97316") }, // 橙色
        { "其他", SKColor.Parse("#6B7280") }     // 灰色
    };

    public VisualizationViewModel(ILogger<VisualizationViewModel> logger)
    {
        _logger = logger;
        
        ChangeVisualizationCommand = new RelayCommand<string>(ChangeVisualizationType);
        DrillDownCommand = new RelayCommand<FileItemModel>(DrillDown);
    }

    /// <summary>
    /// 更新扫描结果并重新生成图表
    /// </summary>
    public void UpdateScanResult(ScanResultModel? result)
    {
        ScanResult = result;
        if (result != null)
        {
            GenerateAllCharts();
            UpdateFileListData();
        }
    }

    private void GenerateAllCharts()
    {
        try
        {
            GenerateDriveUsageChart();
            GenerateFileTypeChart();
            GenerateDirectoryTreeChart();
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to generate charts");
        }
    }

    private void GenerateDriveUsageChart()
    {
        if (ScanResult?.RootItem == null) return;

        DriveUsageSeries.Clear();

        var usedSpace = ScanResult.TotalSize;
        var totalSpace = GetDriveTotalSpace();
        var freeSpace = totalSpace - usedSpace;

        var series = new List<ISeries>
        {
            new PieSeries<long>
            {
                Values = new[] { usedSpace },
                Name = "已使用",
                Fill = new SolidColorPaint(SKColor.Parse("#EF4444")),
                DataLabelsPaint = new SolidColorPaint(SKColors.White),
                DataLabelsFormatter = point => $"{FormatBytes((long)point.PrimaryValue)} ({point.StackedValue!.Share:P1})"
            },
            new PieSeries<long>
            {
                Values = new[] { freeSpace },
                Name = "可用",
                Fill = new SolidColorPaint(SKColor.Parse("#10B981")),
                DataLabelsPaint = new SolidColorPaint(SKColors.White),
                DataLabelsFormatter = point => $"{FormatBytes((long)point.PrimaryValue)} ({point.StackedValue!.Share:P1})"
            }
        };

        foreach (var s in series)
        {
            DriveUsageSeries.Add(s);
        }
    }

    private void GenerateFileTypeChart()
    {
        if (ScanResult?.FileTypeSizes == null) return;

        FileTypeSeries.Clear();

        var topFileTypes = ScanResult.FileTypeSizes
            .Where(kvp => kvp.Value > 0)
            .OrderByDescending(kvp => kvp.Value)
            .Take(10)
            .ToList();

        if (topFileTypes.Count == 0) return;

        var colorIndex = 0;
        var colors = _colorPalette.Values.ToArray();

        var series = topFileTypes.Select(kvp => new PieSeries<long>
        {
            Values = new[] { kvp.Value },
            Name = GetFileTypeDisplayName(kvp.Key),
            Fill = new SolidColorPaint(colors[colorIndex++ % colors.Length]),
            DataLabelsPaint = new SolidColorPaint(SKColors.White),
            DataLabelsFormatter = point => $"{FormatBytes((long)point.PrimaryValue)} ({point.StackedValue!.Share:P1})"
        }).Cast<ISeries>();

        foreach (var s in series)
        {
            FileTypeSeries.Add(s);
        }
    }

    private void GenerateDirectoryTreeChart()
    {
        if (ScanResult?.RootItem == null) return;

        DirectoryTreeSeries.Clear();

        // 获取顶级目录的大小信息，用于创建树形图
        var topDirectories = ScanResult.RootItem.Children
            .Where(c => c.IsDirectory && c.Size > 0)
            .OrderByDescending(c => c.Size)
            .Take(20)
            .ToList();

        if (topDirectories.Count == 0) return;

        // 为简化实现，这里使用柱状图显示目录大小
        var series = new ColumnSeries<FileItemModel>
        {
            Values = topDirectories,
            YToolTipLabelFormatter = point => $"{point.Model?.Name}: {FormatBytes(point.Model?.Size ?? 0)}",
            Fill = new SolidColorPaint(SKColor.Parse("#3B82F6")),
            Stroke = new SolidColorPaint(SKColor.Parse("#1E40AF")) { StrokeThickness = 1 },
            Mapping = (item, point) =>
            {
                point.PrimaryValue = item.Size;
                point.SecondaryValue = point.Context.Index;
            }
        };

        DirectoryTreeSeries.Add(series);
    }

    private void UpdateFileListData()
    {
        if (ScanResult == null) return;

        LargestFiles.Clear();
        foreach (var file in ScanResult.LargestFiles)
        {
            LargestFiles.Add(file);
        }

        LargestDirectories.Clear();
        foreach (var dir in ScanResult.LargestDirectories)
        {
            LargestDirectories.Add(dir);
        }
    }

    private void ChangeVisualizationType(string? type)
    {
        if (string.IsNullOrEmpty(type)) return;

        SelectedVisualizationType = type;
        ShowDriveUsage = type == "DriveUsage";
        ShowFileTypes = type == "FileTypes";
        ShowDirectoryTree = type == "DirectoryTree";
        ShowTopFiles = type == "TopFiles";
    }

    private void DrillDown(FileItemModel? item)
    {
        if (item == null || !item.IsDirectory) return;

        try
        {
            // 实现目录钻取功能
            // 这里可以更新当前显示的目录级别
            _logger.LogInformation("Drilling down to directory: {DirectoryPath}", item.FullPath);
            
            // TODO: 实现目录钻取逻辑，显示子目录的详细信息
            // 可以创建一个新的图表或更新现有图表来显示选中目录的内容
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to drill down to directory {DirectoryPath}", item?.FullPath);
        }
    }

    private long GetDriveTotalSpace()
    {
        try
        {
            if (ScanResult == null) return 0;

            var driveInfo = new DriveInfo(ScanResult.DriveLetter);
            return driveInfo.IsReady ? driveInfo.TotalSize : 0;
        }
        catch
        {
            return 0;
        }
    }

    private static string GetFileTypeDisplayName(string extension)
    {
        return extension.ToLower() switch
        {
            ".txt" or ".doc" or ".docx" or ".pdf" or ".rtf" => "文档",
            ".jpg" or ".jpeg" or ".png" or ".gif" or ".bmp" or ".tiff" => "图片",
            ".mp4" or ".avi" or ".mkv" or ".mov" or ".wmv" or ".flv" => "视频",
            ".mp3" or ".wav" or ".flac" or ".aac" or ".ogg" => "音频",
            ".zip" or ".rar" or ".7z" or ".tar" or ".gz" => "压缩包",
            ".exe" or ".msi" or ".bat" or ".cmd" or ".com" => "可执行文件",
            ".dll" or ".lib" or ".so" or ".sys" => "系统文件",
            "" => "无扩展名",
            _ => extension.TrimStart('.').ToUpper()
        };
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
}

/// <summary>
/// 文件列表视图模型
/// </summary>
public partial class FileListViewModel : ObservableObject
{
    private readonly ILogger<FileListViewModel> _logger;

    [ObservableProperty]
    private ObservableCollection<FileItemModel> fileItems = new();

    [ObservableProperty]
    private FileItemModel? selectedItem;

    [ObservableProperty]
    private string searchText = string.Empty;

    [ObservableProperty]
    private ObservableCollection<FileItemModel> filteredItems = new();

    [ObservableProperty]
    private string sortColumn = "Size";

    [ObservableProperty]
    private bool sortAscending;

    public ICommand SortCommand { get; }
    public ICommand SearchCommand { get; }
    public ICommand ExpandCommand { get; }

    public FileListViewModel(ILogger<FileListViewModel> logger)
    {
        _logger = logger;
        
        SortCommand = new RelayCommand<string>(SortBy);
        SearchCommand = new RelayCommand(PerformSearch);
        ExpandCommand = new RelayCommand<FileItemModel>(ToggleExpand);
    }

    public void LoadFileItems(ScanResultModel? scanResult)
    {
        FileItems.Clear();
        FilteredItems.Clear();

        if (scanResult?.RootItem == null) return;

        try
        {
            var allItems = scanResult.RootItem.GetAllDescendants().ToList();
            
            foreach (var item in allItems)
            {
                FileItems.Add(item);
            }

            ApplyCurrentFilters();
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to load file items");
        }
    }

    private void SortBy(string? column)
    {
        if (string.IsNullOrEmpty(column)) return;

        if (SortColumn == column)
        {
            SortAscending = !SortAscending;
        }
        else
        {
            SortColumn = column;
            SortAscending = true;
        }

        ApplyCurrentFilters();
    }

    private void PerformSearch()
    {
        ApplyCurrentFilters();
    }

    private void ApplyCurrentFilters()
    {
        try
        {
            var filtered = FileItems.AsEnumerable();

            // 应用搜索过滤
            if (!string.IsNullOrWhiteSpace(SearchText))
            {
                filtered = filtered.Where(item => 
                    item.Name.Contains(SearchText, StringComparison.OrdinalIgnoreCase));
            }

            // 应用排序
            filtered = SortColumn switch
            {
                "Name" => SortAscending 
                    ? filtered.OrderBy(x => x.Name) 
                    : filtered.OrderByDescending(x => x.Name),
                "Size" => SortAscending 
                    ? filtered.OrderBy(x => x.Size) 
                    : filtered.OrderByDescending(x => x.Size),
                "LastModified" => SortAscending 
                    ? filtered.OrderBy(x => x.LastModified) 
                    : filtered.OrderByDescending(x => x.LastModified),
                "Type" => SortAscending 
                    ? filtered.OrderBy(x => x.IsDirectory).ThenBy(x => x.Extension) 
                    : filtered.OrderByDescending(x => x.IsDirectory).ThenByDescending(x => x.Extension),
                _ => filtered
            };

            FilteredItems.Clear();
            foreach (var item in filtered.Take(1000)) // 限制显示数量以提高性能
            {
                FilteredItems.Add(item);
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to apply filters");
        }
    }

    private void ToggleExpand(FileItemModel? item)
    {
        if (item?.IsDirectory == true)
        {
            item.IsExpanded = !item.IsExpanded;
        }
    }

    // 属性变化通知
    partial void OnSearchTextChanged(string value)
    {
        PerformSearch();
    }
}