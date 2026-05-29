using System;
using System.IO;

namespace S5Tweaks.Services;

public static class AppLogger
{
	private static string _logPath = "";

	public static string LogPath => _logPath;

	public static void Initialize()
	{
		string text = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "5sTweaks", "logs");
		Directory.CreateDirectory(text);
		_logPath = Path.Combine(text, $"5sTweaks_{DateTime.Now:yyyyMMdd_HHmmss}.log");
		Write("Logger initialized");
	}

	public static void Write(string message, Exception? ex = null)
	{
		if (string.IsNullOrEmpty(_logPath))
		{
			Initialize();
		}
		string text = $"[{DateTime.Now:yyyy-MM-dd HH:mm:ss}] {message}";
		if (ex != null)
		{
			text = text + Environment.NewLine + ex;
		}
		try
		{
			File.AppendAllText(_logPath, text + Environment.NewLine);
		}
		catch
		{
		}
	}
}
