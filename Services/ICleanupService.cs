using SmartDiskManager.Models;
using System.Collections.ObjectModel;

namespace SmartDiskManager.Services;

/// <summary>
/// 清理服务接口
/// </summary>
public interface ICleanupService
{
    /// <summary>
    /// 分析磁盘并生成清理建议
    /// </summary>
    Task<ObservableCollection<CleanupSuggestionGroup>> AnalyzeAndGenerateSuggestionsAsync(
        ScanResultModel scanResult, 
        IProgress<string>? progress = null, 
        CancellationToken cancellationToken = default);

    /// <summary>
    /// 执行清理操作
    /// </summary>
    Task<CleanupResult> ExecuteCleanupAsync(
        IEnumerable<CleanupSuggestion> suggestions, 
        IProgress<CleanupProgress>? progress = null, 
        CancellationToken cancellationToken = default);

    /// <summary>
    /// 安全删除文件（移动到回收站）
    /// </summary>
    Task<bool> SafeDeleteAsync(string filePath);

    /// <summary>
    /// 安全删除多个文件
    /// </summary>
    Task<int> SafeDeleteMultipleAsync(IEnumerable<string> filePaths, IProgress<string>? progress = null);

    /// <summary>
    /// 撤销操作
    /// </summary>
    Task<bool> UndoOperationAsync(OperationHistory operation);

    /// <summary>
    /// 获取操作历史
    /// </summary>
    ObservableCollection<OperationHistory> GetOperationHistory();

    /// <summary>
    /// 清空回收站
    /// </summary>
    Task<long> EmptyRecycleBinAsync();
}

/// <summary>
/// 清理进度信息
/// </summary>
public class CleanupProgress
{
    public string CurrentFile { get; set; } = string.Empty;
    public int ProcessedCount { get; set; }
    public int TotalCount { get; set; }
    public long ProcessedSize { get; set; }
    public long TotalSize { get; set; }
    public double ProgressPercentage { get; set; }
    public string Status { get; set; } = string.Empty;
}

/// <summary>
/// 清理结果
/// </summary>
public class CleanupResult
{
    public bool Success { get; set; }
    public string Message { get; set; } = string.Empty;
    public int ProcessedCount { get; set; }
    public int SuccessCount { get; set; }
    public int FailedCount { get; set; }
    public long TotalSpaceSaved { get; set; }
    public List<string> Errors { get; set; } = new();
    public OperationHistory? OperationHistory { get; set; }
}