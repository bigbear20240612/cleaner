using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using SmartDiskManager.ViewModels;

namespace SmartDiskManager;

/// <summary>
/// An empty window that can be used on its own or navigated to within a Frame.
/// </summary>
public sealed partial class MainWindow : Window
{
    public MainViewModel ViewModel { get; }

    public MainWindow()
    {
        this.InitializeComponent();
        
        // Get ViewModel from dependency injection
        ViewModel = App.GetService<MainViewModel>();
        
        // Set window properties
        Title = "智能磁盘管家 - Smart Disk Manager";
        ExtendsContentIntoTitleBar = true;
        SetTitleBar(null); // Use default title bar
    }
}