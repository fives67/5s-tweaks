using System;

namespace S5Tweaks.Services;

public static class ApplyStatusFormatter
{
	public static string Title => "Tweaking your computer";

	public static string Complete => "Done — reboot for the full effect.";

	public static string PhaseLabel(double fraction)
	{
		int num = (int)(Math.Clamp(fraction, 0.0, 1.0) * 100.0);
		if (num < 75)
		{
			if (num < 35)
			{
				if (num < 15)
				{
					return "Preparing your PC…";
				}
				return "Registry & system settings…";
			}
			if (num < 55)
			{
				return "Services & startup…";
			}
			return "Processes & memory…";
		}
		if (num < 90)
		{
			return "Network & performance…";
		}
		return "Finishing up…";
	}

	public static string StatusForTweak(string? tweakId)
	{
		if (string.IsNullOrWhiteSpace(tweakId))
		{
			return "Tweaking your PC…";
		}
		string text = tweakId.ToLowerInvariant();
		if (text.Contains("transcend"))
		{
			return "Applying TRANSCEND MAX — ultimate performance…";
		}
		if (text.Contains("under-10") || text.Contains("under-50") || text.Contains("process-omniscient") || text.Contains("process-apex"))
		{
			return "Lowering background processes…";
		}
		if (text.Contains("bloat") || text.Contains("office") || text.Contains("copilot") || text.Contains("edge-annihilate") || text.Contains("microsoft-purge"))
		{
			return "Removing bloat & Microsoft clutter…";
		}
		if (text.Contains("session-hygiene") || text.Contains("deep-clean") || text.Contains("disk-insane") || text.Contains("space-max") || text.Contains("junk"))
		{
			return "Cleaning temp, logs & disk junk…";
		}
		if (text.Contains("memory") || text.Contains("standby") || text.Contains("memreduct") || text.Contains("memory-flush"))
		{
			return "Clearing RAM & standby memory…";
		}
		if (text.Contains("cpu-park"))
		{
			if (!text.Contains("quiet"))
			{
				return "Unparking CPU cores for max FPS…";
			}
			return "Parking CPU cores for quiet mode…";
		}
		if (text.Contains("network") || text.Contains("ethernet") || text.Contains("wifi") || text.Contains("latency"))
		{
			return "Tuning network for low latency…";
		}
		if (text.Contains("nvidia") || text.Contains("gpu") || text.Contains("display"))
		{
			return "GPU & display tuning…";
		}
		if (text.Contains("defender") || text.Contains("tamper"))
		{
			return "Security lean profile…";
		}
		if (text.Contains("restore-point"))
		{
			return "Creating restore point…";
		}
		if (text.Contains("fivem") || text.Contains("fortnite") || text.Contains("gta") || text.Contains("game"))
		{
			return "Game performance pack…";
		}
		if (text.Contains("singularity") || text.Contains("universal-max") || text.Contains("apex-tyrant"))
		{
			return "Maximum optimization stack…";
		}
		if (text.Contains("svchost"))
		{
			return "Merging service hosts (fewer processes after reboot)…";
		}
		if (text.Contains("service"))
		{
			return "Trimming Windows services…";
		}
		if (text.Contains("native"))
		{
			return "Native engine pass…";
		}
		if (text.Contains("auto-heal"))
		{
			return "Locking tweaks in place…";
		}
		return "Tweaking your PC…";
	}

	public static string BottomProgress(string? tweakId)
	{
		return StatusForTweak(tweakId);
	}
}
