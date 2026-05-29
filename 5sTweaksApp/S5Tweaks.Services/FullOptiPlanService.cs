using System;
using System.Collections.Generic;
using System.Linq;
using System.Runtime.InteropServices;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public sealed class FullOptiPlanService
{
	public IReadOnlyList<string> BuildFullOptiTweakIds(SystemProfile p, IReadOnlyList<TweakItem> catalog)
	{
		return new FullOptiSelectionService().BuildForProfile(p, catalog);
	}

	public IReadOnlyList<string> BuildProFortniteTweakIds()
	{
		return GamingPackSelectionService.ProFortniteTweakIds;
	}

	public IReadOnlyList<string> BuildProFivemTweakIds()
	{
		return GamingPackSelectionService.ProFivemTweakIds;
	}

	public string BuildAdaptiveSummary(SystemProfile p)
	{
		string obj = (p.IsWin11 ? ("Windows 11 (" + p.DisplayVersion + ")") : ("Windows 10 (" + p.DisplayVersion + ")"));
		_ = p.IsLaptop;
		string text = (p.IsLaptop ? " · laptop silent on battery" : "");
		return obj + " · REAL process OPTI + Gatekeeper + CPU unpark + memory trim · PC only" + text;
	}

	public ApplyPlan BuildPlan(IReadOnlyList<string> tweakIds, IReadOnlyList<TweakItem> catalog, SystemProfile? profile)
	{
		List<TweakItem> source = (from id in tweakIds
			select catalog.FirstOrDefault((TweakItem t) => t.Id.Equals(id, StringComparison.OrdinalIgnoreCase)) into t
			where t != null
			select t).ToList();
		string text = ((profile != null) ? $"{profile.WindowsBuildLabel} · {profile.RamGb:0} GB RAM · {profile.GpuName}" : "Your PC");
		if (tweakIds.Any((string id) => id.Equals("5s-full-device-opti-pack", StringComparison.OrdinalIgnoreCase) || id.Equals("5s-real-opti-pack", StringComparison.OrdinalIgnoreCase) || id.Equals("5s-adaptive-full-opti-pack", StringComparison.OrdinalIgnoreCase)))
		{
			string deviceSummary = ((profile != null) ? BuildAdaptiveSummary(profile) : text);
			return new ApplyPlan
			{
				DeviceSummary = deviceSummary,
				Sections = BuildFullOptiSections(profile),
				Keeps = GetStandardKeeps(),
				NeedsReboot = true,
				TweakCount = tweakIds.Count
			};
		}
		if (tweakIds.Any((string id) => id.Equals("5s-pro-fortnite-pack", StringComparison.OrdinalIgnoreCase)))
		{
			return new ApplyPlan
			{
				DeviceSummary = "PRO Fortnite — apply after FULL OPTI PC base",
				Sections = BuildProFortniteSections(profile),
				Keeps = GetStandardKeeps(),
				NeedsReboot = false,
				TweakCount = tweakIds.Count
			};
		}
		if (tweakIds.Any((string id) => id.Equals("5s-pro-fivem-pack", StringComparison.OrdinalIgnoreCase)))
		{
			return new ApplyPlan
			{
				DeviceSummary = "PRO FiveM — apply after FULL OPTI PC base",
				Sections = BuildProFivemSections(profile),
				Keeps = GetStandardKeeps(),
				NeedsReboot = false,
				TweakCount = tweakIds.Count
			};
		}
		List<ApplyPlanSection> sections = new List<ApplyPlanSection>();
		AddSection("Remove (Xbox / Microsoft bloat)", source.Where((TweakItem t) => t.Id.Contains("unused", StringComparison.OrdinalIgnoreCase) || t.Id.Contains("real-opti", StringComparison.OrdinalIgnoreCase) || t.Id.Contains("full-device", StringComparison.OrdinalIgnoreCase) || t.Name.Contains("Remove", StringComparison.OrdinalIgnoreCase) || t.PlainEnglish.Contains("Copilot", StringComparison.OrdinalIgnoreCase) || t.PlainEnglish.Contains("Xbox", StringComparison.OrdinalIgnoreCase)));
		AddSection("Background & processes", source.Where((TweakItem t) => t.Id.Contains("background", StringComparison.OrdinalIgnoreCase) || t.Id.Contains("process", StringComparison.OrdinalIgnoreCase) || t.Id.Contains("svchost", StringComparison.OrdinalIgnoreCase)));
		AddSection("Browser", source.Where((TweakItem t) => t.Id.Contains("edge", StringComparison.OrdinalIgnoreCase) || t.Id.Contains("brave", StringComparison.OrdinalIgnoreCase)));
		AddSection("Network & latency", source.Where((TweakItem t) => t.Category.Equals("Network", StringComparison.OrdinalIgnoreCase) || t.Id.Contains("network", StringComparison.OrdinalIgnoreCase) || t.Id.Contains("latency", StringComparison.OrdinalIgnoreCase)));
		AddSection("GPU & gaming", source.Where((TweakItem t) => t.Category.Equals("GPU", StringComparison.OrdinalIgnoreCase) || t.Category.Equals("Gaming", StringComparison.OrdinalIgnoreCase) || t.Id.Contains("nvidia", StringComparison.OrdinalIgnoreCase) || t.Id.Contains("fortnite", StringComparison.OrdinalIgnoreCase) || t.Id.Contains("fivem", StringComparison.OrdinalIgnoreCase)));
		AddSection("System & power", source.Where((TweakItem t) => t.Category.Equals("System", StringComparison.OrdinalIgnoreCase) || t.Category.Equals("Power", StringComparison.OrdinalIgnoreCase) || t.Category.Equals("Display", StringComparison.OrdinalIgnoreCase)));
		List<TweakItem> list = source.Where((TweakItem t) => !sections.Any((ApplyPlanSection s) => s.Items.Any((string i) => i.Contains(t.Name, StringComparison.OrdinalIgnoreCase)))).ToList();
		AddSection("Other tweaks", list);
		bool needsReboot = source.Any((TweakItem t) => t.RequiresReboot);
		return new ApplyPlan
		{
			DeviceSummary = text,
			Sections = sections,
			Keeps = GetStandardKeeps(),
			NeedsReboot = needsReboot,
			TweakCount = tweakIds.Count
		};
		void AddSection(string title, IEnumerable<TweakItem> group)
		{
			List<string> list2 = group.Select((TweakItem t) => "• " + t.Name + " — " + ShortExplain(t)).ToList();
			if (list2.Count > 0)
			{
				sections.Add(new ApplyPlanSection
				{
					Title = title,
					Items = list2
				});
			}
		}
	}

	private static List<string> GetStandardKeeps()
	{
		int num = 6;
		List<string> list = new List<string>(num);
		CollectionsMarshal.SetCount(list, num);
		Span<string> span = CollectionsMarshal.AsSpan(list);
		span[0] = "Everything on your desktop (folders & files)";
		span[1] = "Steam + every Steam game installed";
		span[2] = "GTA V, Rockstar, FiveM";
		span[3] = "NVIDIA / AMD drivers (current install)";
		span[4] = "Discord, Cursor, Brave, Snipping Tool";
		span[5] = "Epic and other non-Xbox games you installed";
		return list;
	}

	private static List<ApplyPlanSection> BuildFullOptiSections(SystemProfile? p)
	{
		string text = ((p != null && p.GpuVendor.Contains("NVIDIA", StringComparison.OrdinalIgnoreCase)) ? "NVIDIA safe registry + driver hints (not game-specific)" : ((p != null && p.GpuVendor.Contains("AMD", StringComparison.OrdinalIgnoreCase)) ? "AMD GPU hints" : "GPU performance hints"));
		int num = 4;
		List<ApplyPlanSection> list = new List<ApplyPlanSection>(num);
		CollectionsMarshal.SetCount(list, num);
		Span<ApplyPlanSection> span = CollectionsMarshal.AsSpan(list);
		ref ApplyPlanSection reference = ref span[0];
		ApplyPlanSection obj = new ApplyPlanSection
		{
			Title = "Will REMOVE"
		};
		int num2 = 6;
		List<string> list2 = new List<string>(num2);
		CollectionsMarshal.SetCount(list2, num2);
		Span<string> span2 = CollectionsMarshal.AsSpan(list2);
		span2[0] = "Microsoft Copilot app";
		span2[1] = "Paint (Store app)";
		span2[2] = "Xbox app, Gaming app, Game Bar";
		span2[3] = "Teams, Candy Crush, Clipchamp, Your Phone, Skype, etc.";
		span2[4] = "Microsoft Edge browser + ALL Edge update services (Brave only)";
		span2[5] = "Edge scheduled tasks + Appx + system uninstaller";
		obj.Items = list2;
		reference = obj;
		ref ApplyPlanSection reference2 = ref span[1];
		ApplyPlanSection obj2 = new ApplyPlanSection
		{
			Title = "Will OPTIMIZE (PC only)"
		};
		num2 = 20;
		List<string> list3 = new List<string>(num2);
		CollectionsMarshal.SetCount(list3, num2);
		Span<string> span3 = CollectionsMarshal.AsSpan(list3);
		span3[0] = "Turn off unneeded background apps";
		span3[1] = "Gatekeeper stack — startup trim, Game Mode, RAM trim, transparency off";
		span3[2] = "APEX process trim + deep service audit on YOUR laptop";
		span3[3] = "DEBULK ULTRA — Search/Store/Edge/WebView2/WU off";
		span3[4] = "Laptop ZERO-LATENCY network — Wi-Fi auto-tuned for games";
		span3[5] = "Gaming SILENT thermal — quieter fans while playing";
		span3[6] = "SvcHost OMEGA + MEGA — MUST cold reboot, not Services Fix";
		span3[7] = "CPU unpark (gaming) + memory reducer + standby clear";
		span3[8] = "Space MAX + junk cleanup — temp, caches, recycle bin";
		span3[9] = "Power + mouse/keyboard latency packs";
		span3[10] = "Ethernet ZERO-PING when wired link is fast";
		span3[11] = "Discord/Cursor lean — fewer helpers";
		span3[12] = "Brand-new PC feel — visuals, clutter off, temp clean";
		span3[13] = "Network ULTRA + input latency";
		span3[14] = "System debloat (services/telemetry)";
		span3[15] = text;
		span3[16] = "Visual performance (not Fortnite/FiveM packs)";
		span3[17] = "Brightness slider + Fn keys restored";
		span3[18] = ((p != null && p.IsLaptop) ? "Laptop: High Performance on AC + SILENT profile on battery" : "Desktop MAX (Ultimate power, RAM trim, CPU unpark)");
		span3[19] = "Discord safe optimize";
		obj2.Items = list3;
		reference2 = obj2;
		ref ApplyPlanSection reference3 = ref span[2];
		ApplyPlanSection obj3 = new ApplyPlanSection
		{
			Title = "Add separately (Gaming tab)"
		};
		num2 = 2;
		List<string> list4 = new List<string>(num2);
		CollectionsMarshal.SetCount(list4, num2);
		Span<string> span4 = CollectionsMarshal.AsSpan(list4);
		span4[0] = "PRO Fortnite — competitive packs, DVR off, mouse/latency";
		span4[1] = "PRO FiveM — GTA settings, network, laptop quiet-insane if needed";
		obj3.Items = list4;
		reference3 = obj3;
		ref ApplyPlanSection reference4 = ref span[3];
		ApplyPlanSection obj4 = new ApplyPlanSection
		{
			Title = "Safety"
		};
		num2 = 1;
		List<string> list5 = new List<string>(num2);
		CollectionsMarshal.SetCount(list5, num2);
		CollectionsMarshal.AsSpan(list5)[0] = "Restore point created first (if enabled)";
		obj4.Items = list5;
		reference4 = obj4;
		return list;
	}

	private static List<ApplyPlanSection> BuildProFortniteSections(SystemProfile? p)
	{
		string text = ((p != null && p.GpuVendor.Contains("NVIDIA", StringComparison.OrdinalIgnoreCase)) ? "NVIDIA full hint pack" : "GPU tweaks where available");
		int num = 1;
		List<ApplyPlanSection> list = new List<ApplyPlanSection>(num);
		CollectionsMarshal.SetCount(list, num);
		ref ApplyPlanSection reference = ref CollectionsMarshal.AsSpan(list)[0];
		ApplyPlanSection obj = new ApplyPlanSection
		{
			Title = "PRO Fortnite applies"
		};
		int num2 = 5;
		List<string> list2 = new List<string>(num2);
		CollectionsMarshal.SetCount(list2, num2);
		Span<string> span = CollectionsMarshal.AsSpan(list2);
		span[0] = "Fortnite competitive registry";
		span[1] = "Bottleneck helper — Game Mode, DVR off, fullscreen opts";
		span[2] = "Network ULTRA + latency + mouse/keyboard";
		span[3] = text;
		span[4] = "Does not remove Steam, Discord, or drivers";
		obj.Items = list2;
		reference = obj;
		return list;
	}

	private static List<ApplyPlanSection> BuildProFivemSections(SystemProfile? p)
	{
		List<string> list = new List<string> { "FiveM ULTIMATE safe — fixes upside-down + launch errors", "GTA settings SAFE (video resolution + max FPS graphics)", "Auto display repair + laptop zero-latency network" };
		if (p != null && p.IsLaptop)
		{
			list.Add("Laptop quiet-insane power profile (when playing plugged in)");
		}
		if (p != null && p.GpuVendor.Contains("NVIDIA", StringComparison.OrdinalIgnoreCase))
		{
			list.Add("NVIDIA safe + full hints");
		}
		else if (p != null && p.GpuVendor.Contains("AMD", StringComparison.OrdinalIgnoreCase))
		{
			list.Add("AMD GPU hints");
		}
		int num = 1;
		List<ApplyPlanSection> list2 = new List<ApplyPlanSection>(num);
		CollectionsMarshal.SetCount(list2, num);
		CollectionsMarshal.AsSpan(list2)[0] = new ApplyPlanSection
		{
			Title = "PRO FiveM applies",
			Items = list
		};
		return list2;
	}

	private static string ShortExplain(TweakItem t)
	{
		if (!string.IsNullOrWhiteSpace(t.PlainEnglish))
		{
			if (t.PlainEnglish.Length <= 90)
			{
				return t.PlainEnglish;
			}
			return t.PlainEnglish.Substring(0, 87) + "…";
		}
		if (t.Description.Length <= 90)
		{
			return t.Description;
		}
		return t.Description.Substring(0, 87) + "…";
	}

	public string FormatForMessageBox(ApplyPlan plan)
	{
		List<string> list = new List<string>
		{
			"Device: " + plan.DeviceSummary,
			$"Applying {plan.TweakCount} optimization pack(s):",
			""
		};
		foreach (ApplyPlanSection section in plan.Sections)
		{
			list.Add("▸ " + section.Title);
			list.AddRange(section.Items.Take(8));
			if (section.Items.Count > 8)
			{
				list.Add($"  … +{section.Items.Count - 8} more");
			}
			list.Add("");
		}
		list.Add("ALWAYS KEEPS:");
		list.AddRange(plan.Keeps.Select((string k) => "  ✓ " + k));
		if (plan.NeedsReboot)
		{
			list.Add("\n⚠ Reboot required after apply for full effect.");
		}
		return string.Join("\n", list);
	}
}
