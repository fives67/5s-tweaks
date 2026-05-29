namespace S5Tweaks.Services;

public sealed class ApplyProofResult
{
	public int ProcessBefore { get; init; }

	public int ProcessAfter { get; init; }

	public int ProcessDelta { get; init; }

	public int HealthScore { get; init; }

	public bool BootEnforceTask { get; init; }

	public bool BootRepeatTask { get; init; }

	public bool BloatGuardTask { get; init; }

	public string Message { get; init; } = "";
}
