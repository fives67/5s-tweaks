using System;
using System.CodeDom.Compiler;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public class NvCleanstallGuideWindow : Window, IComponentConnector
{
	internal TextBlock TxtGuide;

	internal Button BtnLaunch;

	internal Button BtnNvidiaPanel;

	internal Button BtnClose;

	private bool _contentLoaded;

	public NvCleanstallGuideWindow(Window owner)
	{
		base.Owner = owner;
		InitializeComponent();
		string path = Path.Combine(AppPaths.DataRoot, "nvidia-nvcleanstall-guide.txt");
		TxtGuide.Text = (File.Exists(path) ? File.ReadAllText(path) : "Guide file missing — reinstall portable package.");
		BtnLaunch.Click += delegate
		{
			LaunchNvCleanstall();
		};
		BtnNvidiaPanel.Click += delegate
		{
			if (base.Owner is MainWindow mainWindow)
			{
				mainWindow.OpenNvidiaTutorialPublic();
			}
		};
		BtnClose.Click += delegate
		{
			Close();
		};
	}

	private static void LaunchNvCleanstall()
	{
		string? path = GpuDriverService.ResolveNvCleanstallPath();
		if (path == null)
		{
			MessageBox.Show("NVCleanstall not found in Assets\\Tools.\n\nExpected: Assets\\Tools\\NVCleanstall_1.16.0.exe", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
			return;
		}
		Process.Start(new ProcessStartInfo(path) { UseShellExecute = true });
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/nvcleanstallguidewindow.xaml", UriKind.Relative);
			Application.LoadComponent(this, resourceLocator);
		}
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	[EditorBrowsable(EditorBrowsableState.Never)]
	void IComponentConnector.Connect(int connectionId, object target)
	{
		switch (connectionId)
		{
		case 1:
			TxtGuide = (TextBlock)target;
			break;
		case 2:
			BtnLaunch = (Button)target;
			break;
		case 3:
			BtnNvidiaPanel = (Button)target;
			break;
		case 4:
			BtnClose = (Button)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
