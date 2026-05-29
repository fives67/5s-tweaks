using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Linq;
using System.Management;

namespace S5Tweaks.Services;

public static class AppShutdownService
{
	private static readonly object Gate = new();

	private static Action? _trayDispose;

	private static readonly HashSet<int> TrackedPowerShell = new();

	public static void RegisterTrayDispose(Action dispose)
	{
		lock (Gate)
		{
			_trayDispose = dispose;
		}
	}

	public static void TrackPowerShellProcess(int pid)
	{
		if (pid <= 0)
		{
			return;
		}
		lock (Gate)
		{
			TrackedPowerShell.Add(pid);
		}
	}

	public static void UntrackPowerShellProcess(int pid)
	{
		lock (Gate)
		{
			TrackedPowerShell.Remove(pid);
		}
	}

	public static void PerformShutdown()
	{
		try
		{
			lock (Gate)
			{
				_trayDispose?.Invoke();
				_trayDispose = null;
			}
		}
		catch (Exception ex)
		{
			AppLogger.Write("Tray cleanup failed", ex);
		}
		KillTrackedAndOrphanPowerShell();
		AppLogger.Write("Exit cleanup finished");
	}

	private static void KillTrackedAndOrphanPowerShell()
	{
		List<int> tracked;
		lock (Gate)
		{
			tracked = TrackedPowerShell.ToList();
			TrackedPowerShell.Clear();
		}
		int self = Process.GetCurrentProcess().Id;
		foreach (int pid in tracked)
		{
			TryKill(pid, self);
		}
		foreach (Process proc in Process.GetProcessesByName("powershell"))
		{
			try
			{
				if (proc.Id == self)
				{
					continue;
				}
				string? cmd = TryGetCommandLine(proc.Id);
				if (cmd == null)
				{
					continue;
				}
				if (cmd.Contains("5sTweaks_", StringComparison.OrdinalIgnoreCase) || cmd.Contains("5s-process-sentinel.ps1", StringComparison.OrdinalIgnoreCase) || cmd.Contains("5sTweaks\\Modules", StringComparison.OrdinalIgnoreCase) || cmd.Contains("5sTweaks/Modules", StringComparison.OrdinalIgnoreCase))
				{
					TryKill(proc.Id, self);
				}
			}
			catch
			{
			}
			finally
			{
				proc.Dispose();
			}
		}
		foreach (Process proc in Process.GetProcessesByName("pwsh"))
		{
			try
			{
				if (proc.Id == self)
				{
					continue;
				}
				string? cmd = TryGetCommandLine(proc.Id);
				if (cmd != null && cmd.Contains("5sTweaks", StringComparison.OrdinalIgnoreCase))
				{
					TryKill(proc.Id, self);
				}
			}
			catch
			{
			}
			finally
			{
				proc.Dispose();
			}
		}
	}

	private static void TryKill(int pid, int selfPid)
	{
		if (pid <= 0 || pid == selfPid)
		{
			return;
		}
		try
		{
			using Process process = Process.GetProcessById(pid);
			if (!process.HasExited)
			{
				process.Kill(entireProcessTree: true);
				process.WaitForExit(4000);
			}
		}
		catch
		{
		}
	}

	private static string? TryGetCommandLine(int pid)
	{
		try
		{
			using ManagementObjectSearcher managementObjectSearcher = new ManagementObjectSearcher("SELECT CommandLine FROM Win32_Process WHERE ProcessId = " + pid);
			foreach (ManagementBaseObject item in managementObjectSearcher.Get())
			{
				return item["CommandLine"]?.ToString();
			}
		}
		catch
		{
		}
		return null;
	}
}
