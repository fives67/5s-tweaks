namespace S5Tweaks.Services;

public sealed class ProcessAuditEntry
{
	public string Name { get; init; } = "";

	public int Pid { get; init; }

	public string Category { get; init; } = "";

	public double RamMb { get; init; }

	public bool CanKill { get; init; }
}
