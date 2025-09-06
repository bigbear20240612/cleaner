using CommunityToolkit.Mvvm.ComponentModel;
using System.Collections.ObjectModel;

namespace SmartDiskManager.Models;

/// <summary>
/// 清理建议类型枚举
/// </summary>
public enum SuggestionType
{
    TemporaryFiles,      // 临时文件
    DuplicateFiles,      // 重复文件
    LargeFiles,          // 大文件
    OldFiles,            // 旧文件
    EmptyDirectories,    // 空目录
    SystemCache,         // 系统缓存
    BrowserCache,        // 浏览器缓存
    RecycleBin           // 回收站
}

/// <summary>
/// 清理建议优先级
/// </summary>
public enum SuggestionPriority
{
    Low,        // 低优先级
    Medium,     // 中优先级
    High,       // 高优先级
    Critical    // 关键
}

/// <summary>
/// 清理建议模型
/// </summary>
public partial class CleanupSuggestion : ObservableObject
{
    [ObservableProperty]
    private string title = string.Empty;

    [ObservableProperty]
    private string description = string.Empty;

    [ObservableProperty]
    private SuggestionType type;

    [ObservableProperty]
    private SuggestionPriority priority;

    [ObservableProperty]
    private long potentialSpaceSaved;

    [ObservableProperty]
    private int affectedFileCount;

    [ObservableProperty]
    private bool isSelected = true;

    [ObservableProperty]
    private bool isExpanded;

    [ObservableProperty]
    private ObservableCollection<FileItemModel> affectedFiles = new();

    [ObservableProperty]
    private string icon = string.Empty;

    [ObservableProperty]
    private string riskLevel = string.Empty;

    [ObservableProperty]
    private bool requiresConfirmation = true;

    [ObservableProperty]
    private string confirmationMessage = string.Empty;

    public string PotentialSpaceText => FormatBytes(PotentialSpaceSaved);
    
    public string PriorityText => Priority switch
    {
        SuggestionPriority.Low => "低",
        SuggestionPriority.Medium => "中",
        SuggestionPriority.High => "高",
        SuggestionPriority.Critical => "关键",
        _ => "未知"
    };

    public string PriorityColor => Priority switch
    {
        SuggestionPriority.Low => "#10B981",      // 绿色
        SuggestionPriority.Medium => "#F59E0B",   // 黄色
        SuggestionPriority.High => "#EF4444",     // 红色
        SuggestionPriority.Critical => "#DC2626", // 深红色
        _ => "#6B7280"                            // 灰色
    };

    public string TypeText => Type switch
    {
        SuggestionType.TemporaryFiles => "临时文件",
        SuggestionType.DuplicateFiles => "重复文件",
        SuggestionType.LargeFiles => "大文件",
        SuggestionType.OldFiles => "旧文件",
        SuggestionType.EmptyDirectories => "空目录",
        SuggestionType.SystemCache => "系统缓存",
        SuggestionType.BrowserCache => "浏览器缓存",
        SuggestionType.RecycleBin => "回收站",
        _ => "其他"
    };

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
/// 清理建议组模型
/// </summary>
public partial class CleanupSuggestionGroup : ObservableObject
{
    [ObservableProperty]
    private string name = string.Empty;

    [ObservableProperty]
    private string description = string.Empty;

    [ObservableProperty]
    private ObservableCollection<CleanupSuggestion> suggestions = new();

    [ObservableProperty]
    private bool isExpanded = true;

    [ObservableProperty]
    private bool isAllSelected = true;

    public long TotalPotentialSpace => Suggestions.Sum(s => s.IsSelected ? s.PotentialSpaceSaved : 0);
    
    public int TotalFileCount => Suggestions.Sum(s => s.IsSelected ? s.AffectedFileCount : 0);
    
    public string TotalPotentialSpaceText => FormatBytes(TotalPotentialSpace);

    public void SelectAll(bool selected)
    {
        foreach (var suggestion in Suggestions)
        {
            suggestion.IsSelected = selected;
        }
        IsAllSelected = selected;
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
/// 操作历史记录模型
/// </summary>
public partial class OperationHistory : ObservableObject
{
    [ObservableProperty]
    private Guid id = Guid.NewGuid();

    [ObservableProperty]
    private string operation = string.Empty;

    [ObservableProperty]
    private DateTime timestamp = DateTime.Now;

    [ObservableProperty]
    private ObservableCollection<string> affectedPaths = new();

    [ObservableProperty]
    private long spaceSaved;

    [ObservableProperty]
    private bool canUndo = true;

    [ObservableProperty]
    private string details = string.Empty;

    public string TimestampText => Timestamp.ToString("yyyy-MM-dd HH:mm:ss");
    
    public string SpaceSavedText => FormatBytes(SpaceSaved);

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