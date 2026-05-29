namespace S5Tweaks.Services;

public sealed class AppliedTweakEntry
{
	public string Id { get; set; } = "";

	public string Name { get; set; } = "";

	public string AppliedUtc { get; set; } = "";

	public bool Active { get; set; } = true;
}
