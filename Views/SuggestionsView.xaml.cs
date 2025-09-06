using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using SmartDiskManager.Models;
using System.Collections.ObjectModel;
using System.Linq;
using System.Windows.Input;

namespace SmartDiskManager.Views;

public sealed partial class SuggestionsView : UserControl
{
    public static readonly DependencyProperty SuggestionGroupsProperty =
        DependencyProperty.Register(
            nameof(SuggestionGroups),
            typeof(ObservableCollection<CleanupSuggestionGroup>),
            typeof(SuggestionsView),
            new PropertyMetadata(null));

    public static readonly DependencyProperty ExecuteCleanupCommandProperty =
        DependencyProperty.Register(
            nameof(ExecuteCleanupCommand),
            typeof(ICommand),
            typeof(SuggestionsView),
            new PropertyMetadata(null));

    public ObservableCollection<CleanupSuggestionGroup> SuggestionGroups
    {
        get => (ObservableCollection<CleanupSuggestionGroup>)GetValue(SuggestionGroupsProperty);
        set => SetValue(SuggestionGroupsProperty, value);
    }

    public ICommand ExecuteCleanupCommand
    {
        get => (ICommand)GetValue(ExecuteCleanupCommandProperty);
        set => SetValue(ExecuteCleanupCommandProperty, value);
    }

    public SuggestionsView()
    {
        this.InitializeComponent();
    }

    public int GetTotalSuggestionsCount()
    {
        return SuggestionGroups?.Sum(g => g.Suggestions.Count) ?? 0;
    }

    public string GetTotalPotentialSpace()
    {
        var totalBytes = SuggestionGroups?.Sum(g => g.TotalPotentialSpace) ?? 0;
        return FormatBytes(totalBytes);
    }

    public int GetTotalFileCount()
    {
        return SuggestionGroups?.Sum(g => g.TotalFileCount) ?? 0;
    }

    private void SelectAllButton_Click(object sender, RoutedEventArgs e)
    {
        if (SuggestionGroups == null) return;

        foreach (var group in SuggestionGroups)
        {
            group.SelectAll(true);
        }
    }

    private void SelectNoneButton_Click(object sender, RoutedEventArgs e)
    {
        if (SuggestionGroups == null) return;

        foreach (var group in SuggestionGroups)
        {
            group.SelectAll(false);
        }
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