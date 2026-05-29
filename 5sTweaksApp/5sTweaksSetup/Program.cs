using System.Diagnostics;
using System.IO.Compression;
using System.Reflection;
using System.Reflection;

namespace S5TweaksSetup;

internal static class Program
{
    private const string PayloadResource = "SetupPayload.full-install.zip";
    private const string InstallFolderName = "5s Tweaks";

    [STAThread]
    private static int Main()
    {
        try
        {
            string installDir = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles),
                InstallFolderName);

            if (!ExtractPayload(installDir))
            {
                MessageBox.Show(
                    "Could not read the installer package.\n\nRe-download 5sTweaks-Setup.exe from GitHub Releases.",
                    "5s Tweaks Setup",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Error);
                return 1;
            }

            string exePath = Path.Combine(installDir, "5sTweaks.exe");
            if (!File.Exists(exePath))
            {
                MessageBox.Show(
                    "Install finished but 5sTweaks.exe was not found.\n\nTry the Portable download instead.",
                    "5s Tweaks Setup",
                    MessageBoxButtons.OK,
                    MessageBoxIcon.Warning);
                return 1;
            }

            CreateShortcuts(exePath, installDir);

            DialogResult launch = MessageBox.Show(
                $"5s Tweaks is installed in:\n{installDir}\n\nA desktop shortcut was created.\n\nLaunch 5s Tweaks now?",
                "5s Tweaks Setup — Done",
                MessageBoxButtons.YesNo,
                MessageBoxIcon.Information);

            if (launch == DialogResult.Yes)
            {
                Process.Start(new ProcessStartInfo(exePath)
                {
                    WorkingDirectory = installDir,
                    UseShellExecute = true
                });
            }

            return 0;
        }
        catch (Exception ex)
        {
            MessageBox.Show(
                "Setup failed:\n\n" + ex.Message,
                "5s Tweaks Setup",
                MessageBoxButtons.OK,
                MessageBoxIcon.Error);
            return 1;
        }
    }

    private static bool ExtractPayload(string installDir)
    {
        Assembly asm = Assembly.GetExecutingAssembly();
        using Stream? zipStream = asm.GetManifestResourceStream(PayloadResource);
        if (zipStream == null)
        {
            return false;
        }

        string tempZip = Path.Combine(Path.GetTempPath(), $"5s-setup-{Guid.NewGuid():N}.zip");
        try
        {
            using (FileStream fs = File.Create(tempZip))
            {
                zipStream.CopyTo(fs);
            }

            if (Directory.Exists(installDir))
            {
                Directory.Delete(installDir, recursive: true);
            }

            Directory.CreateDirectory(installDir);
            ZipFile.ExtractToDirectory(tempZip, installDir, overwriteFiles: true);
            return true;
        }
        finally
        {
            try { File.Delete(tempZip); } catch { /* ignore */ }
        }
    }

    private static void CreateShortcuts(string exePath, string installDir)
    {
        string desktop = Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory);
        string startMenu = Environment.GetFolderPath(Environment.SpecialFolder.StartMenu);
        string programs = Path.Combine(startMenu, "Programs", InstallFolderName);
        Directory.CreateDirectory(programs);

        CreateShortcut(Path.Combine(desktop, "5s Tweaks.lnk"), exePath, installDir, "5s Tweaks");
        CreateShortcut(Path.Combine(programs, "5s Tweaks.lnk"), exePath, installDir, "5s Tweaks");
        CreateShortcut(Path.Combine(programs, "Uninstall 5s Tweaks.lnk"), exePath, installDir, "Remove 5s Tweaks folder from Program Files", uninstall: true);
    }

    private static void CreateShortcut(string shortcutPath, string targetExe, string workingDir, string description, bool uninstall = false)
    {
        if (uninstall)
        {
            string uninstallCmd = $"powershell -NoProfile -Command \"Remove-Item -LiteralPath '{workingDir.Replace("'", "''")}' -Recurse -Force -ErrorAction SilentlyContinue\"";
            CreateShellLink(shortcutPath, "powershell.exe", workingDir, description, uninstallCmd);
            return;
        }

        CreateShellLink(shortcutPath, targetExe, workingDir, description, null);
    }

    private static void CreateShellLink(string linkPath, string target, string workingDir, string description, string? arguments)
    {
        Type? shellType = Type.GetTypeFromProgID("WScript.Shell");
        if (shellType == null)
        {
            return;
        }

        object? shell = Activator.CreateInstance(shellType);
        if (shell == null)
        {
            return;
        }

        object link = shellType.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, shell, new object[] { linkPath })!;
        Type linkType = link.GetType();
        linkType.InvokeMember("TargetPath", BindingFlags.SetProperty, null, link, new object[] { target });
        linkType.InvokeMember("WorkingDirectory", BindingFlags.SetProperty, null, link, new object[] { workingDir });
        linkType.InvokeMember("Description", BindingFlags.SetProperty, null, link, new object[] { description });
        if (!string.IsNullOrEmpty(arguments))
        {
            linkType.InvokeMember("Arguments", BindingFlags.SetProperty, null, link, new object[] { arguments });
        }
        linkType.InvokeMember("Save", BindingFlags.InvokeMethod, null, link, Array.Empty<object>());
    }
}
