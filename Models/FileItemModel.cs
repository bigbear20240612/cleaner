using CommunityToolkit.Mvvm.ComponentModel;
using System;
using System.Collections.ObjectModel;
using System.IO;
using System.Linq;

namespace SmartDiskManager.Models;

/// <summary>
/// 文件或目录项模型
/// </summary>
public partial class FileItemModel : ObservableObject
{
    [ObservableProperty]
    private string _name = string.Empty;

    [ObservableProperty]
    private string _fullPath = string.Empty;

    [ObservableProperty]
    private long _size;

    [ObservableProperty]
    private DateTime _lastModified;

    [ObservableProperty]
    private DateTime _created;

    [ObservableProperty]
    private FileAttributes _attributes;

    [ObservableProperty]
    private bool _isDirectory;

    [ObservableProperty]
    private bool _isHidden;

    [ObservableProperty]
    private bool _isSystemFile;

    [ObservableProperty]
    private bool _isSelected;

    [ObservableProperty]
    private FileItemType _fileType;

    [ObservableProperty]
    private string _extension = string.Empty;

    [ObservableProperty]
    private ObservableCollection<FileItemModel> _children = new();

    [ObservableProperty]
    private int _childCount;

    [ObservableProperty]
    private bool _isExpanded;

    [ObservableProperty]
    private FileItemModel? _parent;

    /// <summary>
    /// 格式化的文件大小
    /// </summary>
    public string SizeFormatted => FormatBytes(Size);

    /// <summary>
    /// 最后修改时间的格式化字符串
    /// </summary>
    public string LastModifiedFormatted => LastModified.ToString("yyyy-MM-dd HH:mm");

    /// <summary>
    /// 文件类型图标
    /// </summary>
    public string FileTypeIcon => FileType switch
    {
        FileItemType.Directory => IsExpanded ? "📂" : "📁",
        FileItemType.Image => "🖼️",
        FileItemType.Video => "🎬",
        FileItemType.Audio => "🎵",
        FileItemType.Document => "📄",
        FileItemType.Archive => "📦",
        FileItemType.Executable => "⚙️",
        FileItemType.System => "🔧",
        FileItemType.Temporary => "🗑️",
        _ => "📄"
    };

    /// <summary>
    /// 文件大小的相对颜色（基于大小）
    /// </summary>
    public string SizeColor => Size switch
    {
        > 1024 * 1024 * 1024 => "#D13438", // 红色 - 大于1GB
        > 100 * 1024 * 1024 => "#FFB900",  // 橙色 - 大于100MB
        > 10 * 1024 * 1024 => "#107C10",   // 绿色 - 大于10MB
        _ => "#6C757D"                      // 灰色 - 小文件
    };

    /// <summary>
    /// 是否为大文件（>100MB）
    /// </summary>
    public bool IsLargeFile => Size > 100 * 1024 * 1024;

    /// <summary>
    /// 从FileInfo创建FileItemModel
    /// </summary>
    public static FileItemModel FromFileInfo(FileInfo fileInfo)
    {
        var model = new FileItemModel
        {
            Name = fileInfo.Name,
            FullPath = fileInfo.FullName,
            Size = fileInfo.Length,
            LastModified = fileInfo.LastWriteTime,
            Created = fileInfo.CreationTime,
            Attributes = fileInfo.Attributes,
            IsDirectory = false,
            IsHidden = fileInfo.Attributes.HasFlag(FileAttributes.Hidden),
            IsSystemFile = fileInfo.Attributes.HasFlag(FileAttributes.System),
            Extension = fileInfo.Extension.ToLowerInvariant()
        };

        model.FileType = DetermineFileType(model.Extension, model.IsSystemFile);
        return model;
    }

    /// <summary>
    /// 从DirectoryInfo创建FileItemModel
    /// </summary>
    public static FileItemModel FromDirectoryInfo(DirectoryInfo directoryInfo)
    {
        var model = new FileItemModel
        {
            Name = directoryInfo.Name,
            FullPath = directoryInfo.FullName,
            Size = 0, // 目录大小需要单独计算
            LastModified = directoryInfo.LastWriteTime,
            Created = directoryInfo.CreationTime,
            Attributes = directoryInfo.Attributes,
            IsDirectory = true,
            IsHidden = directoryInfo.Attributes.HasFlag(FileAttributes.Hidden),
            IsSystemFile = directoryInfo.Attributes.HasFlag(FileAttributes.System),
            FileType = FileItemType.Directory
        };

        return model;
    }

