using System.Collections.Generic;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public sealed class AppState
{
	public SystemProfile? Profile { get; set; }

	public List<TweakItem> Catalog { get; set; } = new List<TweakItem>();

	public bool RestartOnExit { get; set; }

	public bool PendingRebootTweaks { get; set; }

	public int ProcessCountBefore { get; set; }

	public int ProcessCountAfter { get; set; }

	public string VersionDisplay { get; set; } = "5s Tweaks v1.1";
}
