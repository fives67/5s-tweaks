using System;
using System.IO;
using System.Text.Json;

namespace S5Tweaks.Services;

public static class AppPaths
{
	public static string AppRoot { get; private set; } = "";

	public static string DataRoot { get; private set; } = "";

	public static string ModulesRoot { get; private set; } = "";

	public static string BackupsRoot { get; private set; } = "";

	public static string ConfigRoot { get; private set; } = "";

	public static string NativeEngineExe
	{
		get
		{
			if (!File.Exists(Path.Combine(AppRoot, "Tools", "5s-engine.exe")))
			{
				return Path.Combine(AppRoot, "5s-engine.exe");
			}
			return Path.Combine(AppRoot, "Tools", "5s-engine.exe");
		}
	}

	public static string VersionFile => Path.Combine(AppRoot, "version.json");

	public static string CatalogFile => Path.Combine(DataRoot, "tweaks-catalog.json");

	public static string CatalogExtraFile => Path.Combine(DataRoot, "tweaks-catalog-extra.json");

	public static string CatalogV12File => Path.Combine(DataRoot, "tweaks-catalog-v12.json");

	public static string CatalogV13File => Path.Combine(DataRoot, "tweaks-catalog-v13.json");

	public static string CatalogV14File => Path.Combine(DataRoot, "tweaks-catalog-v14.json");

	public static string CatalogV15File => Path.Combine(DataRoot, "tweaks-catalog-v15.json");

	public static string CatalogV16File => Path.Combine(DataRoot, "tweaks-catalog-v16.json");

	public static string CatalogV17File => Path.Combine(DataRoot, "tweaks-catalog-v17.json");

	public static string CatalogV18File => Path.Combine(DataRoot, "tweaks-catalog-v18.json");

	public static string CatalogV19File => Path.Combine(DataRoot, "tweaks-catalog-v19.json");

	public static string CatalogV20File => Path.Combine(DataRoot, "tweaks-catalog-v20.json");

	public static string CatalogV21File => Path.Combine(DataRoot, "tweaks-catalog-v21.json");

	public static string CatalogV22File => Path.Combine(DataRoot, "tweaks-catalog-v22.json");

	public static string CatalogV23File => Path.Combine(DataRoot, "tweaks-catalog-v23.json");

	public static string CatalogV24File => Path.Combine(DataRoot, "tweaks-catalog-v24.json");

	public static string CatalogV25File => Path.Combine(DataRoot, "tweaks-catalog-v25.json");

	public static string CatalogV26File => Path.Combine(DataRoot, "tweaks-catalog-v26.json");

	public static string CatalogV27File => Path.Combine(DataRoot, "tweaks-catalog-v27.json");

	public static string CatalogV28File => Path.Combine(DataRoot, "tweaks-catalog-v28.json");

	public static string CatalogV29File => Path.Combine(DataRoot, "tweaks-catalog-v29.json");

	public static string CatalogV30File => Path.Combine(DataRoot, "tweaks-catalog-v30.json");

	public static string CatalogV31File => Path.Combine(DataRoot, "tweaks-catalog-v31.json");

	public static string CatalogV32File => Path.Combine(DataRoot, "tweaks-catalog-v32.json");

	public static string CatalogV33File => Path.Combine(DataRoot, "tweaks-catalog-v33.json");

	public static string CatalogV34File => Path.Combine(DataRoot, "tweaks-catalog-v34.json");

	public static string CatalogV35File => Path.Combine(DataRoot, "tweaks-catalog-v35.json");

	public static string CatalogV36File => Path.Combine(DataRoot, "tweaks-catalog-v36.json");

	public static string CatalogV37File => Path.Combine(DataRoot, "tweaks-catalog-v37.json");

	public static string CatalogV38File => Path.Combine(DataRoot, "tweaks-catalog-v38.json");

	public static string CatalogV39File => Path.Combine(DataRoot, "tweaks-catalog-v39.json");

	public static string CatalogV40File => Path.Combine(DataRoot, "tweaks-catalog-v40.json");

