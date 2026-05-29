using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public sealed class BiosGuideService
{
	private sealed record BoardMatch(string Vendor, string EnterKey, IReadOnlyList<string> MenuMap)
	{
		public static BoardMatch Generic()
		{
			return new BoardMatch("Generic", "DEL or F2", new _003C_003Ez__ReadOnlyArray<string>(new string[3] { "Load Optimized Defaults", "Enable XMP/EXPO", "Save & Exit (F10)" }));
		}
	}

	private sealed record MasterOcRoot(string[] Safety, Block Dram, AmdPboBlock AmdPbo, Block IntelOc, Block Voltage, Block PostOc)
	{
		public static MasterOcRoot Empty()
		{
			return new MasterOcRoot(new string[2] { "Change one setting at a time", "Enable XMP before OC" }, new Block("DRAM", new _003C_003Ez__ReadOnlySingleElementList<string>("Enable XMP/EXPO Profile 1")), new AmdPboBlock("AMD PBO", Array.Empty<string>(), new _003C_003Ez__ReadOnlySingleElementList<string>("PBO Advanced → Motherboard")), new Block("Intel", new _003C_003Ez__ReadOnlyArray<string>(new string[2] { "Enable XMP", "Leave Turbo ON" })), new Block("Voltage", new _003C_003Ez__ReadOnlySingleElementList<string>("Do not exceed DRAM kit max voltage")), new Block("After BIOS", new _003C_003Ez__ReadOnlySingleElementList<string>("Reboot and apply 5s Tweaks Ultra 55")));
		}
	}

	private sealed record Block(string Title, IReadOnlyList<string> Steps);

	private sealed record AmdPboBlock(string Title, IReadOnlyList<string> Menus, IReadOnlyList<string> Steps);

	public string BuildGuide(SystemProfile profile)
	{
		return BuildGuide(profile, includeMasterOc: true);
	}

	public string BuildDeviceOnlyGuide(SystemProfile profile)
	{
		BoardMatch boardMatch = LoadBoardMatch(profile.Motherboard, profile.Manufacturer);
		string text = (profile.CpuName.Contains("AMD", StringComparison.OrdinalIgnoreCase) ? "AMD" : (profile.CpuName.Contains("Intel", StringComparison.OrdinalIgnoreCase) ? "Intel" : "Generic"));
		StringBuilder stringBuilder = new StringBuilder();
		stringBuilder.AppendLine("╔══════════════════════════════════════════════════════════════╗");
		stringBuilder.AppendLine("║     BIOS — THIS PC ONLY (follow in order, do not skip)       ║");
		stringBuilder.AppendLine("╚══════════════════════════════════════════════════════════════╝");
		stringBuilder.AppendLine();
		StringBuilder stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder3 = stringBuilder2;
		StringBuilder.AppendInterpolatedStringHandler handler = new StringBuilder.AppendInterpolatedStringHandler(8, 2, stringBuilder2);
		handler.AppendLiteral("PC:    ");
		handler.AppendFormatted(Trim(profile.Manufacturer));
		handler.AppendLiteral(" ");
		handler.AppendFormatted(Trim(profile.Model));
		stringBuilder3.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder4 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(7, 1, stringBuilder2);
		handler.AppendLiteral("Board: ");
		handler.AppendFormatted(Trim(profile.Motherboard));
		stringBuilder4.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder5 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(7, 1, stringBuilder2);
		handler.AppendLiteral("CPU:   ");
		handler.AppendFormatted(Trim(profile.CpuName));
		stringBuilder5.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder6 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(10, 1, stringBuilder2);
		handler.AppendLiteral("RAM:   ");
		handler.AppendFormatted(profile.RamGb, "0");
		handler.AppendLiteral(" GB");
		stringBuilder6.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder7 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(7, 1, stringBuilder2);
		handler.AppendLiteral("GPU:   ");
		handler.AppendFormatted(Trim(profile.GpuName));
		stringBuilder7.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder8 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(8, 2, stringBuilder2);
		handler.AppendLiteral("BIOS:  ");
		handler.AppendFormatted(Trim(profile.BiosVendor));
		handler.AppendLiteral(" ");
		handler.AppendFormatted(Trim(profile.BiosVersion));
		stringBuilder8.AppendLine(ref handler);
		stringBuilder.AppendLine();
		AppendBiosWhyItMatters(stringBuilder, profile);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder9 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(54, 1, stringBuilder2);
		handler.AppendLiteral("Press [");
		handler.AppendFormatted(boardMatch.EnterKey);
		handler.AppendLiteral("] repeatedly at power-on (before Windows logo).");
		stringBuilder9.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder10 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(12, 1, stringBuilder2);
		handler.AppendLiteral("Menu style: ");
		handler.AppendFormatted(boardMatch.Vendor);
		stringBuilder10.AppendLine(ref handler);
		stringBuilder.AppendLine();
		int num = 1;
		stringBuilder.AppendLine("── Enter BIOS ──");
		foreach (string item in boardMatch.MenuMap.Take(4))
		{
			stringBuilder2 = stringBuilder;
			StringBuilder stringBuilder11 = stringBuilder2;
			handler = new StringBuilder.AppendInterpolatedStringHandler(4, 2, stringBuilder2);
			handler.AppendLiteral("  ");
			handler.AppendFormatted(num++);
			handler.AppendLiteral(". ");
			handler.AppendFormatted(item);
			stringBuilder11.AppendLine(ref handler);
		}
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("── Performance (your hardware) ──");
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder12 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(48, 1, stringBuilder2);
		handler.AppendLiteral("  ");
		handler.AppendFormatted(num++);
		handler.AppendLiteral(". Load Optimized Defaults → Save (clean slate)");
		stringBuilder12.AppendLine(ref handler);
		if (text == "AMD")
		{
			stringBuilder2 = stringBuilder;
			StringBuilder stringBuilder13 = stringBuilder2;
			handler = new StringBuilder.AppendInterpolatedStringHandler(69, 2, stringBuilder2);
			handler.AppendLiteral("  ");
			handler.AppendFormatted(num++);
			handler.AppendLiteral(". Enable EXPO (AI Tweaker / OC → DRAM → EXPO Profile 1) for ");
			handler.AppendFormatted(profile.RamGb, "0");
			handler.AppendLiteral(" GB kit");
			stringBuilder13.AppendLine(ref handler);
		}
		else if (text == "Intel")
		{
			stringBuilder2 = stringBuilder;
			StringBuilder stringBuilder14 = stringBuilder2;
			handler = new StringBuilder.AppendInterpolatedStringHandler(60, 2, stringBuilder2);
			handler.AppendLiteral("  ");
			handler.AppendFormatted(num++);
			handler.AppendLiteral(". Enable XMP Profile 1 (AI Tweaker / OC → XMP) for ");
			handler.AppendFormatted(profile.RamGb, "0");
			handler.AppendLiteral(" GB kit");
			stringBuilder14.AppendLine(ref handler);
		}
		else
		{
			stringBuilder2 = stringBuilder;
			StringBuilder stringBuilder15 = stringBuilder2;
			handler = new StringBuilder.AppendInterpolatedStringHandler(39, 2, stringBuilder2);
			handler.AppendLiteral("  ");
			handler.AppendFormatted(num++);
			handler.AppendLiteral(". Enable XMP or EXPO for your ");
			handler.AppendFormatted(profile.RamGb, "0");
			handler.AppendLiteral(" GB RAM");
			stringBuilder15.AppendLine(ref handler);
		}
		if (profile.GpuVendor == "NVIDIA")
		{
			stringBuilder2 = stringBuilder;
			StringBuilder stringBuilder16 = stringBuilder2;
			handler = new StringBuilder.AppendInterpolatedStringHandler(62, 2, stringBuilder2);
			handler.AppendLiteral("  ");
			handler.AppendFormatted(num++);
			handler.AppendLiteral(". Above 4G Decoding → Enabled · Re-Size BAR → Enabled (for ");
			handler.AppendFormatted(Trim(profile.GpuName));
			handler.AppendLiteral(")");
			stringBuilder16.AppendLine(ref handler);
		}
		if (profile.IsLaptop)
		{
			stringBuilder2 = stringBuilder;
			StringBuilder stringBuilder17 = stringBuilder2;
			handler = new StringBuilder.AppendInterpolatedStringHandler(66, 1, stringBuilder2);
			handler.AppendLiteral("  ");
			handler.AppendFormatted(num++);
			handler.AppendLiteral(". Hybrid graphics → Discrete only / dGPU only (if option exists)");
			stringBuilder17.AppendLine(ref handler);
			stringBuilder2 = stringBuilder;
			StringBuilder stringBuilder18 = stringBuilder2;
			handler = new StringBuilder.AppendInterpolatedStringHandler(54, 1, stringBuilder2);
			handler.AppendLiteral("  ");
			handler.AppendFormatted(num++);
			handler.AppendLiteral(". On battery: Quiet fan · On AC: Performance / Turbo");
			stringBuilder18.AppendLine(ref handler);
		}
		else if (text == "AMD")
		{
			stringBuilder2 = stringBuilder;
			StringBuilder stringBuilder19 = stringBuilder2;
			handler = new StringBuilder.AppendInterpolatedStringHandler(82, 1, stringBuilder2);
			handler.AppendLiteral("  ");
			handler.AppendFormatted(num++);
			handler.AppendLiteral(". PBO: Advanced/Motherboard → PBO Limits Motherboard → Curve Optimizer start −10");
			stringBuilder19.AppendLine(ref handler);
		}
		else if (text == "Intel")
		{
			stringBuilder2 = stringBuilder;
			StringBuilder stringBuilder20 = stringBuilder2;
			handler = new StringBuilder.AppendInterpolatedStringHandler(76, 1, stringBuilder2);
			handler.AppendLiteral("  ");
			handler.AppendFormatted(num++);
			handler.AppendLiteral(". Turbo Boost → Enabled · Long Duration Power Limit → 125W+ (good cooling)");
			stringBuilder20.AppendLine(ref handler);
		}
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder21 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(76, 1, stringBuilder2);
		handler.AppendLiteral("  ");
		handler.AppendFormatted(num++);
		handler.AppendLiteral(". Fast Boot → Enabled · Wake on LAN → Disabled (fewer background services)");
		stringBuilder21.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder22 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(37, 1, stringBuilder2);
		handler.AppendLiteral("  ");
		handler.AppendFormatted(num++);
		handler.AppendLiteral(". Save & Exit → reboot into Windows");
		stringBuilder22.AppendLine(ref handler);
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("── After BIOS (Windows) ──");
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder23 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(46, 1, stringBuilder2);
		handler.AppendLiteral("  ");
		handler.AppendFormatted(num++);
		handler.AppendLiteral(". Run 5s Tweaks → FULL OPTI → Apply as Admin");
		stringBuilder23.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder24 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(33, 1, stringBuilder2);
		handler.AppendLiteral("  ");
		handler.AppendFormatted(num++);
		handler.AppendLiteral(". Restart PC once (cold reboot)");
		stringBuilder24.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder25 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(62, 2, stringBuilder2);
		handler.AppendLiteral("  ");
		handler.AppendFormatted(num++);
		handler.AppendLiteral(". Task Manager → Processes — aim under ");
		handler.AppendFormatted(45);
		handler.AppendLiteral(" idle with Brave only");
		stringBuilder25.AppendLine(ref handler);
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("── If PC won't boot ──");
		stringBuilder.AppendLine("  • Clear CMOS (motherboard manual) → Load Optimized Defaults → exit");
		stringBuilder.AppendLine();
		if (IsHpSystem(profile))
		{
			AppendHpMasterGuide(stringBuilder, profile);
		}
		stringBuilder.AppendLine("5s cannot change BIOS for you. Download BIOS updates only from your OEM/board site.");
		return stringBuilder.ToString();
	}

	public string BuildGuide(SystemProfile profile, bool includeMasterOc)
	{
		BoardMatch boardMatch = LoadBoardMatch(profile.Motherboard, profile.Manufacturer);
		string text = (profile.CpuName.Contains("AMD", StringComparison.OrdinalIgnoreCase) ? "AMD" : (profile.CpuName.Contains("Intel", StringComparison.OrdinalIgnoreCase) ? "Intel" : "Generic"));
		StringBuilder stringBuilder = new StringBuilder();
		stringBuilder.AppendLine("╔══════════════════════════════════════════════════════════════╗");
		stringBuilder.AppendLine("║        BIOS OC MASTER — DRAM · PBO · VOLTAGE · YOUR PC       ║");
		stringBuilder.AppendLine("╚══════════════════════════════════════════════════════════════╝");
		stringBuilder.AppendLine();
		AppendSafety(stringBuilder);
		AppendEnhancedTutorial(stringBuilder, profile);
		if (IsHpSystem(profile))
		{
			AppendHpMasterGuide(stringBuilder, profile);
		}
		AppendExpectedGains(stringBuilder, profile, text);
		stringBuilder.AppendLine("┌─ YOUR HARDWARE (detected) ───────────────────────────────────┐");
		StringBuilder stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder3 = stringBuilder2;
		StringBuilder.AppendInterpolatedStringHandler handler = new StringBuilder.AppendInterpolatedStringHandler(13, 2, stringBuilder2);
		handler.AppendLiteral("│ PC:       ");
		handler.AppendFormatted(Trim(profile.Manufacturer));
		handler.AppendLiteral(" ");
		handler.AppendFormatted(Trim(profile.Model));
		stringBuilder3.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder4 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(12, 1, stringBuilder2);
		handler.AppendLiteral("│ Board:    ");
		handler.AppendFormatted(Trim(profile.Motherboard));
		stringBuilder4.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder5 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(13, 2, stringBuilder2);
		handler.AppendLiteral("│ BIOS:     ");
		handler.AppendFormatted(Trim(profile.BiosVendor));
		handler.AppendLiteral(" ");
		handler.AppendFormatted(Trim(profile.BiosVersion));
		stringBuilder5.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder6 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(12, 1, stringBuilder2);
		handler.AppendLiteral("│ CPU:      ");
		handler.AppendFormatted(Trim(profile.CpuName));
		stringBuilder6.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder7 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(52, 1, stringBuilder2);
		handler.AppendLiteral("│ RAM:      ");
		handler.AppendFormatted(profile.RamGb);
		handler.AppendLiteral(" GB — enable EXPO/XMP for this kit FIRST");
		stringBuilder7.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder8 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(12, 1, stringBuilder2);
		handler.AppendLiteral("│ GPU:      ");
		handler.AppendFormatted(Trim(profile.GpuName));
		stringBuilder8.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder9 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(13, 2, stringBuilder2);
		handler.AppendLiteral("│ Windows:  ");
		handler.AppendFormatted(Trim(profile.OsName));
		handler.AppendLiteral(" ");
		handler.AppendFormatted(profile.WindowsBuildLabel);
		stringBuilder9.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder10 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(58, 1, stringBuilder2);
		handler.AppendLiteral("│ SvcHost:   threshold ");
		handler.AppendFormatted(profile.SvcHostThresholdKb, "N0");
		handler.AppendLiteral(" KB after 5s svchost tweak + reboot");
		stringBuilder10.AppendLine(ref handler);
		stringBuilder.AppendLine("└────────────────────────────────────────────────────────────┘");
		stringBuilder.AppendLine();
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder11 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(50, 1, stringBuilder2);
		handler.AppendLiteral("▶ ENTER BIOS: [");
		handler.AppendFormatted(boardMatch.EnterKey);
		handler.AppendLiteral("] at power-on (before Windows logo)");
		stringBuilder11.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder12 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(14, 1, stringBuilder2);
		handler.AppendLiteral("▶ MENU STYLE: ");
		handler.AppendFormatted(boardMatch.Vendor);
		stringBuilder12.AppendLine(ref handler);
		int num = 1;
		foreach (string item in boardMatch.MenuMap)
		{
			stringBuilder2 = stringBuilder;
			StringBuilder stringBuilder13 = stringBuilder2;
			handler = new StringBuilder.AppendInterpolatedStringHandler(5, 2, stringBuilder2);
			handler.AppendLiteral("   ");
			handler.AppendFormatted(num++);
			handler.AppendLiteral(". ");
			handler.AppendFormatted(item);
			stringBuilder13.AppendLine(ref handler);
		}
		stringBuilder.AppendLine();
		if (includeMasterOc)
		{
			AppendMasterOc(stringBuilder, text);
		}
		AppendCpuSpecific(stringBuilder, text, profile);
		AppendHiddenTweaks(stringBuilder, profile);
		if (profile.IsLaptop)
		{
			AppendLaptopLowProcessBios(stringBuilder, profile, text);
		}
		AppendRevert(stringBuilder);
		stringBuilder.AppendLine("5s Tweaks cannot flash BIOS. Download BIOS only from your board vendor site.");
		return stringBuilder.ToString();
	}

	private static void AppendSafety(StringBuilder sb)
	{
		MasterOcRoot masterOcRoot = LoadMasterOc();
		sb.AppendLine("┌─ SAFETY (read first) ────────────────────────────────────────┐");
		string[] safety = masterOcRoot.Safety;
		foreach (string value in safety)
		{
			StringBuilder.AppendInterpolatedStringHandler handler = new StringBuilder.AppendInterpolatedStringHandler(4, 1, sb);
			handler.AppendLiteral("│ • ");
			handler.AppendFormatted(value);
			sb.AppendLine(ref handler);
		}
		sb.AppendLine("└────────────────────────────────────────────────────────────┘");
		sb.AppendLine();
	}

	private static void AppendExpectedGains(StringBuilder sb, SystemProfile p, string cpuVendor)
	{
		string text = ((p.RamGb >= 16.0) ? "your RAM kit" : $"{p.RamGb:0} GB — enable XMP/EXPO carefully");
		sb.AppendLine("┌─ HOW MUCH BETTER AFTER BIOS (realistic) ─────────────────────┐");
		sb.AppendLine("│ Do 5s FULL OPTI + reboot FIRST — then BIOS. Both together is best.");
		sb.AppendLine("│");
		sb.AppendLine("│ SOFTWARE ONLY (5s FULL OPTI + reboot):");
		sb.AppendLine("│   • Idle processes: often −40 to −80");
		sb.AppendLine("│   • Games: smoother frames, less stutter, lower input delay");
		sb.AppendLine("│");
		sb.AppendLine("│ BIOS — XMP/EXPO ON (" + text + "):");
		sb.AppendLine("│   • +5% to +15% FPS in CPU-heavy games");
		sb.AppendLine("│   • Fewer micro-stutters when textures load");
		if (cpuVendor == "AMD")
		{
			sb.AppendLine("│ BIOS — PBO / Curve Optimizer (stable):");
			sb.AppendLine("│   • +3% to +12% multi-core · better 1% lows");
		}
		else if (cpuVendor == "Intel")
		{
			sb.AppendLine("│ BIOS — XMP + power limits (good cooling):");
			sb.AppendLine("│   • +5% to +10% if CPU was power-limited");
		}
		sb.AppendLine("│");
		sb.AppendLine("│ COMBINED (5s + XMP same week):");
		sb.AppendLine("│   • Typical: +10% to +25% FPS vs stock Windows");
		sb.AppendLine("│   • 1% lows: often +15% to +30% (smoother FiveM)");
		sb.AppendLine("│   • GPU (" + Trim(p.GpuName) + ") still needs driver + panel");
		sb.AppendLine("│ Will NOT fix: bad Wi‑Fi, far servers, gaming on battery");
		sb.AppendLine("└────────────────────────────────────────────────────────────┘");
		sb.AppendLine();
	}

	private static void AppendMasterOc(StringBuilder sb, string cpuVendor)
	{
		MasterOcRoot masterOcRoot = LoadMasterOc();
		AppendSection(sb, masterOcRoot.Dram.Title, masterOcRoot.Dram.Steps);
		if (cpuVendor == "AMD")
		{
			AppendSection(sb, masterOcRoot.AmdPbo.Title, masterOcRoot.AmdPbo.Menus.Concat(masterOcRoot.AmdPbo.Steps).ToList());
		}
		else if (cpuVendor == "Intel")
		{
			AppendSection(sb, masterOcRoot.IntelOc.Title, masterOcRoot.IntelOc.Steps);
		}
		AppendSection(sb, masterOcRoot.Voltage.Title, masterOcRoot.Voltage.Steps);
		AppendSection(sb, masterOcRoot.PostOc.Title, masterOcRoot.PostOc.Steps);
	}

	private static void AppendSection(StringBuilder sb, string title, IEnumerable<string> lines)
	{
		StringBuilder.AppendInterpolatedStringHandler handler = new StringBuilder.AppendInterpolatedStringHandler(21, 1, sb);
		handler.AppendLiteral("┌─ ");
		handler.AppendFormatted(title.ToUpperInvariant());
		handler.AppendLiteral(" ─────────────────");
		sb.AppendLine(ref handler);
		foreach (string line in lines)
		{
			sb.AppendLine(line.StartsWith(' ') ? ("│" + line) : ("│ • " + line));
		}
		sb.AppendLine("└────────────────────────────────────────────────────────────┘");
		sb.AppendLine();
	}

	private static void AppendCpuSpecific(StringBuilder sb, string vendor, SystemProfile p)
	{
		sb.AppendLine("┌─ QUICK CPU SUMMARY ──────────────────────────────────────────┐");
		if (vendor == "AMD")
		{
			sb.AppendLine("│ 1. EXPO ON → 2. PBO Advanced/Motherboard → 3. CO -10 test");
			StringBuilder.AppendInterpolatedStringHandler handler = new StringBuilder.AppendInterpolatedStringHandler(8, 1, sb);
			handler.AppendLiteral("│ Chip: ");
			handler.AppendFormatted(Trim(p.CpuName));
			sb.AppendLine(ref handler);
		}
		else if (vendor == "Intel")
		{
			sb.AppendLine("│ 1. XMP Profile 1 → 2. Turbo ON → 3. Undervolt offset if 13th/14th");
		}
		else
		{
			sb.AppendLine("│ Enable XMP/DOCP only until you identify CPU vendor");
		}
		sb.AppendLine("└────────────────────────────────────────────────────────────┘");
		sb.AppendLine();
	}

	private static void AppendHiddenTweaks(StringBuilder sb, SystemProfile p)
	{
		sb.AppendLine("┌─ BIOS FPS HELPERS ───────────────────────────────────────────┐");
		sb.AppendLine("│ • Resizable BAR + Above 4G → ON");
		sb.AppendLine("│ • PCIe Gen: match GPU slot (Auto usually fine)");
		if (p.GpuVendor == "NVIDIA")
		{
			sb.AppendLine("│ • ReBAR ON in BIOS + latest NVIDIA driver");
		}
		sb.AppendLine("│ • Fan: 30% <60°C · 70% @75°C · 100% @85°C");
		sb.AppendLine("└────────────────────────────────────────────────────────────┘");
		sb.AppendLine();
	}

	private static void AppendEnhancedTutorial(StringBuilder sb, SystemProfile p)
	{
		string path = Path.Combine(AppPaths.DataRoot, "bios-tutorial-enhanced.json");
		if (!File.Exists(path))
		{
			return;
		}
		sb.AppendLine("╔══════════════════════════════════════════════════════════════╗");
		sb.AppendLine("║           STEP-BY-STEP BIOS TUTORIAL (read in order)          ║");
		sb.AppendLine("╚══════════════════════════════════════════════════════════════╝");
		sb.AppendLine();
		try
		{
			using JsonDocument jsonDocument = JsonDocument.Parse(File.ReadAllText(path));
			if (!jsonDocument.RootElement.TryGetProperty("phases", out var value))
			{
				return;
			}
			int num = 1;
			foreach (JsonElement item in value.EnumerateArray())
			{
				string value2 = item.GetProperty("title").GetString() ?? "Phase";
				StringBuilder stringBuilder = sb;
				StringBuilder stringBuilder2 = stringBuilder;
				StringBuilder.AppendInterpolatedStringHandler handler = new StringBuilder.AppendInterpolatedStringHandler(6, 1, stringBuilder);
				handler.AppendLiteral("━━ ");
				handler.AppendFormatted(value2);
				handler.AppendLiteral(" ━━");
				stringBuilder2.AppendLine(ref handler);
				if (!item.TryGetProperty("steps", out var value3))
				{
					continue;
				}
				foreach (JsonElement item2 in value3.EnumerateArray())
				{
					string value4 = item2.GetString() ?? "";
					stringBuilder = sb;
					StringBuilder stringBuilder3 = stringBuilder;
					handler = new StringBuilder.AppendInterpolatedStringHandler(4, 2, stringBuilder);
					handler.AppendLiteral("  ");
					handler.AppendFormatted(num++);
					handler.AppendLiteral(". ");
					handler.AppendFormatted(value4);
					stringBuilder3.AppendLine(ref handler);
				}
				sb.AppendLine();
			}
			if (jsonDocument.RootElement.TryGetProperty("troubleshooting", out var value5))
			{
				sb.AppendLine("━━ TROUBLESHOOTING ━━");
				foreach (JsonElement item3 in value5.EnumerateArray())
				{
					StringBuilder stringBuilder = sb;
					StringBuilder stringBuilder4 = stringBuilder;
					StringBuilder.AppendInterpolatedStringHandler handler = new StringBuilder.AppendInterpolatedStringHandler(4, 1, stringBuilder);
					handler.AppendLiteral("  • ");
					handler.AppendFormatted(item3.GetString());
					stringBuilder4.AppendLine(ref handler);
				}
				sb.AppendLine();
			}
		}
		catch
		{
		}
		string value6 = DetectOemBiosHint(p.Manufacturer);
		if (!string.IsNullOrEmpty(value6))
		{
			StringBuilder stringBuilder = sb;
			StringBuilder stringBuilder5 = stringBuilder;
			StringBuilder.AppendInterpolatedStringHandler handler = new StringBuilder.AppendInterpolatedStringHandler(15, 2, stringBuilder);
			handler.AppendLiteral("▶ Your OEM (");
			handler.AppendFormatted(Trim(p.Manufacturer));
			handler.AppendLiteral("): ");
			handler.AppendFormatted(value6);
			stringBuilder5.AppendLine(ref handler);
			sb.AppendLine();
		}
	}

	private static string DetectOemBiosHint(string manufacturer)
	{
		string text = manufacturer.ToUpperInvariant();
		if (text.Contains("HP"))
		{
			return "ESC → F10. Omen: Hybrid Graphics = Discrete only. Memory XMP Profile 1. See HP BIOS Master section below.";
		}
		if (text.Contains("DELL"))
		{
			return "BIOS key F2. Menu: Performance → Speed Shift / Turbo.";
		}
		if (text.Contains("LENOVO"))
		{
			return "BIOS key F1 or F2. Menu: Configuration → Memory XMP.";
		}
		if (text.Contains("ASUS"))
		{
			return "BIOS key DEL or F2. Menu: AI Tweaker → XMP/EXPO.";
		}
		if (text.Contains("ACER"))
		{
			return "BIOS key F2. Menu: Main → set XMP.";
		}
		if (text.Contains("MSI"))
		{
			return "BIOS key DEL. Menu: OC → A-XMP / XMP.";
		}
		return "Try F2, DEL, or F10 at power-on.";
	}

	private static void AppendLaptopLowProcessBios(StringBuilder sb, SystemProfile p, string cpuVendor)
	{
		sb.AppendLine("┌─ YOUR LAPTOP — BIOS + 5s (process target under 50) ──────────┐");
		StringBuilder stringBuilder = sb;
		StringBuilder stringBuilder2 = stringBuilder;
		StringBuilder.AppendInterpolatedStringHandler handler = new StringBuilder.AppendInterpolatedStringHandler(6, 3, stringBuilder);
		handler.AppendLiteral("│ ");
		handler.AppendFormatted(Trim(p.Manufacturer));
		handler.AppendLiteral(" ");
		handler.AppendFormatted(Trim(p.Model));
		handler.AppendLiteral(" · ");
		handler.AppendFormatted(Trim(p.CpuName));
		stringBuilder2.AppendLine(ref handler);
		stringBuilder = sb;
		StringBuilder stringBuilder3 = stringBuilder;
		handler = new StringBuilder.AppendInterpolatedStringHandler(16, 2, stringBuilder);
		handler.AppendLiteral("│ RAM ");
		handler.AppendFormatted(p.RamGb, "0");
		handler.AppendLiteral(" GB · GPU ");
		handler.AppendFormatted(Trim(p.GpuName));
		stringBuilder3.AppendLine(ref handler);
		sb.AppendLine("│");
		sb.AppendLine("│ BIOS order: Defaults → XMP/EXPO → disable wake/LAN bloat → ReBAR → Save");
		sb.AppendLine("│ Windows order: FULL OPTI → Apply → reboot → check Task Manager");
		stringBuilder = sb;
		StringBuilder stringBuilder4 = stringBuilder;
		handler = new StringBuilder.AppendInterpolatedStringHandler(44, 1, stringBuilder);
		handler.AppendLiteral("│ Target idle: under ");
		handler.AppendFormatted(45);
		handler.AppendLiteral(" processes (Brave only)");
		stringBuilder4.AppendLine(ref handler);
		stringBuilder = sb;
		StringBuilder stringBuilder5 = stringBuilder;
		handler = new StringBuilder.AppendInterpolatedStringHandler(24, 1, stringBuilder);
		handler.AppendLiteral("│ With Discord+Cursor: ~");
		handler.AppendFormatted(55);
		stringBuilder5.AppendLine(ref handler);
		if (cpuVendor == "AMD")
		{
			sb.AppendLine("│ AMD laptop: Performance on AC power, Quiet on battery");
		}
		else
		{
			sb.AppendLine("│ Intel laptop: Speed Shift Max Performance when plugged in");
		}
		sb.AppendLine("│ dGPU/MUX: Discrete Graphics only (if BIOS has hybrid graphics)");
		sb.AppendLine("└────────────────────────────────────────────────────────────┘");
		sb.AppendLine();
	}

	private static void AppendBiosWhyItMatters(StringBuilder sb, SystemProfile profile)
	{
		sb.AppendLine("── Does BIOS matter if I only use 5s Tweaks? ──");
		sb.AppendLine("  YES for the last 15–25% of performance and process stability:");
		sb.AppendLine("  • XMP/EXPO — RAM runs at rated speed (huge FPS + less stutter)");
		sb.AppendLine("  • Re-Size BAR + Above 4G — better GPU throughput on modern cards");
		sb.AppendLine("  • Disable iGPU-only / force dGPU on laptops — fewer duplicate drivers");
		sb.AppendLine("  • Fast Boot off OR on consistently — affects whether services finish at boot");
		sb.AppendLine("  Windows tweaks (5s) cannot enable XMP or BAR — only BIOS can.");
		StringBuilder.AppendInterpolatedStringHandler handler = new StringBuilder.AppendInterpolatedStringHandler(63, 1, sb);
		handler.AppendLiteral("  Order: BIOS once → FULL OPTI → cold reboot → idle ~");
		handler.AppendFormatted(35);
		handler.AppendLiteral(" processes");
		sb.AppendLine(ref handler);
		sb.AppendLine();
	}

	private static void AppendRevert(StringBuilder sb)
	{
		sb.AppendLine("┌─ WON'T BOOT? ────────────────────────────────────────────────┐");
		sb.AppendLine("│ • Clear CMOS (jumper / battery) per motherboard manual");
		sb.AppendLine("│ • Load Optimized Defaults → Save → Exit");
		sb.AppendLine("└────────────────────────────────────────────────────────────┘");
	}

	private static MasterOcRoot LoadMasterOc()
	{
		string path = Path.Combine(AppPaths.DataRoot, "bios-oc-master.json");
		if (!File.Exists(path))
		{
			return MasterOcRoot.Empty();
		}
		try
		{
			using JsonDocument jsonDocument = JsonDocument.Parse(File.ReadAllText(path));
			JsonElement rootElement = jsonDocument.RootElement;
			return new MasterOcRoot(ReadStringArray(rootElement, "safety"), ReadBlock(rootElement, "dram"), ReadAmdPbo(rootElement, "amdPbo"), ReadBlock(rootElement, "intelOc"), ReadVoltage(rootElement, "voltage"), ReadBlock(rootElement, "postOc"));
		}
		catch
		{
			return MasterOcRoot.Empty();
		}
	}

	private static Block ReadBlock(JsonElement root, string name)
	{
		if (!root.TryGetProperty(name, out var value))
		{
			return new Block("", Array.Empty<string>());
		}
		JsonElement value2;
		string title = (value.TryGetProperty("title", out value2) ? (value2.GetString() ?? "") : "");
		JsonElement value3;
		string[] steps = (value.TryGetProperty("steps", out value3) ? ReadStringArrayEl(value3) : Array.Empty<string>());
		return new Block(title, steps);
	}

	private static AmdPboBlock ReadAmdPbo(JsonElement root, string name)
	{
		if (!root.TryGetProperty(name, out var value))
		{
			return new AmdPboBlock("", Array.Empty<string>(), Array.Empty<string>());
		}
		JsonElement value2;
		string title = (value.TryGetProperty("title", out value2) ? (value2.GetString() ?? "") : "");
		JsonElement value3;
		string[] menus = (value.TryGetProperty("menus", out value3) ? ReadStringArrayEl(value3) : Array.Empty<string>());
		JsonElement value4;
		string[] steps = (value.TryGetProperty("steps", out value4) ? ReadStringArrayEl(value4) : Array.Empty<string>());
		return new AmdPboBlock(title, menus, steps);
	}

	private static Block ReadVoltage(JsonElement root, string name)
	{
		if (!root.TryGetProperty(name, out var value))
		{
			return new Block("", Array.Empty<string>());
		}
		JsonElement value2;
		string title = (value.TryGetProperty("title", out value2) ? (value2.GetString() ?? "") : "");
		JsonElement value3;
		string[] steps = (value.TryGetProperty("rules", out value3) ? ReadStringArrayEl(value3) : Array.Empty<string>());
		return new Block(title, steps);
	}

	private static string[] ReadStringArray(JsonElement root, string prop)
	{
		if (!root.TryGetProperty(prop, out var value))
		{
			return Array.Empty<string>();
		}
		return ReadStringArrayEl(value);
	}

	private static string[] ReadStringArrayEl(JsonElement el)
	{
		List<string> list = new List<string>();
		foreach (JsonElement item in el.EnumerateArray())
		{
			list.Add(item.GetString() ?? "");
		}
		return list.ToArray();
	}

	private static BoardMatch LoadBoardMatch(string motherboard, string? manufacturer = null)
	{
		string path = Path.Combine(AppPaths.DataRoot, "bios-board-paths.json");
		if (!File.Exists(path))
		{
			return BoardMatch.Generic();
		}
		using JsonDocument jsonDocument = JsonDocument.Parse(File.ReadAllText(path));
		string text = (motherboard + " " + manufacturer).Trim();
		if (string.IsNullOrWhiteSpace(text))
		{
			text = motherboard ?? "";
		}
		BoardMatch boardMatch = null;
		foreach (JsonElement item in jsonDocument.RootElement.GetProperty("boards").EnumerateArray())
		{
			string text2 = item.GetProperty("match").GetString() ?? ".*";
			List<string> list = new List<string>();
			foreach (JsonElement item2 in item.GetProperty("menuMap").EnumerateArray())
			{
				list.Add(item2.GetString() ?? "");
			}
			BoardMatch boardMatch2 = new BoardMatch(item.GetProperty("vendor").GetString() ?? "UEFI", item.GetProperty("enterKey").GetString() ?? "DEL or F2", list);
			if (text2 == ".*")
			{
				boardMatch = boardMatch2;
			}
			else if (Regex.IsMatch(text, text2, RegexOptions.IgnoreCase))
			{
				return boardMatch2;
			}
		}
		return boardMatch ?? BoardMatch.Generic();
	}

	private static bool IsHpSystem(SystemProfile p)
	{
		string text = $"{p.Manufacturer} {p.Model} {p.Motherboard}".ToUpperInvariant();
		if (!text.Contains("HP") && !text.Contains("HEWLETT") && !text.Contains("OMEN") && !text.Contains("VICTUS"))
		{
			return text.Contains("PAVILION");
		}
		return true;
	}

	private static void AppendHpMasterGuide(StringBuilder sb, SystemProfile p)
	{
		string path = Path.Combine(AppPaths.DataRoot, "bios-hp-master.json");
		if (!File.Exists(path))
		{
			return;
		}
		sb.AppendLine("╔══════════════════════════════════════════════════════════════╗");
		sb.AppendLine("║              HP BIOS MASTER — OMEN · PAVILION · VICTUS        ║");
		sb.AppendLine("╚══════════════════════════════════════════════════════════════╝");
		sb.AppendLine();
		try
		{
			using JsonDocument jsonDocument = JsonDocument.Parse(File.ReadAllText(path));
			JsonElement rootElement = jsonDocument.RootElement;
			StringBuilder stringBuilder;
			StringBuilder.AppendInterpolatedStringHandler handler;
			if (rootElement.TryGetProperty("enterKeys", out var value))
			{
				sb.AppendLine("── How to enter HP BIOS ──");
				int num = 1;
				foreach (JsonElement item in value.EnumerateArray())
				{
					stringBuilder = sb;
					StringBuilder stringBuilder2 = stringBuilder;
					handler = new StringBuilder.AppendInterpolatedStringHandler(4, 2, stringBuilder);
					handler.AppendLiteral("  ");
					handler.AppendFormatted(num++);
					handler.AppendLiteral(". ");
					handler.AppendFormatted(item.GetString());
					stringBuilder2.AppendLine(ref handler);
				}
				sb.AppendLine();
			}
			string text = (p.Model + " " + p.Motherboard).ToUpperInvariant();
			JsonElement property;
			string value2;
			if (text.Contains("OMEN") || text.Contains("VICTUS"))
			{
				property = rootElement.GetProperty("omen");
				value2 = property.GetProperty("label").GetString() ?? "HP Omen";
			}
			else if (text.Contains("ELITE") || text.Contains("PRODESK") || text.Contains("DESKTOP"))
			{
				property = rootElement.GetProperty("desktop");
				value2 = property.GetProperty("label").GetString() ?? "HP Desktop";
			}
			else
			{
				property = rootElement.GetProperty("pavilion");
				value2 = property.GetProperty("label").GetString() ?? "HP Pavilion";
			}
			stringBuilder = sb;
			StringBuilder stringBuilder3 = stringBuilder;
			handler = new StringBuilder.AppendInterpolatedStringHandler(18, 1, stringBuilder);
			handler.AppendLiteral("── ");
			handler.AppendFormatted(value2);
			handler.AppendLiteral(" (your line) ──");
			stringBuilder3.AppendLine(ref handler);
			int num2 = 1;
			foreach (JsonElement item2 in property.GetProperty("steps").EnumerateArray())
			{
				stringBuilder = sb;
				StringBuilder stringBuilder4 = stringBuilder;
				handler = new StringBuilder.AppendInterpolatedStringHandler(4, 2, stringBuilder);
				handler.AppendLiteral("  ");
				handler.AppendFormatted(num2++);
				handler.AppendLiteral(". ");
				handler.AppendFormatted(item2.GetString());
				stringBuilder4.AppendLine(ref handler);
			}
			if (rootElement.TryGetProperty("doNot", out var value3))
			{
				sb.AppendLine();
				sb.AppendLine("── Do NOT ──");
				foreach (JsonElement item3 in value3.EnumerateArray())
				{
					stringBuilder = sb;
					StringBuilder stringBuilder5 = stringBuilder;
					handler = new StringBuilder.AppendInterpolatedStringHandler(4, 1, stringBuilder);
					handler.AppendLiteral("  ✗ ");
					handler.AppendFormatted(item3.GetString());
					stringBuilder5.AppendLine(ref handler);
				}
			}
			if (rootElement.TryGetProperty("afterBios", out var value4))
			{
				sb.AppendLine();
				sb.AppendLine("── After BIOS (Windows + 5s) ──");
				num2 = 1;
				foreach (JsonElement item4 in value4.EnumerateArray())
				{
					stringBuilder = sb;
					StringBuilder stringBuilder6 = stringBuilder;
					handler = new StringBuilder.AppendInterpolatedStringHandler(4, 2, stringBuilder);
					handler.AppendLiteral("  ");
					handler.AppendFormatted(num2++);
					handler.AppendLiteral(". ");
					handler.AppendFormatted(item4.GetString());
					stringBuilder6.AppendLine(ref handler);
				}
			}
			sb.AppendLine();
		}
		catch
		{
			sb.AppendLine("(HP guide file could not be read — use F10 at boot.)");
		}
	}

	private static string Trim(string s)
	{
		if (s.Length <= 58)
		{
			return s;
		}
		return s.Substring(0, 55) + "...";
	}
}
