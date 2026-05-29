using System;
using System.Collections.Generic;
using System.Linq;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public static class GamingPackSelectionService
{
	private static readonly string[] SharedCompetitive = new string[14]
	{
		"5s-network-flat-zero-pack", "5s-latency-pack", "5s-mouse-keyboard-pack", "fullscreen-optimizations-disable", "game-dvr-disable", "game-bar-disable", "disable-game-dvr-full", "timer-resolution-high", "mmcss-games-scheduling-high", "process-priority-separation-on",
		"hags-enable", "game-mode-enable", "5s-gaming-silent-thermal-pack", "5s-nvidia-safe-pack"
	};

	public static readonly string[] ProFortniteTweakIds;

	public static readonly string[] ProFivemTweakIds;

	public static readonly string[] ProValorantTweakIds;

	public static readonly string[] ProApexTweakIds;

	public static readonly string[] ProCs2TweakIds;

	public static readonly string[] ProCodTweakIds;

	public static readonly string[] ProRobloxTweakIds;

	public static IReadOnlyList<string> ResolveForCatalog(IEnumerable<string> ids, IReadOnlyList<TweakItem> catalog)
	{
		HashSet<string> hashSet = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
		foreach (string id in ids)
		{
			if (catalog.Any((TweakItem t) => t.Id.Equals(id, StringComparison.OrdinalIgnoreCase)))
			{
				hashSet.Add(id);
			}
		}
		return hashSet.OrderBy((string value) => catalog.First((TweakItem t) => t.Id.Equals(value, StringComparison.OrdinalIgnoreCase)).Name).ToList();
	}

	public static IReadOnlyList<string> GetProFortniteForCatalog(IReadOnlyList<TweakItem> catalog)
	{
		return ResolveForCatalog(ProFortniteTweakIds, catalog);
	}

	public static IReadOnlyList<string> GetProFivemForCatalog(IReadOnlyList<TweakItem> catalog)
	{
		return ResolveForCatalog(ProFivemTweakIds, catalog);
	}

	public static IReadOnlyList<string> GetProValorantForCatalog(IReadOnlyList<TweakItem> catalog)
	{
		return ResolveForCatalog(ProValorantTweakIds, catalog);
	}

	public static IReadOnlyList<string> GetProApexForCatalog(IReadOnlyList<TweakItem> catalog)
	{
		return ResolveForCatalog(ProApexTweakIds, catalog);
	}

	public static IReadOnlyList<string> GetProCs2ForCatalog(IReadOnlyList<TweakItem> catalog)
	{
		return ResolveForCatalog(ProCs2TweakIds, catalog);
	}

	public static IReadOnlyList<string> GetProCodForCatalog(IReadOnlyList<TweakItem> catalog)
	{
		return ResolveForCatalog(ProCodTweakIds, catalog);
	}

	public static IReadOnlyList<string> GetProRobloxForCatalog(IReadOnlyList<TweakItem> catalog)
	{
		return ResolveForCatalog(ProRobloxTweakIds, catalog);
	}

	static GamingPackSelectionService()
	{
		List<string> list = new List<string>();
		list.Add("5s-pro-fortnite-max-pack");
		list.Add("5s-pro-fortnite-pack");
		list.Add("5s-fortnite-pack");
		list.Add("fortnite-pro-pack");
		list.Add("game-fortnite-max-pack");
		list.Add("5s-bottleneck-pack");
		list.Add("windowed-games-optimization");
		list.Add("gpu-nvidia-full-hint-pack");
		list.AddRange(SharedCompetitive);
		ProFortniteTweakIds = list.ToArray();
		List<string> list2 = new List<string>();
		list2.Add("5s-pro-fivem-max-pack");
		list2.Add("5s-fivem-god-pack");
		list2.Add("5s-pro-fivem-max-pack");
		list2.Add("5s-fivem-ultimate-safe-pack");
		list2.Add("fivem-display-safe-pack");
		list2.Add("fivem-display-repair-pack");
		list2.Add("gta-settings-safe-apply");
		list2.Add("5s-pro-fivem-pack");
		list2.Add("game-gta-fivem-process-boost");
		list2.Add("fivem-cache-clear");
		list2.Add("disable-game-dvr-fivem");
		list2.Add("5s-gta-fivem-audio-repair-pack");
		list2.Add("gpu-nvidia-full-hint-pack");
		list2.AddRange(SharedCompetitive);
		ProFivemTweakIds = list2.ToArray();
		List<string> list3 = new List<string>();
		list3.Add("5s-pro-valorant-pack");
		list3.Add("game-valorant-pack");
		list3.Add("streamer-disable-notifications");
		list3.Add("focus-assist-always-off");
		list3.Add("visual-performance-pack");
		list3.Add("nvidia-low-latency-hint");
		list3.Add("5s-cpu-park-gaming-pack");
		list3.AddRange(SharedCompetitive);
		ProValorantTweakIds = list3.ToArray();
		List<string> list4 = new List<string>();
		list4.Add("5s-pro-apex-pack");
		list4.Add("game-apex-pack");
		list4.Add("windowed-games-optimization");
		list4.AddRange(SharedCompetitive);
		ProApexTweakIds = list4.ToArray();
		List<string> list5 = new List<string>();
		list5.Add("5s-pro-cs2-pack");
		list5.Add("game-cs2-low-latency-pack");
		list5.Add("win32-priority-separation");
		list5.Add("background-trim-safe");
		list5.Add("5s-cpu-park-gaming-pack");
		list5.AddRange(SharedCompetitive);
		ProCs2TweakIds = list5.ToArray();
		List<string> list6 = new List<string>();
		list6.Add("5s-pro-cod-pack");
		list6.Add("game-cod-network-pack");
		list6.Add("game-fortnite-max-pack");
		list6.Add("5s-cpu-park-gaming-pack");
		list6.AddRange(SharedCompetitive);
		ProCodTweakIds = list6.ToArray();
		List<string> list7 = new List<string>();
		list7.Add("5s-pro-roblox-pack");
		list7.Add("game-roblox-priority-hint");
		list7.Add("5s-laptop-desktop-feel-pack");
		list7.AddRange(SharedCompetitive);
		ProRobloxTweakIds = list7.ToArray();
	}
}
