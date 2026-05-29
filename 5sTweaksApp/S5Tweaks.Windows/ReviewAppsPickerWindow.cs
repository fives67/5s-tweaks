using System;
using System.CodeDom.Compiler;
using System.Collections.Generic;
using System.Collections.ObjectModel;
using System.ComponentModel;
using System.Diagnostics;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Data;
using System.Windows.Markup;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public class ReviewAppsPickerWindow : Window, IComponentConnector
{
	private readonly AppReviewSelectionService _reviewSvc = new AppReviewSelectionService();

	private readonly InstalledAppsDiscoveryService _discovery = new InstalledAppsDiscoveryService();

	private readonly ObservableCollection<KeepAppRow> _rows = new ObservableCollection<KeepAppRow>();

	private ICollectionView? _view;

	private static readonly string[] BloatTokens = new string[20]
	{
		"Xbox", "Candy", "Clipchamp", "Teams", "Skype", "Your Phone", "Phone Link", "Copilot", "Paint", "Solitaire",
		"Mixed Reality", "Feedback", "Maps", "Weather", "Get Help", "Microsoft News", "Sticky Notes", "OneNote", "Zune", "Bing"
	};

	internal TextBox TxtSearch;

	internal TextBlock TxtCounts;

	internal ListView LstApps;

	internal Button BtnKeepRunning;

	internal Button BtnUncheckBloat;

	internal Button BtnRescan;

	internal Button BtnUseDefault;

	internal Button BtnCancel;

	internal Button BtnSave;

	private bool _contentLoaded;

	public bool SavedCustomList { get; private set; }

	private static string[] DefaultKeepTokens => new string[18]
	{
		"Discord", "Cursor", "Brave", "Steam", "FiveM", "GTA", "Rockstar", "NVIDIA", "AMD", "Intel",
		"GeForce", "Epic", "Riot", "Fortnite", "Snipping", "OpenAI", "ChatGPT", "Claude"
	};

	public ReviewAppsPickerWindow()
	{
		InitializeComponent();
		_view = CollectionViewSource.GetDefaultView(_rows);
		_view.Filter = FilterRow;
		LstApps.ItemsSource = _view;
		LoadRows();
		TxtSearch.TextChanged += delegate
		{
			_view?.Refresh();
		};
		BtnKeepRunning.Click += delegate
		{
			foreach (KeepAppRow item in _rows.Where((KeepAppRow x) => x.IsRunning))
			{
				item.IsKept = true;
			}
			UpdateCounts();
		};
		BtnUncheckBloat.Click += delegate
		{
			UncheckBloat();
		};
		BtnRescan.Click += delegate
		{
			LoadRows();
		};
		BtnUseDefault.Click += delegate
		{
			_reviewSvc.ClearSession();
			SavedCustomList = false;
			base.DialogResult = true;
			Close();
		};
		BtnCancel.Click += delegate
		{
			base.DialogResult = false;
			Close();
		};
		BtnSave.Click += delegate
		{
			SaveCustom();
		};
	}

	private bool FilterRow(object obj)
	{
		if (!(obj is KeepAppRow keepAppRow))
		{
			return false;
		}
		string text = TxtSearch.Text.Trim();
		if (text.Length == 0)
		{
			return true;
		}
		if (!keepAppRow.Name.Contains(text, StringComparison.OrdinalIgnoreCase))
		{
			return keepAppRow.ProcessName?.Contains(text, StringComparison.OrdinalIgnoreCase) ?? false;
		}
		return true;
	}

	private void LoadRows()
	{
		AppReviewSelection appReviewSelection = _reviewSvc.Load();
		HashSet<string> hashSet = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
		if (appReviewSelection.Active)
		{
			foreach (string keepDisplayName in appReviewSelection.KeepDisplayNames)
			{
				hashSet.Add(keepDisplayName);
			}
		}
		else
		{
			string[] defaultKeepTokens = DefaultKeepTokens;
			foreach (string item in defaultKeepTokens)
			{
				hashSet.Add(item);
			}
		}
		_rows.Clear();
		foreach (DiscoveredApp a in _discovery.Discover())
		{
			KeepAppRow keepAppRow = new KeepAppRow
			{
				Name = a.Name,
				Source = a.Source,
				ProcessName = a.ProcessName,
				IsRunning = a.IsRunning,
				IsKept = (appReviewSelection.Active ? (hashSet.Contains(a.Name) || hashSet.Contains(a.ProcessName ?? "")) : (DefaultKeepTokens.Any((string t) => a.Name.Contains(t, StringComparison.OrdinalIgnoreCase) || (a.ProcessName?.Contains(t, StringComparison.OrdinalIgnoreCase) ?? false)) || (a.IsRunning && !BloatTokens.Any((string b) => a.Name.Contains(b, StringComparison.OrdinalIgnoreCase)))))
			};
			keepAppRow.PropertyChanged += delegate
			{
				UpdateCounts();
			};
			_rows.Add(keepAppRow);
		}
		_view?.Refresh();
		UpdateCounts();
	}

	private void UncheckBloat()
	{
		foreach (KeepAppRow r in _rows)
		{
			if (BloatTokens.Any((string b) => r.Name.Contains(b, StringComparison.OrdinalIgnoreCase)))
			{
				r.IsKept = false;
			}
		}
		UpdateCounts();
	}

	private void UpdateCounts()
	{
		int num = _rows.Count((KeepAppRow r) => r.IsKept);
		int value = _rows.Count - num;
		TxtCounts.Text = $"{num} keep · {value} remove";
	}

	private void SaveCustom()
	{
		List<string> keepDisplayNames = (from r in _rows
			where r.IsKept
			select r.Name).ToList();
		List<string> removeDisplayNames = (from r in _rows
			where !r.IsKept
			select r.Name).ToList();
		_reviewSvc.Save(new AppReviewSelection
		{
			Active = true,
			KeepDisplayNames = keepDisplayNames,
			RemoveDisplayNames = removeDisplayNames
		});
		SavedCustomList = true;
		base.DialogResult = true;
		Close();
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/reviewappspickerwindow.xaml", UriKind.Relative);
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
			TxtSearch = (TextBox)target;
			break;
		case 2:
			TxtCounts = (TextBlock)target;
			break;
		case 3:
			LstApps = (ListView)target;
			break;
		case 4:
			BtnKeepRunning = (Button)target;
			break;
		case 5:
			BtnUncheckBloat = (Button)target;
			break;
		case 6:
			BtnRescan = (Button)target;
			break;
		case 7:
			BtnUseDefault = (Button)target;
			break;
		case 8:
			BtnCancel = (Button)target;
			break;
		case 9:
			BtnSave = (Button)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
