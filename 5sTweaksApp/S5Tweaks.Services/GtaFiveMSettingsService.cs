using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text.Json;
using System.Xml.Linq;
using S5Tweaks.Models;

namespace S5Tweaks.Services;

public sealed class GtaFiveMSettingsService
{
	public static string GetGtaSettingsPath()
	{
		return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Personal), "Rockstar Games", "GTA V", "settings.xml");
	}

	public static string GetGtaFolder()
	{
		return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Personal), "Rockstar Games", "GTA V");
	}

	public string ClassifyTier(SystemProfile profile)
	{
		return ClassifyTier(profile.RamGb, profile.GpuName, profile.HardwareTier);
	}

	public static string ClassifyTier(double ramGb, string gpuName, string hardwareTier)
	{
		double num = EstimateVramGb(gpuName);
		if (ramGb < 8.0 || num < 4.0 || hardwareTier.Equals("Low-end", StringComparison.OrdinalIgnoreCase))
		{
			return "potato";
		}
		if (ramGb < 12.0 || num < 6.0)
		{
			return "low";
		}
		if (ramGb < 16.0 || num < 9.0)
		{
			return "mid";
		}
		return "high";
	}

	public static double EstimateVramGb(string gpuName)
	{
		string text = gpuName.ToUpperInvariant();
		if (text.Contains("4090"))
		{
			return 24.0;
		}
		if (text.Contains("4080") || text.Contains("7900 XTX"))
		{
			return 16.0;
		}
		if (text.Contains("4070 TI") || text.Contains("4070TI"))
		{
			return 12.0;
		}
		if (text.Contains("4070") || text.Contains("3080") || text.Contains("6800 XT"))
		{
			return 12.0;
		}
		if (text.Contains("4060 TI") || text.Contains("4060TI") || text.Contains("3070") || text.Contains("6700 XT"))
		{
			return 8.0;
		}
		if (text.Contains("4060") || text.Contains("3060") || text.Contains("6600"))
		{
			return 8.0;
		}
		if (text.Contains("1660") || text.Contains("1650") || text.Contains("1050"))
		{
			return 4.0;
		}
		if (text.Contains("INTEL") && text.Contains("ARC"))
		{
			return 8.0;
		}
		if (text.Contains("INTEL") && (text.Contains("UHD") || text.Contains("IRIS")))
		{
			return 2.0;
		}
		return 6.0;
	}

	public GtaSettingsApplyResult ApplyForProfile(SystemProfile profile)
	{
		string text = ClassifyTier(profile);
		string gtaSettingsPath = GetGtaSettingsPath();
		if (!File.Exists(gtaSettingsPath))
		{
			return new GtaSettingsApplyResult
			{
				Success = false,
				Message = "settings.xml not found. Open FiveM once (main menu), quit, then retry.",
				TierId = text,
				SettingsPath = gtaSettingsPath
			};
		}
		Dictionary<string, string> dictionary = LoadTier(text);
		if (dictionary.Count == 0)
		{
			return new GtaSettingsApplyResult
			{
				Success = false,
				Message = "Graphics tier data missing.",
				TierId = text
			};
		}
		string text2 = Path.Combine(AppPaths.BackupsRoot, "gta-settings");
		Directory.CreateDirectory(text2);
		string text3 = Path.Combine(text2, $"settings_{DateTime.Now:yyyyMMdd_HHmmss}.xml");
		File.Copy(gtaSettingsPath, text3, overwrite: true);
		try
		{
			XDocument xDocument = XDocument.Load(gtaSettingsPath);
			int num = 0;
			num += ApplyVideoSafe(xDocument, profile.GpuName);
			foreach (var (text6, value) in dictionary)
			{
				if (!(text6 == "label") && SetSettingValue(xDocument, text6, value, underGraphics: true))
				{
					num++;
				}
			}
			xDocument.Save(gtaSettingsPath);
			WriteCommandLineArgs();
			WriteFiveMLaunchHints();
			var (value2, value3, _) = GetPrimaryDisplaySize();
			string value4;
			return new GtaSettingsApplyResult
			{
				Success = true,
				Message = $"Applied {num} GTA values (graphics + video {value2}x{value3}). Close FiveM if running — restart game.",
				TierId = text,
				TierLabel = (dictionary.TryGetValue("label", out value4) ? value4 : text),
				SettingsPath = gtaSettingsPath,
				BackupPath = text3,
				ValuesChanged = num
			};
		}
		catch (Exception ex)
		{
			return new GtaSettingsApplyResult
			{
				Success = false,
				Message = "Failed to patch settings.xml: " + ex.Message,
				TierId = text,
				SettingsPath = gtaSettingsPath,
				BackupPath = text3
			};
		}
	}

	private static int ApplyVideoSafe(XDocument doc, string gpuName)
	{
		(int width, int height, int aspect) primaryDisplaySize = GetPrimaryDisplaySize();
		int item = primaryDisplaySize.width;
		int item2 = primaryDisplaySize.height;
		int item3 = primaryDisplaySize.aspect;
		int num = 0;
		XElement xElement = doc.Descendants().FirstOrDefault((XElement e) => e.Name.LocalName.Equals("video", StringComparison.OrdinalIgnoreCase));
		if (xElement == null)
		{
			XElement? obj = doc.Root ?? throw new InvalidOperationException("settings.xml has no root");
			xElement = new XElement("video");
			obj.Add(xElement);
		}
		foreach (var (name, value) in new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
		{
			["ScreenWidth"] = item.ToString(),
			["ScreenHeight"] = item2.ToString(),
			["AspectRatio"] = item3.ToString(),
			["RefreshRate"] = "60",
			["FullscreenMode"] = "2",
			["VSync"] = "0",
			["PauseOnFocusLoss"] = "0",
			["AdapterIndex"] = "0",
			["OutputIndex"] = "0"
		})
		{
			if (SetChildAttribute(xElement, name, value))
			{
				num++;
			}
		}
		if (!string.IsNullOrWhiteSpace(gpuName) && SetChildAttribute(xElement, "VideoCardDescription", gpuName))
		{
			num++;
		}
		return num;
	}

	private static bool SetChildAttribute(XElement parent, string name, string value)
	{
		XElement xElement = parent.Elements().FirstOrDefault((XElement e) => e.Name.LocalName.Equals(name, StringComparison.OrdinalIgnoreCase));
		if (xElement == null)
		{
			parent.Add(new XElement(name, new XAttribute("value", value)));
			return true;
		}
		xElement.SetAttributeValue("value", value);
		return true;
	}

	private static (int width, int height, int aspect) GetPrimaryDisplaySize()
	{
		int num = GetSystemMetrics(0);
		int num2 = GetSystemMetrics(1);
		if (num < 800 || num2 < 600)
		{
			num = 1920;
			num2 = 1080;
		}
		double num3 = (double)num / (double)num2;
		int item = ((num3 > 2.1) ? 3 : ((!(num3 > 1.6)) ? 1 : 2));
		return (width: num, height: num2, aspect: item);
	}

	[DllImport("user32.dll")]
	private static extern int GetSystemMetrics(int nIndex);

	private static Dictionary<string, string> LoadTier(string tierId)
	{
		string path = Path.Combine(AppPaths.DataRoot, "gta-fivem-graphics-tiers.json");
		if (!File.Exists(path))
		{
			return new Dictionary<string, string>();
		}
		using JsonDocument jsonDocument = JsonDocument.Parse(File.ReadAllText(path));
		if (!jsonDocument.RootElement.TryGetProperty("tiers", out var value) || !value.TryGetProperty(tierId, out var value2))
		{
			return new Dictionary<string, string>();
		}
		Dictionary<string, string> dictionary = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
		foreach (JsonProperty item in value2.EnumerateObject())
		{
			string value3 = ((item.Value.ValueKind == JsonValueKind.String) ? (item.Value.GetString() ?? "") : item.Value.ToString());
			dictionary[item.Name] = value3;
		}
		return dictionary;
	}

	private static bool SetSettingValue(XDocument doc, string elementName, string value, bool underGraphics = false)
	{
		if (underGraphics)
		{
			XElement xElement = doc.Descendants().FirstOrDefault((XElement e) => e.Name.LocalName.Equals("graphics", StringComparison.OrdinalIgnoreCase));
			if (xElement != null)
			{
				XElement xElement2 = xElement.Elements().FirstOrDefault((XElement e) => e.Name.LocalName.Equals(elementName, StringComparison.OrdinalIgnoreCase));
				if (xElement2 != null)
				{
					xElement2.SetAttributeValue("value", value);
					return true;
				}
				xElement.Add(new XElement(elementName, new XAttribute("value", value)));
				return true;
			}
		}
		XElement xElement3 = doc.Descendants().FirstOrDefault((XElement e) => e.Name.LocalName.Equals(elementName, StringComparison.OrdinalIgnoreCase));
		if (xElement3 != null)
		{
			xElement3.SetAttributeValue("value", value);
			return true;
		}
		XElement xElement4 = doc.Descendants().FirstOrDefault((XElement e) => e.Name.LocalName.Equals("graphics", StringComparison.OrdinalIgnoreCase));
		if (xElement4 == null)
		{
			return false;
		}
		xElement4.Add(new XElement(elementName, new XAttribute("value", value)));
		return true;
	}

	private static void WriteCommandLineArgs()
	{
		string gtaFolder = GetGtaFolder();
		if (Directory.Exists(gtaFolder))
		{
			string path = Path.Combine(gtaFolder, "commandline.txt");
			string[] second = new string[3] { "-high", "-ignoreDifferentVideoCard", "-norestrictions" };
			string[] contents = (File.Exists(path) ? ((IEnumerable<string>)File.ReadAllLines(path)) : ((IEnumerable<string>)Array.Empty<string>())).Concat(second).Distinct<string>(StringComparer.OrdinalIgnoreCase).ToArray();
			File.WriteAllLines(path, contents);
		}
	}

	private static void WriteFiveMLaunchHints()
	{
		string text = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "FiveM", "FiveM.app");
		if (Directory.Exists(text))
		{
			File.WriteAllText(Path.Combine(text, "5s-tweaks-fivem-readme.txt"), "5s Tweaks applied SAFE GTA settings (video + graphics) to Documents\\Rockstar Games\\GTA V\\settings.xml\r\nIf upside-down: use FiveM display REPAIR in 5s Tweaks, or delete settings.xml and launch FiveM once.\r\nby 5s\r\n");
		}
	}
}
