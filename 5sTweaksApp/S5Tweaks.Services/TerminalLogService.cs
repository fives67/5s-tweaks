using System;
using System.Collections.ObjectModel;
using System.Windows;

namespace S5Tweaks.Services;

public sealed class TerminalLogService
{
	public ObservableCollection<string> Lines { get; } = new ObservableCollection<string>();

	public event Action<string>? OnLine;

	public void Log(string message, string level = "INFO")
	{
		string line = $"[{DateTime.Now:HH:mm:ss}][{level}] {message}";
		this.OnLine?.Invoke(line);
		Application current = Application.Current;
		if (current != null && current.Dispatcher.CheckAccess())
		{
			Lines.Add(line);
			return;
		}
		Application.Current?.Dispatcher.Invoke(delegate
		{
			Lines.Add(line);
		});
	}

	public void Clear()
	{
		Lines.Clear();
	}
}
