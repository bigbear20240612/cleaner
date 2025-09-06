using SmartDiskManager.Models;
using System;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;

namespace SmartDiskManager.Services;

/// <summary>
/// 磁盘扫描服务接口
/// </summary>
public interface IDiskScanService
{
    /// <summary>
    /// 扫描进度事件
    /// </summary>
    event EventHandler<ScanProgressEventArgs>? ScanProgressChanged;

    /// <summary>
    /// 扫描完成事件
    /// </summary>
    event EventHandler<ScanResultModel>? ScanCompleted;

    /// <summary>
    /// 获取系统中的所有可用驱动器
    /// </summary>
    /// <returns>驱动器信息列表</returns>
    Task<List<DriveInfoModel>> GetAvailableDrivesAsync();

    /// <summary>
    /// 开始扫描指定驱动器
    /// </summary>
    /// <param name="driveInfo">要扫描的驱动器</param>
    /// <param name="cancellationToken">取消令牌</param>
    /// <returns>扫描结果</returns>
    Task<ScanResultModel> StartScanAsync(DriveInfoModel driveInfo, CancellationToken cancellationToken = default);

    /// <summary>
    /// 停止当前扫描
    /// </summary>
    Task StopScanAsync();

    /// <summary>
    /// 获取最近的扫描结果
    /// </summary>
    /// <returns>最近的扫描结果</returns>
    ScanResultModel? GetLatestScanResult();

    /// <summary>
    /// 清除缓存
    /// </summary>
    Task ClearCacheAsync();
}

/// <summary>
/// 扫描进度事件参数
/// </summary>
public class ScanProgressEventArgs : EventArgs
{
    public int ProgressPercentage { get; set; }
    public long ScannedFiles { get; set; }
    public long ScannedDirectories { get; set; }
    public string CurrentPath { get; set; } = string.Empty;
    public long TotalSize { get; set; }
    public TimeSpan ElapsedTime { get; set; }
    public string Status { get; set; } = string.Empty;
}