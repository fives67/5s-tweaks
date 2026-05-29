using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;

namespace S5Tweaks.Services;

public sealed class TweakExecutorService
{
	private readonly TerminalLogService _log;

	public TweakExecutorService(TerminalLogService log)
	{
		_log = log;
	}

	private static string PsEnvBootstrap()
	{
		string value = AppPaths.AppRoot.Replace("'", "''");
		string value2 = AppPaths.NativeEngineExe.Replace("'", "''");
		return $"$global:S5Root = '{value}'\n$global:S5NativeEngine = '{value2}'\n$script:Root = $global:S5Root\n$script:DataRoot = Join-Path $script:Root 'Data'";
	}

	public async Task ApplyTweaksAsync(IEnumerable<string> tweakIds, bool createRestorePoint, IProgress<(double fraction, string id)>? progress = null, CancellationToken ct = default(CancellationToken), bool preserveMonitorLayout = true, bool restoreBrightnessAfterOpti = true)
	{
		List<string> list = tweakIds.ToList();
		if (createRestorePoint && !list.Contains<string>("restore-point", StringComparer.OrdinalIgnoreCase))
		{
			list.Insert(0, "restore-point");
		}
		string script = BuildApplyScript(list, createRestorePoint, preserveMonitorLayout, restoreBrightnessAfterOpti);
		await RunPowerShellScriptAsync(script, ct, delegate(string line)
		{
			_log.Log(line.TrimEnd());
			if (line.Contains("Applying [", StringComparison.Ordinal))
			{
				Match match = Regex.Match(line, "Applying \\[(\\d+)/(\\d+)\\]: (.+)");
				if (match.Success)
				{
					int num = int.Parse(match.Groups[1].Value);
					int num2 = int.Parse(match.Groups[2].Value);
					progress?.Report(((double)num / (double)num2, match.Groups[3].Value));
				}
			}
		});
	}

	private static string BuildApplyScript(List<string> ids, bool createRestorePoint, bool preserveMonitorLayout, bool restoreBrightnessAfterOpti)
	{
		string value = string.Join(", ", ids.Select((string i) => "'" + i.Replace("'", "''") + "'"));
		return $"\n$ErrorActionPreference = 'Continue'\n{PsEnvBootstrap()}\n. (Join-Path $script:Root 'Modules\\S5-Common.ps1')\n. (Join-Path $script:Root 'Modules\\Crypto-S5.ps1')\n. (Join-Path $script:Root 'Modules\\SystemDetect.ps1')\n. (Join-Path $script:Root 'Modules\\TweakCatalog.ps1')\n. (Join-Path $script:Root 'Modules\\TweaksEngine.ps1')\n. (Join-Path $script:Root 'Modules\\Revert-S5.ps1')\n. (Join-Path $script:Root 'Modules\\ScheduledTasks-S5.ps1')\n. (Join-Path $script:Root 'Modules\\Steam-S5.ps1')\n$script:LogCallback = {{ param($line) Write-Output $line }}\n$ids = @({value})\nInvoke-S5ApplyTweaks -TweakIds $ids -CreateRestorePoint:${(createRestorePoint ? "$true" : "$false")} -PreserveMonitorLayout:${(preserveMonitorLayout ? "$true" : "$false")} -RestoreBrightnessAfterOpti:${(restoreBrightnessAfterOpti ? "$true" : "$false")}\n";
	}

	public Task RunDisplayBrightnessFixAsync(CancellationToken ct = default(CancellationToken))
	{
		string script = "\n$ErrorActionPreference = 'Continue'\n" + PsEnvBootstrap() + "\n. (Join-Path $script:Root 'Modules\\S5-Common.ps1')\n. (Join-Path $script:Root 'Modules\\DisplayPersist-S5.ps1')\n$script:LogCallback = { param($line) Write-Output $line }\nInvoke-S5DisplayBrightnessFixPack\n";
		return RunPowerShellScriptAsync(script, ct, delegate(string line)
		{
			_log.Log(line.TrimEnd());
		});
	}

	public Task RunDisplaySetBrightnessAsync(int percent, CancellationToken ct = default(CancellationToken))
	{
		string script = $"\n$ErrorActionPreference = 'Continue'\n{PsEnvBootstrap()}\n. (Join-Path $script:Root 'Modules\\S5-Common.ps1')\n. (Join-Path $script:Root 'Modules\\DisplayPersist-S5.ps1')\n$script:LogCallback = {{ param($line) Write-Output $line }}\nSet-S5BrightnessPercent -Percent {percent}\nSave-S5BrightnessPref -Percent {percent}\n";
		return RunPowerShellScriptAsync(script, ct, delegate(string line)
		{
			_log.Log(line.TrimEnd());
		});
	}

