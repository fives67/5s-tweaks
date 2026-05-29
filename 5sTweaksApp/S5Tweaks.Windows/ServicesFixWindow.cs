using System;
using System.CodeDom.Compiler;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public class ServicesFixWindow : Window, IComponentConnector
{
	private readonly ServicesTutorialService _guide = new ServicesTutorialService();

	private readonly TweakExecutorService _executor;

	internal TextBlock TxtSysMainQuick;

	internal Button BtnEnableSysMain;

	internal Button BtnRunUpdatedServices;

	internal Button BtnOpenNvCleanstall;

	internal Button BtnSummerCleanup;

	internal TextBlock TxtGuide;

	internal Button BtnClose;

	private bool _contentLoaded;

	public ServicesFixWindow(TweakExecutorService executor)
	{
		_executor = executor;
		InitializeComponent();
		TxtGuide.Text = _guide.BuildServicesFixGuide();
		TxtSysMainQuick.Text = _guide.BuildSysMainOnlySteps();
		BtnEnableSysMain.Click += async delegate
		{
			await RunPackAsync("5s-enable-sysmain-pack");
		};
		BtnRunUpdatedServices.Click += async delegate
		{
			await RunPackAsync("5s-services-restore-pack");
		};
		BtnSummerCleanup.Click += async delegate
		{
			await RunPackAsync("5s-summer-pc-cleanup-pack");
		};
		BtnOpenNvCleanstall.Click += delegate
		{
			OpenNvCleanstall();
		};
		BtnClose.Click += delegate
		{
			Close();
		};
	}

	private async Task RunPackAsync(string packId)
	{
		if (!AdminElevationService.IsAdministrator())
		{
			if (MessageBox.Show("This needs Administrator.\n\nRestart 5s Tweaks as Admin, or we will try UAC now.", "5s Tweaks", MessageBoxButton.YesNo, MessageBoxImage.Question) == MessageBoxResult.Yes)
			{
				if (!AdminElevationService.TryElevatedApply(AdminElevationService.SaveApplyQueue(new _003C_003Ez__ReadOnlySingleElementList<string>(packId), createRestorePoint: false), out string error))
				{
					MessageBox.Show(error ?? "Could not elevate.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
				}
				else
				{
					MessageBox.Show("UAC apply started — check live log on main window.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Asterisk);
				}
			}
			return;
		}
		BtnEnableSysMain.IsEnabled = false;
		BtnRunUpdatedServices.IsEnabled = false;
		try
		{
			await _executor.ApplyTweaksAsync(new _003C_003Ez__ReadOnlySingleElementList<string>(packId), createRestorePoint: false);
			MessageBox.Show("Done — check live log. Reboot if services were changed.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Asterisk);
		}
		finally
		{
			BtnEnableSysMain.IsEnabled = true;
			BtnRunUpdatedServices.IsEnabled = true;
		}
	}

	private static void OpenNvCleanstall()
	{
		string? text = GpuDriverService.ResolveNvCleanstallPath();
		if (text == null)
		{
			MessageBox.Show("NVCleanstall not found beside 5sTweaks.exe in Assets\\Tools.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
			return;
		}
		Process.Start(new ProcessStartInfo(text)
		{
			UseShellExecute = true
		});
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/servicesfixwindow.xaml", UriKind.Relative);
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
			TxtSysMainQuick = (TextBlock)target;
			break;
		case 2:
			BtnEnableSysMain = (Button)target;
			break;
		case 3:
			BtnRunUpdatedServices = (Button)target;
			break;
		case 4:
			BtnOpenNvCleanstall = (Button)target;
			break;
		case 5:
			BtnSummerCleanup = (Button)target;
			break;
		case 6:
			TxtGuide = (TextBlock)target;
			break;
		case 7:
			BtnClose = (Button)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
