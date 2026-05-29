using System;
using System.Collections.Generic;
using System.Linq;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public static class SelectionDisplayService
{
	private static readonly Dictionary<string, string> ShortNames = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
	{
		["5s-full-device-opti-pack"] = "FULL OPTI (PC)",
		["5s-real-opti-pack"] = "FULL OPTI (PC)",
		["5s-adaptive-full-opti-pack"] = "FULL OPTI (PC)",
		["5s-process-ascend-pack"] = "ASCEND processes",
		["5s-process-zero-pack"] = "ZERO processes",
		["5s-process-abyss-pack"] = "ABYSS processes",
		["5s-process-real-opti-pack"] = "REAL processes",
		["5s-debulk-ultra-pack"] = "DEBULK ULTRA",
		["5s-network-adaptive-zero-ping-pack"] = "Network ZERO-PING",
		["5s-wifi-zero-ping-pack"] = "Wi-Fi ZERO-PING",
		["5s-gaming-silent-thermal-pack"] = "Gaming SILENT",
		["5s-process-apex-pack"] = "APEX processes",
		["5s-service-deep-audit-pack"] = "Service audit",
		["5s-network-laptop-zero-latency-pack"] = "Laptop ZERO-LATENCY",
		["5s-process-goat-pack"] = "GOAT processes",
		["5s-process-pro-gamer-pack"] = "PRO GAMER processes",
		["5s-pro-fortnite-pack"] = "PRO Fortnite",
		["5s-pro-fivem-pack"] = "PRO FiveM",
		["5s-pro-valorant-pack"] = "PRO Valorant",
		["5s-pro-apex-pack"] = "PRO Apex",
		["5s-pro-cs2-pack"] = "PRO CS2",
		["5s-pro-cod-pack"] = "PRO COD",
		["5s-pro-roblox-pack"] = "PRO Roblox",
		["5s-pro-fortnite-max-pack"] = "PRO Fortnite MAX",
		["5s-pro-fivem-max-pack"] = "PRO FiveM MAX",
		["5s-network-flat-zero-pack"] = "FLAT ZERO network",
		["5s-office-annihilate-pack"] = "Remove Office",
		["5s-copilot-annihilate-pack"] = "Remove Copilot",
		["5s-session-hygiene-pack"] = "Temp & recycle clean",
		["5s-ethernet-zero-ping-pack"] = "Ethernet ZERO-PING",
		["5s-network-ultra-pack"] = "Network ULTRA",
		["5s-space-max-pack"] = "Space MAX",
		["restore-point"] = "Restore point"
	};

	public static string FriendlyName(TweakItem item)
	{
		if (!ShortNames.TryGetValue(item.Id, out string value))
		{
			return item.Name;
		}
		return value;
	}

	public static string BuildSummary(IEnumerable<string> selectedIds, IReadOnlyList<TweakItem> catalog)
	{
		List<string> list = (from id in selectedIds
			select catalog.FirstOrDefault((TweakItem t) => t.Id.Equals(id, StringComparison.OrdinalIgnoreCase)) into t
			where t != null
			select FriendlyName(t)).Distinct().ToList();
		if (list.Count != 0)
		{
			return string.Join(" · ", list);
		}
		return "Nothing selected — load FULL OPTI or pick packs";
	}
}
