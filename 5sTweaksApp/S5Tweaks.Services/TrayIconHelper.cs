using System;
using System.Drawing;
using System.IO;
using System.Reflection;

namespace S5Tweaks.Services;

internal static class TrayIconHelper
{
	public static Icon LoadTrayIcon()
	{
		foreach (string path in GetIconPaths())
		{
			try
			{
				if (File.Exists(path))
				{
					return new Icon(path);
				}
			}
			catch
			{
			}
		}
		try
		{
			Assembly asm = Assembly.GetExecutingAssembly();
			string[] names = asm.GetManifestResourceNames();
			string? match = Array.Find(names, n => n.EndsWith("app.ico", StringComparison.OrdinalIgnoreCase));
			if (match != null)
			{
				using Stream? stream = asm.GetManifestResourceStream(match);
				if (stream != null)
				{
					return new Icon(stream);
				}
			}
		}
		catch
		{
		}
		return SystemIcons.Shield;
	}

	private static string[] GetIconPaths()
	{
		string baseDir = AppContext.BaseDirectory.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
		return new[]
		{
			Path.Combine(AppPaths.AppRoot, "Assets", "app.ico"),
			Path.Combine(baseDir, "Assets", "app.ico"),
			Path.Combine(baseDir, "app.ico"),
			Path.Combine(AppPaths.AppRoot, "app.ico")
		};
	}
}
