using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Security.Principal;
using System.Text.Json;

namespace S5Tweaks.Services;

public static class AdminElevationService
{
	private const string TaskName = "5sTweaks_ElevatedApply";

	public static bool IsAdministrator()
	{
		using WindowsIdentity ntIdentity = WindowsIdentity.GetCurrent();
		return new WindowsPrincipal(ntIdentity).IsInRole(WindowsBuiltInRole.Administrator);
	}

	public static string SaveApplyQueue(IReadOnlyList<string> tweakIds, bool createRestorePoint, bool preserveMonitorLayout = true, bool restoreBrightnessAfterOpti = true)
	{
		string text = Path.Combine(AppPaths.ConfigRoot, $"apply-queue-{Guid.NewGuid():N}.json");
		ApplyQueuePayload value = new ApplyQueuePayload
		{
			TweakIds = tweakIds.ToList(),
			CreateRestorePoint = createRestorePoint,
			PreserveMonitorLayout = preserveMonitorLayout,
			RestoreBrightnessAfterOpti = restoreBrightnessAfterOpti
		};
		File.WriteAllText(text, JsonSerializer.Serialize(value));
		return text;
	}

	public static ApplyQueuePayload? LoadApplyQueue(string path)
	{
		if (!File.Exists(path))
		{
			return null;
		}
		return JsonSerializer.Deserialize<ApplyQueuePayload>(File.ReadAllText(path));
	}

	public static void DeleteApplyQueue(string path)
	{
		try
		{
			if (File.Exists(path))
			{
				File.Delete(path);
			}
		}
		catch
		{
		}
	}

	public static void StagePendingApply(string queuePath)
	{
		Directory.CreateDirectory(AppPaths.ConfigRoot);
		File.Copy(queuePath, AppPaths.PendingApplyFile, overwrite: true);
	}

	public static bool TryElevatedApply(string queuePath, out string? error, bool headless = true)
	{
		error = null;
		StagePendingApply(queuePath);
		ApplyCompletionService.SetConfigRootFromQueue(AppPaths.PendingApplyFile);
		ApplyCompletionService.Clear();
		string processPath = Environment.ProcessPath;
		if (string.IsNullOrEmpty(processPath))
		{
			error = "Could not find 5sTweaks.exe path.";
			return false;
		}
		string text = (headless ? " --headless-apply" : "");
		try
		{
			Process.Start(new ProcessStartInfo
			{
				FileName = processPath,
				Arguments = "--apply-queue \"" + AppPaths.PendingApplyFile + "\"" + text,
				WorkingDirectory = (Path.GetDirectoryName(processPath) ?? AppPaths.AppRoot),
				UseShellExecute = true,
				Verb = "runas"
			});
			return true;
		}
		catch (Win32Exception ex)
		{
			error = ((ex.NativeErrorCode == 1223) ? "UAC was cancelled. Click Apply again and choose Yes." : ex.Message);
			return false;
		}
	}

	public static bool IsElevatedTaskInstalled()
	{
		try
		{
			using Process process = Process.Start(new ProcessStartInfo
			{
				FileName = "schtasks.exe",
				Arguments = "/Query /TN \"5sTweaks_ElevatedApply\"",
				UseShellExecute = false,
				CreateNoWindow = true,
				RedirectStandardOutput = true
			});
			process?.WaitForExit(3000);
			return process != null && process.ExitCode == 0;
		}
		catch
		{
			return false;
		}
	}

	public static bool TryInstallElevatedTask(out string message)
	{
		string processPath = Environment.ProcessPath;
		if (string.IsNullOrEmpty(processPath))
		{
			message = "Could not resolve exe path.";
			return false;
		}
		string value = AppPaths.PendingApplyFile.Replace("\"", "\\\"");
		string value2 = $"\\\"{processPath}\\\" --apply-queue \\\"{value}\\\" --headless-apply";
		string arguments = $"/Create /F /TN \"{"5sTweaks_ElevatedApply"}\" /TR \"{value2}\" /SC ONCE /ST 23:59 /RL HIGHEST";
		try
		{
			using Process process = Process.Start(new ProcessStartInfo
			{
				FileName = "schtasks.exe",
				Arguments = arguments,
				UseShellExecute = true,
				Verb = "runas"
			});
			process?.WaitForExit(20000);
			message = (IsElevatedTaskInstalled() ? "Instant apply ready. Use Apply — no UAC prompt next time." : "Could not verify task. You can still Apply with one UAC click.");
			return IsElevatedTaskInstalled();
		}
		catch (Exception ex)
		{
			message = ex.Message;
			return false;
		}
	}

	public static bool TryRunViaElevatedTask(string queuePath, out string? error)
	{
		error = null;
		if (!IsElevatedTaskInstalled())
		{
			error = "Elevated task not installed.";
			return false;
		}
		try
		{
			StagePendingApply(queuePath);
			ApplyCompletionService.Clear();
			using Process process = Process.Start(new ProcessStartInfo
			{
				FileName = "schtasks.exe",
				Arguments = "/Run /TN \"5sTweaks_ElevatedApply\"",
				UseShellExecute = false,
				CreateNoWindow = true
			});
			process?.WaitForExit(8000);
			return true;
		}
		catch (Exception ex)
		{
			error = ex.Message;
			return false;
		}
	}
}
