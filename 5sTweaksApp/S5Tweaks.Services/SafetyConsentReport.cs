using System.Collections.Generic;

namespace S5Tweaks.Services;

public sealed class SafetyConsentReport
{
	public bool NeedsConsent { get; init; }

	public List<SafetyConsentGroup> Groups { get; init; } = new List<SafetyConsentGroup>();

	public List<string> AlwaysProtected { get; set; } = new List<string>();
}
