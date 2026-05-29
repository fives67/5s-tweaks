using System.Collections.Generic;

namespace S5Tweaks.Services;

public sealed class ApplyCompletionResult
{
	public string Status { get; set; } = "";

	public int ProcessBefore { get; set; }

	public int ProcessAfter { get; set; }

	public int TweakCount { get; set; }

	public string? Error { get; set; }

	public string Utc { get; set; } = "";

	public List<string> TweakIds { get; set; } = new List<string>();
}
