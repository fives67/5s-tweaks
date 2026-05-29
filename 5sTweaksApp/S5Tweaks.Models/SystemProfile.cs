namespace S5Tweaks.Models;

public sealed class SystemProfile
{
	public string Hostname { get; set; } = "";

	public string Manufacturer { get; set; } = "";

	public string Model { get; set; } = "";

	public string FormFactor { get; set; } = "Desktop";

	public bool IsLaptop { get; set; }

	public double RamGb { get; set; }

	public int Cores { get; set; }

	public int Threads { get; set; }

	public string CpuName { get; set; } = "";

	public string GpuName { get; set; } = "";

	public string GpuVendor { get; set; } = "";

	public string GpuDriverVersion { get; set; } = "";

	public string GpuDriverDate { get; set; } = "";

	public string OsName { get; set; } = "";

	public int OsBuild { get; set; }

	public bool IsWin11 { get; set; }

	public string RecommendedPreset { get; set; } = "DesktopMaxFPS";

	public string HardwareTier { get; set; } = "Mid-range";

	public string WindowsBuildLabel { get; set; } = "";

	public string DisplayVersion { get; set; } = "";

	public string OsFullLabel { get; set; } = "";

	public string WindowsEdition { get; set; } = "";

	public string KernelVersion { get; set; } = "";

	public int OsUbr { get; set; }

	public string Motherboard { get; set; } = "";

	public string BiosVersion { get; set; } = "";

	public string BiosVendor { get; set; } = "";

	public int SvcHostThresholdKb { get; set; }

	public bool SteamInstalled { get; set; }

	public string? SteamPath { get; set; }
}
