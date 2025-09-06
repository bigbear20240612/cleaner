using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using SmartDiskManager.Models;
using SmartDiskManager.ViewModels;

namespace SmartDiskManager.Views;

public sealed partial class FileListView : UserControl
{
    public static readonly DependencyProperty ScanResultProperty =
        DependencyProperty.Register(
            nameof(ScanResult),
            typeof(ScanResultModel),
            typeof(FileListView),
            new PropertyMetadata(null, OnScanResultChanged));

    public ScanResultModel ScanResult
    {
        get => (ScanResultModel)GetValue(ScanResultProperty);
        set => SetValue(ScanResultProperty, value);
    }

    public FileListViewModel ViewModel { get; }

    public FileListView()
    {
        this.InitializeComponent();
        ViewModel = new FileListViewModel(
            App.GetService<Microsoft.Extensions.Logging.ILogger<FileListViewModel>>());
        DataContext = ViewModel;
    }

    private static void OnScanResultChanged(DependencyObject d, DependencyPropertyChangedEventArgs e)
    {
        if (d is FileListView view)
        {
            view.ViewModel.LoadFileItems(e.NewValue as ScanResultModel);
        }
    }
}