using System.Diagnostics;
using System.Runtime;

namespace S5Tweaks.Services;

public static class AppFootprintService
{
	public static void ApplyLightFootprint()
	{
		try
		{
			GCSettings.LatencyMode = GCLatencyMode.Batch;
			Process currentProcess = Process.GetCurrentProcess();
			currentProcess.PriorityClass = ProcessPriorityClass.BelowNormal;
			currentProcess.MinWorkingSet = 8388608;
			currentProcess.MaxWorkingSet = 125829120;
		}
		catch
		{
		}
	}
}
