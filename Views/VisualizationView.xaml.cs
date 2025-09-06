using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using SmartDiskManager.Models;
using SmartDiskManager.ViewModels;

namespace SmartDiskManager.Views;

public sealed partial class VisualizationView : UserControl
{
    public static readonly DependencyProperty ScanResultProperty =
        DependencyProperty.Register(
            nameof(ScanResult),
            typeof(ScanResultModel),
            typeof(VisualizationView),
            new PropertyMetadata(null, OnScanResultChanged));

    public ScanResultModel ScanResult
    {
        get => (ScanResultModel)GetValue(ScanResultProperty);
        set => SetValue(ScanResultProperty, value);
    }

    public VisualizationViewModel ViewModel { get; }

    public VisualizationView()
    {
        this.InitializeComponent();
        ViewModel = new VisualizationViewModel(
            App.GetService<Microsoft.Extensions.Logging.ILogger<VisualizationViewModel>>());
        DataContext = ViewModel;
    }

    private static void OnScanResultChanged(DependencyObject d, DependencyPropertyChangedEventArgs e)
    {
        if (d is VisualizationView view)
        {
            view.ViewModel.UpdateScanResult(e.NewValue as ScanResultModel);
        }
    }
}