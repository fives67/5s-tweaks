using System.ComponentModel;
using System.Runtime.CompilerServices;

namespace S5Tweaks.Windows;

public sealed class KeepAppRow : INotifyPropertyChanged
{
	private bool _isKept;

	public string Name { get; init; } = "";

	public string Source { get; init; } = "";

	public string? ProcessName { get; init; }

	public bool IsRunning { get; init; }

	public string StatusLabel
	{
		get
		{
			if (!IsRunning)
			{
				return "Installed";
			}
			return "● Running";
		}
	}

	public bool IsKept
	{
		get
		{
			return _isKept;
		}
		set
		{
			if (_isKept != value)
			{
				_isKept = value;
				OnPropertyChanged("IsKept");
			}
		}
	}

	public event PropertyChangedEventHandler? PropertyChanged;

	private void OnPropertyChanged([CallerMemberName] string? name = null)
	{
		this.PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(name));
	}
}
