using System;
using System.Collections.Generic;
using System.Linq;
using System.Runtime.InteropServices;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public static class SafetyConsentService
{
	private static readonly string[] AppRemovalIdMarkers = new string[14]
	{
		"edge-remove", "edge-annihilate", "microsoft-purge", "unused-apps", "remove-copilot", "remove-xbox", "remove-paint", "brave-only-browser", "office-annihilate", "copilot-annihilate",
		"debloat-appx", "appx-microsoft", "start-menu-annihilator", "camera-off"
	};

	private static readonly string[] ProcessTrimIdMarkers = new string[13]
	{
		"debloat-kill-processes", "ghost-process-kill", "non-essential-kill", "background-nuke", "process-omniscient", "process-apex", "under-50-real", "under-10-quest", "null-process-trim", "startup-annihilator",
		"shell-nuke", "bloat-annihilator", "bloat-ultra"
	};

	private static readonly string[] SecurityIdMarkers = new string[5] { "vbs-disable", "memory-integrity-disable", "defender-off", "defender-lean", "tamper-bypass" };

	private static readonly string[] ServiceIdMarkers = new string[4] { "services-aggressive", "services-ultra", "service-deep-audit", "service-baseline" };

	public static SafetyConsentReport Analyze(IEnumerable<string> tweakIds, IReadOnlyList<TweakItem> catalog)
	{
		List<string> list = tweakIds.ToList();
		Dictionary<string, TweakItem> dictionary = catalog.ToDictionary<TweakItem, string>((TweakItem t) => t.Id, StringComparer.OrdinalIgnoreCase);
		List<string> list2 = new List<string>();
		List<string> list3 = new List<string>();
		List<string> list4 = new List<string>();
		List<string> list5 = new List<string>();
		foreach (string item2 in list)
		{
			TweakItem value;
			string item = (dictionary.TryGetValue(item2, out value) ? value.Name : item2);
			if (MatchesAny(item2, AppRemovalIdMarkers))
			{
				list2.Add(item);
			}
			if (MatchesAny(item2, ProcessTrimIdMarkers))
			{
				list3.Add(item);
			}
			if (MatchesAny(item2, SecurityIdMarkers))
			{
				list4.Add(item);
			}
			if (MatchesAny(item2, ServiceIdMarkers))
			{
				list5.Add(item);
			}
		}
		List<SafetyConsentGroup> list6 = new List<SafetyConsentGroup>();
		if (list2.Count > 0)
		{
			list6.Add(new SafetyConsentGroup
			{
				Category = SafetyConsentCategory.AppRemoval,
				Title = "Apps & components may be removed",
				Explanation = "Store apps and bloat (Xbox, Copilot, Edge shortcuts, etc.) can be uninstalled or disabled. Your keep list always protects Outlook, Office, Steam, Discord, Brave, Cursor, and game launchers.",
				TweakLabels = (from x in list2.Distinct<string>(StringComparer.OrdinalIgnoreCase)
					orderby x
					select x).ToList()
			});
		}
		if (list3.Count > 0)
		{
			list6.Add(new SafetyConsentGroup
			{
				Category = SafetyConsentCategory.ProcessTrim,
				Title = "Background processes will be stopped",
				Explanation = "OEM junk, telemetry, and unused background apps are closed to lower process count. Protected apps on your keep list are never targeted.",
				TweakLabels = (from x in list3.Distinct<string>(StringComparer.OrdinalIgnoreCase)
					orderby x
					select x).ToList()
			});
		}
		if (list4.Count > 0)
		{
			list6.Add(new SafetyConsentGroup
			{
				Category = SafetyConsentCategory.SecurityChange,
				Title = "Security settings will change",
				Explanation = "May adjust Defender, VBS, or Memory Integrity for performance. Only continue if you accept the trade-off.",
				TweakLabels = (from x in list4.Distinct<string>(StringComparer.OrdinalIgnoreCase)
					orderby x
					select x).ToList()
			});
		}
		if (list5.Count > 0)
		{
			list6.Add(new SafetyConsentGroup
			{
				Category = SafetyConsentCategory.ServiceChange,
				Title = "Windows services will be adjusted",
				Explanation = "Non-essential services are disabled for fewer background tasks. Reboot is usually required.",
				TweakLabels = (from x in list5.Distinct<string>(StringComparer.OrdinalIgnoreCase)
					orderby x
					select x).ToList()
			});
		}
		SafetyConsentReport obj = new SafetyConsentReport
		{
			NeedsConsent = (list6.Count > 0),
			Groups = list6
		};
		int num = 4;
		List<string> list7 = new List<string>(num);
		CollectionsMarshal.SetCount(list7, num);
		Span<string> span = CollectionsMarshal.AsSpan(list7);
		span[0] = "Discord, Brave, Cursor";
		span[1] = "Steam, Epic, Rockstar, FiveM / GTA";
		span[2] = "NVIDIA / AMD drivers";
		span[3] = "Your desktop files & folders";
		obj.AlwaysProtected = list7;
		return obj;
	}

	public static bool TweakIdIsDestructive(string tweakId)
	{
		if (!MatchesAny(tweakId, AppRemovalIdMarkers))
		{
			return MatchesAny(tweakId, ProcessTrimIdMarkers);
		}
		return true;
	}

	private static bool MatchesAny(string id, IEnumerable<string> markers)
	{
		foreach (string marker in markers)
		{
			if (id.Contains(marker, StringComparison.OrdinalIgnoreCase))
			{
				return true;
			}
		}
		return false;
	}
}
