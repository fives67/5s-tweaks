using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using System.Text.Json;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public sealed class FivemGuideService
{
	private readonly GtaFiveMSettingsService _gta = new GtaFiveMSettingsService();

	public string BuildGuide(SystemProfile profile, GtaSettingsApplyResult? lastApply = null)
	{
		string text = _gta.ClassifyTier(profile);
		double value = GtaFiveMSettingsService.EstimateVramGb(profile.GpuName);
		Dictionary<string, string> menu = LoadFivemMenu(text);
		StringBuilder stringBuilder = new StringBuilder();
		stringBuilder.AppendLine("╔══════════════════════════════════════════════════════════════╗");
		stringBuilder.AppendLine("║     FIVEM / MODDED GTA V — MAX FPS GUIDE (YOUR PC)          ║");
		stringBuilder.AppendLine("╚══════════════════════════════════════════════════════════════╝");
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("Built for FiveM players — not story mode. Follow in order.");
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("═══════════════════════════════════════════════════════════════");
		stringBuilder.AppendLine(" FIX — UPSIDE-DOWN SCREEN OR LAUNCH ERROR");
		stringBuilder.AppendLine("═══════════════════════════════════════════════════════════════");
		stringBuilder.AppendLine("  1. Close FiveM + GTA completely (Task Manager).");
		stringBuilder.AppendLine("  2. In 5s Tweaks → Gaming → apply「FiveM display REPAIR」or PRO FiveM.");
		stringBuilder.AppendLine("  3. Still broken? Delete settings.xml, launch FiveM to main menu, quit, re-apply.");
		StringBuilder stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder3 = stringBuilder2;
		StringBuilder.AppendInterpolatedStringHandler handler = new StringBuilder.AppendInterpolatedStringHandler(11, 1, stringBuilder2);
		handler.AppendLiteral("     Path: ");
		handler.AppendFormatted(GtaFiveMSettingsService.GetGtaSettingsPath());
		stringBuilder3.AppendLine(ref handler);
		stringBuilder.AppendLine("  4. Windows Settings → Display → Landscape (not Portrait / flipped).");
		stringBuilder.AppendLine("  5. Do NOT use old「fullscreen optimizations disable」for FiveM — causes glitches.");
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("┌─ YOUR HARDWARE ──────────────────────────────────────────────┐");
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder4 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(28, 2, stringBuilder2);
		handler.AppendLiteral("│ GPU:     ");
		handler.AppendFormatted(Trim(profile.GpuName));
		handler.AppendLiteral(" (~");
		handler.AppendFormatted(value, "0");
		handler.AppendLiteral(" GB VRAM est.)");
		stringBuilder4.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder5 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(14, 1, stringBuilder2);
		handler.AppendLiteral("│ RAM:     ");
		handler.AppendFormatted(profile.RamGb);
		handler.AppendLiteral(" GB");
		stringBuilder5.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder6 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(32, 2, stringBuilder2);
		handler.AppendLiteral("│ Tier:    ");
		handler.AppendFormatted(profile.HardwareTier);
		handler.AppendLiteral(" → graphics profile: ");
		handler.AppendFormatted(text.ToUpperInvariant());
		stringBuilder6.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder7 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(11, 1, stringBuilder2);
		handler.AppendLiteral("│ Windows: ");
		handler.AppendFormatted(Trim((profile.OsFullLabel.Length > 0) ? profile.OsFullLabel : profile.OsName));
		stringBuilder7.AppendLine(ref handler);
		stringBuilder.AppendLine("└──────────────────────────────────────────────────────────────┘");
		stringBuilder.AppendLine();
		if (lastApply != null && lastApply.Success)
		{
			stringBuilder2 = stringBuilder;
			StringBuilder stringBuilder8 = stringBuilder2;
			handler = new StringBuilder.AppendInterpolatedStringHandler(42, 2, stringBuilder2);
			handler.AppendLiteral("✓ AUTO-APPLIED: ");
			handler.AppendFormatted(lastApply.ValuesChanged);
			handler.AppendLiteral(" values in settings.xml (");
			handler.AppendFormatted(lastApply.TierLabel);
			handler.AppendLiteral(")");
			stringBuilder8.AppendLine(ref handler);
		}
		else
		{
			stringBuilder.AppendLine("⚠ Click「Apply GTA graphics (auto)」in 5s Tweaks BEFORE this guide if you haven't.");
		}
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder9 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(8, 1, stringBuilder2);
		handler.AppendLiteral("  File: ");
		handler.AppendFormatted(GtaFiveMSettingsService.GetGtaSettingsPath());
		stringBuilder9.AppendLine(ref handler);
		if (!string.IsNullOrEmpty(lastApply?.BackupPath))
		{
			stringBuilder2 = stringBuilder;
			StringBuilder stringBuilder10 = stringBuilder2;
			handler = new StringBuilder.AppendInterpolatedStringHandler(10, 1, stringBuilder2);
			handler.AppendLiteral("  Backup: ");
			handler.AppendFormatted(lastApply.BackupPath);
			stringBuilder10.AppendLine(ref handler);
		}
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("═══════════════════════════════════════════════════════════════");
		stringBuilder.AppendLine(" STEP 1 — CLOSE FIVEM & GTA COMPLETELY");
		stringBuilder.AppendLine("═══════════════════════════════════════════════════════════════");
		stringBuilder.AppendLine("  • Exit FiveM, Rockstar Launcher, and GTA V from Task Manager if needed.");
		stringBuilder.AppendLine("  • Auto settings only apply when the game is NOT running.");
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("═══════════════════════════════════════════════════════════════");
		stringBuilder.AppendLine(" STEP 2 — WINDOWS (5s Tweaks buttons)");
		stringBuilder.AppendLine("═══════════════════════════════════════════════════════════════");
		stringBuilder.AppendLine("  1. System scan");
		stringBuilder.AppendLine("  2. PRO FiveM / FiveM ULTIMATE safe  →  Apply (Run as Administrator)");
		stringBuilder.AppendLine("  3. Core parking OFF + Mem Reduct trim + ExitLag-style net");
		stringBuilder.AppendLine("  4. Reboot if the terminal says svchost/services need it");
		stringBuilder.AppendLine();
		AppendF8ConsoleSection(stringBuilder, profile);
		stringBuilder.AppendLine("═══════════════════════════════════════════════════════════════");
		stringBuilder.AppendLine(" STEP 3 — FIVEM IN-GAME MENU (exact clicks)");
		stringBuilder.AppendLine("═══════════════════════════════════════════════════════════════");
		stringBuilder.AppendLine("  Launch FiveM → join any server → press ESC → Settings → Graphics:");
		stringBuilder.AppendLine();
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder11 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(26, 1, stringBuilder2);
		handler.AppendLiteral("  │ Frame limiter      →  ");
		handler.AppendFormatted(Val(menu, "frameLimiter"));
		stringBuilder11.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder12 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(26, 1, stringBuilder2);
		handler.AppendLiteral("  │ VSync              →  ");
		handler.AppendFormatted(Val(menu, "vsync"));
		stringBuilder12.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder13 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(26, 1, stringBuilder2);
		handler.AppendLiteral("  │ DirectX version    →  ");
		handler.AppendFormatted(Val(menu, "directX"));
		stringBuilder13.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder14 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(26, 1, stringBuilder2);
		handler.AppendLiteral("  │ Texture budget     →  ");
		handler.AppendFormatted(Val(menu, "textureBudget"));
		stringBuilder14.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder15 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(26, 1, stringBuilder2);
		handler.AppendLiteral("  │ Extended texture   →  ");
		handler.AppendFormatted(Val(menu, "extendedTextureBudget"));
		stringBuilder15.AppendLine(ref handler);
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder16 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(26, 1, stringBuilder2);
		handler.AppendLiteral("  │ Shadow softness    →  ");
		handler.AppendFormatted(Val(menu, "shadowSoftness"));
		stringBuilder16.AppendLine(ref handler);
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("  Advanced / GTA-linked (should match auto settings.xml):");
		stringBuilder.AppendLine("  │ MSAA               →  Off");
		stringBuilder.AppendLine("  │ VSync (GTA)        →  Off");
		stringBuilder.AppendLine("  │ Population density →  Lowest");
		stringBuilder.AppendLine("  │ Population variety →  Lowest");
		stringBuilder.AppendLine("  │ Grass quality      →  Lowest");
		stringBuilder.AppendLine("  │ Shadows            →  Lowest");
		stringBuilder.AppendLine("  │ Reflections        →  Lowest");
		stringBuilder.AppendLine();
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder17 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(8, 1, stringBuilder2);
		handler.AppendLiteral("  Note: ");
		handler.AppendFormatted(Val(menu, "notes"));
		stringBuilder17.AppendLine(ref handler);
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("═══════════════════════════════════════════════════════════════");
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder18 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(32, 1, stringBuilder2);
		handler.AppendLiteral(" STEP 4 — ");
		handler.AppendFormatted(profile.GpuVendor.ToUpperInvariant());
		handler.AppendLiteral(" CONTROL PANEL (exact)");
		stringBuilder18.AppendLine(ref handler);
		stringBuilder.AppendLine("═══════════════════════════════════════════════════════════════");
		AppendGpuPanel(stringBuilder, profile.GpuVendor);
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("═══════════════════════════════════════════════════════════════");
		stringBuilder.AppendLine(" STEP 5 — MODDED GTA / FIVEM RP (big FPS killers)");
		stringBuilder.AppendLine("═══════════════════════════════════════════════════════════════");
		stringBuilder.AppendLine("  • REMOVE or disable: NVE, QuantV, Reshade, ENB until you have stable FPS.");
		stringBuilder.AppendLine("  • Reduce/remove: large gun packs, 4K blood, EUP mega packs on low RAM.");
		stringBuilder.AppendLine("  • In server F8 console (if allowed): graphics settings — lower ped density.");
		stringBuilder.AppendLine("  • RP cities: keep draw distance LOW — CPU handles peds/vehicles.");
		stringBuilder.AppendLine("  • Use Ethernet, not Wi‑Fi, for sync and less stutter.");
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("═══════════════════════════════════════════════════════════════");
		stringBuilder.AppendLine(" STEP 6 — LAUNCH OPTIONS & FIVEM CACHE");
		stringBuilder.AppendLine("═══════════════════════════════════════════════════════════════");
		stringBuilder.AppendLine("  • 5s Tweaks wrote commandline.txt: -high -ignoreDifferentVideoCard");
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder19 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(12, 1, stringBuilder2);
		handler.AppendLiteral("    Folder: ");
		handler.AppendFormatted(GtaFiveMSettingsService.GetGtaFolder());
		stringBuilder19.AppendLine(ref handler);
		stringBuilder.AppendLine("  • FiveM cache: use「FiveM MAX」or tweak「FiveM — clear client cache」");
		stringBuilder.AppendLine("  • After GPU driver update: delete FiveM cache once, then retest.");
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("═══════════════════════════════════════════════════════════════");
		stringBuilder.AppendLine(" STEP 7 — IF FPS IS STILL LOW (troubleshooting)");
		stringBuilder.AppendLine("═══════════════════════════════════════════════════════════════");
		stringBuilder.AppendLine("  • Lower resolution 25% (e.g. 1920×1080 → 1280×720 borderless).");
		stringBuilder.AppendLine("  • Monitor Task Manager: CPU 100% = population/scripts; GPU 100% = textures/shadows.");
		stringBuilder.AppendLine("  • Disable Windows Game Bar, GeForce Experience overlay, Discord overlay.");
		stringBuilder.AppendLine("  • BIOS: enable XMP/EXPO for your RAM kit (see BIOS guide in app).");
		stringBuilder.AppendLine("  • Single monitor while testing.");
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("Games cannot be tuned from Windows for every slider — this guide covers");
		stringBuilder.AppendLine("what 5s Tweaks cannot auto-change. by 5s");
		return stringBuilder.ToString();
	}

	private static void AppendGpuPanel(StringBuilder sb, string vendor)
	{
		if (vendor.Equals("NVIDIA", StringComparison.OrdinalIgnoreCase))
		{
			sb.AppendLine("  Open: NVIDIA Control Panel → Manage 3D settings → Program Settings");
			sb.AppendLine("  Add EACH program separately:");
			sb.AppendLine("    • FiveM.exe");
			sb.AppendLine("    • FiveM_GTAProcess.exe");
			sb.AppendLine("    • GTA5.exe  (if listed)");
			sb.AppendLine();
			sb.AppendLine("  Set for ALL THREE:");
			sb.AppendLine("  │ Power management mode     →  Prefer maximum performance");
			sb.AppendLine("  │ Low Latency Mode          →  On (or Ultra if no stutter)");
			sb.AppendLine("  │ Max Frame Rate            →  Off (cap in-game only if needed)");
			sb.AppendLine("  │ Texture filtering - Quality →  High performance");
			sb.AppendLine("  │ Threaded optimization     →  On");
			sb.AppendLine("  │ Vertical sync             →  Off");
			sb.AppendLine("  │ Shader Cache Size         →  10 GB (if available)");
			sb.AppendLine("  │ Anisotropic filtering     →  Off or Application-controlled");
			sb.AppendLine();
			sb.AppendLine("  Global: G-SYNC/VRR → Off for testing if you see micro-stutter.");
		}
		else if (vendor.Equals("AMD", StringComparison.OrdinalIgnoreCase))
		{
			sb.AppendLine("  Open: AMD Software → Gaming → Games → FiveM (add if missing)");
			sb.AppendLine("  │ Radeon Anti-Lag         →  On");
			sb.AppendLine("  │ Radeon Chill            →  Off");
			sb.AppendLine("  │ Wait for Vertical Refresh →  Off");
			sb.AppendLine("  │ Texture Filtering Quality →  Performance");
			sb.AppendLine("  │ Surface Format Optimization →  On");
			sb.AppendLine("  │ GPU Workload            →  Graphics (not Compute)");
		}
		else
		{
			sb.AppendLine("  Intel / other: use latest driver; Windows Graphics → High performance");
			sb.AppendLine("  for FiveM.exe; keep in-game population and shadows at minimum.");
		}
	}

	private static Dictionary<string, string> LoadFivemMenu(string tier)
	{
		string path = Path.Combine(AppPaths.DataRoot, "gta-fivem-graphics-tiers.json");
		if (!File.Exists(path))
		{
			return new Dictionary<string, string>();
		}
		using JsonDocument jsonDocument = JsonDocument.Parse(File.ReadAllText(path));
		if (!jsonDocument.RootElement.TryGetProperty("fivemMenu", out var value) || !value.TryGetProperty(tier, out var value2))
		{
			return new Dictionary<string, string>();
		}
		Dictionary<string, string> dictionary = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
		foreach (JsonProperty item in value2.EnumerateObject())
		{
			dictionary[item.Name] = item.Value.GetString() ?? "";
		}
		return dictionary;
	}

	private static string Val(Dictionary<string, string> menu, string key)
	{
		if (!menu.TryGetValue(key, out string value) || string.IsNullOrWhiteSpace(value))
		{
			return "—";
		}
		return value;
	}

	private static string Trim(string s)
	{
		if (s.Length <= 58)
		{
			return s;
		}
		return s.Substring(0, 55) + "...";
	}

	private static void AppendF8ConsoleSection(StringBuilder sb, SystemProfile profile)
	{
		sb.AppendLine("═══════════════════════════════════════════════════════════════");
		sb.AppendLine(" STEP 2b — F8 CONSOLE (after you join a server)");
		sb.AppendLine("═══════════════════════════════════════════════════════════════");
		sb.AppendLine("  Press F8 in FiveM. Paste ONE line at a time, Enter after each.");
		StringBuilder stringBuilder = sb;
		StringBuilder stringBuilder2 = stringBuilder;
		StringBuilder.AppendInterpolatedStringHandler handler = new StringBuilder.AppendInterpolatedStringHandler(54, 1, stringBuilder);
		handler.AppendLiteral("  GPU tier ");
		handler.AppendFormatted(profile.HardwareTier);
		handler.AppendLiteral(" — lower population servers if CPU is weak.");
		stringBuilder2.AppendLine(ref handler);
		sb.AppendLine();
		string path = Path.Combine(AppPaths.DataRoot, "fivem-f8-commands.json");
		if (!File.Exists(path))
		{
			sb.AppendLine("  profile_reticulesize -10   (hide reticle)");
			sb.AppendLine("  profile_gamma 35           (brightness)");
			sb.AppendLine("  game_useSynchronousAudio true  (187 FPS cap trick — Beta channel)");
			return;
		}
		using JsonDocument jsonDocument = JsonDocument.Parse(File.ReadAllText(path));
		if (!jsonDocument.RootElement.TryGetProperty("sections", out var value))
		{
			return;
		}
		foreach (JsonElement item in value.EnumerateArray())
		{
			string value2 = item.GetProperty("name").GetString() ?? "Commands";
			stringBuilder = sb;
			StringBuilder stringBuilder3 = stringBuilder;
			handler = new StringBuilder.AppendInterpolatedStringHandler(4, 1, stringBuilder);
			handler.AppendLiteral("  [");
			handler.AppendFormatted(value2);
			handler.AppendLiteral("]");
			stringBuilder3.AppendLine(ref handler);
			if (!item.TryGetProperty("commands", out var value3))
			{
				continue;
			}
			foreach (JsonElement item2 in value3.EnumerateArray())
			{
				string value4 = item2.GetProperty("cmd").GetString() ?? "";
				JsonElement value6;
				string value5 = (item2.TryGetProperty("note", out value6) ? value6.GetString() : "");
				stringBuilder = sb;
				StringBuilder stringBuilder4 = stringBuilder;
				handler = new StringBuilder.AppendInterpolatedStringHandler(4, 1, stringBuilder);
				handler.AppendLiteral("    ");
				handler.AppendFormatted(value4);
				stringBuilder4.AppendLine(ref handler);
				if (!string.IsNullOrWhiteSpace(value5))
				{
					stringBuilder = sb;
					StringBuilder stringBuilder5 = stringBuilder;
					handler = new StringBuilder.AppendInterpolatedStringHandler(8, 1, stringBuilder);
					handler.AppendLiteral("      → ");
					handler.AppendFormatted(value5);
					stringBuilder5.AppendLine(ref handler);
				}
			}
			sb.AppendLine();
		}
		sb.AppendLine("  disconnect / quit / clear — type directly in F8");
		sb.AppendLine("  bind keyboard KEY \"command\" — replace KEY with your key");
	}
}
