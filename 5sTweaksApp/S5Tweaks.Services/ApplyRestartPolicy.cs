using System;
using System.Collections.Generic;
using System.Linq;

namespace S5Tweaks.Services;

public static class ApplyRestartPolicy
{
	private static readonly HashSet<string> NetworkPackIds = new HashSet<string>(StringComparer.OrdinalIgnoreCase) { "5s-ethernet-zero-ping-pack", "5s-ethernet-omega-pack", "5s-network-zero-ping-pack", "5s-network-ultra-pack", "5s-network-laptop-zero-latency-pack", "5s-wifi-zero-ping-pack", "5s-network-flat-zero-pack", "5s-latency-pack", "network-gaming-full-pack", "game-cod-network-pack" };

	private static readonly string[] HeavyOptiMarkers = new string[14]
	{
		"transcend", "singularity", "apex", "under-50", "full-device", "defender", "service-baseline", "win-perf-nexus", "omniscient", "background-nuke",
		"unused-apps", "real-opti", "pro-gamer-full", "adaptive-full"
	};

	public static bool MatchesNetworkTweak(string id)
	{
		if (string.IsNullOrWhiteSpace(id))
		{
			return false;
		}
		if (NetworkPackIds.Contains(id))
		{
			return true;
		}
		string text = id.ToLowerInvariant();
		if (!text.Contains("network") && !text.Contains("ethernet") && (!text.Contains("wifi") || !text.Contains("ping")))
		{
			return text.Contains("latency-pack");
		}
		return true;
	}

	public static bool IsNetworkOnlyApply(IEnumerable<string> ids)
	{
		List<string> list = ids.Where((string id) => !string.IsNullOrWhiteSpace(id)).ToList();
		if (list.Count > 0)
		{
			return list.All(MatchesNetworkTweak);
		}
		return false;
	}

	public static bool IsHeavyOptiApply(IEnumerable<string> ids)
	{
		return ids.Any((string id) => HeavyOptiMarkers.Any((string m) => id.Contains(m, StringComparison.OrdinalIgnoreCase)));
	}

	public static bool ShouldAutoRestartAfterApply(bool userWantsAutoRestart, IEnumerable<string> ids)
	{
		if (!userWantsAutoRestart)
		{
			return false;
		}
		if (IsNetworkOnlyApply(ids))
		{
			return false;
		}
		return true;
	}

	public static string ElevatedApplyStatusMessage(IEnumerable<string> ids, bool userWantsAutoRestart)
	{
		if (ShouldAutoRestartAfterApply(userWantsAutoRestart, ids))
		{
			return "Elevated apply in progress — auto-restart in 15s when done (checkbox enabled).";
		}
		if (IsNetworkOnlyApply(ids))
		{
			return "Applying network profile — no PC restart when finished.";
		}
		return "Elevated apply in progress — you will choose restart or keep tweaks when done.";
	}
}
