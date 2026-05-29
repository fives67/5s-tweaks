using System.Collections.Generic;
using System.IO;
using System.Text.Json;

namespace S5Tweaks.Services;

public sealed class WindowsBuildTweakService
{
	public (string Label, List<string> TweakIds) GetForBuild(int osBuild)
	{
		return GetForSystem(osBuild, "");
	}

	public (string Label, List<string> TweakIds) GetForSystem(int osBuild, string displayVersion)
	{
		string path = Path.Combine(AppPaths.DataRoot, "windows-build-profiles.json");
		if (!File.Exists(path))
		{
			return (Label: "Windows", TweakIds: new List<string>());
		}
		using JsonDocument jsonDocument = JsonDocument.Parse(File.ReadAllText(path));
		if (!jsonDocument.RootElement.TryGetProperty("profiles", out var value))
		{
			return (Label: "Windows", TweakIds: new List<string>());
		}
		string text = displayVersion.Trim().ToUpperInvariant();
		JsonElement? jsonElement = null;
		JsonElement? jsonElement2 = null;
		foreach (JsonElement item2 in value.EnumerateArray())
		{
			int @int = item2.GetProperty("minBuild").GetInt32();
			int int2 = item2.GetProperty("maxBuild").GetInt32();
			if (osBuild < @int || osBuild > int2)
			{
				continue;
			}
			JsonElement valueOrDefault = jsonElement2.GetValueOrDefault();
			if (!jsonElement2.HasValue)
			{
				valueOrDefault = item2;
				jsonElement2 = valueOrDefault;
			}
			if (string.IsNullOrEmpty(text) || !item2.TryGetProperty("displayVersions", out var value2))
			{
				continue;
			}
			foreach (JsonElement item3 in value2.EnumerateArray())
			{
				if (item3.GetString()?.Trim().ToUpperInvariant() == text)
				{
					jsonElement = item2;
					break;
				}
			}
		}
		JsonElement? jsonElement3 = jsonElement ?? jsonElement2;
		if (!jsonElement3.HasValue)
		{
			return (Label: "Windows", TweakIds: new List<string>());
		}
		JsonElement value3 = jsonElement3.Value;
		string item = value3.GetProperty("label").GetString() ?? "Windows";
		List<string> list = new List<string>();
		if (value3.TryGetProperty("extraTweakIds", out var value4))
		{
			foreach (JsonElement item4 in value4.EnumerateArray())
			{
				string text2 = item4.GetString();
				if (!string.IsNullOrEmpty(text2))
				{
					list.Add(text2);
				}
			}
		}
		return (Label: item, TweakIds: list);
	}
}
