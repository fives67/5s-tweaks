using System;
using System.IO;
using System.Text.Json;

namespace S5Tweaks.Services;

public sealed class AppReviewSelectionService
{
	private static string SessionFile => Path.Combine(AppPaths.ConfigRoot, "review-apps-selection.json");

	public AppReviewSelection Load()
	{
		try
		{
			if (!File.Exists(SessionFile))
			{
				return new AppReviewSelection();
			}
			return JsonSerializer.Deserialize<AppReviewSelection>(File.ReadAllText(SessionFile), new JsonSerializerOptions
			{
				PropertyNameCaseInsensitive = true
			}) ?? new AppReviewSelection();
		}
		catch
		{
			return new AppReviewSelection();
		}
	}

	public void Save(AppReviewSelection selection)
	{
		selection.SavedUtc = DateTime.UtcNow;
		Directory.CreateDirectory(AppPaths.ConfigRoot);
		File.WriteAllText(SessionFile, JsonSerializer.Serialize(selection, new JsonSerializerOptions
		{
			WriteIndented = true
		}));
	}

	public void ClearSession()
	{
		if (File.Exists(SessionFile))
		{
			File.Delete(SessionFile);
		}
	}

	public string GetConfirmSummary()
	{
		AppReviewSelection appReviewSelection = Load();
		if (!appReviewSelection.Active || appReviewSelection.RemoveDisplayNames.Count == 0)
		{
			return "Apps: default bloat list only (open「Choose apps」to customize).";
		}
		return $"Apps: you chose to remove {appReviewSelection.RemoveDisplayNames.Count} app(s) · keep {appReviewSelection.KeepDisplayNames.Count}";
	}
}
