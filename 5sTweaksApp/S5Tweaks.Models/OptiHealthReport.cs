using System.Collections.Generic;

namespace S5Tweaks.Models;

public sealed class OptiHealthReport
{
	public int Score { get; set; }

	public string Grade { get; set; } = "UNKNOWN";

	public int ProcessCount { get; set; }

	public int TargetIdle { get; set; } = 45;

	public int IssueCount { get; set; }

	public List<string> Issues { get; set; } = new List<string>();

	public List<string> Passed { get; set; } = new List<string>();

	public bool BootTaskOk { get; set; }

	public bool AutoVerified { get; set; }

	public string Hostname { get; set; } = "";

	public string Utc { get; set; } = "";
}
