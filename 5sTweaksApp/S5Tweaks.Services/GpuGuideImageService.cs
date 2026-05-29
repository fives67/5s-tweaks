using System;
using System.IO;
using System.Linq;
using System.Reflection;

namespace S5Tweaks.Services;

public static class GpuGuideImageService
{
    private static string CacheDir => Path.Combine(
        Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
        "5sTweaks", "GpuGuides");

    public static string? Resolve(string fileName)
    {
        foreach (var root in new[]
        {
            Path.Combine(AppPaths.AppRoot, "Assets", "GpuGuides"),
            Path.Combine(AppPaths.AppRoot, "Assets"),
            Path.Combine(AppPaths.AssetsRoot, "GpuGuides"),
            CacheDir
        })
        {
            var p = Path.Combine(root, fileName);
            if (File.Exists(p))
            {
                return p;
            }
        }

        return ExtractEmbeddedToCache(fileName);
    }

    private static string? ExtractEmbeddedToCache(string fileName)
    {
        var asm = Assembly.GetExecutingAssembly();
        string[] names = asm.GetManifestResourceNames();
        string? match = names.FirstOrDefault(n =>
            n.EndsWith(fileName, StringComparison.OrdinalIgnoreCase) ||
            n.EndsWith(fileName.Replace('-', '_'), StringComparison.OrdinalIgnoreCase));
        if (match == null)
        {
            string keyed = "Assets/GpuGuides/" + fileName;
            match = names.FirstOrDefault(n => n.Equals(keyed, StringComparison.OrdinalIgnoreCase));
        }

        if (match == null)
        {
            return null;
        }

        try
        {
            Directory.CreateDirectory(CacheDir);
            string dest = Path.Combine(CacheDir, fileName);
            using Stream? src = asm.GetManifestResourceStream(match);
            if (src == null)
            {
                return null;
            }

            using FileStream dst = File.Create(dest);
            src.CopyTo(dst);
            return dest;
        }
        catch (Exception ex)
        {
            AppLogger.Write("GPU guide image extract failed: " + fileName, ex);
            return null;
        }
    }

    public static bool HasAllImages(string vendor)
    {
        var files = vendor.Equals("Intel", StringComparison.OrdinalIgnoreCase) ? IntelImages : AmdImages;
        return files.All(f => Resolve(f) != null);
    }

    public static string[] IntelImages => ["intel-01-hd-control-panel.png", "intel-02-command-center.png"];
    public static string[] AmdImages => ["amd-01-advanced.png", "amd-02-radeon-features.png", "amd-03-display-options.png"];
}
