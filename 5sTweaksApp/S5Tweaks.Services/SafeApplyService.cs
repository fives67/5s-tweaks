using System;
using System.Collections.Generic;
using System.Linq;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public sealed class SafeApplyService
{
	private static readonly HashSet<string> BlockedIds = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
	{
		"vbs-disable", "memory-integrity-disable", "advanced-edge-remove", "advanced-onedrive-remove", "services-aggressive-tier", "background-trim-moderate", "gpu-disable-mpo", "advanced-disable-hibernation", "advanced-disable-search-indexing", "advanced-disable-xbox-services",
		"advanced-disable-fast-startup", "service-print-spooler-disable", "device-max-safe-pack", "fortnite-pro-pack", "steam-no-webhelper", "disable-hpet-policy", "disable-core-isolation-ui", "disable-windows-search-index"
	};

	public List<string> GetSafeApplyAllIds(IEnumerable<TweakItem> catalog, SystemProfile profile)
	{
		return (from t in catalog.Where((TweakItem t) => (!profile.IsLaptop) ? t.Desktop : t.Laptop).Where(delegate(TweakItem t)
			{
				string risk = t.Risk;
				return (risk == "Safe" || risk == "Moderate") ? true : false;
			})
			where !BlockedIds.Contains(t.Id)
			where !t.Id.StartsWith("advanced-", StringComparison.OrdinalIgnoreCase)
			select t.Id).Distinct<string>(StringComparer.OrdinalIgnoreCase).OrderBy<string, string>((string id) => id, StringComparer.OrdinalIgnoreCase).ToList();
	}
}
