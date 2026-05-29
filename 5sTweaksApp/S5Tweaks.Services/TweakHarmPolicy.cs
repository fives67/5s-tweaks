using System;
using System.Collections.Generic;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public static class TweakHarmPolicy
{
	private static readonly HashSet<string> BlockedIds = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
	{
		"vbs-disable", "memory-integrity-disable", "advanced-edge-remove", "advanced-onedrive-remove", "services-aggressive-tier", "background-trim-moderate", "gpu-disable-mpo", "master-full-control-pack", "windows-update-unlock-pack", "restore-services-pack",
		"summerhouse-system-pack", "5s-summer-system-pack", "fullscreen-optimizations-disable", "revert-session", "revert-all", "5s-revert-pack", "experimental-pack", "disable-hags", "game-mode-disable", "power-saver-mode",
		"laptop-daily-quiet-pack", "5s-gpu-intel-guide", "5s-gpu-amd-guide", "gpu-amd-full-hint-pack", "gpu-intel-log-hints", "gpu-amd-log-hints"
	};

	private static readonly string[] BlockedIdFragments = new string[9] { "restore-services", "revert-", "unlock-update", "summerhouse", "experimental", "disable-hags", "game-mode-disable", "power-saver", "daily-quiet" };

	private static readonly string[] HarmTextMarkers = new string[23]
	{
		"may reduce fps", "can hurt fps", "lower framerate", "worse fps", "reduced fps", "increase input lag", "add latency", "higher latency", "more input delay", "higher process",
		"more processes", "more background", "extra processes", "can stutter", "may stutter", "screen tearing risk", "disables mpo", "disables hardware acceleration", "breaks windows", "not recommended for gaming",
		"unstable", "may crash", "can cause black screen"
	};

	public static bool IsBlockedForFullOpti(TweakItem t)
	{
		if (BlockedIds.Contains(t.Id))
		{
			return true;
		}
		if (t.Id.StartsWith("advanced-", StringComparison.OrdinalIgnoreCase))
		{
			return true;
		}
		string[] blockedIdFragments = BlockedIdFragments;
		foreach (string value in blockedIdFragments)
		{
			if (t.Id.Contains(value, StringComparison.OrdinalIgnoreCase))
			{
				return true;
			}
		}
		string text = $"{t.Name} {t.Description} {t.PlainEnglish}".ToLowerInvariant();
		blockedIdFragments = HarmTextMarkers;
		foreach (string value2 in blockedIdFragments)
		{
			if (text.Contains(value2, StringComparison.Ordinal))
			{
				return true;
			}
		}
		foreach (string item in t.Impact)
		{
			if (IsHarmfulImpact(item))
			{
				return true;
			}
		}
		return false;
	}

	private static bool IsHarmfulImpact(string impact)
	{
		string text = impact.ToLowerInvariant();
		if (!text.Contains("worse") && !text.Contains("slower") && !text.Contains("more process") && !text.Contains("higher latency") && !text.Contains("reduced fps") && !text.Contains("lower fps") && !text.Contains("stutter"))
		{
			return text.Contains("input lag");
		}
		return true;
	}

	public static bool IsMajorApply(IReadOnlyList<string> ids)
	{
		return ids.Count >= 1;
	}
}
