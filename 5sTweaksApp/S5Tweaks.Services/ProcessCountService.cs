using System.Diagnostics;

namespace S5Tweaks.Services;

public sealed class ProcessCountService
{
	public const int UltimateGoal = 10;

	public const int GoalProcesses = 12;

	public const int StretchIdle = 35;

	public const int StretchWithApps = 55;

	public const int LaptopStretchIdle = 45;

	public const int LaptopStretchWithApps = 55;

	public int GetProcessCount()
	{
		return Process.GetProcesses().Length;
	}

	public int GetThreadCount()
	{
		int num = 0;
		Process[] processes = Process.GetProcesses();
		foreach (Process process in processes)
		{
			try
			{
				num += process.Threads.Count;
			}
			catch
			{
			}
			finally
			{
				process.Dispose();
			}
		}
		return num;
	}

	public string HonestMessage(int before, int after)
	{
		int num = before - after;
		string value = ((num > 0) ? $"↓{num}" : "reboot for process drop");
		return $"Processes: {before} → {after} ({value}). 5s auto-verified health — see badge. Shutdown + power on for full drop.";
	}

	public string GoalHint(int current)
	{
		if (current <= 55)
		{
			if (current > 17)
			{
				if (current <= 35)
				{
					return $"Strong idle — {current}.";
				}
				return $"Good with apps — {current}. Close Edge/Xbox if higher.";
			}
			return $"Pro zone — {current}.";
		}
		if (current > 130)
		{
			return $"High ({current}) — run FULL OPTI again after reboot.";
		}
		return "Reboot after FULL OPTI. Trim startup in Task Manager.";
	}

	public string TargetHint(int current, bool isLaptop = false)
	{
		int num = (isLaptop ? 45 : 35);
		int num2 = (isLaptop ? 55 : 55);
		if (current > num)
		{
			if (current > num2)
			{
				return $"Apply FULL OPTI as Admin → shutdown (not quick restart) → power on → wait 30s. Target idle ~{num} (now {current}). Boot task re-disables Defender/services.";
			}
			return $"With Discord+Cursor ~{num2} is the goal (now {current}).";
		}
		return $"Idle target met (~{num}). Count with Brave only.";
	}
}
