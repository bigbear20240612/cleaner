using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using Microsoft.UI.Xaml;
using SmartDiskManager.Services;
using SmartDiskManager.ViewModels;
using SmartDiskManager.Views;
using System;

namespace SmartDiskManager;

/// <summary>
/// 应用程序入口点
/// </summary>
public partial class App : Application
{
    private readonly IHost _host;

    public App()
    {
        this.InitializeComponent();

        // 配置依赖注入容器
        _host = Host.CreateDefaultBuilder()
            .ConfigureServices(ConfigureServices)
            .ConfigureLogging(logging =>
            {
                logging.ClearProviders();
                logging.AddDebug();
                logging.SetMinimumLevel(LogLevel.Information);
            })
            .Build();
    }

    /// <summary>
    /// 配置服务依赖注入
    /// </summary>
    private void ConfigureServices(IServiceCollection services)
    {
        // 注册服务
        services.AddSingleton<IDiskScanService, DiskScanService>();
        services.AddSingleton<ICleanupService, CleanupService>();
        services.AddSingleton<ISystemProtectionService, SystemProtectionService>();

        // 注册ViewModels
        services.AddTransient<MainViewModel>();
        services.AddTransient<VisualizationViewModel>();
        services.AddTransient<FileListViewModel>();

        // 注册Views
        services.AddTransient<MainWindow>();
    }

    /// <summary>
    /// 应用程序启动时调用
    /// </summary>
    protected override async void OnLaunched(Microsoft.UI.Xaml.LaunchActivatedEventArgs args)
    {
        try
        {
            // 启动服务容器
            await _host.StartAsync();

            // 创建并显示主窗口
            var mainWindow = _host.Services.GetRequiredService<MainWindow>();
            mainWindow.Activate();
        }
        catch (Exception ex)
        {
            // 记录启动失败错误
            var logger = _host.Services.GetService<ILogger<App>>();
            logger?.LogError(ex, "应用程序启动失败");
            
            // 可以在此处显示错误对话框
            throw;
        }
    }

    /// <summary>
    /// 获取服务实例
    /// </summary>
    public static T GetService<T>() where T : class
    {
        var app = Application.Current as App;
        return app?._host.Services.GetService<T>() ?? throw new InvalidOperationException($"服务 {typeof(T).Name} 未注册");
    }

    /// <summary>
    /// 应用程序退出时清理资源
    /// </summary>
    protected override async void OnLaunching(Microsoft.UI.Xaml.LaunchActivatedEventArgs args)
    {
        base.OnLaunching(args);
    }

    /// <summary>
    /// 清理资源
    /// </summary>
    public async void Dispose()
    {
        if (_host != null)
        {
            await _host.StopAsync();
            _host.Dispose();
        }
    }
}