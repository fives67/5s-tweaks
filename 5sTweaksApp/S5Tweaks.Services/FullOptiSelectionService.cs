using System;
using System.Collections.Generic;
using System.Linq;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public sealed class FullOptiSelectionService
{
	private static readonly Dictionary<string, string[]> PackCovers = new Dictionary<string, string[]>(StringComparer.OrdinalIgnoreCase)
	{
		["5s-transcend-pack"] = new string[40]
		{
			"5s-bloat-annihilator-pack", "5s-edge-annihilate-pack", "5s-microsoft-purge-pack", "5s-daily-renew-pack", "5s-deep-clean-max-pack", "5s-native-omega-pack", "5s-display-preserve-pack", "5s-bloat-annihilator-pack", "5s-process-omniscient-pack", "5s-singularity-pack",
			"5s-win-perf-nexus-pack", "5s-apex-tyrant-pack", "5s-process-omniscient-pack", "5s-process-sentinel-pack", "5s-universal-max-pack", "5s-under-50-real-pack", "5s-under-10-quest-pack", "5s-auto-heal-pack", "5s-process-apex-pack", "5s-real-opti-pack",
			"debloat-kill-processes", "5s-startup-annihilator-pack", "5s-shell-nuke-pack", "5s-background-nuke-pack", "5s-junk-annihilator-pack", "5s-deep-clean-max-pack", "5s-debulk-ultra-pack", "5s-ethernet-omega-pack", "mmcss-system-responsiveness-zero", "timer-resolution-high",
			"game-mode-enable", "hags-enable", "5s-latency-pack", "5s-network-ultra-pack", "5s-gatekeeper-opti-pack", "startup-trim-pack", "background-trim-safe", "disable-background-apps", "process-priority-separation-on", "5s-fivem-ultimate-safe-pack"
		},
		["5s-bloat-annihilator-pack"] = new string[4] { "5s-edge-annihilate-pack", "5s-microsoft-purge-pack", "5s-debulk-ultra-pack", "debloat-kill-processes" },
		["5s-daily-renew-pack"] = new string[3] { "5s-deep-clean-max-pack", "cleanup-temp-files", "debloat-kill-processes" },
		["5s-edge-annihilate-pack"] = new string[3] { "5s-edge-remove-complete-pack", "advanced-edge-remove", "edge-disable-pack" },
		["5s-singularity-pack"] = new string[12]
		{
			"5s-apex-tyrant-pack", "5s-process-omniscient-pack", "5s-process-sentinel-pack", "5s-universal-max-pack", "5s-under-50-real-pack", "5s-auto-heal-pack", "5s-process-apex-pack", "5s-real-opti-pack", "debloat-kill-processes", "5s-startup-annihilator-pack",
			"5s-shell-nuke-pack", "5s-background-nuke-pack"
		},
		["5s-process-omniscient-pack"] = new string[4] { "5s-process-intel-audit-pack", "5s-process-apex-pack", "5s-real-opti-pack", "debloat-kill-processes" },
		["5s-apex-tyrant-pack"] = new string[4] { "5s-universal-max-pack", "5s-under-50-real-pack", "5s-auto-heal-pack", "5s-process-omniscient-pack" },
		["5s-universal-max-pack"] = new string[21]
		{
			"5s-under-50-real-pack", "5s-auto-heal-pack", "5s-tamper-bypass-pack", "5s-process-apex-pack", "5s-microsoft-purge-pack", "5s-startup-annihilator-pack", "5s-defender-lean-pack", "5s-defender-off-max-pack", "5s-ghost-process-kill-pack", "5s-non-essential-kill-pack",
			"5s-debulk-ultra-pack", "5s-null-process-trim-pack", "5s-junk-annihilator-pack", "5s-real-opti-pack", "5s-service-deep-audit-pack", "5s-service-baseline-enforce-pack", "5s-start-menu-annihilator-pack", "5s-brave-only-browser-pack", "5s-camera-off-pack", "5s-deep-clean-max-pack",
			"5s-edge-remove-complete-pack"
		},
		["5s-defender-off-max-pack"] = new string[2] { "5s-defender-lean-pack", "5s-tamper-bypass-pack" },
		["5s-ghost-process-kill-pack"] = new string[1] { "debloat-kill-processes" },
		["5s-process-apex-pack"] = new string[10] { "5s-real-opti-pack", "5s-process-real-opti-pack", "5s-process-50-pack", "5s-process-70-pack", "5s-process-100-pack", "process-hunter-ultra-safe", "process-count-mega-pack", "5s-background-nuke-pack", "debloat-kill-processes", "idle-process-optimizer" },
		["5s-microsoft-purge-pack"] = new string[3] { "5s-edge-remove-complete-pack", "5s-unused-apps-pack", "5s-debulk-ultra-pack" },
		["5s-service-deep-audit-pack"] = new string[2] { "services-safe-tier", "scheduled-tasks-bloat-disable" },
		["5s-debulk-ultra-pack"] = new string[6] { "disable-widgets-feed", "win11-widgets-off", "win11-copilot-policy-off", "windows-update-lock-pack", "5s-edge-disable-pack", "telemetry-diagtrack-disable" },
		["5s-full-device-opti-pack"] = new string[11]
		{
			"5s-adaptive-full-opti-pack", "5s-brand-new-pack", "5s-device-adaptive-max-pack", "5s-junk-cleanup-pack", "5s-space-max-pack", "visual-performance-pack", "5s-laptop-desktop-feel-pack", "5s-desktop-max-pack", "device-max-safe-pack", "cleanup-temp-files",
			"disable-transparency-effects"
		},
		["5s-network-laptop-zero-latency-pack"] = new string[5] { "5s-wifi-zero-ping-pack", "5s-network-zero-ping-pack", "5s-network-ultra-pack", "network-gaming-full-pack", "tool-network-exitlag-style" },
		["5s-network-adaptive-zero-ping-pack"] = new string[6] { "5s-wifi-zero-ping-pack", "5s-network-zero-ping-pack", "5s-network-ultra-pack", "5s-ethernet-zero-ping-pack", "network-gaming-full-pack", "tool-network-exitlag-style" },
		["5s-ethernet-zero-ping-pack"] = new string[4] { "5s-ethernet-omega-pack", "5s-network-ultra-pack", "5s-network-zero-ping-pack", "5s-latency-pack" },
		["5s-ethernet-omega-pack"] = new string[4] { "5s-network-ultra-pack", "5s-network-zero-ping-pack", "5s-latency-pack", "network-disable-nagle-interfaces" },
		["5s-gaming-silent-thermal-pack"] = new string[2] { "5s-laptop-silent-whisper-pack", "5s-laptop-gaming-ac-pack" },
		["5s-fivem-ultimate-safe-pack"] = new string[8] { "fivem-complete-pack", "fivem-ultimate-pack", "game-fivem-gta-max-pack", "fivem-display-safe-pack", "gta-settings-safe-apply", "fivem-cache-clear", "disable-game-dvr-fivem", "game-gta-fivem-process-boost" },
		["5s-fivem-god-pack"] = new string[2] { "5s-fivem-ultimate-safe-pack", "5s-pro-fivem-max-pack" },
		["5s-pro-fivem-max-pack"] = new string[2] { "5s-pro-fivem-pack", "5s-fivem-ultimate-safe-pack" },
		["5s-pro-gamer-full-opti-pack"] = new string[3] { "5s-adaptive-full-opti-pack", "5s-latency-pack", "game-mode-enable" },
		["5s-edge-remove-complete-pack"] = new string[2] { "advanced-edge-remove", "edge-disable-pack" },
		["5s-unused-apps-pack"] = new string[2] { "remove-copilot-pack", "remove-xbox-pack" },
		["5s-null-process-trim-pack"] = new string[1] { "5s-process-null-trim-pack" },
		["5s-under-10-quest-pack"] = new string[6] { "5s-under-50-real-pack", "5s-process-omniscient-pack", "5s-process-elite-42-pack", "5s-svchost-omega-pack", "5s-background-nuke-pack", "5s-non-essential-kill-pack" },
		["5s-feel-prime-pack"] = new string[8] { "5s-latency-pack", "5s-mouse-keyboard-pack", "5s-cpu-park-gaming-pack", "5s-network-flat-zero-pack", "5s-network-insane-pack", "5s-input-omega-pack", "5s-desktop-snappy-pack", "game-mode-enable" },
		["5s-win11-slim-pack"] = new string[6] { "win11-widgets-off", "win11-copilot-policy-off", "disable-widgets-feed", "5s-debulk-ultra-pack", "telemetry-diagtrack-disable", "disable-background-apps" },
		["5s-pro-perf-pack"] = new string[8] { "game-mode-enable", "hags-enable", "mmcss-system-responsiveness-zero", "timer-resolution-high", "5s-latency-pack", "5s-mouse-keyboard-pack", "5s-cpu-park-gaming-pack", "visual-performance-pack" },
		["5s-feel-ultra-pack"] = new string[1] { "5s-feel-prime-pack" },
		["5s-gaming-focus-pack"] = new string[6] { "game-mode-enable", "hags-enable", "disable-game-dvr-full", "timer-resolution-high", "5s-latency-pack", "5s-cpu-park-gaming-pack" }
	};

	public IReadOnlyList<string> BuildForProfile(SystemProfile profile, IReadOnlyList<TweakItem> catalog)
	{
		List<TweakItem> list = catalog.Where((TweakItem t) => (!profile.IsLaptop) ? t.Desktop : t.Laptop).ToList();
		HashSet<string> hashSet = new HashSet<string>(list.Select((TweakItem t) => t.Id), StringComparer.OrdinalIgnoreCase);
		Dictionary<string, TweakItem> byId = list.ToDictionary<TweakItem, string>((TweakItem t) => t.Id, StringComparer.OrdinalIgnoreCase);
		List<string> list2 = new List<string>
		{
			"restore-point",
			"5s-transcend-v21-pack",
			"5s-transcend-pack",
			"5s-ultimate-gaming-pack",
			"5s-under-10-quest-pack",
			"5s-bloat-annihilator-pack",
			"5s-office-annihilate-pack",
			"5s-copilot-annihilate-pack",
			"5s-session-hygiene-pack",
			"5s-edge-annihilate-pack",
			"5s-microsoft-purge-pack",
			"5s-daily-renew-pack",
			"5s-brave-only-browser-pack",
			"5s-start-menu-annihilator-pack",
			"5s-camera-off-pack",
			"5s-fivem-ultimate-safe-pack",
			"5s-gta-fivem-audio-repair-pack",
			"5s-pro-gamer-full-opti-pack",
			"5s-network-flat-zero-pack",
			"5s-network-esports-pack",
			"5s-network-turbo-pack",
			"5s-system-polish-pack",
			profile.IsLaptop ? "5s-network-laptop-zero-latency-pack" : "5s-network-adaptive-zero-ping-pack",
			"5s-gaming-silent-thermal-pack",
			"5s-full-device-opti-pack",
			"5s-edge-remove-complete-pack",
			"5s-unused-apps-pack",
			"5s-junk-cleanup-pack",
			"5s-space-max-pack",
			"5s-display-preserve-pack",
			"5s-display-brightness-fix",
			"5s-cpu-park-omega-pack",
			"5s-cpu-park-gaming-pack",
			"5s-memory-guard-pack",
			"5s-memory-flush-v2-pack",
			"5s-mouse-keyboard-pack",
			"5s-feel-ultra-pack",
			"5s-feel-prime-pack",
			"5s-win11-slim-pack",
			"5s-pro-perf-pack",
			"5s-bloat-scrub-v5-pack",
			"5s-runtime-trim-pack",
			"5s-gaming-focus-pack",
			"5s-latency-pack",
			"discord-optimize-pack",
			"game-mode-enable",
			"hags-enable",
			"timer-resolution-high",
			"disable-game-dvr-full",
			"game-bar-disable",
			"nvidia-low-latency-hint",
			"startup-trim-pack",
			"background-trim-safe",
			"debloat-kill-processes",
			"5s-hp-oem-trim-pack",
			"5s-null-process-trim-pack",
			"5s-amd-gpu-tweaks-pack"
		};
		if (!profile.IsLaptop)
		{
			if (hashSet.Contains("5s-ethernet-omega-pack"))
			{
				list2.Add("5s-ethernet-omega-pack");
			}
			if (hashSet.Contains("5s-ethernet-zero-ping-pack"))
			{
				list2.Add("5s-ethernet-zero-ping-pack");
			}
		}
		if (profile.RamGb >= 16.0 && hashSet.Contains("5s-svchost-omega-pack"))
		{
			list2.Add("5s-svchost-omega-pack");
		}
		if (profile.IsLaptop)
		{
			list2.Add("5s-laptop-desktop-feel-pack");
			list2.Add("5s-laptop-desktop-max-pack");
			list2.Add("5s-laptop-whisper-runtime-pack");
		}
		else
		{
			list2.Add("5s-desktop-max-pack");
		}
		if (profile.GpuVendor.Contains("NVIDIA", StringComparison.OrdinalIgnoreCase))
		{
			list2.Add("5s-nvidia-safe-pack");
			if (hashSet.Contains("gpu-nvidia-tweaks-pack"))
			{
				list2.Add("gpu-nvidia-tweaks-pack");
			}
		}
		else if (profile.GpuVendor.Contains("AMD", StringComparison.OrdinalIgnoreCase))
		{
			list2.Add("gpu-amd-full-hint-pack");
		}
		HashSet<string> hashSet2 = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
		foreach (string item in list2)
		{
			if (hashSet.Contains(item) && (!byId.TryGetValue(item, out var value) || !TweakHarmPolicy.IsBlockedForFullOpti(value)))
			{
				hashSet2.Add(item);
			}
		}
		HashSet<string> hashSet3 = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
		foreach (string item2 in hashSet2.ToList())
		{
			AddCoverage(hashSet3, item2);
		}
		foreach (TweakItem item3 in list)
		{
			if (!TweakHarmPolicy.IsBlockedForFullOpti(item3) && !hashSet3.Contains(item3.Id) && !IsSupersededByPack(hashSet2, item3.Id) && (!(item3.Risk == "Advanced") || IsAdvancedWorthIncluding(item3)))
			{
				hashSet2.Add(item3.Id);
			}
		}
		return hashSet2.OrderBy((string id) => (!byId.TryGetValue(id, out var value2)) ? "Z" : value2.Category).ThenBy<string, string>((string id) => id, StringComparer.OrdinalIgnoreCase).ToList();
	}

	private static bool IsAdvancedWorthIncluding(TweakItem t)
	{
		string text = (t.Name + " " + t.PlainEnglish).ToLowerInvariant();
		if (!text.Contains("process") && !text.Contains("defender") && !text.Contains("service") && !text.Contains("debloat"))
		{
			return text.Contains("performance");
		}
		return true;
	}

	private static void AddCoverage(HashSet<string> covered, string packId)
	{
		if (PackCovers.TryGetValue(packId, out string[] value))
		{
			string[] array = value;
			foreach (string item in array)
			{
				covered.Add(item);
			}
		}
	}

	private static bool IsSupersededByPack(HashSet<string> selectedPacks, string tweakId)
	{
		foreach (string selectedPack in selectedPacks)
		{
			if (PackCovers.TryGetValue(selectedPack, out string[] value) && value.Any((string c) => c.Equals(tweakId, StringComparison.OrdinalIgnoreCase)))
			{
				return true;
			}
		}
		return false;
	}

	public IReadOnlyList<string> BuildCompactBullets(SystemProfile profile, int tweakCount)
	{
		string text = (profile.IsLaptop ? "Laptop MAX on AC" : "Desktop TRANSCEND");
		return new _003C_003Ez__ReadOnlyArray<string>(new string[5]
		{
			$"{tweakCount} tweaks on this PC",
			"TRANSCEND v21 + network turbo + memory guard",
			"Driver upgrade is manual (GPU tab), not in Full Opti",
			"Brightness slider on Home if you need it",
			text + " · Steam / FiveM / Discord stay"
		});
	}
}