    /// <summary>
    /// 确定文件类型
    /// </summary>
    private static FileItemType DetermineFileType(string extension, bool isSystemFile)
    {
        if (isSystemFile)
            return FileItemType.System;

        return extension switch
        {
            ".jpg" or ".jpeg" or ".png" or ".gif" or ".bmp" or ".tiff" or ".svg" or ".webp" => FileItemType.Image,
            ".mp4" or ".avi" or ".mkv" or ".mov" or ".wmv" or ".flv" or ".webm" or ".m4v" => FileItemType.Video,
            ".mp3" or ".wav" or ".flac" or ".aac" or ".ogg" or ".wma" or ".m4a" => FileItemType.Audio,
            ".pdf" or ".doc" or ".docx" or ".xls" or ".xlsx" or ".ppt" or ".pptx" or ".txt" or ".rtf" => FileItemType.Document,
            ".zip" or ".rar" or ".7z" or ".tar" or ".gz" or ".bz2" or ".xz" => FileItemType.Archive,
            ".exe" or ".msi" or ".bat" or ".cmd" or ".ps1" or ".dll" => FileItemType.Executable,
            ".tmp" or ".temp" or ".log" or ".cache" => FileItemType.Temporary,
            _ => FileItemType.Other
        };
    }

    /// <summary>
    /// 格式化字节数为可读字符串
    /// </summary>
    private static string FormatBytes(long bytes)
    {
        if (bytes == 0) return "0 B";

        string[] sizes = { "B", "KB", "MB", "GB", "TB" };
        int order = 0;
        double size = bytes;

        while (size >= 1024 && order < sizes.Length - 1)
        {
            order++;
            size /= 1024;
        }

        return $"{size:F1} {sizes[order]}";
    }

    /// <summary>
    /// 计算目录大小（递归）
    /// </summary>
    public async Task CalculateDirectorySizeAsync()
    {
        if (!IsDirectory) return;

        try
        {
            var directoryInfo = new DirectoryInfo(FullPath);
            long totalSize = 0;
            int fileCount = 0;

            await Task.Run(() =>
            {
                CalculateSize(directoryInfo, ref totalSize, ref fileCount);
            });

            Size = totalSize;
            ChildCount = fileCount;
        }
        catch (Exception)
        {
            // 处理访问权限问题
            Size = 0;
            ChildCount = 0;
        }
    }

    /// <summary>
    /// 递归计算目录大小
    /// </summary>
    private static void CalculateSize(DirectoryInfo directory, ref long totalSize, ref int fileCount)
    {
        try
        {
            // 计算文件大小
            foreach (var file in directory.GetFiles())
            {
                try
                {
                    totalSize += file.Length;
                    fileCount++;
                }
                catch (Exception)
                {
                    // 忽略无法访问的文件
                }
            }

            // 递归计算子目录
            foreach (var subDirectory in directory.GetDirectories())
            {
                try
                {
                    CalculateSize(subDirectory, ref totalSize, ref fileCount);
                }
                catch (Exception)
                {
                    // 忽略无法访问的目录
                }
            }
        }
        catch (Exception)
        {
            // 忽略无法访问的目录
        }
    }

    /// <summary>
    /// 加载子项
    /// </summary>
    public async Task LoadChildrenAsync()
    {
        if (!IsDirectory || Children.Any()) return;

        try
        {
            var directoryInfo = new DirectoryInfo(FullPath);
            var children = new ObservableCollection<FileItemModel>();

            await Task.Run(() =>
            {
                // 加载子目录
                foreach (var subDir in directoryInfo.GetDirectories().Take(1000)) // 限制数量防止UI阻塞
                {
                    try
                    {
                        var child = FromDirectoryInfo(subDir);
                        child.Parent = this;
                        children.Add(child);
                    }
                    catch (Exception)
                    {
                        // 忽略无法访问的目录
                    }
                }

                // 加载文件
                foreach (var file in directoryInfo.GetFiles().Take(1000)) // 限制数量防止UI阻塞
                {
                    try
                    {
                        var child = FromFileInfo(file);
                        child.Parent = this;
                        children.Add(child);
                    }
                    catch (Exception)
                    {
                        // 忽略无法访问的文件
                    }
                }
            });

            Children = children;
            ChildCount = Children.Count;
        }
        catch (Exception)
        {
            // 处理访问权限问题
            Children.Clear();
            ChildCount = 0;
        }
    }
}

/// <summary>
/// 文件类型枚举
/// </summary>
public enum FileItemType
{
    Directory,
    Image,
    Video,
    Audio,
    Document,
    Archive,
    Executable,
    System,
    Temporary,
    Other
}