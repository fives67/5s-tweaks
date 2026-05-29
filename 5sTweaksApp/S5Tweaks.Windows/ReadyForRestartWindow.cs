using System;
using System.CodeDom.Compiler;
using System.ComponentModel;
using System.Diagnostics;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public class ReadyForRestartWindow : Window, IComponentConnector
{
	internal TextBlock TxtSummary;

	internal TextBlock TxtProof;

	internal TextBlock TxtHint;

	internal Button BtnYes;

	internal Button BtnNo;

	internal Button BtnRevert;

	private bool _contentLoaded;

	public bool WantsRestart { get; private set; }

	public bool WantsRevert { get; private set; }

	public ReadyForRestartWindow(int tweakCount, int processesBefore, int processesAfter, string deviceLine, bool networkOnly = false)
	{
		InitializeComponent();
		if (networkOnly)
		{
			TxtHint.Text = "Network profile is live now — no reboot required.\nRestart only if you want to clear DNS cache system-wide.";
		}
		ApplyProofResult applyProofResult = ApplyProofService.TryRead();
		string text = ApplyProofService.FormatSummary(applyProofResult, processesBefore, processesAfter);
		if (string.IsNullOrWhiteSpace(text) && processesAfter > 0)
		{
			text = ((processesBefore > 0) ? $"Processes: {processesBefore} → {processesAfter}" : $"Processes now: {processesAfter}");
		}
		string text2 = (networkOnly ? "Ping/latency tweaks are active — test in-game now." : "Cold reboot finishes services, SvcHost merge, and background trim.");
		TxtSummary.Text = string.Join("\n\n", new string[4]
		{
			networkOnly ? $"Applied {tweakCount} network pack(s)." : $"Applied {tweakCount} optimization pack(s).",
			deviceLine,
			text,
			text2
		}.Where((string s) => !string.IsNullOrWhiteSpace(s)));
		if (networkOnly)
		{
			BtnYes.Content = "Restart anyway (optional)";
		}
		if (applyProofResult != null && applyProofResult.HealthScore > 0)
		{
			TxtProof.Text = (applyProofResult.BootEnforceTask ? "Verified: boot enforce tasks registered." : "Tip: run 5s as Administrator once so boot tasks stick after reboot.");
		}
		BtnYes.Click += delegate
		{
			WantsRestart = true;
			base.DialogResult = true;
			Close();
		};
		BtnNo.Click += delegate
		{
			WantsRestart = false;
			WantsRevert = false;
			base.DialogResult = true;
			Close();
		};
		BtnRevert.Click += delegate
		{
			if (MessageBox.Show("This undoes registry and service changes from this apply session.\n\nRemoved apps are NOT reinstalled.\n\nContinue?", "5s Tweaks — Undo apply", MessageBoxButton.YesNo, MessageBoxImage.Exclamation) == MessageBoxResult.Yes)
			{
				WantsRestart = false;
				WantsRevert = true;
				base.DialogResult = false;
				Close();
			}
		};
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/readyforrestartwindow.xaml", UriKind.Relative);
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
			TxtSummary = (TextBlock)target;
			break;
		case 2:
			TxtProof = (TextBlock)target;
			break;
		case 3:
			TxtHint = (TextBlock)target;
			break;
		case 4:
			BtnYes = (Button)target;
			break;
		case 5:
			BtnNo = (Button)target;
			break;
		case 6:
			BtnRevert = (Button)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
