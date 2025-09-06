using Microsoft.Extensions.Logging;
using SmartDiskManager.Models;
using System.Collections.Concurrent;
using System.Collections.ObjectModel;
using System.Diagnostics;
using System.IO;

namespace SmartDiskManager.Services;

/// <summary>
/// 磁盘扫描服务实现
/// </summary>
public class DiskScanService : IDiskScanService
{
    private readonly ILogger<DiskScanService> _logger;
    private readonly ISystemProtectionService _protectionService;
    private CancellationTokenSource? _cancellationTokenSource;
    private readonly object _lockObject = new();

    // 系统保护路径列表
    private readonly HashSet<string> _systemProtectedPaths = new(StringComparer.OrdinalIgnoreCase)
    {
        @"C:\Windows",
        @"C:\Program Files",
        @"C:\Program Files (x86)",
        @"C:\ProgramData",
        @"C:\System Volume Information",
        @"C:\$Recycle.Bin",
        @"C:\Recovery",
        @"C:\Documents and Settings",
        @"C:\Boot",
        @"C:\bootmgr"
    };

    public event EventHandler<ScanProgress>? ScanProgressChanged;

    public DiskScanService(ILogger<DiskScanService> logger, ISystemProtectionService protectionService)
    {
        _logger = logger;
        _protectionService = protectionService;
    }

