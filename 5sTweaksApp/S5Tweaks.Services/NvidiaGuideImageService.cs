using System;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Windows.Media.Imaging;

namespace S5Tweaks.Services;

public static class NvidiaGuideImageService
{
	private const string FileName = "nvidia-3d-settings-guide.png";

	private const string PackUri = "pack://application:,,,/Assets/nvidia-3d-settings-guide.png";

	public static string? ResolveFilePath()
	{
		string[] array = new string[3]
		{
			AppPaths.NvidiaGuideImage,
			Path.Combine(AppPaths.AssetsRoot, "nvidia-3d-settings-guide.png"),
			Path.Combine(AppContext.BaseDirectory, "Assets", "nvidia-3d-settings-guide.png")
		};
		foreach (string text in array)
		{
			if (File.Exists(text))
			{
				return text;
			}
		}
		return null;
	}

	public static BitmapImage? LoadBitmap(out string? sourceNote)
	{
		sourceNote = null;
		string text = ResolveFilePath();
		if (text != null)
		{
			try
			{
				BitmapImage bitmapImage = new BitmapImage();
				bitmapImage.BeginInit();
				bitmapImage.CacheOption = BitmapCacheOption.OnLoad;
				bitmapImage.UriSource = new Uri(text, UriKind.Absolute);
				bitmapImage.EndInit();
				bitmapImage.Freeze();
				sourceNote = text;
				return bitmapImage;
			}
			catch
			{
			}
		}
		try
		{
			BitmapImage bitmapImage2 = new BitmapImage();
			bitmapImage2.BeginInit();
			bitmapImage2.CacheOption = BitmapCacheOption.OnLoad;
			bitmapImage2.UriSource = new Uri("pack://application:,,,/Assets/nvidia-3d-settings-guide.png", UriKind.Absolute);
			bitmapImage2.EndInit();
			bitmapImage2.Freeze();
			sourceNote = "embedded";
			return bitmapImage2;
		}
		catch
		{
		}
		try
		{
			Assembly executingAssembly = Assembly.GetExecutingAssembly();
			string text2 = executingAssembly.GetManifestResourceNames().FirstOrDefault((string n) => n.EndsWith("nvidia-3d-settings-guide.png", StringComparison.OrdinalIgnoreCase));
			if (text2 == null)
			{
				return null;
			}
			using Stream stream = executingAssembly.GetManifestResourceStream(text2);
			if (stream == null)
			{
				return null;
			}
			BitmapImage bitmapImage3 = new BitmapImage();
			bitmapImage3.BeginInit();
			bitmapImage3.CacheOption = BitmapCacheOption.OnLoad;
			bitmapImage3.StreamSource = stream;
			bitmapImage3.EndInit();
			bitmapImage3.Freeze();
			sourceNote = "resource stream";
			return bitmapImage3;
		}
		catch
		{
			return null;
		}
	}
}
