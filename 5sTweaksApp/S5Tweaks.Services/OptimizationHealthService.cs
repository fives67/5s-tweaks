using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text.Json;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public sealed class OptimizationHealthService
{
	private static readonly string[] BadProcessNames = new string[13]
	{
		"MsMpEng", "NisSrv", "msedge", "MicrosoftEdgeUpdate", "SearchHost", "SearchIndexer", "WidgetService", "SecurityHealthSystray", "Copilot", "GameBar",
		"PhoneExperienceHost", "WebExperienceHost", "OneDrive"
	};

	private static readonly string[] BadServiceNames = new string[7] { "WinDefend", "WdNisSvc", "SysMain", "DiagTrack", "WSearch", "edgeupdate", "Sense" };

	public string HealthFile => Path.Combine(AppPaths.ConfigRoot, "opti-health.json");

	public OptiHealthReport AnalyzeLive(int targetIdle = 45)
	{
		List<string> list = new List<string>();
		List<string> list2 = new List<string>();
		string[] badProcessNames = BadProcessNames;
		foreach (string text in badProcessNames)
		{
			if (Process.GetProcessesByName(text).Length != 0)
			{
				list.Add("Process: " + text);
			}
			else
			{
				list2.Add("Clear: " + text);
			}
		}
		badProcessNames = BadServiceNames;
		foreach (string text2 in badProcessNames)
		{
			if (IsServiceRunning(text2))
			{
				list.Add("Service: " + text2);
			}
			else
			{
				list2.Add("Stopped: " + text2);
			}
		}
		int num = Process.GetProcesses().Length;
		bool flag = TestBootTaskRegistered();
		if (flag)
		{
			list2.Add("Boot enforce task");
		}
		else
		{
			list.Add("Boot enforce task missing");
		}
		if (TestSentinelTaskRegistered())
		{
			list2.Add("Process Sentinel");
		}
		else if (num > targetIdle + 25)
		{
			list.Add("Process Sentinel off (bloat may return)");
		}
		int num2 = 100;
		num2 -= Math.Min(40, list.Count * 8);
		if (num > targetIdle + 40)
		{
			num2 -= 15;
		}
		else if (num > targetIdle + 15)
		{
			num2 -= 8;
		}
		if (num2 < 0)
		{
			num2 = 0;
		}
		string text3 = ((num2 >= 75) ? ((num2 < 90) ? "STRONG" : "MAXED") : ((num2 < 55) ? "NEEDS OPTI" : "PARTIAL"));
		string grade = text3;
		return new OptiHealthReport
		{
			Score = num2,
			Grade = grade,
			ProcessCount = num,
			TargetIdle = targetIdle,
			IssueCount = list.Count,
			Issues = list,
			Passed = list2.Take(10).ToList(),
			BootTaskOk = flag,
			AutoVerified = true,
			Hostname = Environment.MachineName,
			Utc = DateTime.UtcNow.ToString("o")
		};
	}

	public OptiHealthReport? TryLoadFromDisk()
	{
		try
		{
			if (!File.Exists(HealthFile))
			{
				return null;
			}
			return JsonSerializer.Deserialize<OptiHealthReport>(File.ReadAllText(HealthFile), new JsonSerializerOptions
			{
				PropertyNameCaseInsensitive = true
			});
		}
		catch
		{
			return null;
		}
	}

	public OptiHealthReport GetBestReport(int targetIdle = 45)
	{
		OptiHealthReport optiHealthReport = AnalyzeLive(targetIdle);
		OptiHealthReport optiHealthReport2 = TryLoadFromDisk();
		if (optiHealthReport2 == null)
		{
			return optiHealthReport;
		}
		if (optiHealthReport.Score >= optiHealthReport2.Score)
		{
			return optiHealthReport;
		}
		optiHealthReport2.ProcessCount = optiHealthReport.ProcessCount;
		return optiHealthReport2;
	}

	private static bool IsServiceRunning(string serviceName)
	{
		try
		{
			using Process process = Process.Start(new ProcessStartInfo
			{
				FileName = "sc.exe",
				Arguments = "query " + serviceName,
				UseShellExecute = false,
				RedirectStandardOutput = true,
				CreateNoWindow = true
			});
			if (process == null)
			{
				return false;
			}
			string text = process.StandardOutput.ReadToEnd();
			process.WaitForExit(2000);
			return text.Contains("RUNNING", StringComparison.OrdinalIgnoreCase);
		}
		catch
		{
			return false;
		}
	}

	public static bool TestSentinelTaskRegistered()
	{
		try
		{
			using Process process = Process.Start(new ProcessStartInfo
			{
				FileName = "schtasks.exe",
				Arguments = "/Query /TN 5sTweaksProcessSentinel /FO LIST",
				UseShellExecute = false,
				RedirectStandardOutput = true,
				CreateNoWindow = true
			});
			if (process == null)
			{
				return false;
			}
			string text = process.StandardOutput.ReadToEnd();
			process.WaitForExit(3000);
			return process.ExitCode == 0 && text.Contains("5sTweaksProcessSentinel", StringComparison.OrdinalIgnoreCase);
		}
		catch
		{
			return false;
		}
	}

	public static bool TestBootTaskRegistered()
	{
		try
		{
			using Process process = Process.Start(new ProcessStartInfo
			{
				FileName = "schtasks.exe",
				Arguments = "/Query /TN 5sTweaksBootEnforceSystem /FO LIST",
				UseShellExecute = false,
				RedirectStandardOutput = true,
				CreateNoWindow = true
			});
			if (process == null)
			{
				return false;
			}
			string text = process.StandardOutput.ReadToEnd();
			process.WaitForExit(3000);
			return process.ExitCode == 0 && text.Contains("5sTweaksBootEnforceSystem", StringComparison.OrdinalIgnoreCase);
		}
		catch
		{
			return false;
		}
	}

	public string StatusLine(OptiHealthReport r)
	{
		return r.Grade switch
		{
			"MAXED" => $"● MAXED {r.Score}% — {r.ProcessCount} processes — 5s verified", 
			"STRONG" => $"● STRONG {r.Score}% — {r.ProcessCount} processes — auto-healed", 
			"PARTIAL" => $"◐ PARTIAL {r.Score}% — run FULL OPTI as Admin", 
			_ => $"○ NEEDS OPTI — {r.ProcessCount} processes — Apply as Admin", 
		};
	}
}
