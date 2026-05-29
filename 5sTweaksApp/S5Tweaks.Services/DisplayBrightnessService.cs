using System;
using System.Collections.Generic;
using System.Linq;
using System.Management;

namespace S5Tweaks.Services;

public sealed class DisplayBrightnessService
{
	public int? TryGetBrightnessPercent()
	{
		try
		{
			using ManagementObjectSearcher managementObjectSearcher = new ManagementObjectSearcher("root\\WMI", "SELECT CurrentBrightness FROM WmiMonitorBrightness");
			foreach (ManagementObject item in managementObjectSearcher.Get().Cast<ManagementObject>())
			{
				object obj = item["CurrentBrightness"];
				if (obj != null)
				{
					return Convert.ToInt32(obj);
				}
			}
		}
		catch
		{
		}
		return null;
	}

	public bool TrySetBrightnessPercent(int percent)
	{
		percent = Math.Clamp(percent, 1, 100);
		try
		{
			using ManagementObjectSearcher managementObjectSearcher = new ManagementObjectSearcher("root\\WMI", "SELECT * FROM WmiMonitorBrightnessMethods");
			using IEnumerator<ManagementObject> enumerator = managementObjectSearcher.Get().Cast<ManagementObject>().GetEnumerator();
			if (enumerator.MoveNext())
			{
				ManagementObject current = enumerator.Current;
				ManagementBaseObject methodParameters = current.GetMethodParameters("WmiSetBrightness");
				methodParameters["Timeout"] = 1u;
				methodParameters["Brightness"] = (byte)percent;
				current.InvokeMethod("WmiSetBrightness", methodParameters, null);
				return true;
			}
		}
		catch
		{
		}
		return false;
	}

	public string DescribeAvailability(int? percent)
	{
		if (percent.HasValue)
		{
			return $"Current brightness: {percent.Value}% — drag the slider or use presets.";
		}
		return "Brightness WMI not available on this display — use Fn keys or Settings → Display after Fix.";
	}
}
