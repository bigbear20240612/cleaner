using Microsoft.UI.Xaml.Controls;
using SmartDiskManager.ViewModels;

namespace SmartDiskManager.Views;

public sealed partial class DriveSelectorView : UserControl
{
    public MainViewModel ViewModel => (MainViewModel)DataContext;

    public DriveSelectorView()
    {
        this.InitializeComponent();
    }
}