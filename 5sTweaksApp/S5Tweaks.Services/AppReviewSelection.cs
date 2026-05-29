using System;
using System.Collections.Generic;

namespace S5Tweaks.Services;

public sealed class AppReviewSelection
{
	public bool Active { get; set; }

	public List<string> RemoveDisplayNames { get; set; } = new List<string>();

	public List<string> KeepDisplayNames { get; set; } = new List<string>();

	public DateTime? SavedUtc { get; set; }
}
