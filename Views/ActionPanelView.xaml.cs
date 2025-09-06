using Microsoft.UI.Xaml.Controls;
using SmartDiskManager.ViewModels;
using System.Linq;

namespace SmartDiskManager.Views;

public sealed partial class ActionPanelView : UserControl
{
    public MainViewModel ViewModel => (MainViewModel)DataContext;

    public ActionPanelView()
    {
        this.InitializeComponent();
    }

    public int GetTotalSuggestionsCount()
    {
        return ViewModel?.SuggestionGroups?.Sum(g => g.Suggestions.Count) ?? 0;
    }

    public string GetTotalPotentialSpace()
    {
        var totalBytes = ViewModel?.SuggestionGroups?.Sum(g => g.TotalPotentialSpace) ?? 0;
        return FormatBytes(totalBytes);
    }

    public int GetTotalFileCount()
    {
        return ViewModel?.SuggestionGroups?.Sum(g => g.TotalFileCount) ?? 0;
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