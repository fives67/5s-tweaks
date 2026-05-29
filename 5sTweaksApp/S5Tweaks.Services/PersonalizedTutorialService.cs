using System;
using System.Collections.Generic;
using System.Text;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public sealed class PersonalizedTutorialService
{
	public string BuildSpecBanner(SystemProfile p, int processCount)
	{
		string driver = string.IsNullOrWhiteSpace(p.GpuDriverVersion)
			? ""
			: $" · driver {p.GpuDriverVersion}";
		return $"{p.Hostname} · {p.FormFactor} · {p.HardwareTier}\n{p.CpuName}\n{p.GpuName}{driver} · {p.RamGb:0.#} GB RAM · {p.Cores}c/{p.Threads}t\n{p.WindowsBuildLabel} · {processCount} processes now · target ~{12}–{35} idle after reboot";
	}

	public string BuildMistakesGuide(SystemProfile p)
	{
		StringBuilder stringBuilder = new StringBuilder();
		stringBuilder.AppendLine("DO NOT DO THIS ON YOUR PC");
		stringBuilder.AppendLine("============================");
		stringBuilder.AppendLine(BuildSpecBanner(p, 0).Replace("· 0 processes", ""));
		stringBuilder.AppendLine();
		if (p.IsLaptop)
		{
			stringBuilder.AppendLine("❌ Do NOT apply FULL OPTI then expect silent fans while gaming on battery.");
			stringBuilder.AppendLine("   → Plug in charger for FiveM/Fortnite. Use SILENT pack only for browsing.");
			stringBuilder.AppendLine();
			stringBuilder.AppendLine("❌ Do NOT stack「CPU unpark gaming」+「CPU park quiet」in the same session.");
			stringBuilder.AppendLine("   → Unpark = max FPS (louder). Quiet = cooler fans (lower FPS).");
			if (p.RamGb < 16.0)
			{
				stringBuilder.AppendLine("❌ Do NOT enable every game pack at once — you have " + p.RamGb.ToString("0") + " GB RAM; do FULL OPTI first, then ONE game pack.");
			}
		}
		else
		{
			stringBuilder.AppendLine("❌ Do NOT skip reboot after FULL OPTI — SvcHost merge only shows full drop after restart.");
		}
		if (p.GpuVendor.Contains("NVIDIA", StringComparison.OrdinalIgnoreCase))
		{
			stringBuilder.AppendLine("❌ Do NOT skip the NVIDIA Control Panel guide — registry tweaks are not enough.");
		}
		else if (p.GpuVendor.Contains("AMD", StringComparison.OrdinalIgnoreCase))
		{
			stringBuilder.AppendLine("❌ Do NOT open the NVIDIA screenshot guide — you have AMD. Use AMD Software: Adrenalin → Performance.");
			stringBuilder.AppendLine("   → Anti-Lag On · Radeon Chill Off when gaming · GPU scaling off unless needed.");
		}
		else
		{
			stringBuilder.AppendLine("❌ Do NOT change random BIOS settings — use BIOS guide only if you know your cooling.");
		}
		if (p.RamGb < 12.0)
		{
			stringBuilder.AppendLine("❌ Do NOT set GTA/FiveM textures above your VRAM — " + p.RamGb.ToString("0") + " GB system RAM is tight; follow FiveM guide tier.");
		}
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("❌ Do NOT apply tweaks then click Restart「No」— session reverts. Use Yes unless something looked wrong.");
		stringBuilder.AppendLine("❌ Do NOT uninstall Steam, Rockstar, FiveM, Discord, Cursor, or Brave — 5s keeps these.");
		stringBuilder.AppendLine("❌ Do NOT expect zero ping from network packs — latency improves; server distance still matters.");
		if (p.IsWin11 && p.OsBuild >= 22621)
		{
			stringBuilder.AppendLine("❌ Do NOT re-enable Copilot/Widgets from Microsoft Store after we removed them.");
		}
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("✅ SAFE ORDER: Scan → FULL OPTI (PC) → Restart → Scan → your game pack → manual GPU panel.");
		return stringBuilder.ToString();
	}

	public string BuildAppGuide(SystemProfile p, int processCount)
	{
		bool flag = p.GpuVendor.Contains("NVIDIA", StringComparison.OrdinalIgnoreCase);
		bool flag2 = p.GpuVendor.Contains("AMD", StringComparison.OrdinalIgnoreCase);
		string gpuStep = flag
			? $"8. (Optional) GPU tab → Upgrade driver when YOU want — not part of Full Opti\n9. Tutorials → NVIDIA screenshot for YOUR {p.GpuName}"
			: (flag2
				? $"8. AMD Adrenalin → Performance → max when gaming ({p.GpuName})"
				: "8. GPU driver control panel → max performance when gaming");
		return $"HOW TO USE 5s ON {p.Hostname}\r\n========================\r\n{BuildSpecBanner(p, processCount)}\r\n\r\nDO THIS IN ORDER (THIS PC)\r\n------------------------\r\n1. Scan PC — you have {processCount} processes on {p.Hostname}\r\n2. Home → LOAD FULL OPTI → Review & apply → Yes (UAC)\r\n3. Restart when asked (required on {p.WindowsBuildLabel})\r\n4. Scan again — aim ~{12}–{35} idle\r\n5. Gaming tab → your game pack (Fortnite or FiveM)\r\n6. Network tab → Network ESPORTS if you game online\r\n{(p.IsLaptop ? "7. Home → Stop laptop buzzing (if fans loud while browsing)\n8. Plug in → Gaming → PRO pack for your game" : "7. Gaming → PRO Fortnite or PRO FiveM")}\r\n{gpuStep}\r\n\r\nTAILORED FOR YOUR HARDWARE\r\n--------------------------\r\n· Tier: {p.HardwareTier} — packs filtered for {p.WindowsBuildLabel}\r\n· CPU: {p.CpuName} — unpark when gaming{(p.IsLaptop ? ", quiet on battery" : "")}\r\n· GPU: {p.GpuName}{(string.IsNullOrWhiteSpace(p.GpuDriverVersion) ? "" : " · driver " + p.GpuDriverVersion)}\r\n· Board: {(string.IsNullOrWhiteSpace(p.Motherboard) ? "see BIOS guide" : p.Motherboard)}\r\n· BIOS: {p.BiosVendor} {p.BiosVersion}\r\n{(p.SteamInstalled ? "· Steam on this PC — never removed" : "· Steam not on this PC — game packs still work if you install later")}\r\n\r\nWHAT FULL OPTI DOES HERE\r\n------------------------\r\n· Debloat + process trim + memory guard 65%\r\n· Network ESPORTS + {(flag ? "NVIDIA safe registry" : (flag2 ? "AMD registry pack" : "GPU hints"))}\r\n· {(p.IsLaptop ? "Laptop silent + AC gaming profile" : "Desktop MAX power")}\r\n\r\nREVERT\r\n------\r\n· Backups in Backups folder\r\n· Restart No after apply reverts that session only";
	}

	public string BuildPerformancePath(SystemProfile p, int processCount)
	{
		StringBuilder stringBuilder = new StringBuilder();
		StringBuilder stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder3 = stringBuilder2;
		StringBuilder.AppendInterpolatedStringHandler handler = new StringBuilder.AppendInterpolatedStringHandler(24, 1, stringBuilder2);
		handler.AppendLiteral("YOUR PERFORMANCE PATH — ");
		handler.AppendFormatted(p.Hostname);
		stringBuilder3.AppendLine(ref handler);
		stringBuilder.AppendLine(new string('=', 40));
		stringBuilder.AppendLine(BuildSpecBanner(p, processCount));
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("PHASE 1 — FOUNDATION (do today)");
		stringBuilder.AppendLine("  [ ] Scan PC");
		stringBuilder.AppendLine("  [ ] LOAD FULL OPTI (PC ONLY)");
		stringBuilder.AppendLine("  [ ] Review & apply");
		stringBuilder.AppendLine("  [ ] Restart when prompted");
		stringBuilder2 = stringBuilder;
		StringBuilder stringBuilder4 = stringBuilder2;
		handler = new StringBuilder.AppendInterpolatedStringHandler(45, 3, stringBuilder2);
		handler.AppendLiteral("  [ ] Scan — expect ~");
		handler.AppendFormatted(12);
		handler.AppendLiteral("–");
		handler.AppendFormatted(35);
		handler.AppendLiteral(" idle (you are at ");
		handler.AppendFormatted(processCount);
		handler.AppendLiteral(" now)");
		stringBuilder4.AppendLine(ref handler);
		stringBuilder.AppendLine();
		if (p.IsLaptop)
		{
			stringBuilder.AppendLine("PHASE 2 — LAPTOP SILENCE (browsing / school)");
			stringBuilder.AppendLine("  [ ] Home → Stop laptop buzzing");
			stringBuilder.AppendLine("  [ ] Only use when NOT gaming");
			stringBuilder.AppendLine();
			stringBuilder.AppendLine("PHASE 3 — GAMING (your machine)");
			stringBuilder.AppendLine("  [ ] Plug in AC charger (required for max FPS on " + p.CpuName + ")");
			stringBuilder.AppendLine("  [ ] GPU tab → Laptop → Desktop feel");
			stringBuilder.AppendLine("  [ ] GPU tab → CPU unpark gaming");
			if (p.RamGb >= 16.0)
			{
				stringBuilder.AppendLine("  [ ] Gaming → PRO FiveM OR PRO Fortnite (not both required — pick your main game)");
			}
			else
			{
				stringBuilder.AppendLine("  [ ] Gaming → ONE pro pack only (" + p.RamGb.ToString("0") + " GB RAM — avoid stacking everything)");
			}
			stringBuilder.AppendLine("  [ ] FiveM: Apply GTA graphics + in-game guide");
		}
		else
		{
			stringBuilder.AppendLine("PHASE 2 — DESKTOP GAMING");
			stringBuilder.AppendLine("  [ ] GPU tab → Desktop MAX");
			stringBuilder.AppendLine("  [ ] GPU tab → CPU unpark gaming");
			stringBuilder.AppendLine("  [ ] Gaming → PRO pack for your main game");
		}
		stringBuilder.AppendLine();
		if (p.GpuVendor.Contains("NVIDIA", StringComparison.OrdinalIgnoreCase))
		{
			stringBuilder.AppendLine("PHASE 4 — NVIDIA (" + p.GpuName + ")");
			stringBuilder.AppendLine("  [ ] Tutorials → NVIDIA screenshot");
			stringBuilder.AppendLine("  [ ] Power = Prefer maximum performance");
			stringBuilder.AppendLine("  [ ] Low Latency Mode = On");
		}
		else if (p.GpuVendor.Contains("AMD", StringComparison.OrdinalIgnoreCase))
		{
			stringBuilder.AppendLine("PHASE 4 — AMD (" + p.GpuName + ")");
			stringBuilder.AppendLine("  [ ] AMD Adrenalin → Gaming → Global Graphics");
			stringBuilder.AppendLine("  [ ] Anti-Lag / Radeon Boost as available · Chill OFF when gaming");
		}
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("PHASE 5 — BIOS (optional, " + (p.CpuName.Contains("AMD") ? "PBO/Curve Optimizer" : "XMP") + ")");
		stringBuilder.AppendLine("  [ ] Tutorials → BIOS OC Master");
		stringBuilder.AppendLine("  [ ] " + ((p.RamGb >= 16.0) ? ("Enable XMP/EXPO for your " + p.RamGb.ToString("0") + " GB kit") : ("WARNING: only  " + p.RamGb.ToString("0") + " GB — XMP is still good but close other apps")));
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("IF DISK OR RE-LAUNCH FEELS SLOW AFTER OPTI");
		stringBuilder.AppendLine("  [ ] Tutorials → Fix services → Enable SysMain only");
		stringBuilder.AppendLine();
		stringBuilder.AppendLine("Read「DO NOT mistakes」tutorial before changing BIOS or power plans.");
		return stringBuilder.ToString();
	}

	public string BuildProcessGuide(SystemProfile p, int processCount)
	{
		int value = Math.Max(12, processCount - 45);
		return $"LOWER PROCESSES — FOR YOUR {p.FormFactor.ToUpperInvariant()}\r\n=====================================\r\n{p.CpuName} · {p.Threads} threads · {p.RamGb:0.#} GB RAM\r\nCurrent: {processCount} processes\r\nYour target after FULL OPTI + reboot: ~{12}–{35} idle\r\nEstimated drop for you: roughly {value}–{35} (depends on apps open)\r\n\r\nHOW 5s LOWERS COUNT ON {p.WindowsBuildLabel}\r\n--------------------------------------------\r\n1. SvcHost OMEGA + ULTRA + EXTREME (biggest — needs reboot)\r\n2. ELITE 42 — maximum safe service disable list for your edition\r\n3. Background + shell nuke (Widgets{(p.IsWin11 ? ", Copilot" : "")}, Search UI)\r\n4. Edge/Xbox/Copilot app removal\r\n\r\nCOUNTING TIPS FOR YOU\r\n---------------------\r\n· Close Discord & Cursor when measuring idle count\r\n· Discord alone adds ~15–25 processes — that's normal\r\n· If still above {55}: reboot twice, run PRO GAMER trim on Lower processes tab\r\n\r\n{(p.IsLaptop ? "LAPTOP: Unplugged counts may look higher (power apps). Plug in, reboot, scan again." : "")}";
	}

	public string BuildLaptopSilentGuide(SystemProfile p)
	{
		if (!p.IsLaptop)
		{
			return "This guide is for laptops. Your scan detected a desktop — use Desktop MAX on the GPU tab instead.";
		}
		return $"LAPTOP SILENT — {p.Manufacturer} {p.Model}\r\n==================================\r\nCPU: {p.CpuName} ({p.Cores} cores)\r\nGPU: {p.GpuName}\r\n\r\nYOUR BUZZING IS LIKELY FROM\r\n---------------------------\r\n· {p.Threads} threads busy with background tasks\r\n· SysMain / Search indexing on {p.RamGb:0.#} GB RAM\r\n· Turbo boost at idle on battery\r\n\r\nWHAT TO APPLY\r\n-------------\r\n· Home →「Stop laptop buzzing — SILENT pack」\r\n· Already included in FULL OPTI on your laptop\r\n\r\nWHEN GAMING ON THIS MACHINE\r\n---------------------------\r\n· Plug in AC — {p.CpuName} needs power for FiveM/Fortnite\r\n· Apply PRO game pack + Laptop → Desktop feel\r\n· Fans WILL spin under load — normal for {p.GpuName}\r\n\r\nDO NOT\r\n------\r\n· Do not expect silent fans at 100% CPU in FiveM\r\n· Do not use CPU park quiet while gaming";
	}

	public IReadOnlyList<TutorialStep> BuildInteractiveSteps(SystemProfile p)
	{
		List<TutorialStep> list = new List<TutorialStep>
		{
			new TutorialStep("scan", "① Scan your PC", "Reads your exact CPU, GPU, RAM, and process count.", "Scan now", TutorialAction.Scan),
			new TutorialStep("fullopti", "② FULL OPTI (PC only)", "Whole-system opti for " + p.FormFactor + " — not games yet.", "Load FULL OPTI", TutorialAction.LoadFullOpti),
			new TutorialStep("apply", "③ Review & apply", "Read KEEP list — Steam, GTA, Discord stay.", "Go to Home & apply", TutorialAction.GoHomeApply),
			new TutorialStep("reboot", "④ Restart", "Mandatory for SvcHost merge on your PC.", "After apply, choose Yes", TutorialAction.None),
			new TutorialStep("rescan", "⑤ Scan again", $"Confirm ~{12}–{35} idle processes.", "Scan again", TutorialAction.Scan)
		};
		if (p.IsLaptop)
		{
			list.Add(new TutorialStep("silent", "⑥ Laptop silent (optional)", "Quieter fans when browsing on battery.", "Load SILENT pack", TutorialAction.LoadLaptopSilent));
		}
		if (p.GpuVendor.Contains("NVIDIA", StringComparison.OrdinalIgnoreCase))
		{
			list.Add(new TutorialStep("driver", "⑦ Driver (this GPU)", "Clean install for " + p.GpuName + (string.IsNullOrWhiteSpace(p.GpuDriverVersion) ? "" : " · now " + p.GpuDriverVersion) + ".", "NVCleanstall", TutorialAction.OpenNvCleanstall));
			list.Add(new TutorialStep("nvidia", "⑧ NVIDIA panel", "Match screenshot for " + p.GpuName + ".", "Open NVIDIA guide", TutorialAction.OpenNvidiaGuide));
		}
		else if (p.GpuVendor.Contains("AMD", StringComparison.OrdinalIgnoreCase))
		{
			list.Add(new TutorialStep("amd", "⑦ AMD Adrenalin", "Anti-Lag on, Chill off when gaming.", "Read AMD note", TutorialAction.OpenAmdNote));
		}
		list.Add(new TutorialStep("game", p.GpuVendor.Contains("NVIDIA", StringComparison.OrdinalIgnoreCase) ? "⑨ Your game pack" : "⑧ Your game pack", "After PC base + reboot on " + p.Hostname + ".", p.IsLaptop ? "Plug in → PRO pack" : "PRO Fortnite / FiveM", TutorialAction.GoGaming));
		return list;
	}
}
