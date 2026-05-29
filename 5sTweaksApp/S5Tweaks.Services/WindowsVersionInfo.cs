namespace S5Tweaks.Services;

public sealed class WindowsVersionInfo
{
	public int Build { get; set; }

	public int Ubr { get; set; }

	public string DisplayVersion { get; set; } = "";

	public string EditionId { get; set; } = "";

	public string ProductName { get; set; } = "";

	public string BuildLabEx { get; set; } = "";

	public string KernelVersion { get; set; } = "";

	public bool IsWin11 { get; set; }

	public string OsCaption { get; set; } = "";

	public string FullLabel { get; set; } = "";

	public string BuildProfileLabel { get; set; } = "";
}
