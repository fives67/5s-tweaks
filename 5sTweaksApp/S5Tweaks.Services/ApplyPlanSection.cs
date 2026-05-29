using System.Collections.Generic;

namespace S5Tweaks.Services;

public sealed class ApplyPlanSection
{
	public string Title { get; init; } = "";

	public List<string> Items { get; set; } = new List<string>();
}
