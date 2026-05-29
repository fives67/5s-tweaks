using System;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;

namespace S5Tweaks.Services;

public static class SessionHygieneService
{
	[Flags]
	private enum RecycleFlags : uint
	{
		SHERB_NOCONFIRMATION = 1u,
		SHERB_NOPROGRESSUI = 2u,
		SHERB_NOSOUND = 4u
	}

	[DllImport("Shell32.dll", CharSet = CharSet.Unicode)]
	private static extern int SHEmptyRecycleBin(nint hwnd, string? pszRootPath, RecycleFlags dwFlags);

	public static int RunQuickCleanup()
	{
		int num = 0;
		try
		{
			num += CleanFolder(Path.GetTempPath(), 48, 500);
			num += CleanFolder(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Temp"), 48, 500);
			num += CleanFolder(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Microsoft\\Windows\\INetCache"), 72, 200);
			num += CleanFolder(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Microsoft\\Windows\\Explorer"), 48, 150);
			num += CleanLogsLite();
			AppLogger.Write($"Session hygiene (quick): {num} stale items cleared");
		}
		catch (Exception ex)
		{
			AppLogger.Write("Session hygiene partial", ex);
		}
		return num;
	}

	private static int EmptyRecycleBin()
	{
		try
		{
			return (SHEmptyRecycleBin(IntPtr.Zero, null, RecycleFlags.SHERB_NOCONFIRMATION | RecycleFlags.SHERB_NOPROGRESSUI | RecycleFlags.SHERB_NOSOUND) == 0) ? 1 : 0;
		}
		catch
		{
			return 0;
		}
	}

	private static int CleanFolder(string path, int maxAgeHours = 0, int maxDeletes = 0)
	{
		if (!Directory.Exists(path))
		{
			return 0;
		}
		int num = 0;
		DateTime? dateTime = ((maxAgeHours > 0) ? new DateTime?(DateTime.UtcNow.AddHours(-maxAgeHours)) : ((DateTime?)null));
		try
		{
			foreach (string item in Directory.EnumerateFiles(path, "*", SearchOption.TopDirectoryOnly))
			{
				if (maxDeletes > 0 && num >= maxDeletes)
				{
					break;
				}
				try
				{
					FileInfo fileInfo = new FileInfo(item);
					if (!dateTime.HasValue || fileInfo.LastWriteTimeUtc < dateTime.Value)
					{
						fileInfo.IsReadOnly = false;
						fileInfo.Delete();
						num++;
					}
				}
				catch
				{
				}
			}
			foreach (string item2 in from d in Directory.EnumerateDirectories(path)
				orderby d.Length descending
				select d)
			{
				try
				{
					if (!Directory.EnumerateFileSystemEntries(item2).Any())
					{
						Directory.Delete(item2, recursive: false);
						num++;
					}
				}
				catch
				{
				}
			}
		}
		catch
		{
		}
		return num;
	}

	private static int CleanLogsLite()
	{
		int num = 0;
		string folderPath = Environment.GetFolderPath(Environment.SpecialFolder.Windows);
		string[] array = new string[4]
		{
			Path.Combine(folderPath, "Logs", "CBS"),
			Path.Combine(folderPath, "Logs", "DISM"),
			Path.Combine(folderPath, "Prefetch"),
			Path.Combine(folderPath, "SoftwareDistribution", "Download")
		};
		foreach (string path in array)
		{
			num += CleanFolder(path, 72);
		}
		return num;
	}
}
