using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.Json;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public sealed class AppliedTweaksService
{
	private static string HistoryPath => Path.Combine(AppPaths.ConfigRoot, "applied-history.json");

	public AppliedTweaksHistory Load()
	{
		try
		{
			if (!File.Exists(HistoryPath))
			{
				return new AppliedTweaksHistory();
			}
			return JsonSerializer.Deserialize<AppliedTweaksHistory>(File.ReadAllText(HistoryPath)) ?? new AppliedTweaksHistory();
		}
		catch
		{
			return new AppliedTweaksHistory();
		}
	}

	public void Save(AppliedTweaksHistory history)
	{
		Directory.CreateDirectory(AppPaths.ConfigRoot);
		string contents = JsonSerializer.Serialize(history, new JsonSerializerOptions
		{
			WriteIndented = true
		});
		File.WriteAllText(HistoryPath, contents);
	}

	public HashSet<string> GetActiveIds()
	{
		HashSet<string> hashSet = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
		foreach (AppliedTweakEntry entry in Load().Entries)
		{
			if (entry.Active && !string.IsNullOrWhiteSpace(entry.Id))
			{
				hashSet.Add(entry.Id);
			}
		}
		return hashSet;
	}

	public void RecordApplied(IEnumerable<string> tweakIds, IReadOnlyList<TweakItem> catalog)
	{
		List<string> list = tweakIds.Where((string text) => !text.Equals("restore-point", StringComparison.OrdinalIgnoreCase)).Distinct<string>(StringComparer.OrdinalIgnoreCase).ToList();
		if (list.Count == 0)
		{
			return;
		}
		AppliedTweaksHistory appliedTweaksHistory = Load();
		string appliedUtc = DateTime.UtcNow.ToString("o");
		foreach (string id in list)
		{
			AppliedTweakEntry appliedTweakEntry = appliedTweaksHistory.Entries.FirstOrDefault((AppliedTweakEntry e) => e.Id.Equals(id, StringComparison.OrdinalIgnoreCase) && e.Active);
			string name = catalog.FirstOrDefault((TweakItem t) => t.Id.Equals(id, StringComparison.OrdinalIgnoreCase))?.Name ?? id;
			if (appliedTweakEntry != null)
			{
				appliedTweakEntry.AppliedUtc = appliedUtc;
				appliedTweakEntry.Name = name;
				continue;
			}
			appliedTweaksHistory.Entries.Add(new AppliedTweakEntry
			{
				Id = id,
				Name = name,
				AppliedUtc = appliedUtc,
				Active = true
			});
		}
		Save(appliedTweaksHistory);
	}

	public void MarkReverted(IEnumerable<string> tweakIds)
	{
		HashSet<string> idSet = new HashSet<string>(tweakIds, StringComparer.OrdinalIgnoreCase);
		if (idSet.Count == 0)
		{
			return;
		}
		AppliedTweaksHistory appliedTweaksHistory = Load();
		foreach (AppliedTweakEntry item in appliedTweaksHistory.Entries.Where((AppliedTweakEntry e) => e.Active && idSet.Contains(e.Id)))
		{
			item.Active = false;
		}
		Save(appliedTweaksHistory);
	}

	public void MarkAllReverted()
	{
		AppliedTweaksHistory appliedTweaksHistory = Load();
		foreach (AppliedTweakEntry item in appliedTweaksHistory.Entries.Where((AppliedTweakEntry e) => e.Active))
		{
			item.Active = false;
		}
		Save(appliedTweaksHistory);
	}

	public IReadOnlyList<AppliedTweakEntry> GetActiveEntries()
	{
		return (from e in Load().Entries
			where e.Active
			orderby e.AppliedUtc descending
			select e).ToList();
	}
}
