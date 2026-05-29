using System;
using System.Collections.Generic;
using System.Linq;

namespace S5Tweaks.Services;

public sealed class GameProfileService
{
	public static readonly string[] FivemAllTweakIds = new string[20]
	{
		"restore-point", "fivem-laptop-quiet-insane-pack", "gta-settings-auto-apply", "tool-network-exitlag-style", "tool-memreduct-full", "fivem-cache-clear", "disable-game-dvr-fivem", "game-mode-enable", "game-dvr-disable", "game-bar-disable",
		"hags-enable", "fullscreen-optimizations-disable", "mmcss-games-scheduling-high", "network-gaming-full-pack", "debloat-kill-processes", "svchost-split-ram", "scheduled-tasks-bloat-disable", "process-hunter-ultra-safe", "visual-performance-pack", "discord-optimize-pack"
	};

	public static readonly string[] Ultra55ProcessIds = new string[3] { "restore-point", "5s-process-50-pack", "brave-switch-pack" };

	public static readonly string[] NuclearProcessIds = new string[5] { "restore-point", "5s-process-50-pack", "windows-features-trim-pack", "brave-switch-pack", "startup-trim-pack" };

	public static readonly string[] MasterFullControlIds = new string[2] { "restore-point", "master-full-control-pack" };

	public static readonly string[] WindowsUpdateLockIds = new string[2] { "restore-point", "windows-update-lock-pack" };

	public static IReadOnlyList<GameProfileInfo> Profiles { get; } = new _003C_003Ez__ReadOnlyArray<GameProfileInfo>(new GameProfileInfo[7]
	{
		new GameProfileInfo
		{
			Id = "roblox",
			Title = "Roblox",
			Subtitle = "CPU + network friendly",
			Notes = "Game Mode, DVR off, MMCSS, latency pack.",
			TweakIds = new _003C_003Ez__ReadOnlyArray<string>(new string[8] { "restore-point", "game-mode-enable", "game-dvr-disable", "game-bar-disable", "mmcss-games-scheduling-high", "network-disable-nagle-interfaces", "debloat-kill-processes", "game-roblox-priority-hint" })
		},
		new GameProfileInfo
		{
			Id = "fivem",
			Title = "FiveM",
			Subtitle = "Quiet fans + insane FPS (plugged in)",
			Notes = "All FiveM tweaks — no core-parking-off. Charger required for max FPS.",
			TweakIds = FivemAllTweakIds
		},
		new GameProfileInfo
		{
			Id = "cod",
			Title = "Call of Duty",
			Subtitle = "Low latency",
			TweakIds = new _003C_003Ez__ReadOnlyArray<string>(new string[5] { "restore-point", "game-mode-enable", "game-dvr-disable", "network-disable-nagle-interfaces", "game-cod-network-pack" })
		},
		new GameProfileInfo
		{
			Id = "fortnite",
			Title = "Fortnite",
			Subtitle = "Battle royale max",
			TweakIds = new _003C_003Ez__ReadOnlyArray<string>(new string[4] { "restore-point", "game-fortnite-max-pack", "game-mode-enable", "game-dvr-disable" })
		},
		new GameProfileInfo
		{
			Id = "valorant",
			Title = "Valorant",
			TweakIds = new _003C_003Ez__ReadOnlyArray<string>(new string[3] { "restore-point", "game-valorant-pack", "game-dvr-disable" })
		},
		new GameProfileInfo
		{
			Id = "apex",
			Title = "Apex Legends",
			TweakIds = new _003C_003Ez__ReadOnlyArray<string>(new string[3] { "restore-point", "game-apex-pack", "game-mode-enable" })
		},
		new GameProfileInfo
		{
			Id = "cs2",
			Title = "Counter-Strike 2",
			TweakIds = new _003C_003Ez__ReadOnlyArray<string>(new string[5] { "restore-point", "game-mode-enable", "game-dvr-disable", "game-cs2-low-latency-pack", "network-disable-nagle-interfaces" })
		}
	});

	public GameProfileInfo? Get(string id)
	{
		return Profiles.FirstOrDefault((GameProfileInfo p) => p.Id.Equals(id, StringComparison.OrdinalIgnoreCase));
	}
}
