using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Text.Json;

namespace S5Tweaks.Services;

public static class ProcessAuditService
{
	private static HashSet<string> LoadKeepNames()
	{
		HashSet<string> hashSet = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
		try
		{
			if (!File.Exists(AppPaths.AppsKeepListFile))
			{
				return hashSet;
			}
			using JsonDocument jsonDocument = JsonDocument.Parse(File.ReadAllText(AppPaths.AppsKeepListFile));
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
		}
		catch
		{
		}
		hashSet.Add("5sTweaks");
		hashSet.Add("powershell");
		hashSet.Add("pwsh");
		return hashSet;
	}

	private static (HashSet<string> bloat, HashSet<string> core, HashSet<string> review) LoadDatabase()
	{
		HashSet<string> hashSet = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
		HashSet<string> hashSet2 = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
		HashSet<string> hashSet3 = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
		string path = Path.Combine(AppPaths.DataRoot, "process-bloat-database.json");
		if (!File.Exists(path))
		{
			return (bloat: hashSet, core: hashSet2, review: hashSet3);
		}
		try
		{
			JsonDocument doc = JsonDocument.Parse(File.ReadAllText(path));
			try
			{
				Read("bloat", hashSet);
				Read("windowsCore", hashSet2);
				Read("review", hashSet3);
			}
			finally
			{
				if (doc != null)
				{
					((IDisposable)doc).Dispose();
				}
			}
			void Read(string prop, HashSet<string> set)
			{
				if (!doc.RootElement.TryGetProperty(prop, out var value))
				{
					return;
				}
				foreach (JsonElement item in value.EnumerateArray())
				{
					string text = item.GetString();
					if (!string.IsNullOrWhiteSpace(text))
					{
						set.Add(text);
					}
				}
			}
		}
		catch
		{
		}
		return (bloat: hashSet, core: hashSet2, review: hashSet3);
	}

	private static string Categorize(string name, HashSet<string> keep, HashSet<string> bloat, HashSet<string> core, HashSet<string> review)
	{
		foreach (string item in keep)
		{
			if (name.Contains(item, StringComparison.OrdinalIgnoreCase))
			{
				return "Keep";
			}
		}
		if (core.Contains(name))
		{
			return "Windows core";
		}
		foreach (string item2 in core)
		{
			if (name.Equals(item2, StringComparison.OrdinalIgnoreCase))
			{
				return "Windows core";
			}
		}
		if (bloat.Contains(name))
		{
			return "Bloat";
		}
		foreach (string item3 in bloat)
		{
			if (name.StartsWith(item3, StringComparison.OrdinalIgnoreCase))
			{
				return "Bloat";
			}
		}
		if (review.Contains(name))
		{
			return "Review";
		}
		bool flag;
		switch (name)
		{
		case "svchost":
		case "dllhost":
		case "conhost":
			flag = true;
			break;
		default:
			flag = false;
			break;
		}
		if (flag)
		{
			return "Windows core";
		}
		return "Unknown";
	}

	public static ProcessAuditSummary Scan()
	{
		HashSet<string> keep = LoadKeepNames();
		(HashSet<string> bloat, HashSet<string> core, HashSet<string> review) tuple = LoadDatabase();
		HashSet<string> item = tuple.bloat;
		HashSet<string> item2 = tuple.core;
		HashSet<string> item3 = tuple.review;
		List<ProcessAuditEntry> list = new List<ProcessAuditEntry>();
		int num = 0;
		int num2 = 0;
		Process[] processes = Process.GetProcesses();
		foreach (Process process in processes)
		{
			try
			{
				string processName = process.ProcessName;
				string text = Categorize(processName, keep, item, item2, item3);
				double ramMb = Math.Round((double)process.WorkingSet64 / 1024.0 / 1024.0, 1);
				if (text == "Bloat")
				{
					num++;
				}
				if (text == "Keep")
				{
					num2++;
				}
				list.Add(new ProcessAuditEntry
				{
					Name = processName,
					Pid = process.Id,
					Category = text,
					RamMb = ramMb,
					CanKill = (text == "Bloat" && !(processName == "RuntimeBroker") && !(processName == "explorer"))
				});
			}
			catch
			{
			}
			finally
			{
				process.Dispose();
			}
		}
		Dictionary<string, int> order = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase)
		{
			["Bloat"] = 0,
			["Review"] = 1,
			["Unknown"] = 2,
			["Keep"] = 3,
			["Windows core"] = 4
		};
		list.Sort(delegate(ProcessAuditEntry a, ProcessAuditEntry b)
		{
			int valueOrDefault = order.GetValueOrDefault(a.Category, 9);
			int valueOrDefault2 = order.GetValueOrDefault(b.Category, 9);
			int num3 = valueOrDefault.CompareTo(valueOrDefault2);
			return (num3 == 0) ? string.Compare(a.Name, b.Name, StringComparison.OrdinalIgnoreCase) : num3;
		});
		return new ProcessAuditSummary
		{
			Total = list.Count,
			BloatCount = num,
			KeepCount = num2,
			Entries = list
		};
	}

	public static string? TryReadReportPath()
	{
		if (!File.Exists(Path.Combine(AppPaths.ConfigRoot, "process-intel-report.json")))
		{
			return null;
		}
		return Path.Combine(AppPaths.ConfigRoot, "process-intel-report.json");
	}
}