	public static string CatalogV41File => Path.Combine(DataRoot, "tweaks-catalog-v41.json");

	public static string CatalogV42File => Path.Combine(DataRoot, "tweaks-catalog-v42.json");

	public static string CatalogV43File => Path.Combine(DataRoot, "tweaks-catalog-v43.json");

	public static string CatalogV44File => Path.Combine(DataRoot, "tweaks-catalog-v44.json");

	public static string CatalogV45File => Path.Combine(DataRoot, "tweaks-catalog-v45.json");

	public static string CatalogV46File => Path.Combine(DataRoot, "tweaks-catalog-v46.json");

	public static string CatalogV47File => Path.Combine(DataRoot, "tweaks-catalog-v47.json");

	public static string CatalogV48File => Path.Combine(DataRoot, "tweaks-catalog-v48.json");

	public static string CatalogV49File => Path.Combine(DataRoot, "tweaks-catalog-v49.json");

	public static string CatalogV50File => Path.Combine(DataRoot, "tweaks-catalog-v50.json");

	public static string CatalogV51File => Path.Combine(DataRoot, "tweaks-catalog-v51.json");

	public static string CatalogV52File => Path.Combine(DataRoot, "tweaks-catalog-v52.json");

	public static string CatalogV53File => Path.Combine(DataRoot, "tweaks-catalog-v53.json");

	public static string CatalogV54File => Path.Combine(DataRoot, "tweaks-catalog-v54.json");

	public static string CatalogV55File => Path.Combine(DataRoot, "tweaks-catalog-v55.json");

	public static string CatalogV56File => Path.Combine(DataRoot, "tweaks-catalog-v56.json");

	public static string CatalogV57File => Path.Combine(DataRoot, "tweaks-catalog-v57.json");

	public static string CatalogV58File => Path.Combine(DataRoot, "tweaks-catalog-v58.json");

	public static string CatalogV59File => Path.Combine(DataRoot, "tweaks-catalog-v59.json");

	public static string CatalogV60File => Path.Combine(DataRoot, "tweaks-catalog-v60.json");

	public static string CatalogV61File => Path.Combine(DataRoot, "tweaks-catalog-v61.json");

	public static string CatalogV62File => Path.Combine(DataRoot, "tweaks-catalog-v62.json");

	public static string CatalogV63File => Path.Combine(DataRoot, "tweaks-catalog-v63.json");

	public static string CatalogV64File => Path.Combine(DataRoot, "tweaks-catalog-v64.json");

	public static string CatalogV65File => Path.Combine(DataRoot, "tweaks-catalog-v65.json");

	public static string CatalogV66File => Path.Combine(DataRoot, "tweaks-catalog-v66.json");

	public static string CatalogV67File => Path.Combine(DataRoot, "tweaks-catalog-v67.json");

	public static string CatalogV68File => Path.Combine(DataRoot, "tweaks-catalog-v68.json");

	public static string CatalogV69File => Path.Combine(DataRoot, "tweaks-catalog-v69.json");

	public static string CatalogV70File => Path.Combine(DataRoot, "tweaks-catalog-v70.json");

	public static string CatalogV71File => Path.Combine(DataRoot, "tweaks-catalog-v71.json");

	public static string PendingApplyFile => Path.Combine(ConfigRoot, "pending-apply.json");

	public static string AssetsRoot => Path.Combine(AppRoot, "Assets");

	public static string AssetsScriptsRoot => Path.Combine(AssetsRoot, "Scripts");

	public static string AssetsToolsRoot => Path.Combine(AssetsRoot, "Tools");

	public static string UpdatedServicesBat => Path.Combine(AssetsScriptsRoot, "Updated_Services.bat");

	public static string NvCleanstallExe => Path.Combine(AssetsToolsRoot, "NVCleanstall_1.16.0.exe");

	public static string NvidiaGuideImage => Path.Combine(AppRoot, "Assets", "nvidia-3d-settings-guide.png");

	public static string AppsKeepListFile => Path.Combine(DataRoot, "apps-keep-list.json");

