using System.Collections.Generic;

namespace S5Tweaks.Services;

public sealed class UserState
{
	public bool CreateRestorePoint { get; set; } = true;

	public bool RestartOnExit { get; set; }

	public string Theme { get; set; } = "Dark";

	public bool PendingReboot { get; set; }

	public List<string> PendingRebootTweakIds { get; set; } = new List<string>();

	public bool AutoRestartAfterApply { get; set; }

	public bool PreserveMonitorLayout { get; set; } = true;

	public bool RestoreBrightnessAfterOpti { get; set; } = true;

	public bool AskBeforeDestructiveActions { get; set; } = true;

	public bool PreserveDisplayUserPrefs
	{
		get
		{
			return PreserveMonitorLayout;
		}
		set
		{
			PreserveMonitorLayout = value;
		}
	}
}
