using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.Json;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public sealed class TweakCatalogService
{
	private static readonly HashSet<string> RebootTweaks = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
	{
		"vbs-disable", "memory-integrity-disable", "gpu-disable-mpo", "hags-enable", "services-aggressive-tier", "advanced-disable-fast-startup", "service-sysmain-disable", "advanced-disable-hibernation", "services-safe-tier", "advanced-disable-search-indexing",
		"background-trim-moderate", "mmcss-system-responsiveness-zero", "advanced-disable-xbox-services", "disable-dynamic-ticking", "svchost-split-ram", "device-max-safe-pack", "fortnite-pro-pack", "cpu-gaming-priority-pack", "process-hunter-ultra-safe", "gpu-nvidia-full-hint-pack",
		"gpu-amd-full-hint-pack", "process-ultra-55-pack", "services-ultra-trim-pack", "windows-update-lock-pack", "windows-update-unlock-pack", "master-full-control-pack", "5s-svchost-mega-pack", "5s-process-50-pack", "5s-system-pack", "5s-nvidia-safe-pack",
		"5s-background-nuke-pack", "5s-real-opti-pack", "5s-full-device-opti-pack", "5s-laptop-desktop-feel-pack", "5s-desktop-max-pack", "5s-device-adaptive-max-pack", "5s-process-100-pack", "5s-process-70-pack", "5s-process-elite-55-pack", "5s-svchost-extreme-pack",
		"5s-svchost-ultra-pack", "5s-pro-fortnite-pack", "5s-pro-fivem-pack", "5s-process-elite-48-pack", "5s-process-elite-42-pack", "5s-svchost-omega-pack", "5s-laptop-silent-whisper-pack", "5s-laptop-gaming-ac-pack", "5s-shell-nuke-pack", "5s-adaptive-full-opti-pack",
		"5s-full-device-opti-pack", "5s-brand-new-pack", "5s-edge-remove-complete-pack", "5s-edge-disable-pack", "5s-under-50-real-pack", "5s-microsoft-purge-pack", "5s-defender-lean-pack", "5s-defender-off-max-pack", "5s-ghost-process-kill-pack", "5s-non-essential-kill-pack",
		"5s-service-baseline-enforce-pack", "5s-brave-only-browser-pack", "5s-camera-off-pack", "5s-tamper-bypass-pack", "5s-universal-max-pack", "5s-auto-heal-pack", "5s-apex-tyrant-pack", "5s-process-omniscient-pack", "5s-singularity-pack", "5s-transcend-pack",
		"5s-under-10-quest-pack", "5s-bloat-ultra-v20-pack"
	};

	public List<TweakItem> LoadAll()
	{
		JsonSerializerOptions opts = new JsonSerializerOptions
		{
			PropertyNameCaseInsensitive = true
		};
		List<TweakItem> list = new List<TweakItem>();
		foreach (string path in EnumerateCatalogPaths())
		{
			if (File.Exists(path))
			{
				list.AddRange(LoadCatalogFile(path, opts));
			}
		}

		list = (from g in list.GroupBy<TweakItem, string>((TweakItem t) => t.Id, StringComparer.OrdinalIgnoreCase)
			select g.Last() into t
			where !t.Id.StartsWith("summerhouse", StringComparison.OrdinalIgnoreCase)
			select t).ToList();
		foreach (TweakItem item in list)
		{
			if (string.IsNullOrWhiteSpace(item.PlainEnglish))
			{
				item.PlainEnglish = "";
			}
			if (string.IsNullOrWhiteSpace(item.Description))
			{
				item.Description = item.PlainEnglish;
			}
			item.Risk = NormalizeRisk(item.Risk);
			item.RequiresReboot = item.RequiresReboot || RebootTweaks.Contains(item.Id) || item.Description.Contains("reboot", StringComparison.OrdinalIgnoreCase) || item.PlainEnglish.Contains("reboot", StringComparison.OrdinalIgnoreCase);
		}
		return list;
	}

	
	private static IEnumerable<string> EnumerateCatalogPaths()
	{
		yield return AppPaths.CatalogFile;
		if (File.Exists(AppPaths.CatalogExtraFile))
		{
			yield return AppPaths.CatalogExtraFile;
		}
		if (!string.IsNullOrEmpty(AppPaths.DataRoot) && Directory.Exists(AppPaths.DataRoot))
		{
			foreach (string file in Directory.GetFiles(AppPaths.DataRoot, "tweaks-catalog-v*.json").OrderBy((string f) => f, StringComparer.OrdinalIgnoreCase))
			{
				yield return file;
			}
		}
	}
private static List<TweakItem> LoadCatalogFile(string path, JsonSerializerOptions opts)
	{
		return (JsonSerializer.Deserialize<TweakCatalogRoot>(File.ReadAllText(path), opts) ?? new TweakCatalogRoot()).Tweaks;
	}

	private static string NormalizeRisk(string risk)
	{
		return risk.ToLowerInvariant() switch
		{
			"low" => "Safe", 
			"medium" => "Moderate", 
			"high" => "Advanced", 
			_ => risk, 
		};
	}

	public IEnumerable<TweakItem> FilterForSystem(List<TweakItem> catalog, SystemProfile profile)
	{
		return catalog.Where((TweakItem t) => (!profile.IsLaptop) ? t.Desktop : t.Laptop);
	}

	public IEnumerable<string> GetCategories(List<TweakItem> catalog)
	{
		return from c in catalog.Select((TweakItem t) => t.Category).Distinct()
			orderby c
			select c;
	}

	public List<string> GetProfileIds(List<TweakItem> catalog, string profileName, SystemProfile sys)
	{
		List<TweakItem> filtered = FilterForSystem(catalog, sys).ToList();
		string text = profileName switch
		{
			"DesktopMaxFPS" => "DesktopMaxFPS", 
			"LaptopPerformance" => "LaptopPerformance", 
			"LaptopQuiet" => "LaptopQuiet", 
			"CompetitiveNetwork" => "CompetitiveNetwork", 
			"Insane" => "Insane", 
			"Streamer" => "Streamer", 
			"Competitive" => "Competitive", 
			"MinimalWindows" => "MinimalWindows", 
			"MaxDebloat" => "MaxDebloat", 
			_ => null, 
		};
		if (text == null)
		{
			return new List<string>();
		}
		List<string> list = new List<string>();
		using JsonDocument jsonDocument = JsonDocument.Parse(File.ReadAllText(AppPaths.CatalogFile));
		AppendProfileMatches(jsonDocument.RootElement, text, list);
		if (File.Exists(AppPaths.CatalogExtraFile))
		{
			using JsonDocument jsonDocument2 = JsonDocument.Parse(File.ReadAllText(AppPaths.CatalogExtraFile));
			AppendProfileMatches(jsonDocument2.RootElement, text, list);
		}
		if (profileName == "Competitive")
		{
			foreach (JsonElement item in EnumerateTweakElements())
			{
				if (item.TryGetProperty("id", out var value))
				{
					string text2 = value.GetString() ?? "";
					if (!list.Contains<string>(text2, StringComparer.OrdinalIgnoreCase) && item.TryGetProperty("profiles", out var value2) && value2.TryGetProperty("CompetitiveNetwork", out var value3) && value3.GetBoolean())
					{
						list.Add(text2);
					}
				}
			}
		}
		return list.Where((string id) => filtered.Any((TweakItem t) => t.Id.Equals(id, StringComparison.OrdinalIgnoreCase))).Distinct<string>(StringComparer.OrdinalIgnoreCase).ToList();
	}

	public List<string> GetProfileIdsExtended(List<TweakItem> catalog, string profileName, SystemProfile sys)
	{
		return profileName switch
		{
			"LowEndPC" => GetLowEndIds(catalog, sys), 
			"HighEndPC" => GetHighEndIds(catalog, sys), 
			"Insane" => GetInsaneIds(catalog, sys), 
			"ProcessHunter" => GetProcessHunterIds(catalog, sys), 
			"ProcessMega" => GetProcessMegaIds(catalog, sys), 
			"ProcessExtreme" => GetProcessExtremeIds(catalog, sys), 
			"Ultra55" => GetUltra55Ids(catalog, sys), 
			"MasterControl" => GetMasterControlIds(catalog, sys), 
			"LaptopQuietCool" => GetLaptopQuietCoolIds(catalog, sys), 
			_ => GetProfileIds(catalog, profileName, sys), 
		};
	}

	private List<string> GetInsaneIds(List<TweakItem> catalog, SystemProfile sys)
	{
		List<string> profileIds = GetProfileIds(catalog, "Insane", sys);
		string profileName = (sys.IsLaptop ? "LaptopPerformance" : "DesktopMaxFPS");
		profileIds.AddRange(GetProfileIds(catalog, profileName, sys));
		return profileIds.Distinct<string>(StringComparer.OrdinalIgnoreCase).ToList();
	}

	private List<string> GetLowEndIds(List<TweakItem> catalog, SystemProfile sys)
	{
		List<TweakItem> source = FilterForSystem(catalog, sys).ToList();
		List<string> profileIds = GetProfileIds(catalog, "LaptopPerformance", sys);
		IEnumerable<string> second = from t in source.Where(delegate(TweakItem t)
			{
				bool flag = t.Risk == "Safe";
				if (flag)
				{
					bool flag2;
					switch (t.Category)
					{
					case "Debloat":
					case "Gaming":
					case "Power":
					case "Privacy":
						flag2 = true;
						break;
					default:
						flag2 = false;
						break;
					}
					flag = flag2;
				}
				return flag && (t.Id.Contains("game-dvr", StringComparison.OrdinalIgnoreCase) || t.Id.Contains("game-mode", StringComparison.OrdinalIgnoreCase) || t.Id.Contains("visual", StringComparison.OrdinalIgnoreCase) || t.Id.Contains("telemetry", StringComparison.OrdinalIgnoreCase) || t.Id.Contains("debloat-kill", StringComparison.OrdinalIgnoreCase) || t.Id.Contains("background-trim-safe", StringComparison.OrdinalIgnoreCase) || t.Id.Contains("disable-background", StringComparison.OrdinalIgnoreCase));
			})
			select t.Id;
		return profileIds.Concat(second).Distinct<string>(StringComparer.OrdinalIgnoreCase).ToList();
	}

	public List<string> GetProcessExtremeIds(List<TweakItem> catalog, SystemProfile sys)
	{
		List<string> ultra55Ids = GetUltra55Ids(catalog, sys);
		ultra55Ids.AddRange(GetIdsIfExist(catalog, sys, "discord-optimize-pack"));
		return ultra55Ids.Distinct<string>(StringComparer.OrdinalIgnoreCase).ToList();
	}

	public List<string> GetUltra55Ids(List<TweakItem> catalog, SystemProfile sys)
	{
		return GetIdsIfExist(catalog, sys, "restore-point", "process-ultra-55-pack", "brave-switch-pack", "startup-trim-pack", "windows-features-trim-pack");
	}

	public List<string> GetMasterControlIds(List<TweakItem> catalog, SystemProfile sys)
	{
		return GetIdsIfExist(catalog, sys, "restore-point", "master-full-control-pack");
	}

	private static List<string> GetIdsIfExist(List<TweakItem> catalog, SystemProfile sys, params string[] want)
	{
		HashSet<string> hashSet = (from t in catalog
			where (!sys.IsLaptop) ? t.Desktop : t.Laptop
			select t.Id).ToHashSet<string>(StringComparer.OrdinalIgnoreCase);
		return want.Where(hashSet.Contains).ToList();
	}

	public List<string> GetProcessMegaIds(List<TweakItem> catalog, SystemProfile sys)
	{
		HashSet<string> hashSet = (from t in FilterForSystem(catalog, sys)
			select t.Id).ToHashSet<string>(StringComparer.OrdinalIgnoreCase);
		return new string[17]
		{
			"restore-point", "process-count-mega-pack", "process-hunter-ultra-safe", "scheduled-tasks-bloat-disable", "svchost-split-ram", "services-safe-tier", "idle-process-optimizer", "debloat-kill-processes", "memory-standby-clear", "tool-memreduct-full",
			"disable-background-apps", "disable-widgets-feed", "cleanup-temp-files", "telemetry-diagtrack-disable", "game-dvr-disable", "notifications-toast-off", "startup-delay-zero"
		}.Where(hashSet.Contains).Distinct<string>(StringComparer.OrdinalIgnoreCase).ToList();
	}

	public List<string> GetLaptopQuietCoolIds(List<TweakItem> catalog, SystemProfile sys)
	{
		HashSet<string> hashSet = (from t in FilterForSystem(catalog, sys)
			select t.Id).ToHashSet<string>(StringComparer.OrdinalIgnoreCase);
		return new string[8] { "laptop-quiet-cool-pack", "thermal-quiet-fan-pack", "power-balanced-quiet", "debloat-kill-processes", "disable-background-apps", "disable-transparency-effects", "notifications-toast-off", "power-usb-selective-suspend-off" }.Where(hashSet.Contains).Distinct<string>(StringComparer.OrdinalIgnoreCase).ToList();
	}

	private List<string> GetProcessHunterIds(List<TweakItem> catalog, SystemProfile sys)
	{
		HashSet<string> filtered = (from t in FilterForSystem(catalog, sys)
			select t.Id).ToHashSet<string>(StringComparer.OrdinalIgnoreCase);
		string[] array = new string[21]
		{
			"restore-point", "idle-process-optimizer", "background-trim-safe", "debloat-kill-processes", "services-safe-tier", "service-sysmain-disable", "memory-standby-clear", "disable-transparency-effects", "disable-widgets-feed", "game-dvr-disable",
			"game-mode-enable", "visual-performance-pack", "network-tcp-nodelay", "notifications-toast-off", "focus-assist-always-off", "process-hunter-ultra-safe", "startup-delay-zero", "hidden-tweak-menu-show-delay", "svchost-split-ram", "scheduled-tasks-bloat-disable",
			"disable-game-dvr-full"
		};
		if (!sys.IsLaptop)
		{
			array = array.Concat(new _003C_003Ez__ReadOnlyArray<string>(new string[2] { "process-priority-separation-on", "power-throttling-off" })).ToArray();
		}
		return array.Where((string id) => filtered.Contains(id)).Distinct<string>(StringComparer.OrdinalIgnoreCase).ToList();
	}

	private List<string> GetHighEndIds(List<TweakItem> catalog, SystemProfile sys)
	{
		List<TweakItem> source = FilterForSystem(catalog, sys).ToList();
		List<string> profileIds = GetProfileIds(catalog, "DesktopMaxFPS", sys);
		HashSet<string> profileIds2 = GetProfileIds(catalog, "DesktopMaxFPS", sys).Concat(GetProfileIds(catalog, "CompetitiveNetwork", sys)).ToHashSet<string>(StringComparer.OrdinalIgnoreCase);
		IEnumerable<string> second = from t in source
			where profileIds2.Contains(t.Id)
			select t.Id;
		return profileIds.Concat(second).Distinct<string>(StringComparer.OrdinalIgnoreCase).ToList();
	}

	private static void AppendProfileMatches(JsonElement root, string prop, List<string> ids)
	{
		if (!root.TryGetProperty("tweaks", out var value))
		{
			return;
		}
		foreach (JsonElement item2 in value.EnumerateArray())
		{
			if (item2.TryGetProperty("id", out var value2))
			{
				string item = value2.GetString() ?? "";
				if (item2.TryGetProperty("profiles", out var value3) && value3.TryGetProperty(prop, out var value4) && value4.GetBoolean())
				{
					ids.Add(item);
				}
			}
		}
	}

	private IEnumerable<JsonElement> EnumerateTweakElements()
	{
		string[] array = new string[2]
		{
			AppPaths.CatalogFile,
			AppPaths.CatalogExtraFile
		};
		foreach (string path in array)
		{
			if (!File.Exists(path))
			{
				continue;
			}
			using JsonDocument doc = JsonDocument.Parse(File.ReadAllText(path));
			if (!doc.RootElement.TryGetProperty("tweaks", out var value))
			{
				continue;
			}
			foreach (JsonElement item in value.EnumerateArray())
			{
				yield return item;
			}
		}
	}
}
