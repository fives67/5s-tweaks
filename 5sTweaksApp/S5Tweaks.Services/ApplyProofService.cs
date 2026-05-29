using System;
using System.Collections.Generic;
using System.IO;
using System.Text.Json;

namespace S5Tweaks.Services;

public static class ApplyProofService
{
	private static readonly string ProofFile = Path.Combine(AppPaths.ConfigRoot, "apply-proof.json");

	public static ApplyProofResult? TryRead()
	{
		try
		{
			if (!File.Exists(ProofFile))
			{
				return null;
			}
			using JsonDocument jsonDocument = JsonDocument.Parse(File.ReadAllText(ProofFile));
			JsonElement rootElement = jsonDocument.RootElement;
			JsonElement value;
			JsonElement value2;
			JsonElement value3;
			JsonElement value4;
			JsonElement value5;
			JsonElement value6;
			JsonElement value7;
			JsonElement value8;
			return new ApplyProofResult
			{
				ProcessBefore = (rootElement.TryGetProperty("processBefore", out value) ? value.GetInt32() : 0),
				ProcessAfter = (rootElement.TryGetProperty("processAfter", out value2) ? value2.GetInt32() : 0),
				ProcessDelta = (rootElement.TryGetProperty("processDelta", out value3) ? value3.GetInt32() : 0),
				HealthScore = (rootElement.TryGetProperty("healthScore", out value4) ? value4.GetInt32() : 0),
				BootEnforceTask = (rootElement.TryGetProperty("bootEnforceTask", out value5) && value5.GetBoolean()),
				BootRepeatTask = (rootElement.TryGetProperty("bootRepeatTask", out value6) && value6.GetBoolean()),
				BloatGuardTask = (rootElement.TryGetProperty("bloatGuardTask", out value7) && value7.GetBoolean()),
				Message = (rootElement.TryGetProperty("message", out value8) ? (value8.GetString() ?? "") : "")
			};
		}
		catch
		{
			return null;
		}
	}

	public static string FormatSummary(ApplyProofResult? proof, int fallbackBefore, int fallbackAfter)
	{
		if (proof == null)
		{
			if (fallbackAfter > 0 && fallbackBefore > 0)
			{
				return $"Processes: {fallbackBefore} → {fallbackAfter}";
			}
			return "";
		}
		List<string> list = new List<string>();
		if (proof.ProcessAfter > 0)
		{
			list.Add($"Processes: {proof.ProcessBefore} → {proof.ProcessAfter} (−{Math.Max(0, proof.ProcessDelta)} now)");
		}
		if (proof.HealthScore > 0)
		{
			list.Add($"Health score: {proof.HealthScore}%");
		}
		List<string> list2 = new List<string>();
		if (proof.BootEnforceTask)
		{
			list2.Add("boot enforce");
		}
		if (proof.BootRepeatTask)
		{
			list2.Add("repeat guard");
		}
		if (proof.BloatGuardTask)
		{
			list2.Add("bloat guard");
		}
		if (list2.Count > 0)
		{
			list.Add("Locked in: " + string.Join(", ", list2));
		}
		else
		{
			list.Add("Run as Admin once to register boot tasks.");
		}
		if (!string.IsNullOrWhiteSpace(proof.Message))
		{
			list.Add(proof.Message);
		}
		return string.Join("\n", list);
	}
}
