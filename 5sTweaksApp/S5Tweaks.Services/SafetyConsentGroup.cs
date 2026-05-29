using System.Collections.Generic;

namespace S5Tweaks.Services;

public sealed class SafetyConsentGroup
{
	public SafetyConsentCategory Category { get; init; }

	public string Title { get; init; } = "";

	public string Explanation { get; init; } = "";

	public List<string> TweakLabels { get; init; } = new List<string>();
}
