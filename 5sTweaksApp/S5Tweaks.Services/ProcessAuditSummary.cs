using System;
using System.Collections.Generic;

namespace S5Tweaks.Services;

public sealed class ProcessAuditSummary
{
	public int Total { get; init; }

	public int BloatCount { get; init; }

	public int KeepCount { get; init; }

	public IReadOnlyList<ProcessAuditEntry> Entries { get; init; } = Array.Empty<ProcessAuditEntry>();
}
