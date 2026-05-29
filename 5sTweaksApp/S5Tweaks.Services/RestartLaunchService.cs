using System;
using System.Diagnostics;
using System.IO;
using System.Windows;

namespace S5Tweaks.Services;

public static class RestartLaunchService
{
	public static string GetExePath()
	{
		string processPath = Environment.ProcessPath;
		if (!string.IsNullOrEmpty(processPath) && File.Exists(processPath))
		{
			return processPath;
		}
		processPath = Process.GetCurrentProcess().MainModule?.FileName;
		if (!string.IsNullOrEmpty(processPath) && File.Exists(processPath))
		{
			return processPath;
		}
		return Path.Combine(AppPaths.AppRoot, "5sTweaks.exe");
	}

	public static void ScheduleRestart(int seconds = 15)
	{
		Process.Start(new ProcessStartInfo
		{
			FileName = "shutdown.exe",
			Arguments = $"/r /t {seconds} /c \"5s Tweaks — restart in {seconds} seconds. Cancel: shutdown /a\"",
			UseShellExecute = true
		});
	}

	public static void LaunchCountdownWindowAndExitApplication()
	{
		ScheduleRestart();
		try
		{
			Process.Start(new ProcessStartInfo
			{
				FileName = GetExePath(),
				Arguments = "--restart-countdown --shutdown-scheduled",
				UseShellExecute = true,
				WorkingDirectory = AppPaths.AppRoot
			});
		}
		catch (Exception ex)
		{
			AppLogger.Write("Failed to launch countdown window", ex);
		}
		if (Application.Current != null)
		{
			Application.Current.Shutdown();
		}
		else
		{
			Environment.Exit(0);
		}
	}
}
