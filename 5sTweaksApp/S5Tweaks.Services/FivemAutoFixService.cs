using System;
using System.Collections.Generic;
using System.Linq;

namespace S5Tweaks.Services;

public static class FivemAutoFixService
{
	private static readonly string[] FivemTriggers = new string[6] { "fivem", "gta-settings", "game-fivem", "5s-fivem", "5s-pro-fivem", "summerhouse-fivem" };

	private static readonly string[] AutoInject = new string[3] { "fivem-display-safe-pack", "gta-settings-safe-apply", "5s-fivem-ultimate-safe-pack" };

	public static List<string> EnsureAutoFix(IEnumerable<string> tweakIds)
	{
		List<string> list = tweakIds.ToList();
		if (!list.Any(IsFivemRelated))
		{
			return list;
		}
		string[] autoInject = AutoInject;
		foreach (string id in autoInject)
		{
			if (!list.Any((string x) => x.Equals(id, StringComparison.OrdinalIgnoreCase)))
			{
				list.Insert(0, id);
			}
		}
		return list.Distinct<string>(StringComparer.OrdinalIgnoreCase).ToList();
	}

	public static bool IsFivemRelated(string id)
	{
		string[] fivemTriggers = FivemTriggers;
		foreach (string value in fivemTriggers)
		{
			if (id.Contains(value, StringComparison.OrdinalIgnoreCase))
			{
				return true;
			}
		}
		return false;
	}
}
