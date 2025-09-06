using Microsoft.Extensions.Logging;
using SmartDiskManager.Models;
using System.Collections.ObjectModel;
using System.IO;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;

namespace SmartDiskManager.Services;

/// <summary>
/// 清理服务实现
/// </summary>
public class CleanupService : ICleanupService
{
    private readonly ILogger<CleanupService> _logger;
    private readonly ISystemProtectionService _protectionService;
    private readonly ObservableCollection<OperationHistory> _operationHistory = new();

    // Windows API for moving files to recycle bin
    [DllImport("shell32.dll", CharSet = CharSet.Auto)]
    private static extern int SHFileOperation(ref SHFILEOPSTRUCT FileOp);

    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Auto)]
    private struct SHFILEOPSTRUCT
    {
        public IntPtr hwnd;
        public uint wFunc;
        public string pFrom;
        public string pTo;
        public ushort fFlags;
        public bool fAnyOperationsAborted;
        public IntPtr hNameMappings;
        public string lpszProgressTitle;
    }

    private const uint FO_DELETE = 0x0003;
    private const ushort FOF_ALLOWUNDO = 0x0040;
    private const ushort FOF_NOCONFIRMATION = 0x0010;

    public CleanupService(ILogger<CleanupService> logger, ISystemProtectionService protectionService)
    {
        _logger = logger;
        _protectionService = protectionService;
    }

    public async Task<ObservableCollection<CleanupSuggestionGroup>> AnalyzeAndGenerateSuggestionsAsync(
        ScanResultModel scanResult, IProgress<string>? progress = null, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Starting cleanup analysis for drive {DriveLetter}", scanResult.DriveLetter);

        var suggestionGroups = new ObservableCollection<CleanupSuggestionGroup>();

        try
        {
            progress?.Report("正在分析临时文件...");
            var tempFileGroup = await AnalyzeTempFilesAsync(scanResult, cancellationToken);
            if (tempFileGroup.Suggestions.Count > 0)
                suggestionGroups.Add(tempFileGroup);

            progress?.Report("正在检测重复文件...");
            var duplicateGroup = await AnalyzeDuplicateFilesAsync(scanResult, cancellationToken);
            if (duplicateGroup.Suggestions.Count > 0)
                suggestionGroups.Add(duplicateGroup);

            progress?.Report("正在识别大文件...");
            var largeFileGroup = await AnalyzeLargeFilesAsync(scanResult, cancellationToken);
            if (largeFileGroup.Suggestions.Count > 0)
                suggestionGroups.Add(largeFileGroup);

            progress?.Report("正在查找旧文件...");
            var oldFileGroup = await AnalyzeOldFilesAsync(scanResult, cancellationToken);
            if (oldFileGroup.Suggestions.Count > 0)
                suggestionGroups.Add(oldFileGroup);

            progress?.Report("正在检查空目录...");
            var emptyDirGroup = await AnalyzeEmptyDirectoriesAsync(scanResult, cancellationToken);
            if (emptyDirGroup.Suggestions.Count > 0)
                suggestionGroups.Add(emptyDirGroup);

            progress?.Report("正在分析浏览器缓存...");
            var browserCacheGroup = await AnalyzeBrowserCacheAsync(scanResult, cancellationToken);
            if (browserCacheGroup.Suggestions.Count > 0)
                suggestionGroups.Add(browserCacheGroup);

            progress?.Report("分析完成");
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error during cleanup analysis");
        }

        _logger.LogInformation("Cleanup analysis completed. Found {GroupCount} suggestion groups", suggestionGroups.Count);
        return suggestionGroups;
    }

    public async Task<CleanupResult> ExecuteCleanupAsync(IEnumerable<CleanupSuggestion> suggestions,
        IProgress<CleanupProgress>? progress = null, CancellationToken cancellationToken = default)
    {
        var result = new CleanupResult();
        var allFiles = suggestions.SelectMany(s => s.AffectedFiles).ToList();
        
        result.TotalCount = allFiles.Count;
        result.TotalSize = suggestions.Sum(s => s.PotentialSpaceSaved);

        var operation = new OperationHistory
        {
            Operation = "批量清理",
            Timestamp = DateTime.Now,
            Details = $"执行 {suggestions.Count()} 个清理建议"
        };

        try
        {
            for (int i = 0; i < allFiles.Count; i++)
            {
                cancellationToken.ThrowIfCancellationRequested();

                var file = allFiles[i];
                
                var cleanupProgress = new CleanupProgress
                {
                    CurrentFile = file.Name,
                    ProcessedCount = i + 1,
                    TotalCount = allFiles.Count,
                    ProcessedSize = result.ProcessedSize,
                    TotalSize = result.TotalSize,
                    ProgressPercentage = (double)(i + 1) / allFiles.Count * 100,
                    Status = $"正在清理: {file.Name}"
                };

                progress?.Report(cleanupProgress);

                try
                {
                    if (await SafeDeleteAsync(file.FullPath))
                    {
                        result.SuccessCount++;
                        result.ProcessedSize += file.Size;
                        result.TotalSpaceSaved += file.Size;
                        operation.AffectedPaths.Add(file.FullPath);
                    }
                    else
                    {
                        result.FailedCount++;
                        result.Errors.Add($"无法删除文件: {file.FullPath}");
                    }
                }
                catch (Exception ex)
                {
                    result.FailedCount++;
                    result.Errors.Add($"删除文件 {file.FullPath} 时发生错误: {ex.Message}");
                    _logger.LogWarning(ex, "Failed to delete file {FilePath}", file.FullPath);
                }

                result.ProcessedCount++;
            }

            operation.SpaceSaved = result.TotalSpaceSaved;
            _operationHistory.Add(operation);
            result.OperationHistory = operation;
            result.Success = result.SuccessCount > 0;
            result.Message = $"清理完成。成功: {result.SuccessCount}, 失败: {result.FailedCount}";
        }
        catch (OperationCanceledException)
        {
            result.Message = "清理操作已取消";
        }
        catch (Exception ex)
        {
            result.Success = false;
            result.Message = $"清理操作失败: {ex.Message}";
            _logger.LogError(ex, "Cleanup operation failed");
        }

        return result;
    }

    public async Task<bool> SafeDeleteAsync(string filePath)
    {
        try
        {
            // 检查文件是否受保护
            if (!_protectionService.CanDelete(filePath))
            {
                _logger.LogWarning("Attempted to delete protected file: {FilePath}", filePath);
                return false;
            }

            // 检查文件是否存在
            if (!File.Exists(filePath) && !Directory.Exists(filePath))
            {
                return false;
            }

            return await Task.Run(() =>
            {
                var fileOp = new SHFILEOPSTRUCT
                {
                    wFunc = FO_DELETE,
                    pFrom = filePath + '\0',
                    fFlags = FOF_ALLOWUNDO | FOF_NOCONFIRMATION
                };

                int result = SHFileOperation(ref fileOp);
                return result == 0;
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error deleting file {FilePath}", filePath);
            return false;
        }
    }

    public async Task<int> SafeDeleteMultipleAsync(IEnumerable<string> filePaths, IProgress<string>? progress = null)
    {
        int successCount = 0;
        var paths = filePaths.ToList();

        for (int i = 0; i < paths.Count; i++)
        {
            progress?.Report($"正在删除 {i + 1}/{paths.Count}: {Path.GetFileName(paths[i])}");
            
            if (await SafeDeleteAsync(paths[i]))
            {
                successCount++;
            }
        }

        return successCount;
    }

    public async Task<bool> UndoOperationAsync(OperationHistory operation)
    {
        // 简化实现：从回收站还原文件在Windows API中比较复杂
        // 这里只是标记操作不能撤销
        await Task.Delay(100);
        operation.CanUndo = false;
        return false;
    }

    public ObservableCollection<OperationHistory> GetOperationHistory()
    {
        return _operationHistory;
    }

    public async Task<long> EmptyRecycleBinAsync()
    {
        // 简化实现：获取回收站大小并清空
        return await Task.FromResult(0L);
    }

    #region Private Analysis Methods

    private async Task<CleanupSuggestionGroup> AnalyzeTempFilesAsync(ScanResultModel scanResult, CancellationToken cancellationToken)
    {
        var group = new CleanupSuggestionGroup
        {
            Name = "临时文件",
            Description = "可安全清理的临时文件和缓存"
        };

        await Task.Run(() =>
        {
            if (scanResult.RootItem == null) return;

            var tempFiles = scanResult.RootItem.GetAllDescendants()
                .Where(f => !f.IsDirectory && IsTempFile(f.FullPath))
                .ToList();

            if (tempFiles.Count > 0)
            {
                var suggestion = new CleanupSuggestion
                {
                    Title = "临时文件清理",
                    Description = $"发现 {tempFiles.Count} 个临时文件",
                    Type = SuggestionType.TemporaryFiles,
                    Priority = SuggestionPriority.High,
                    PotentialSpaceSaved = tempFiles.Sum(f => f.Size),
                    AffectedFileCount = tempFiles.Count,
                    Icon = "🗑️",
                    RiskLevel = "安全",
                    RequiresConfirmation = false,
                    AffectedFiles = new ObservableCollection<FileItemModel>(tempFiles)
                };

                group.Suggestions.Add(suggestion);
            }
        }, cancellationToken);

        return group;
    }

    private async Task<CleanupSuggestionGroup> AnalyzeDuplicateFilesAsync(ScanResultModel scanResult, CancellationToken cancellationToken)
    {
        var group = new CleanupSuggestionGroup
        {
            Name = "重复文件",
            Description = "相同内容的重复文件"
        };

        await Task.Run(async () =>
        {
            if (scanResult.RootItem == null) return;

            var files = scanResult.RootItem.GetAllDescendants()
                .Where(f => !f.IsDirectory && f.Size > 1024 * 1024) // 只检查大于1MB的文件
                .ToList();

            var duplicateGroups = await FindDuplicateFilesAsync(files, cancellationToken);

            foreach (var duplicates in duplicateGroups.Where(g => g.Count > 1))
            {
                var suggestion = new CleanupSuggestion
                {
                    Title = $"重复文件组 - {Path.GetFileName(duplicates[0].Name)}",
                    Description = $"发现 {duplicates.Count} 个相同的文件",
                    Type = SuggestionType.DuplicateFiles,
                    Priority = SuggestionPriority.Medium,
                    PotentialSpaceSaved = duplicates.Skip(1).Sum(f => f.Size), // 保留一个，删除其余
                    AffectedFileCount = duplicates.Count - 1,
                    Icon = "📋",
                    RiskLevel = "中等",
                    RequiresConfirmation = true,
                    ConfirmationMessage = "请确认要删除这些重复文件。将保留一个副本。",
                    AffectedFiles = new ObservableCollection<FileItemModel>(duplicates.Skip(1))
                };

                group.Suggestions.Add(suggestion);
            }
        }, cancellationToken);

        return group;
    }

    private async Task<CleanupSuggestionGroup> AnalyzeLargeFilesAsync(ScanResultModel scanResult, CancellationToken cancellationToken)
    {
        var group = new CleanupSuggestionGroup
        {
            Name = "大文件",
            Description = "占用空间较大的文件"
        };

        await Task.Run(() =>
        {
            if (scanResult.RootItem == null) return;

            var largeFiles = scanResult.RootItem.GetAllDescendants()
                .Where(f => !f.IsDirectory && f.Size > 100 * 1024 * 1024) // 大于100MB
                .OrderByDescending(f => f.Size)
                .Take(20)
                .ToList();

            if (largeFiles.Count > 0)
            {
                var suggestion = new CleanupSuggestion
                {
                    Title = "大文件清理建议",
                    Description = $"发现 {largeFiles.Count} 个大文件，请检查是否需要",
                    Type = SuggestionType.LargeFiles,
                    Priority = SuggestionPriority.Low,
                    PotentialSpaceSaved = largeFiles.Sum(f => f.Size),
                    AffectedFileCount = largeFiles.Count,
                    Icon = "📊",
                    RiskLevel = "高风险",
                    RequiresConfirmation = true,
                    ConfirmationMessage = "这些是大文件，删除前请确认不再需要。",
                    IsSelected = false, // 默认不选中，需要用户手动确认
                    AffectedFiles = new ObservableCollection<FileItemModel>(largeFiles)
                };

                group.Suggestions.Add(suggestion);
            }
        }, cancellationToken);

        return group;
    }

    private async Task<CleanupSuggestionGroup> AnalyzeOldFilesAsync(ScanResultModel scanResult, CancellationToken cancellationToken)
    {
        var group = new CleanupSuggestionGroup
        {
            Name = "旧文件",
            Description = "长时间未使用的文件"
        };

        await Task.Run(() =>
        {
            if (scanResult.RootItem == null) return;

            var oldThreshold = DateTime.Now.AddYears(-2);
            var oldFiles = scanResult.RootItem.GetAllDescendants()
                .Where(f => !f.IsDirectory && 
                           f.LastModified < oldThreshold && 
                           !IsSystemOrProgramFile(f.FullPath))
                .OrderBy(f => f.LastModified)
                .ToList();

            if (oldFiles.Count > 0)
            {
                var suggestion = new CleanupSuggestion
                {
                    Title = "旧文件清理",
                    Description = $"发现 {oldFiles.Count} 个超过2年未修改的文件",
                    Type = SuggestionType.OldFiles,
                    Priority = SuggestionPriority.Low,
                    PotentialSpaceSaved = oldFiles.Sum(f => f.Size),
                    AffectedFileCount = oldFiles.Count,
                    Icon = "📅",
                    RiskLevel = "中等",
                    RequiresConfirmation = true,
                    ConfirmationMessage = "这些文件很久未使用，请确认是否要删除。",
                    IsSelected = false,
                    AffectedFiles = new ObservableCollection<FileItemModel>(oldFiles)
                };

                group.Suggestions.Add(suggestion);
            }
        }, cancellationToken);

        return group;
    }

    private async Task<CleanupSuggestionGroup> AnalyzeEmptyDirectoriesAsync(ScanResultModel scanResult, CancellationToken cancellationToken)
    {
        var group = new CleanupSuggestionGroup
        {
            Name = "空目录",
            Description = "不包含任何文件的空目录"
        };

        await Task.Run(() =>
        {
            if (scanResult.RootItem == null) return;

            var emptyDirs = scanResult.RootItem.GetAllDescendants()
                .Where(d => d.IsDirectory && d.Children.Count == 0)
                .ToList();

            if (emptyDirs.Count > 0)
            {
                var suggestion = new CleanupSuggestion
                {
                    Title = "空目录清理",
                    Description = $"发现 {emptyDirs.Count} 个空目录",
                    Type = SuggestionType.EmptyDirectories,
                    Priority = SuggestionPriority.Medium,
                    PotentialSpaceSaved = 0, // 空目录不占用显著空间
                    AffectedFileCount = emptyDirs.Count,
                    Icon = "📁",
                    RiskLevel = "安全",
                    RequiresConfirmation = false,
                    AffectedFiles = new ObservableCollection<FileItemModel>(emptyDirs)
                };

                group.Suggestions.Add(suggestion);
            }
        }, cancellationToken);

        return group;
    }

    private async Task<CleanupSuggestionGroup> AnalyzeBrowserCacheAsync(ScanResultModel scanResult, CancellationToken cancellationToken)
    {
        var group = new CleanupSuggestionGroup
        {
            Name = "浏览器缓存",
            Description = "浏览器缓存和临时文件"
        };

        await Task.Run(() =>
        {
            if (scanResult.RootItem == null) return;

            var browserCachePaths = new[]
            {
                @"AppData\Local\Google\Chrome\User Data\Default\Cache",
                @"AppData\Local\Microsoft\Edge\User Data\Default\Cache",
                @"AppData\Local\Mozilla\Firefox\Profiles",
                @"AppData\Roaming\Opera Software\Opera Stable\Cache"
            };

            var cacheFiles = scanResult.RootItem.GetAllDescendants()
                .Where(f => !f.IsDirectory && 
                           browserCachePaths.Any(path => f.FullPath.Contains(path, StringComparison.OrdinalIgnoreCase)))
                .ToList();

            if (cacheFiles.Count > 0)
            {
                var suggestion = new CleanupSuggestion
                {
                    Title = "浏览器缓存清理",
                    Description = $"发现 {cacheFiles.Count} 个浏览器缓存文件",
                    Type = SuggestionType.BrowserCache,
                    Priority = SuggestionPriority.High,
                    PotentialSpaceSaved = cacheFiles.Sum(f => f.Size),
                    AffectedFileCount = cacheFiles.Count,
                    Icon = "🌐",
                    RiskLevel = "安全",
                    RequiresConfirmation = false,
                    AffectedFiles = new ObservableCollection<FileItemModel>(cacheFiles)
                };

                group.Suggestions.Add(suggestion);
            }
        }, cancellationToken);

        return group;
    }

    private async Task<List<List<FileItemModel>>> FindDuplicateFilesAsync(List<FileItemModel> files, CancellationToken cancellationToken)
    {
        var duplicateGroups = new List<List<FileItemModel>>();
        var hashToFiles = new Dictionary<string, List<FileItemModel>>();

        foreach (var file in files)
        {
            cancellationToken.ThrowIfCancellationRequested();

            try
            {
                var hash = await CalculateFileHashAsync(file.FullPath);
                if (!hashToFiles.ContainsKey(hash))
                {
                    hashToFiles[hash] = new List<FileItemModel>();
                }
                hashToFiles[hash].Add(file);
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "Failed to calculate hash for file {FilePath}", file.FullPath);
            }
        }

        duplicateGroups.AddRange(hashToFiles.Values.Where(group => group.Count > 1));
        return duplicateGroups;
    }

    private async Task<string> CalculateFileHashAsync(string filePath)
    {
        using var md5 = MD5.Create();
        using var stream = File.OpenRead(filePath);
        var hash = await Task.Run(() => md5.ComputeHash(stream));
        return Convert.ToBase64String(hash);
    }

    private static bool IsTempFile(string filePath)
    {
        var tempPaths = new[]
        {
            @"\Temp\", @"\tmp\", @"\Temporary Internet Files\",
            @"\AppData\Local\Temp\", @"\Windows\Temp\"
        };

        var tempExtensions = new[] { ".tmp", ".temp", ".cache", ".log" };

        return tempPaths.Any(path => filePath.Contains(path, StringComparison.OrdinalIgnoreCase)) ||
               tempExtensions.Any(ext => filePath.EndsWith(ext, StringComparison.OrdinalIgnoreCase));
    }

    private static bool IsSystemOrProgramFile(string filePath)
    {
        var systemPaths = new[]
        {
            @"\Windows\", @"\Program Files\", @"\Program Files (x86)\", @"\ProgramData\"
        };

        return systemPaths.Any(path => filePath.Contains(path, StringComparison.OrdinalIgnoreCase));
    }

    #endregion
}