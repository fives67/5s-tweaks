namespace S5Tweaks.Services;

public sealed class NetworkProfile
{
	public bool HasActiveEthernet { get; set; }

	public bool HasActiveWifi { get; set; }

	public string AdapterName { get; set; } = "";

	public string WifiAdapterName { get; set; } = "";

	public double LinkSpeedMbps { get; set; }

	public double WifiLinkMbps { get; set; }

	public double CachedDownMbps { get; set; }

	public double CachedUpMbps { get; set; }

	public bool QualifiesZeroPing { get; set; }

	public bool RecommendsWifiZeroPing { get; set; }

	public string Summary { get; set; } = "";
}
