using System;
using System.IO;
using System.IO.Compression;
using System.Reflection;

namespace S5Tweaks.Services;

public static class PortablePayloadExtractor
{
	private const string ResourceName = "S5Tweaks.PortablePayload.portable-payload.zip";

	public static bool HasEmbeddedPayload()
	{
		return Assembly.GetExecutingAssembly().GetManifestResourceStream(ResourceName) != null;
	}

	public static bool TryExtractTo(string appRoot)
	{
		if (Directory.Exists(Path.Combine(appRoot, "Data")) && Directory.Exists(Path.Combine(appRoot, "Modules")))
		{
			return true;
		}
		try
		{
			using Stream stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("S5Tweaks.PortablePayload.portable-payload.zip");
			if (stream == null)
			{
				return false;
			}
			string text = Path.Combine(Path.GetTempPath(), $"5sTweaks-payload-{Guid.NewGuid():N}.zip");
			try
			{
				using (FileStream destination = File.Create(text))
				{
					stream.CopyTo(destination);
				}
				ZipFile.ExtractToDirectory(text, appRoot, overwriteFiles: true);
				AppLogger.Write("Portable payload extracted to " + appRoot);
				int num;
				if (Directory.Exists(Path.Combine(appRoot, "Data")))
				{
					num = (Directory.Exists(Path.Combine(appRoot, "Modules")) ? 1 : 0);
					if (num != 0)
					{
						goto IL_00ef;
					}
				}
				else
				{
					num = 0;
				}
				AppLogger.Write("Portable extract incomplete — missing Data or Modules");
				goto IL_00ef;
				IL_00ef:
				return (byte)num != 0;
			}
			finally
			{
				try
				{
					File.Delete(text);
				}
				catch
				{
				}
			}
		}
		catch (Exception ex)
		{
			AppLogger.Write("Portable payload extract failed", ex);
			return false;
		}
	}
}