	public static void Initialize()
	{
		string text = AppContext.BaseDirectory.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
		if (string.IsNullOrEmpty(text))
		{
			text = Environment.CurrentDirectory;
		}
		AppRoot = ResolveAppRoot(text);
		DataRoot = Path.Combine(AppRoot, "Data");
		ModulesRoot = Path.Combine(AppRoot, "Modules");
		BackupsRoot = Path.Combine(AppRoot, "Backups");
		ConfigRoot = Path.Combine(AppRoot, "Config");
		Directory.CreateDirectory(BackupsRoot);
		Directory.CreateDirectory(ConfigRoot);
		EnsurePayload(AppRoot);
		if (!Directory.Exists(DataRoot) || !Directory.Exists(ModulesRoot))
		{
			throw new DirectoryNotFoundException($"5s Tweaks files missing.\n\nExpected Data and Modules folders.\n\nTried: {AppRoot}\n\nRe-download the full ZIP or portable EXE from dist.");
		}
		AppLogger.Write("App root: " + AppRoot);
	}

	private static string ResolveAppRoot(string exeDir)
	{
		if (HasPayload(exeDir))
		{
			return exeDir;
		}
		if (PortablePayloadExtractor.HasEmbeddedPayload())
		{
			string portableRuntime = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "5sTweaks", "runtime");
			Directory.CreateDirectory(portableRuntime);
			if (TryEnsurePayload(portableRuntime))
			{
				AppLogger.Write("Using portable runtime folder: " + portableRuntime);
				return portableRuntime;
			}
		}
		if (TryEnsurePayload(exeDir))
		{
			return exeDir;
		}
		if (IsWritable(exeDir) && TryEnsurePayload(exeDir))
		{
			return exeDir;
		}
		string text = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "5sTweaks", "runtime");
		Directory.CreateDirectory(text);
		if (TryEnsurePayload(text))
		{
			AppLogger.Write("Using local runtime folder: " + text);
			return text;
		}
		return exeDir;
	}

	private static bool HasPayload(string root)
	{
		if (!Directory.Exists(Path.Combine(root, "Data")) || !Directory.Exists(Path.Combine(root, "Modules")))
		{
			return false;
		}
		string gpuGuides = Path.Combine(root, "Assets", "GpuGuides");
		if (!Directory.Exists(gpuGuides))
		{
			return false;
		}
		return File.Exists(Path.Combine(gpuGuides, "intel-01-hd-control-panel.png"));
	}

	private static void EnsurePayload(string root)
	{
		if (!HasPayload(root))
		{
			TryEnsurePayload(root);
		}
	}

	private static bool TryEnsurePayload(string root)
	{
		if (HasPayload(root))
		{
			return true;
		}
		return PortablePayloadExtractor.TryExtractTo(root);
	}

	private static bool IsWritable(string dir)
	{
		try
		{
			Directory.CreateDirectory(dir);
			string path = Path.Combine(dir, $".5s-write-{Guid.NewGuid():N}");
			File.WriteAllText(path, "1");
			File.Delete(path);
			return true;
		}
		catch
		{
			return false;
		}
	}

	public static bool ValidateRuntime()
	{
		if (!OperatingSystem.IsWindows())
		{
			return false;
		}
		return Environment.Is64BitProcess;
	}

	public static string GetVersionDisplay()
	{
		try
		{
			if (!File.Exists(VersionFile))
			{
				return "v8.1";
			}
			using JsonDocument jsonDocument = JsonDocument.Parse(File.ReadAllText(VersionFile));
			if (jsonDocument.RootElement.TryGetProperty("semver", out var value))
			{
				int @int = value.GetProperty("major").GetInt32();
				int int2 = value.GetProperty("minor").GetInt32();
				return $"v{@int}.{int2}";
			}
			if (jsonDocument.RootElement.TryGetProperty("version", out var value2))
			{
				string text = value2.GetString() ?? "8.1.0";
				string[] array = text.Split('.');
				return (array.Length >= 2) ? ("v" + array[0] + "." + array[1]) : ("v" + text);
			}
		}
		catch
		{
		}
		return "v8.1";
	}
}
