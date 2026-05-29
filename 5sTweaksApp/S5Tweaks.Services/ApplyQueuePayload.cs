using System.Collections.Generic;

namespace S5Tweaks.Services;

public sealed class ApplyQueuePayload
{
	public List<string> TweakIds { get; set; } = new List<string>();

	public bool CreateRestorePoint { get; set; } = true;

	public bool PreserveMonitorLayout { get; set; } = true;

	public bool RestoreBrightnessAfterOpti { get; set; } = true;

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
