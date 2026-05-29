namespace S5Tweaks.Services;

public sealed class DiscoveredApp
{
	public string Name { get; set; } = "";

	public string Source { get; set; } = "";

	public string? ProcessName { get; set; }

	public bool IsRunning { get; set; }
}
