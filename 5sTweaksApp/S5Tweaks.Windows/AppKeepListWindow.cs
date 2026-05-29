using System;
using System.CodeDom.Compiler;
using System.Collections.Generic;
using System.Collections.ObjectModel;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text.Json;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Data;
using System.Windows.Markup;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public class AppKeepListWindow : Window, IComponentConnector
{
	private readonly string _path = Path.Combine(AppPaths.DataRoot, "apps-keep-list.json");

	private readonly ObservableCollection<KeepAppRow> _rows = new ObservableCollection<KeepAppRow>();

	private readonly InstalledAppsDiscoveryService _discovery = new InstalledAppsDiscoveryService();

	private ICollectionView? _view;

	internal TextBox TxtSearch;

	internal TextBlock TxtSelectedCount;

	internal ListView LstApps;

	internal Button BtnSelectRunning;

	internal Button BtnClear;

	internal Button BtnRefresh;

	internal Button BtnSave;

	private bool _contentLoaded;

	private static HashSet<string> DefaultKeepTokens => new HashSet<string>
	{
		"Discord", "Cursor", "Brave", "Steam", "FiveM", "GTA", "Rockstar", "NVIDIA", "AMD", "Snipping",
		"Epic", "ChatGPT", "Claude", "OpenAI"
	};

	public AppKeepListWindow()
	{
		InitializeComponent();
		_view = CollectionViewSource.GetDefaultView(_rows);
		_view.Filter = FilterRow;
		LstApps.ItemsSource = _view;
		Load();
		UpdateCount();
		TxtSearch.TextChanged += delegate
		{
			_view?.Refresh();
		};
		BtnSelectRunning.Click += delegate
		{
			foreach (KeepAppRow item in _rows.Where((KeepAppRow x) => x.IsRunning))
			{
				item.IsKept = true;
			}
			UpdateCount();
		};
		BtnClear.Click += delegate
		{
			foreach (KeepAppRow row in _rows)
			{
				row.IsKept = false;
			}
			ApplyDefaultKeeps();
			UpdateCount();
		};
		BtnRefresh.Click += delegate
		{
			Load();
		};
		BtnSave.Click += delegate
		{
			Save();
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

	private void Load()
	{
		HashSet<string> hashSet = LoadKeptSet();
		IReadOnlyList<DiscoveredApp> readOnlyList = _discovery.Discover();
		_rows.Clear();
		foreach (DiscoveredApp a in readOnlyList)
		{
			KeepAppRow keepAppRow = new KeepAppRow
			{
				Name = a.Name,
				Source = a.Source,
				ProcessName = a.ProcessName,
				IsRunning = a.IsRunning,
				IsKept = (hashSet.Contains(a.Name) || hashSet.Contains(a.ProcessName ?? "") || DefaultKeepTokens.Any((string t) => a.Name.Contains(t, StringComparison.OrdinalIgnoreCase) || (a.ProcessName?.Contains(t, StringComparison.OrdinalIgnoreCase) ?? false)))
			};
			keepAppRow.PropertyChanged += delegate
			{
				UpdateCount();
			};
			_rows.Add(keepAppRow);
		}
		_view?.Refresh();
		UpdateCount();
	}

	private void ApplyDefaultKeeps()
	{
		foreach (KeepAppRow r in _rows)
		{
			if (DefaultKeepTokens.Any((string t) => r.Name.Contains(t, StringComparison.OrdinalIgnoreCase)))
			{
				r.IsKept = true;
			}
		}
	}

	private HashSet<string> LoadKeptSet()
	{
		HashSet<string> hashSet = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
		if (!File.Exists(_path))
		{
			return hashSet;
		}
		using JsonDocument jsonDocument = JsonDocument.Parse(File.ReadAllText(_path));
		if (jsonDocument.RootElement.TryGetProperty("processNames", out var value))
		{
			foreach (JsonElement item in value.EnumerateArray())
			{
				string text = item.GetString();
				if (!string.IsNullOrWhiteSpace(text))
				{
					hashSet.Add(text);
				}
			}
		}
		return hashSet;
	}

	private void UpdateCount()
	{
		int value = _rows.Count((KeepAppRow r) => r.IsKept);
		TxtSelectedCount.Text = $"{value} kept";
	}

	private void Save()
	{
		HashSet<string> hashSet = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
		foreach (KeepAppRow item in _rows.Where((KeepAppRow x) => x.IsKept))
		{
			if (!string.IsNullOrWhiteSpace(item.ProcessName))
			{
				hashSet.Add(item.ProcessName);
			}
			hashSet.Add(item.Name);
		}
		foreach (string defaultKeepToken in DefaultKeepTokens)
		{
			hashSet.Add(defaultKeepToken);
		}
		List<string> list = hashSet.OrderBy<string, string>((string x) => x, StringComparer.OrdinalIgnoreCase).ToList();
		using JsonDocument jsonDocument = JsonDocument.Parse(File.Exists(_path) ? File.ReadAllText(_path) : "{}");
		List<string> list2 = new List<string>();
		if (jsonDocument.RootElement.TryGetProperty("startupRunKeys", out var value))
		{
			foreach (JsonElement item2 in value.EnumerateArray())
			{
				string text = item2.GetString();
				if (!string.IsNullOrWhiteSpace(text))
				{
					list2.Add(text);
				}
			}
		}
		foreach (string n in list)
		{
			if (!list2.Any((string s) => s.Contains(n, StringComparison.OrdinalIgnoreCase)))
			{
				list2.Add(n);
			}
		}
		JsonElement value3;
		JsonElement value4;
		JsonElement value5;
		var value2 = new
		{
			description = "Apps 5s Tweaks will NEVER stop, uninstall, or remove from startup",
			processNames = list,
			startupRunKeys = list2.Distinct<string>(StringComparer.OrdinalIgnoreCase).ToList(),
			packagePatterns = (jsonDocument.RootElement.TryGetProperty("packagePatterns", out value3) ? (from e in value3.EnumerateArray()
				select e.GetString() into s
				where s != null
				select s).ToList() : new List<string>()),
			neverUninstallPatterns = (jsonDocument.RootElement.TryGetProperty("neverUninstallPatterns", out value4) ? (from e in value4.EnumerateArray()
				select e.GetString() into s
				where s != null
				select s).ToList() : new List<string>()),
			forceRemovePatterns = (jsonDocument.RootElement.TryGetProperty("forceRemovePatterns", out value5) ? (from e in value5.EnumerateArray()
				select e.GetString() into s
				where s != null
				select s).ToList() : new List<string>())
		};
		File.WriteAllText(_path, JsonSerializer.Serialize(value2, new JsonSerializerOptions
		{
			WriteIndented = true
		}));
		MessageBox.Show($"Saved {list.Count} protected apps/processes.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Asterisk);
		Close();
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/appkeeplistwindow.xaml", UriKind.Relative);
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
			TxtSelectedCount = (TextBlock)target;
			break;
		case 3:
			LstApps = (ListView)target;
			break;
		case 4:
			BtnSelectRunning = (Button)target;
			break;
		case 5:
			BtnClear = (Button)target;
			break;
		case 6:
			BtnRefresh = (Button)target;
			break;
		case 7:
			BtnSave = (Button)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
