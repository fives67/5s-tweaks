using System.Drawing;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Forms;

namespace S5Tweaks.Services;

public static class MonitorPlacementService
{
	private struct POINT
	{
		public int X;

		public int Y;
	}

	private static Rectangle? _launchWorkArea;

	[DllImport("user32.dll")]
	private static extern bool GetCursorPos(out POINT lpPoint);

	public static void CaptureLaunchMonitor()
	{
		if (GetCursorPos(out var lpPoint))
		{
			Screen screen = Screen.FromPoint(new System.Drawing.Point(lpPoint.X, lpPoint.Y));
			_launchWorkArea = screen.WorkingArea;
		}
	}

	public static void PlaceOnLaunchMonitor(Window window, double width = 0.0, double height = 0.0)
	{
		if (window == null)
		{
			return;
		}
		window.WindowStartupLocation = WindowStartupLocation.Manual;
		Rectangle? area = _launchWorkArea ?? GetWorkAreaAtCursor();
		if (area.HasValue)
		{
			window.Loaded += delegate
			{
				CenterInArea(window, area.Value, width, height);
			};
		}
	}

	public static void CenterOnCursorMonitor(Window window)
	{
		Rectangle? area = GetWorkAreaAtCursor();
		if (!area.HasValue)
		{
			return;
		}
		window.WindowStartupLocation = WindowStartupLocation.Manual;
		if (window.IsLoaded)
		{
			CenterInArea(window, area.Value, window.ActualWidth, window.ActualHeight);
			return;
		}
		window.Loaded += delegate
		{
			CenterInArea(window, area.Value, window.ActualWidth, window.ActualHeight);
		};
	}

	private static Rectangle? GetWorkAreaAtCursor()
	{
		if (!GetCursorPos(out var lpPoint))
		{
			return null;
		}
		return Screen.FromPoint(new System.Drawing.Point(lpPoint.X, lpPoint.Y)).WorkingArea;
	}

	private static void CenterInArea(Window window, Rectangle area, double w, double h)
	{
		double num = ((w > 10.0) ? w : ((window.ActualWidth > 10.0) ? window.ActualWidth : window.Width));
		double num2 = ((h > 10.0) ? h : ((window.ActualHeight > 10.0) ? window.ActualHeight : window.Height));
		if (num <= 0.0 || double.IsNaN(num))
		{
			num = 1280.0;
		}
		if (num2 <= 0.0 || double.IsNaN(num2))
		{
			num2 = 900.0;
		}
		window.Left = (double)area.Left + ((double)area.Width - num) / 2.0;
		window.Top = (double)area.Top + ((double)area.Height - num2) / 2.0;
	}
}
