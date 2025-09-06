using CommunityToolkit.Mvvm.ComponentModel;
using System.ComponentModel;

namespace SmartDiskManager.Models;

/// <summary>
/// 磁盘驱动器信息模型
/// </summary>
public partial class DriveInfoModel : ObservableObject
{
    [ObservableProperty]
    private string driveLetter = string.Empty;

    [ObservableProperty]
    private string driveLabel = string.Empty;

    [ObservableProperty]
    private string driveType = string.Empty;

    [ObservableProperty]
    private long totalSize;

    [ObservableProperty]
    private long freeSpace;

    [ObservableProperty]
    private long usedSpace;

    [ObservableProperty]
    private double usagePercentage;

    [ObservableProperty]
    private string fileSystem = string.Empty;

    [ObservableProperty]
    private bool isReady;

    [ObservableProperty]
    private bool isScanning;

    [ObservableProperty]
    private DateTime lastScanTime;

    public string DisplayName => string.IsNullOrEmpty(DriveLabel) 
        ? $"本地磁盘 ({DriveLetter})" 
        : $"{DriveLabel} ({DriveLetter})";

    public string TotalSizeText => FormatBytes(TotalSize);
    public string FreeSizeText => FormatBytes(FreeSpace);
    public string UsedSizeText => FormatBytes(UsedSpace);

    public void UpdateUsage()
    {
        UsedSpace = TotalSize - FreeSpace;
        UsagePercentage = TotalSize > 0 ? (double)UsedSpace / TotalSize * 100 : 0;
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