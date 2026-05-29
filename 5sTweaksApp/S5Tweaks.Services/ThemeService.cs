using System;
using System.Windows;

namespace S5Tweaks.Services;

public sealed class ThemeService
{
	private const string DarkUri = "Themes/Colors.xaml";

	private const string LightUri = "Themes/ColorsLight.xaml";

	public string Current { get; private set; } = "Dark";

	public string ToggleLabel
	{
		get
		{
			if (!(Current == "Dark"))
			{
				return "Dark mode";
			}
			return "Light mode";
		}
	}

	public void Apply(string theme, ResourceDictionary appResources)
	{
		Current = (theme.Equals("Light", StringComparison.OrdinalIgnoreCase) ? "Light" : "Dark");
		Uri source = new Uri((Current == "Light") ? "Themes/ColorsLight.xaml" : "Themes/Colors.xaml", UriKind.Relative);
		ResourceDictionary resourceDictionary = null;
		foreach (ResourceDictionary mergedDictionary in appResources.MergedDictionaries)
		{
			Uri source2 = mergedDictionary.Source;
			if ((object)source2 != null && source2.OriginalString.Contains("Colors", StringComparison.OrdinalIgnoreCase))
			{
				resourceDictionary = mergedDictionary;
				break;
			}
		}
		if (resourceDictionary != null)
		{
			appResources.MergedDictionaries.Remove(resourceDictionary);
		}
		appResources.MergedDictionaries.Insert(0, new ResourceDictionary
		{
			Source = source
		});
	}

	public void Toggle(ResourceDictionary appResources)
	{
		Apply((Current == "Dark") ? "Light" : "Dark", appResources);
	}
}
