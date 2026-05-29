using System;
using System.Collections.Generic;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public sealed class AppTutorialService
{
	private readonly PersonalizedTutorialService _personal = new PersonalizedTutorialService();

	public string BuildSpecBanner(SystemProfile p, int processCount)
	{
		return _personal.BuildSpecBanner(p, processCount);
	}

	public string BuildAppGuide(SystemProfile? profile, int processCount = 0)
	{
		if (profile != null)
		{
			return _personal.BuildAppGuide(profile, processCount);
		}
		return _personal.BuildAppGuide(new SystemProfile
		{
			Hostname = Environment.MachineName
		}, processCount);
	}

	public string BuildPerformancePath(SystemProfile? profile, int processCount = 0)
	{
		if (profile != null)
		{
			return _personal.BuildPerformancePath(profile, processCount);
		}
		return _personal.BuildPerformancePath(new SystemProfile(), processCount);
	}

	public string BuildProcessGuide(SystemProfile? profile, int processCount = 0)
	{
		if (profile != null)
		{
			return _personal.BuildProcessGuide(profile, processCount);
		}
		return _personal.BuildProcessGuide(new SystemProfile(), processCount);
	}

	public string BuildLaptopSilentGuide(SystemProfile? profile)
	{
		if (profile != null)
		{
			return _personal.BuildLaptopSilentGuide(profile);
		}
		return _personal.BuildLaptopSilentGuide(new SystemProfile());
	}

	public string BuildMistakesGuide(SystemProfile? profile)
	{
		if (profile != null)
		{
			return _personal.BuildMistakesGuide(profile);
		}
		return _personal.BuildMistakesGuide(new SystemProfile
		{
			Hostname = Environment.MachineName
		});
	}

	public IReadOnlyList<TutorialStep> BuildInteractiveSteps(SystemProfile? profile)
	{
		if (profile != null)
		{
			return _personal.BuildInteractiveSteps(profile);
		}
		return _personal.BuildInteractiveSteps(new SystemProfile());
	}

	public string GetAppGuideTitle(SystemProfile? p = null)
	{
		return (p != null && !string.IsNullOrWhiteSpace(p.Hostname)) ? ("How to use 5s — " + p.Hostname) : "How to use 5s Tweaks — your PC";
	}

	public string GetPerformanceTitle(SystemProfile? p = null)
	{
		return (p != null && !string.IsNullOrWhiteSpace(p.Hostname)) ? ("Performance path — " + p.Hostname) : "Your best performance path";
	}

	public string GetProcessTitle(SystemProfile? p = null)
	{
		return (p != null) ? ("Processes — " + p.CpuName) : "Lower processes — your targets";
	}

	public string GetLaptopSilentTitle(SystemProfile? p = null)
	{
		return (p != null && p.IsLaptop) ? ("Laptop silent — " + p.Manufacturer + " " + p.Model).Trim() : "Laptop silent — your machine";
	}

	public string GetMistakesTitle(SystemProfile? p = null)
	{
		return (p != null && !string.IsNullOrWhiteSpace(p.Hostname)) ? ("Mistakes — " + p.Hostname) : "Mistakes to avoid on your PC";
	}
}
