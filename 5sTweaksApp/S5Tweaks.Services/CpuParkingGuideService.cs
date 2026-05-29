using System;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public static class CpuParkingGuideService
{
	public static string BuildForProfile(SystemProfile p)
	{
		string value = (p.IsLaptop ? "Laptop detected" : "Desktop detected");
		bool flag = p.CpuName.Contains("AMD", StringComparison.OrdinalIgnoreCase);
		return $"5s CPU parking guide — {value}\r\nCPU: {p.CpuName}\r\n\r\nWHEN GAMING (FiveM / Fortnite)\r\n• Use preset: 「5s CPU unpark (gaming)」\r\n• Plug charger if laptop\r\n• All cores stay ready = higher FPS, more fan noise\r\n\r\nWHEN NOT GAMING (browsing, school)\r\n• Use preset: 「5s CPU park (quiet)」\r\n• Cooler fans, longer battery\r\n\r\nIF CPU STUCK AT 100%\r\n• Use 「CPU stuck at 100% — fix」on Home tab\r\n• Do NOT stack gaming unpark + old unpark-all-cores reg tweaks\r\n\r\n{(flag ? "AMD: PBO/CO in BIOS guide — parking is separate from PBO." : "Intel: use XMP + balanced vs high perf in BIOS guide.")}\r\n\r\n5s never removes apps on your keep list.";
	}
}
