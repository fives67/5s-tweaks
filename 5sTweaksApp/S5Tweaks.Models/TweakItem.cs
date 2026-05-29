using System.Collections.Generic;
using System.ComponentModel;
using System.Runtime.CompilerServices;
using System.Text.Json.Serialization;

namespace S5Tweaks.Models;

public sealed class TweakItem : INotifyPropertyChanged
{
	private bool _isSelected;

	public string Id { get; set; } = "";

	public string Name { get; set; } = "";

	public string Description { get; set; } = "";

	public string PlainEnglish { get; set; } = "";

	public string Category { get; set; } = "";

	public string Risk { get; set; } = "Safe";

	public List<string> Impact { get; set; } = new List<string>();

	public bool Desktop { get; set; } = true;

	public bool Laptop { get; set; } = true;

	public bool RequiresReboot { get; set; }

	[JsonIgnore]
	public string ImpactDisplay
	{
		get
		{
			if (Impact.Count <= 0)
			{
				return "—";
			}
			return string.Join(", ", Impact);
		}
	}

	public bool IsSelected
	{
		get
		{
			return _isSelected;
		}
		set
		{
			_isSelected = value;
			OnPropertyChanged("IsSelected");
		}
	}

	public event PropertyChangedEventHandler? PropertyChanged;

	private void OnPropertyChanged([CallerMemberName] string? name = null)
	{
		this.PropertyChanged?.Invoke(this, new PropertyChangedEventArgs(name));
	}
}
