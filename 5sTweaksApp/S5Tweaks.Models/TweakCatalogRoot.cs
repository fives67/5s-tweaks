using System.Collections.Generic;

namespace S5Tweaks.Models;

public sealed class TweakCatalogRoot
{
	public string Product { get; set; } = "";

	public string Version { get; set; } = "";

	public List<TweakItem> Tweaks { get; set; } = new List<TweakItem>();
}
