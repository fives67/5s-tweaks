using System.Collections.Generic;

namespace S5Tweaks.Services;

public sealed class AppliedTweaksHistory
{
	public List<AppliedTweakEntry> Entries { get; set; } = new List<AppliedTweakEntry>();
}
