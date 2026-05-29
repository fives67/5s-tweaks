namespace S5Tweaks.Services;

public sealed class GtaSettingsApplyResult
{
	public bool Success { get; init; }

	public string Message { get; init; } = "";

	public string TierId { get; init; } = "";

	public string TierLabel { get; init; } = "";

	public string SettingsPath { get; init; } = "";

	public string? BackupPath { get; init; }

	public int ValuesChanged { get; init; }
}
