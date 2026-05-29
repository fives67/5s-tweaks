using System;
using System.Collections.Generic;
using System.Text;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public sealed class PersonalTipsService
{
	public string BuildTips(SystemProfile p)
	{
		StringBuilder stringBuilder = new StringBuilder();
		stringBuilder.AppendLine("FOR YOUR PC");
		StringBuilder stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder3 = stringBuilder2;
		StringBuilder.AppendInterpolatedStringHandler handler = new StringBuilder.AppendInterpolatedStringHandler(2, 1, stringBuilder2);
		handler.AppendLiteral("• ");
		handler.AppendFormatted(p.OsFullLabel);
		stringBuilder3.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder4 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(15, 3, stringBuilder2);
		handler.AppendLiteral("• ");
		handler.AppendFormatted(p.RamGb);
		handler.AppendLiteral(" GB RAM · ");
		handler.AppendFormatted(p.GpuVendor);
		handler.AppendLiteral(" · ");
		handler.AppendFormatted(p.FormFactor);
		stringBuilder4.AppendLine(ref handler);
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("BROWSER (best for you)");
		stringBuilder.AppendLine(RecommendBrowser(p));
		stringBuilder.AppendLine();
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder5 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(32, 1, stringBuilder2);
		handler.AppendLiteral("WINDOWS ");
		handler.AppendFormatted(p.DisplayVersion);
		handler.AppendLiteral(" — what actually matters");
		stringBuilder5.AppendLine(ref handler);
		foreach (string item in WindowsMustDo(p))
		{
			stringBuilder2 = stringBuilder;
			StringBuilder stringBuilder6 = stringBuilder2;
			handler = new StringBuilder.AppendInterpolatedStringHandler(2, 1, stringBuilder2);
			handler.AppendLiteral("• ");
			handler.AppendFormatted(item);
			stringBuilder6.AppendLine(ref handler);
		}
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("PROCESS COUNT (honest)");
		stringBuilder.AppendLine("• Windows always keeps core system processes — 50 total is not safe.");
		stringBuilder.AppendLine("• After「Lowest safe process count」+ reboot: many users see ~70–85 idle.");
		stringBuilder.AppendLine("• You're trimming background apps, not deleting Windows itself.");
		stringBuilder.AppendLine();
		if (p.IsLaptop)
		{
			stringBuilder.AppendLine("QUIET FANS");
			stringBuilder.AppendLine("• Loud fans = CPU working hard. Use「Quiet laptop」when browsing.");
			stringBuilder.AppendLine("• FiveM on charger + FiveM button only when gaming.");
			stringBuilder.AppendLine("• Clean vents, use a stand, room under 25°C if possible.");
		}
		return stringBuilder.ToString();
	}

	public static string RecommendBrowser(SystemProfile p)
	{
		return "Brave + Ultra 55 + reboot = path to ~55 processes. BIOS OC Master for DRAM/PBO. Lock updates only if you patch monthly.";
	}

	private static IEnumerable<string> WindowsMustDo(SystemProfile p)
	{
		yield return "Settings → System → Notifications → off for apps you don't need";
		yield return "Settings → Apps → Startup → turn OFF everything except security/audio";
		yield return "Settings → Gaming → Game Mode ON, Game Bar / captures OFF";
		if (p.DisplayVersion.Contains("25", StringComparison.OrdinalIgnoreCase) || p.OsBuild >= 26200)
		{
			yield return "25H2: keep Windows Update current — stability fixes help FPS";
		}
		if (p.IsLaptop)
		{
			yield return "Power: use「Best power efficiency」on battery, plug in for FiveM";
		}
		yield return "Reboot once after 5s Tweaks svchost / service tweaks";
	}
}
