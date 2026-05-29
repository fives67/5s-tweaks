using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Text.Json;

namespace S5Tweaks.Services;

public static class ApplyCompletionService
{
	private static string? _configRootOverride;

	private static string ConfigRoot
	{
		get
		{
			if (!string.IsNullOrEmpty(_configRootOverride))
			{
				return _configRootOverride;
			}
			return AppPaths.ConfigRoot;
		}
	}

	public static string ResultFile => Path.Combine(ConfigRoot, "apply-result.json");

	public static void SetConfigRootFromQueue(string queuePath)
	{
		string directoryName = Path.GetDirectoryName(queuePath);
		_configRootOverride = ((!string.IsNullOrEmpty(directoryName)) ? directoryName : null);
	}

	public static void ClearConfigRootOverride()
	{
		_configRootOverride = null;
	}

	public static void Clear()
	{
		try
		{
			if (File.Exists(ResultFile))
			{
				File.Delete(ResultFile);
			}
		}
		catch
		{
		}
	}

	private static void Write(ApplyCompletionResult r)
	{
		Directory.CreateDirectory(ConfigRoot);
		string contents = JsonSerializer.Serialize(r);
		string text = ResultFile + ".tmp";
		File.WriteAllText(text, contents);
		if (File.Exists(ResultFile))
		{
			File.Delete(ResultFile);
		}
		File.Move(text, ResultFile);
	}

	public static void WriteRunning()
	{
		Write(new ApplyCompletionResult
		{
			Status = "running",
			Utc = DateTime.UtcNow.ToString("o")
		});
	}

	public static void WriteSuccess(int before, int after, int tweakCount, IReadOnlyList<string>? tweakIds = null)
	{
		Write(new ApplyCompletionResult
		{
			Status = "success",
			ProcessBefore = before,
			ProcessAfter = after,
			TweakCount = tweakCount,
			Utc = DateTime.UtcNow.ToString("o"),
			TweakIds = (tweakIds?.ToList() ?? new List<string>())
		});
		AppLogger.Write("Apply success written: " + ResultFile);
	}

	public static void WriteFailed(string error, int before, int tweakCount, IReadOnlyList<string>? tweakIds = null)
	{
		Write(new ApplyCompletionResult
		{
			Status = "failed",
			ProcessBefore = before,
			ProcessAfter = before,
			TweakCount = tweakCount,
			Error = error,
			Utc = DateTime.UtcNow.ToString("o"),
			TweakIds = (tweakIds?.ToList() ?? new List<string>())
		});
		AppLogger.Write("Apply failed written: " + error);
	}

	public static ApplyCompletionResult? TryRead()
	{
		try
		{
			if (!File.Exists(ResultFile))
			{
				return null;
			}
			return JsonSerializer.Deserialize<ApplyCompletionResult>(File.ReadAllText(ResultFile));
		}
		catch
		{
			return null;
		}
	}
}
