using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using Microsoft.Win32;

namespace S5Tweaks.Services;

public sealed class InstalledAppsDiscoveryService
{
	public IReadOnlyList<DiscoveredApp> Discover()
	{
		Dictionary<string, DiscoveredApp> map = new Dictionary<string, DiscoveredApp>(StringComparer.OrdinalIgnoreCase);
		HashSet<string> running = (from n in Process.GetProcesses().Select(delegate(Process p)
			{
				try
				{
					return p.ProcessName;
				}
				catch
				{
					return "";
				}
			})
			where n.Length > 0
			select n).ToHashSet<string>(StringComparer.OrdinalIgnoreCase);
		ScanUninstall(Registry.LocalMachine, "SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Uninstall", Add);
		ScanUninstall(Registry.LocalMachine, "SOFTWARE\\WOW6432Node\\Microsoft\\Windows\\CurrentVersion\\Uninstall", Add);
		ScanUninstall(Registry.CurrentUser, "SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Uninstall", Add);
		foreach (string item in running.OrderBy((string x) => x))
		{
			if (!IsSystemProcess(item))
			{
				Add(item, "Running now", item);
			}
		}
		try
		{
			string text = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.CommonStartMenu), "Programs");
			if (Directory.Exists(text))
			{
				ScanShortcuts(text, Add);
			}
			string text2 = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.StartMenu), "Programs");
			if (Directory.Exists(text2))
			{
				ScanShortcuts(text2, Add);
			}
		}
		catch
		{
		}
		return map.Values.OrderByDescending((DiscoveredApp a) => a.IsRunning).ThenBy<DiscoveredApp, string>((DiscoveredApp a) => a.Name, StringComparer.OrdinalIgnoreCase).ToList();
		void Add(string name, string source, string? proc = null)
		{
			name = name.Trim();
			if (name.Length >= 2 && !name.Contains("Microsoft Visual C++", StringComparison.OrdinalIgnoreCase) && !name.Contains("Update for", StringComparison.OrdinalIgnoreCase))
			{
				string key = name.ToLowerInvariant();
				string text3 = proc ?? GuessProcessName(name);
				bool flag = !string.IsNullOrEmpty(text3) && running.Contains(text3);
				if (map.TryGetValue(key, out DiscoveredApp value))
				{
					if (flag)
					{
						value.IsRunning = true;
					}
				}
				else
				{
					map[key] = new DiscoveredApp
					{
						Name = name,
						Source = source,
						ProcessName = text3,
						IsRunning = flag
					};
				}
			}
		}
	}

	private static void ScanUninstall(RegistryKey root, string subPath, Action<string, string, string?> add)
	{
		try
		{
			using RegistryKey registryKey = root.OpenSubKey(subPath);
			if (registryKey == null)
			{
				return;
			}
			string[] subKeyNames = registryKey.GetSubKeyNames();
			foreach (string name in subKeyNames)
			{
				using RegistryKey registryKey2 = registryKey.OpenSubKey(name);
				string text = registryKey2?.GetValue("DisplayName") as string;
				if (!string.IsNullOrWhiteSpace(text))
				{
					string arg = GuessProcessFromPath(registryKey2?.GetValue("InstallLocation") as string) ?? GuessProcessName(text);
					add(text, "Installed", arg);
				}
			}
		}
		catch
		{
		}
	}

	private static void ScanShortcuts(string dir, Action<string, string, string?> add)
	{
		foreach (string item in Directory.EnumerateFiles(dir, "*.lnk", SearchOption.AllDirectories))
		{
			string fileNameWithoutExtension = Path.GetFileNameWithoutExtension(item);
			if (!string.IsNullOrWhiteSpace(fileNameWithoutExtension))
			{
				add(fileNameWithoutExtension, "Start menu", GuessProcessName(fileNameWithoutExtension));
			}
		}
	}

	private static string? GuessProcessFromPath(string? path)
	{
		if (string.IsNullOrWhiteSpace(path) || !Directory.Exists(path))
		{
			return null;
		}
		try
		{
			string text = Directory.EnumerateFiles(path, "*.exe", SearchOption.TopDirectoryOnly).FirstOrDefault();
			if (text != null)
			{
				return Path.GetFileNameWithoutExtension(text);
			}
		}
		catch
		{
		}
		return null;
	}

	private static string? GuessProcessName(string display)
	{
		string text = display.Split(new char[3] { ' ', '(', '[' }, StringSplitOptions.RemoveEmptyEntries).FirstOrDefault();
		if (string.IsNullOrWhiteSpace(text))
		{
			return null;
		}
		if (text.Length > 32)
		{
			return null;
		}
		return text.Replace(" ", "");
	}

	private static bool IsSystemProcess(string name)
	{
		switch (name)
		{
		case "System":
		case "sihost":
		case "Idle":
		case "smss":
		case "explorer":
		case "services":
		case "5sTweaks":
		case "Registry":
		case "csrss":
		case "lsass":
		case "svchost":
		case "wininit":
		case "conhost":
		case "dllhost":
		case "dwm":
		case "fontdrvhost":
		case "RuntimeBroker":
		case "SearchHost":
			return true;
		default:
			return false;
		}
	}
}
