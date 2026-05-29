using System;
using System.Diagnostics;
using System.IO;

namespace S5Tweaks.Services;

public sealed class DiskCleanerService
{
	public void OpenWindowsDiskCleanup()
	{
		string text = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Windows), "System32", "cleanmgr.exe");
		if (!File.Exists(text))
		{
			throw new FileNotFoundException("Windows Disk Cleanup (cleanmgr.exe) was not found.", text);
		}
		Process.Start(new ProcessStartInfo(text)
		{
			UseShellExecute = true
		});
	}
}
