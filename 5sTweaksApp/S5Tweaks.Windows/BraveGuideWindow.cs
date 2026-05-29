using System;
using System.CodeDom.Compiler;
using System.ComponentModel;
using System.Diagnostics;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;

namespace S5Tweaks.Windows;

using S5Tweaks.Services;

public class BraveGuideWindow : Window, IComponentConnector
{
	internal TextBlock TxtSteps;

	internal Button BtnDownload;

	internal Button BtnApplyBrave;

	internal Button BtnClose;

	private bool _contentLoaded;

	public bool ApplyBraveTweaksRequested { get; private set; }

	public BraveGuideWindow()
	{
		InitializeComponent();
		TxtSteps.Text = BuildSteps();
		BtnDownload.Click += delegate
		{
			Process.Start(new ProcessStartInfo("https://brave.com/download/")
			{
				UseShellExecute = true
			});
		};
		BtnApplyBrave.Click += delegate
		{
			ApplyBraveTweaksRequested = true;
			base.DialogResult = true;
			Close();
		};
		BtnClose.Click += delegate
		{
			Close();
		};
	}

	private static string BuildSteps()
	{
		return "STEP 1 — Download Brave\r\n• Click「Open brave.com/download」below (or search \"Brave browser download\").\r\n• Run the installer → Finish.\r\n\r\nSTEP 2 — Import your stuff (bookmarks, passwords)\r\n• Open Brave.\r\n• Menu (≡) → Bookmarks and settings → Import bookmarks and settings.\r\n• Choose Microsoft Edge or Chrome → Import.\r\n• Wait until finished.\r\n\r\nSTEP 3 — Make Brave your default browser (important)\r\n• Windows will open「Default apps」when you click Apply in 5s Tweaks.\r\n• Find「Brave」→ click it.\r\n• Set: Web link (.htm, .html), HTTP, HTTPS — all to Brave.\r\n• Or: Settings → Apps → Default apps → Brave → Set default.\r\n\r\nSTEP 4 — Stop Edge from eating RAM in the background\r\n• 5s Tweaks will disable Edge startup boost (Apply Brave tweaks).\r\n• In Edge: Settings → System → turn OFF \"Startup boost\" and \"Continue running background extensions\".\r\n• Close all Edge windows after Brave is default.\r\n\r\nSTEP 5 — Optional: fewer Edge processes\r\n• Do NOT delete Edge (Windows Update needs it).\r\n• Unpin Edge from taskbar. Use Brave daily.\r\n• Task Manager: if you see many \"Microsoft Edge\" entries, end task once after switching.\r\n\r\nSTEP 6 — Back in 5s Tweaks\r\n• Click「Apply Brave tweaks」then「Lowest processes」+ reboot.\r\n• Process count often drops 30–80 after Brave + reboot (depends how many Edge tabs you had).\r\n\r\nWhy Brave?\r\n• Built-in ad block = less CPU while browsing.\r\n• Fewer background services than Edge + Bing widgets.\r\n• Still Chromium — sites work like Chrome/Edge.";
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/braveguidewindow.xaml", UriKind.Relative);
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
			TxtSteps = (TextBlock)target;
			break;
		case 2:
			BtnDownload = (Button)target;
			break;
		case 3:
			BtnApplyBrave = (Button)target;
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