    public async Task<ObservableCollection<DriveInfoModel>> GetAvailableDrivesAsync()
    {
        var drives = new ObservableCollection<DriveInfoModel>();

        try
        {
            await Task.Run(() =>
            {
                var allDrives = DriveInfo.GetDrives();
                
                foreach (var drive in allDrives)
                {
                    if (drive.IsReady && drive.DriveType == DriveType.Fixed)
                    {
                        var driveModel = new DriveInfoModel
                        {
                            DriveLetter = drive.Name.TrimEnd('\\'),
                            DriveLabel = drive.VolumeLabel,
                            DriveType = drive.DriveType.ToString(),
                            TotalSize = drive.TotalSize,
                            FreeSpace = drive.TotalFreeSpace,
                            FileSystem = drive.DriveFormat,
                            IsReady = drive.IsReady
                        };

                        driveModel.UpdateUsage();
                        drives.Add(driveModel);
                    }
                }
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to get available drives");
        }

        return drives;
    }

    public async Task<ScanResultModel> ScanDriveAsync(string driveLetter, IProgress<ScanProgress>? progress = null, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Starting scan for drive {DriveLetter}", driveLetter);

        lock (_lockObject)
        {
            _cancellationTokenSource?.Cancel();
            _cancellationTokenSource = CancellationTokenSource.CreateLinkedTokenSource(cancellationToken);
        }

        var result = new ScanResultModel
        {
            DriveLetter = driveLetter,
            ScanStartTime = DateTime.Now,
            ScanStatus = "正在扫描..."
        };

        var stopwatch = Stopwatch.StartNew();

        try
        {
            var rootPath = driveLetter.EndsWith("\\") ? driveLetter : driveLetter + "\\";
            var rootDir = new DirectoryInfo(rootPath);

            if (!rootDir.Exists)
            {
                throw new DirectoryNotFoundException($"Drive {driveLetter} not found");
            }

            // 创建根文件项
            var rootItem = new FileItemModel
            {
                Name = rootPath,
                FullPath = rootPath,
                IsDirectory = true,
                LastModified = rootDir.LastWriteTime,
                CreatedTime = rootDir.CreationTime
            };

            result.RootItem = rootItem;

            // 多线程并行扫描
            await ScanDirectoryParallelAsync(rootDir, rootItem, progress, _cancellationTokenSource.Token);

            result.ScanEndTime = DateTime.Now;
            result.ScanDuration = stopwatch.Elapsed;
            result.IsComplete = true;
            result.ScanStatus = "扫描完成";

            // 更新统计信息
            result.UpdateStatistics();

            _logger.LogInformation("Scan completed for drive {DriveLetter} in {Duration:F1} seconds", 
                driveLetter, result.ScanDuration.TotalSeconds);
        }
        catch (OperationCanceledException)
        {
            result.ScanStatus = "扫描已取消";
            _logger.LogInformation("Scan cancelled for drive {DriveLetter}", driveLetter);
        }
        catch (Exception ex)
        {
            result.ScanStatus = $"扫描失败: {ex.Message}";
            _logger.LogError(ex, "Scan failed for drive {DriveLetter}", driveLetter);
        }
        finally
        {
            stopwatch.Stop();
        }

        return result;
    }

    public async Task<ScanResultModel> IncrementalScanAsync(string driveLetter, ScanResultModel previousResult, 
        IProgress<ScanProgress>? progress = null, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Starting incremental scan for drive {DriveLetter}", driveLetter);

        // 对于演示目的，这里简化实现，实际应该比较文件修改时间等
        // 实现增量扫描逻辑会更复杂，需要维护文件变化状态
        return await ScanDriveAsync(driveLetter, progress, cancellationToken);
    }

    public void CancelScan()
    {
        lock (_lockObject)
        {
            _cancellationTokenSource?.Cancel();
        }
    }

    public bool IsSystemProtectedPath(string path)
    {
        return _protectionService.IsProtectedPath(path) || 
               _systemProtectedPaths.Any(protectedPath => 
                   path.StartsWith(protectedPath, StringComparison.OrdinalIgnoreCase));
    }

    private async Task ScanDirectoryParallelAsync(DirectoryInfo directory, FileItemModel parentItem, 
        IProgress<ScanProgress>? progress, CancellationToken cancellationToken)
    {
        var tasks = new List<Task>();
        var processedItems = 0;
        var totalItems = 0;
        var processedSize = 0L;

        try
        {
            // 获取所有子目录和文件
            var entries = directory.EnumerateFileSystemInfos("*", SearchOption.TopDirectoryOnly).ToList();
            totalItems = entries.Count;

            // 使用并行处理，但限制并发数以避免过多线程
            var semaphore = new SemaphoreSlim(Environment.ProcessorCount * 2);
            var lockObj = new object();

            foreach (var entry in entries)
            {
                cancellationToken.ThrowIfCancellationRequested();

                var task = Task.Run(async () =>
                {
                    await semaphore.WaitAsync(cancellationToken);
                    try
                    {
                        var fileItem = await ProcessFileSystemEntryAsync(entry, cancellationToken);
                        if (fileItem != null)
                        {
                            lock (lockObj)
                            {
                                parentItem.AddChild(fileItem);
                                processedItems++;
                                processedSize += fileItem.Size;

                                // 报告进度
                                if (progress != null && processedItems % 10 == 0)
                                {
                                    var progressInfo = new ScanProgress
                                    {
                                        CurrentPath = entry.FullName,
                                        ProcessedItems = processedItems,
                                        TotalItems = totalItems,
                                        ProcessedSize = processedSize,
                                        ProgressPercentage = totalItems > 0 ? (double)processedItems / totalItems * 100 : 0,
                                        Status = $"正在扫描: {entry.Name}"
                                    };
                                    
                                    progress.Report(progressInfo);
                                    ScanProgressChanged?.Invoke(this, progressInfo);
                                }
                            }
                        }
                    }
                    finally
                    {
                        semaphore.Release();
                    }
                }, cancellationToken);

                tasks.Add(task);
            }

            // 等待所有任务完成
            await Task.WhenAll(tasks);

            // 计算总大小和排序
            parentItem.CalculateTotalSize();
            parentItem.SortChildren();
        }
        catch (UnauthorizedAccessException ex)
        {
            _logger.LogWarning("Access denied to directory {Directory}: {Message}", directory.FullName, ex.Message);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error scanning directory {Directory}", directory.FullName);
        }
    }

    private async Task<FileItemModel?> ProcessFileSystemEntryAsync(FileSystemInfo entry, CancellationToken cancellationToken)
    {
        try
        {
            cancellationToken.ThrowIfCancellationRequested();

            // 检查是否为系统保护路径
            if (IsSystemProtectedPath(entry.FullName))
            {
                return null;
            }

            var fileItem = new FileItemModel
            {
                Name = entry.Name,
                FullPath = entry.FullName,
                LastModified = entry.LastWriteTime,
                CreatedTime = entry.CreationTime,
                IsSystemFile = (entry.Attributes & FileAttributes.System) != 0,
                IsReadOnly = (entry.Attributes & FileAttributes.ReadOnly) != 0,
                IsHidden = (entry.Attributes & FileAttributes.Hidden) != 0
            };

            if (entry is DirectoryInfo dirInfo)
            {
                fileItem.IsDirectory = true;
                
                // 递归扫描子目录（但不在这里等待，而是标记需要扫描）
                if (!IsSystemProtectedPath(dirInfo.FullName))
                {
                    await ScanDirectoryParallelAsync(dirInfo, fileItem, null, cancellationToken);
                }
            }
            else if (entry is FileInfo fileInfo)
            {
                fileItem.IsDirectory = false;
                fileItem.Size = fileInfo.Length;
                fileItem.Extension = fileInfo.Extension;
                fileItem.FileType = GetFileType(fileInfo.Extension);
            }

            return fileItem;
        }
        catch (UnauthorizedAccessException)
        {
            // 跳过无法访问的文件/目录
            return null;
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Error processing file system entry {Path}", entry.FullName);
            return null;
        }
    }

    private static string GetFileType(string extension)
    {
        return extension.ToLower() switch
        {
            ".txt" or ".doc" or ".docx" or ".pdf" => "文档",
            ".jpg" or ".jpeg" or ".png" or ".gif" or ".bmp" or ".tiff" => "图片",
            ".mp4" or ".avi" or ".mkv" or ".mov" or ".wmv" => "视频",
            ".mp3" or ".wav" or ".flac" or ".aac" => "音频",
            ".zip" or ".rar" or ".7z" or ".tar" or ".gz" => "压缩包",
            ".exe" or ".msi" or ".bat" or ".cmd" => "可执行文件",
            ".dll" or ".lib" or ".so" => "库文件",
            _ => "其他"
        };
    }
}

/// <summary>
/// 系统保护服务接口
/// </summary>
public interface ISystemProtectionService
{
    bool IsProtectedPath(string path);
    bool IsSystemFile(string path);
    bool CanDelete(string path);
    IEnumerable<string> GetProtectedPaths();
}

/// <summary>
/// 系统保护服务实现
/// </summary>
public class SystemProtectionService : ISystemProtectionService
{
    private readonly ILogger<SystemProtectionService> _logger;

    private readonly HashSet<string> _protectedPaths = new(StringComparer.OrdinalIgnoreCase);
    private readonly HashSet<string> _protectedExtensions = new(StringComparer.OrdinalIgnoreCase)
    {
        ".sys", ".dll", ".exe", ".bat", ".cmd", ".com", ".scr"
    };

    public SystemProtectionService(ILogger<SystemProtectionService> logger)
    {
        _logger = logger;
        InitializeProtectedPaths();
    }

    public bool IsProtectedPath(string path)
    {
        return _protectedPaths.Any(protectedPath => 
            path.StartsWith(protectedPath, StringComparison.OrdinalIgnoreCase));
    }

    public bool IsSystemFile(string path)
    {
        try
        {
            var fileInfo = new FileInfo(path);
            return (fileInfo.Attributes & FileAttributes.System) != 0 ||
                   _protectedExtensions.Contains(Path.GetExtension(path));
        }
        catch
        {
            return false;
        }
    }

    public bool CanDelete(string path)
    {
        return !IsProtectedPath(path) && !IsSystemFile(path);
    }

    public IEnumerable<string> GetProtectedPaths()
    {
        return _protectedPaths.ToArray();
    }

    private void InitializeProtectedPaths()
    {
        _protectedPaths.Clear();
        
        // Windows系统目录
        _protectedPaths.Add(@"C:\Windows");
        _protectedPaths.Add(@"C:\Program Files");
        _protectedPaths.Add(@"C:\Program Files (x86)");
        _protectedPaths.Add(@"C:\ProgramData");
        _protectedPaths.Add(@"C:\System Volume Information");
        _protectedPaths.Add(@"C:\$Recycle.Bin");
        _protectedPaths.Add(@"C:\Recovery");
        _protectedPaths.Add(@"C:\Boot");
        
        // 用户配置文件目录中的系统文件夹
        var userProfile = Environment.GetFolderPath(Environment.SpecialFolder.UserProfile);
        if (!string.IsNullOrEmpty(userProfile))
        {
            _protectedPaths.Add(Path.Combine(userProfile, "AppData", "Local", "Microsoft"));
            _protectedPaths.Add(Path.Combine(userProfile, "AppData", "Roaming", "Microsoft"));
        }

        _logger.LogInformation("Initialized {Count} protected paths", _protectedPaths.Count);
    }
}