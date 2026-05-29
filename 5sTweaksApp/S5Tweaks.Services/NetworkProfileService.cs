using System;
using System.IO;
using System.Net.NetworkInformation;
using System.Text.Json;

namespace S5Tweaks.Services;

public sealed class NetworkProfileService
{
	public const double MinDownMbps = 87.76;

	public const double MinUpMbps = 104.18;

	public const double MinLinkMbps = 100.0;

	public NetworkProfile Scan()
	{
		NetworkProfile networkProfile = new NetworkProfile();
		try
		{
			NetworkInterface[] allNetworkInterfaces = NetworkInterface.GetAllNetworkInterfaces();
			foreach (NetworkInterface networkInterface in allNetworkInterfaces)
			{
				if (networkInterface.OperationalStatus != OperationalStatus.Up || networkInterface.Description.Contains("Bluetooth", StringComparison.OrdinalIgnoreCase))
				{
					continue;
				}
				if (networkInterface.NetworkInterfaceType == NetworkInterfaceType.Wireless80211 || networkInterface.Description.Contains("Wi-Fi", StringComparison.OrdinalIgnoreCase) || networkInterface.Description.Contains("Wireless", StringComparison.OrdinalIgnoreCase) || networkInterface.Description.Contains("WLAN", StringComparison.OrdinalIgnoreCase) || networkInterface.Name.Contains("Wi-Fi", StringComparison.OrdinalIgnoreCase))
				{
					networkProfile.HasActiveWifi = true;
					networkProfile.WifiAdapterName = networkInterface.Name;
					if (networkInterface.Speed > 0)
					{
						networkProfile.WifiLinkMbps = Math.Round((double)networkInterface.Speed / 1000000.0, 2);
					}
				}
				else if (networkInterface.NetworkInterfaceType == NetworkInterfaceType.Ethernet)
				{
					networkProfile.HasActiveEthernet = true;
					networkProfile.AdapterName = networkInterface.Name;
					if (networkInterface.Speed > 0)
					{
						networkProfile.LinkSpeedMbps = Math.Round((double)networkInterface.Speed / 1000000.0, 2);
					}
				}
			}
		}
		catch
		{
		}
		LoadCachedSpeed(networkProfile);
		networkProfile.QualifiesZeroPing = networkProfile.HasActiveEthernet && (networkProfile.LinkSpeedMbps >= 100.0 || (networkProfile.CachedDownMbps >= 87.76 && networkProfile.CachedUpMbps >= 104.18));
		networkProfile.RecommendsWifiZeroPing = networkProfile.HasActiveWifi && !networkProfile.QualifiesZeroPing;
		networkProfile.Summary = (networkProfile.QualifiesZeroPing ? $"Ethernet {networkProfile.AdapterName} · {networkProfile.LinkSpeedMbps:0.#} Mbps — ZERO-PING wired" : (networkProfile.HasActiveWifi ? $"Wi-Fi: {networkProfile.WifiAdapterName} · {networkProfile.WifiLinkMbps:0.#} Mbps — Wi-Fi ZERO-PING auto-tune in FULL OPTI" : (networkProfile.HasActiveEthernet ? $"Ethernet {networkProfile.AdapterName} · {networkProfile.LinkSpeedMbps:0.#} Mbps — Network ULTRA" : "No active network — connect Wi-Fi or Ethernet, then Scan")));
		return networkProfile;
	}

	private static void LoadCachedSpeed(NetworkProfile p)
	{
		try
		{
			string path = Path.Combine(AppPaths.ConfigRoot, "network-qualify.json");
			if (!File.Exists(path))
			{
				return;
			}
			using JsonDocument jsonDocument = JsonDocument.Parse(File.ReadAllText(path));
			JsonElement rootElement = jsonDocument.RootElement;
			if (rootElement.TryGetProperty("downMbps", out var value))
			{
				p.CachedDownMbps = value.GetDouble();
			}
			if (rootElement.TryGetProperty("upMbps", out var value2))
			{
				p.CachedUpMbps = value2.GetDouble();
			}
		}
		catch
		{
		}
	}

	public void SaveSpeedTest(double downMbps, double upMbps)
	{
		Directory.CreateDirectory(AppPaths.ConfigRoot);
		var value = new
		{
			ethernet = true,
			downMbps = downMbps,
			upMbps = upMbps,
			qualified = (downMbps >= 87.76 && upMbps >= 104.18),
			checkedAt = DateTime.UtcNow.ToString("o")
		};
		File.WriteAllText(Path.Combine(AppPaths.ConfigRoot, "network-qualify.json"), JsonSerializer.Serialize(value, new JsonSerializerOptions
		{
			WriteIndented = true
		}));
	}
}