	public async Task RevertBackupsAsync(CancellationToken ct = default(CancellationToken))
	{
		string script = "\n$ErrorActionPreference = 'Continue'\n" + PsEnvBootstrap() + "\n. (Join-Path $script:Root 'Modules\\S5-Common.ps1')\n. (Join-Path $script:Root 'Modules\\Crypto-S5.ps1')\n. (Join-Path $script:Root 'Modules\\TweaksEngine.ps1')\n. (Join-Path $script:Root 'Modules\\Revert-S5.ps1')\n$script:LogCallback = { param($line) Write-Output $line }\nInvoke-S5RevertBackups\n";
		await RunPowerShellScriptAsync(script, ct, delegate(string line)
		{
			_log.Log(line.TrimEnd());
		});
	}

	public async Task RevertSessionBackupsAsync(CancellationToken ct = default(CancellationToken))
	{
		string script = "\n$ErrorActionPreference = 'Continue'\n" + PsEnvBootstrap() + "\n. (Join-Path $script:Root 'Modules\\S5-Common.ps1')\n. (Join-Path $script:Root 'Modules\\Crypto-S5.ps1')\n. (Join-Path $script:Root 'Modules\\TweaksEngine.ps1')\n. (Join-Path $script:Root 'Modules\\Revert-S5.ps1')\n$script:LogCallback = { param($line) Write-Output $line }\nInvoke-S5RevertSessionBackups\n";
		await RunPowerShellScriptAsync(script, ct, delegate(string line)
		{
			_log.Log(line.TrimEnd());
		});
	}

	public async Task RevertAllBackupsAsync(CancellationToken ct = default(CancellationToken))
	{
		string script = "\n$ErrorActionPreference = 'Continue'\n" + PsEnvBootstrap() + "\n. (Join-Path $script:Root 'Modules\\S5-Common.ps1')\n. (Join-Path $script:Root 'Modules\\Crypto-S5.ps1')\n. (Join-Path $script:Root 'Modules\\TweaksEngine.ps1')\n. (Join-Path $script:Root 'Modules\\Revert-S5.ps1')\n$script:LogCallback = { param($line) Write-Output $line }\nInvoke-S5RevertAllBackups\n";
		await RunPowerShellScriptAsync(script, ct, delegate(string line)
		{
			_log.Log(line.TrimEnd());
		});
	}

	public Task RunAutoHealAsync(CancellationToken ct = default(CancellationToken))
	{
		string script = "\n$ErrorActionPreference = 'Continue'\n" + PsEnvBootstrap() + "\n. (Join-Path $script:Root 'Modules\\S5-Common.ps1')\n. (Join-Path $script:Root 'Modules\\Crypto-S5.ps1')\n. (Join-Path $script:Root 'Modules\\TweaksEngine.ps1')\n$script:LogCallback = { param($line) Write-Output $line }\n. (Join-Path $script:Root 'Modules\\AutoHeal-S5.ps1')\nInvoke-S5AutoHeal -MaxPasses 3 -AggressiveServices\n";
		return RunPowerShellScriptAsync(script, ct, delegate(string line)
		{
			_log.Log(line.TrimEnd());
		});
	}

	public async Task RunPowerShellScriptAsync(string script, CancellationToken ct, Action<string>? onLine = null)
	{
		string temp = Path.Combine(Path.GetTempPath(), $"5sTweaks_{Guid.NewGuid():N}.ps1");
		await File.WriteAllTextAsync(temp, script, Encoding.UTF8, ct);
		try
		{
			ProcessStartInfo startInfo = new ProcessStartInfo
			{
				FileName = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), "WindowsPowerShell", "v1.0", "powershell.exe"),
				Arguments = "-NoProfile -ExecutionPolicy Bypass -File \"" + temp + "\"",
				UseShellExecute = false,
				RedirectStandardOutput = true,
				RedirectStandardError = true,
				CreateNoWindow = true,
				StandardOutputEncoding = Encoding.UTF8,
				StandardErrorEncoding = Encoding.UTF8
			};
			using Process proc = new Process
			{
				StartInfo = startInfo,
				EnableRaisingEvents = true
			};
			proc.OutputDataReceived += delegate(object _, DataReceivedEventArgs e)
			{
				if (e.Data != null)
				{
					onLine?.Invoke(e.Data);
				}
			};
			proc.ErrorDataReceived += delegate(object _, DataReceivedEventArgs e)
			{
				if (e.Data != null)
				{
					onLine?.Invoke(e.Data);
				}
			};
			proc.Start();
			AppShutdownService.TrackPowerShellProcess(proc.Id);
			try
			{
				proc.BeginOutputReadLine();
				proc.BeginErrorReadLine();
				await proc.WaitForExitAsync(ct);
				_log.Log($"PowerShell exit code: {proc.ExitCode}", (proc.ExitCode == 0) ? "OK" : "WARN");
			}
			finally
			{
				AppShutdownService.UntrackPowerShellProcess(proc.Id);
			}
		}
		finally
		{
			try
			{
				File.Delete(temp);
			}
			catch
			{
			}
		}
	}
}
