using System;
using System.CodeDom.Compiler;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.Globalization;
using System.Linq;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using System.Windows.Media;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public class AppliedTweaksWindow : Window, IComponentConnector
{
	private readonly AppliedTweaksService _appliedSvc = new AppliedTweaksService();

	private readonly TweakExecutorService _executor;

	private readonly TerminalLogService _log;

	private readonly List<(CheckBox Chk, AppliedTweakEntry Entry)> _rows = new List<(CheckBox, AppliedTweakEntry)>();

	internal TextBlock TxtHint;

	internal StackPanel EntriesPanel;

	internal Button BtnEditSelection;

	internal Button BtnRevertSelected;

	internal Button BtnRevertAll;

	internal Button BtnClose;

	private bool _contentLoaded;

	public event Action<IReadOnlyList<string>>? RequestEditSelection;

	public event Action<string>? RequestLogLine;

	public AppliedTweaksWindow(TweakExecutorService executor, TerminalLogService log)
	{
		_executor = executor;
		_log = log;
		InitializeComponent();
		BtnClose.Click += delegate
		{
			Close();
		};
		BtnRevertAll.Click += async delegate
		{
			await RevertAllAsync();
		};
		BtnRevertSelected.Click += async delegate
		{
			await RevertSelectedAsync();
		};
		BtnEditSelection.Click += OnEditSelection;
		base.Loaded += delegate
		{
			RefreshList();
		};
	}

	private void RefreshList()
	{
		EntriesPanel.Children.Clear();
		_rows.Clear();
		IReadOnlyList<AppliedTweakEntry> activeEntries = _appliedSvc.GetActiveEntries();
		if (activeEntries.Count == 0)
		{
			EntriesPanel.Children.Add(new TextBlock
			{
				Text = "No active applied tweaks recorded yet.\n\nApply packs from Home or All tweaks — they appear here after a successful apply.",
				TextWrapping = TextWrapping.Wrap,
				Foreground = (Brush)FindResource("BrushTextMuted"),
				Margin = new Thickness(8.0)
			});
			BtnRevertAll.IsEnabled = false;
			BtnRevertSelected.IsEnabled = false;
			BtnEditSelection.IsEnabled = false;
			return;
		}
		BtnRevertAll.IsEnabled = true;
		BtnRevertSelected.IsEnabled = true;
		BtnEditSelection.IsEnabled = true;
		foreach (AppliedTweakEntry item in activeEntries)
		{
			Border border = new Border
			{
				Margin = new Thickness(0.0, 0.0, 0.0, 6.0),
				Padding = new Thickness(10.0, 8.0, 10.0, 8.0),
				CornerRadius = new CornerRadius(8.0),
				Background = (Brush)FindResource("BrushRow"),
				BorderBrush = (Brush)FindResource("BrushBorder"),
				BorderThickness = new Thickness(1.0)
			};
			Grid grid = new Grid();
			grid.ColumnDefinitions.Add(new ColumnDefinition
			{
				Width = GridLength.Auto
			});
			grid.ColumnDefinitions.Add(new ColumnDefinition
			{
				Width = new GridLength(1.0, GridUnitType.Star)
			});
			CheckBox checkBox = new CheckBox
			{
				IsChecked = true,
				Margin = new Thickness(0.0, 0.0, 10.0, 0.0),
				VerticalAlignment = VerticalAlignment.Center
			};
			StackPanel stackPanel = new StackPanel();
			stackPanel.Children.Add(new TextBlock
			{
				Text = item.Name,
				FontWeight = FontWeights.SemiBold,
				Foreground = (Brush)FindResource("BrushText")
			});
			stackPanel.Children.Add(new TextBlock
			{
				Text = item.Id + " · " + FormatWhen(item.AppliedUtc),
				FontSize = 10.0,
				Foreground = (Brush)FindResource("BrushTextMuted"),
				Margin = new Thickness(0.0, 3.0, 0.0, 0.0)
			});
			Grid.SetColumn(checkBox, 0);
			Grid.SetColumn(stackPanel, 1);
			grid.Children.Add(checkBox);
			grid.Children.Add(stackPanel);
			border.Child = grid;
			EntriesPanel.Children.Add(border);
			_rows.Add((checkBox, item));
		}
	}

	private static string FormatWhen(string utc)
	{
		if (!DateTime.TryParse(utc, null, DateTimeStyles.RoundtripKind, out var result))
		{
			return utc;
		}
		return result.ToLocalTime().ToString("g");
	}

	private void OnEditSelection(object sender, RoutedEventArgs e)
	{
		List<string> list = (from r in _rows
			where r.Chk.IsChecked == true
			select r.Entry.Id).ToList();
		if (list.Count == 0)
		{
			list = _rows.Select<(CheckBox, AppliedTweakEntry), string>(((CheckBox Chk, AppliedTweakEntry Entry) r) => r.Entry.Id).ToList();
		}
		this.RequestEditSelection?.Invoke(list);
		base.DialogResult = true;
		Close();
	}

	private async Task RevertSelectedAsync()
	{
		List<string> list = (from r in _rows
			where r.Chk.IsChecked == true
			select r.Entry.Id).ToList();
		if (list.Count == 0)
		{
			MessageBox.Show("Select at least one applied tweak to revert.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Asterisk);
		}
		else if (MessageBox.Show($"Revert registry backups from the last apply sessions?\n\nSelected: {list.Count} pack(s)\n\nThis does not reinstall removed apps. Reboot after.", "5s Tweaks — Revert selected", MessageBoxButton.YesNo, MessageBoxImage.Exclamation) == MessageBoxResult.Yes)
		{
			await RunRevertAsync(revertAll: false, list);
		}
	}

	private async Task RevertAllAsync()
	{
		IReadOnlyList<AppliedTweakEntry> activeEntries = _appliedSvc.GetActiveEntries();
		if (activeEntries.Count != 0 && MessageBox.Show($"Remove ALL currently applied tweaks?\n\nThis restores every registry backup in Backups ({activeEntries.Count} pack(s) tracked).\n\nRemoved apps stay removed. Reboot strongly recommended.", "5s Tweaks — Remove all", MessageBoxButton.YesNo, MessageBoxImage.Exclamation) == MessageBoxResult.Yes)
		{
			await RunRevertAsync(revertAll: true, activeEntries.Select((AppliedTweakEntry e) => e.Id).ToList());
		}
	}

	private async Task RunRevertAsync(bool revertAll, IReadOnlyList<string> ids)
	{
		BtnRevertAll.IsEnabled = false;
		BtnRevertSelected.IsEnabled = false;
		try
		{
			this.RequestLogLine?.Invoke(revertAll ? "[Revert] Remove ALL — restoring backups…" : "[Revert] Reverting selected session…");
			if (!revertAll)
			{
				await _executor.RevertSessionBackupsAsync();
			}
			else
			{
				await _executor.RevertAllBackupsAsync();
			}
			if (revertAll)
			{
				_appliedSvc.MarkAllReverted();
			}
			else
			{
				_appliedSvc.MarkReverted(ids);
			}
			this.RequestLogLine?.Invoke("[Revert] Complete — reboot once.");
			MessageBox.Show("Registry & service values were restored from backups.\n\nReboot once. Removed apps are not reinstalled automatically.", "5s Tweaks — Reverted", MessageBoxButton.OK, MessageBoxImage.Asterisk);
			RefreshList();
		}
		catch (Exception ex)
		{
			AppLogger.Write("Revert failed", ex);
			MessageBox.Show("Revert failed:\n" + ex.Message, "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
		}
		finally
		{
			BtnRevertAll.IsEnabled = _appliedSvc.GetActiveEntries().Count > 0;
			BtnRevertSelected.IsEnabled = BtnRevertAll.IsEnabled;
		}
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/appliedtweakswindow.xaml", UriKind.Relative);
			Application.LoadComponent(this, resourceLocator);
		}
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	[EditorBrowsable(EditorBrowsableState.Never)]
	void IComponentConnector.Connect(int connectionId, object target)
	{
		switch (connectionId)
		{
		case 1:
			TxtHint = (TextBlock)target;
			break;
		case 2:
			EntriesPanel = (StackPanel)target;
			break;
		case 3:
			BtnEditSelection = (Button)target;
			break;
		case 4:
			BtnRevertSelected = (Button)target;
			break;
		case 5:
			BtnRevertAll = (Button)target;
			break;
		case 6:
			BtnClose = (Button)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
