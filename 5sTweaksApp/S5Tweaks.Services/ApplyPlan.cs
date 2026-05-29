using System.Collections.Generic;

namespace S5Tweaks.Services;

public sealed class ApplyPlan
{
	public string DeviceSummary { get; init; } = "";

	public List<ApplyPlanSection> Sections { get; init; } = new List<ApplyPlanSection>();

	public List<string> Keeps { get; init; } = new List<string>();

	public bool NeedsReboot { get; init; }

	public int TweakCount { get; init; }
}
