using CommunityToolkit.Mvvm.ComponentModel;
using System;
using System.Collections.ObjectModel;
using System.IO;

namespace SmartDiskManager.Models;

/// <summary>
/// 磁盘驱动器信息模型
/// </summary>
public partial class DriveInfoModel : ObservableObject
{
    [ObservableProperty]
    private string _name = string.Empty;

    [ObservableProperty]
    private string _letter = string.Empty;

    [ObservableProperty]
    private string _label = string.Empty;

    [ObservableProperty]
    private DriveType _driveType;

    [ObservableProperty]
    private long _totalSize;

    [ObservableProperty]
    private long _freeSpace;

    [ObservableProperty]
    private long _usedSpace;

    [ObservableProperty]
    private double _usagePercentage;

    [ObservableProperty]
    private bool _isReady;

    [ObservableProperty]
    private bool _isSelected;

    [ObservableProperty]
    private string _fileSystem = string.Empty;

    /// <summary>
    /// 已用空间的格式化字符串
    /// </summary>
    public string UsedSpaceFormatted => FormatBytes(UsedSpace);

    /// <summary>
    /// 总空间的格式化字符串
    /// </summary>
    public string TotalSizeFormatted => FormatBytes(TotalSize);

    /// <summary>
    /// 可用空间的格式化字符串
    /// </summary>
    public string FreeSpaceFormatted => FormatBytes(FreeSpace);

    /// <summary>
    /// 使用率的格式化字符串
    /// </summary>
    public string UsagePercentageFormatted => $"{UsagePercentage:F1}%";

    /// <summary>
    /// 磁盘类型图标
    /// </summary>
    public string DriveTypeIcon => DriveType switch
    {
        DriveType.Fixed => "💾",
        DriveType.Removable => "💿",
        DriveType.Network => "🌐",
        DriveType.CDRom => "📀",
        DriveType.Ram => "⚡",
        _ => "❓"
    };

    /// <summary>
    /// 从DriveInfo创建DriveInfoModel
    /// </summary>
    public static DriveInfoModel FromDriveInfo(DriveInfo driveInfo)
    {
        var model = new DriveInfoModel
        {
            Name = driveInfo.Name,
            Letter = driveInfo.Name[0].ToString(),
            DriveType = driveInfo.DriveType,
            IsReady = driveInfo.IsReady
        };

        if (driveInfo.IsReady)
        {
            try
            {
                model.Label = string.IsNullOrEmpty(driveInfo.VolumeLabel) 
                    ? GetDefaultLabel(driveInfo.DriveType)
                    : driveInfo.VolumeLabel;
                model.TotalSize = driveInfo.TotalSize;
                model.FreeSpace = driveInfo.AvailableFreeSpace;
                model.UsedSpace = model.TotalSize - model.FreeSpace;
                model.UsagePercentage = model.TotalSize > 0 
                    ? (double)model.UsedSpace / model.TotalSize * 100 
                    : 0;
                model.FileSystem = driveInfo.DriveFormat;
            }
            catch (Exception)
            {
                // 处理访问权限问题
                model.IsReady = false;
            }
        }

        return model;
    }

    /// <summary>
    /// 获取默认的磁盘标签
    /// </summary>
    private static string GetDefaultLabel(DriveType driveType) => driveType switch
    {
        DriveType.Fixed => "本地磁盘",
        DriveType.Removable => "可移动磁盘",
        DriveType.Network => "网络驱动器",
        DriveType.CDRom => "光驱",
        DriveType.Ram => "RAM磁盘",
        _ => "未知驱动器"
    };

    /// <summary>
    /// 格式化字节数为可读字符串
    /// </summary>
    private static string FormatBytes(long bytes)
    {
        if (bytes == 0) return "0 B";

        string[] sizes = { "B", "KB", "MB", "GB", "TB", "PB" };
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
    /// 更新磁盘使用信息
    /// </summary>
    public void UpdateUsageInfo()
    {
        if (!IsReady) return;

        try
        {
            var driveInfo = new DriveInfo(Name);
            if (driveInfo.IsReady)
            {
                TotalSize = driveInfo.TotalSize;
                FreeSpace = driveInfo.AvailableFreeSpace;
                UsedSpace = TotalSize - FreeSpace;
                UsagePercentage = TotalSize > 0 ? (double)UsedSpace / TotalSize * 100 : 0;
            }
        }
        catch (Exception)
        {
            IsReady = false;
        }
    }
}