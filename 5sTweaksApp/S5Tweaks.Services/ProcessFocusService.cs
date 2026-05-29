using System;
using System.Diagnostics;
using System.Runtime.InteropServices;

namespace S5Tweaks.Services;

public static class ProcessFocusService
{
	[DllImport("user32.dll")]
	private static extern bool SetForegroundWindow(nint hWnd);

	[DllImport("user32.dll")]
	private static extern bool ShowWindow(nint hWnd, int nCmdShow);

	public static void FocusMainAppWindow()
	{
		int id = Process.GetCurrentProcess().Id;
		Process[] processes = Process.GetProcesses();
		foreach (Process process in processes)
		{
			if (process.Id == id)
			{
				continue;
			}
			try
			{
				if (process.ProcessName.StartsWith("5sTweaks", StringComparison.OrdinalIgnoreCase))
				{
					nint mainWindowHandle = process.MainWindowHandle;
					if (mainWindowHandle != IntPtr.Zero)
					{
						ShowWindow(mainWindowHandle, 9);
						SetForegroundWindow(mainWindowHandle);
						break;
					}
				}
			}
			catch
			{
			}
		}
	}
}
