using System;
using System.CodeDom.Compiler;
using System.ComponentModel;
using System.Diagnostics;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Media.Animation;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public class TweakedSuccessOverlay : Window, IComponentConnector
{
	internal Border RootBorder;

	internal Border Card;

	internal ScaleTransform CardScale;

	internal TextBlock TxtTitle;

	internal TextBlock TxtSub;

	internal TextBlock TxtProc;

	private bool _contentLoaded;

	public TweakedSuccessOverlay(Window owner, int tweakCount, int processesBefore, int processesAfter, bool needsReboot, ApplyProofResult? proof = null, string? titleOverride = null)
	{
		base.Owner = owner;
		InitializeComponent();
		if (!string.IsNullOrWhiteSpace(titleOverride))
		{
			TxtTitle.Text = titleOverride;
		}
		double width = ((owner.ActualWidth > 100.0) ? owner.ActualWidth : owner.Width);
		double height = ((owner.ActualHeight > 100.0) ? owner.ActualHeight : owner.Height);
		base.Width = width;
		base.Height = height;
		base.Left = owner.Left;
		base.Top = owner.Top;
		TxtSub.Text = ((titleOverride != null) ? $"Applied {tweakCount} network optimization(s). No PC restart required — test ping in-game." : (needsReboot ? $"Applied {tweakCount} optimization(s). Cold reboot for the biggest process drop — tweaks are saved." : $"Applied {tweakCount} optimization(s). Verified and locked in."));
		string text = ApplyProofService.FormatSummary(proof, processesBefore, processesAfter);
		if (!string.IsNullOrWhiteSpace(text))
		{
			TxtProc.Text = text;
		}
		else if (processesAfter > 0)
		{
			TxtProc.Text = ((processesBefore > 0) ? $"Processes: {processesBefore} → {processesAfter}" : $"Processes now: {processesAfter}");
		}
	}

	public async Task PlayAndCloseAsync()
	{
		Show();
		DoubleAnimation animation = new DoubleAnimation(0.6, 1.05, TimeSpan.FromMilliseconds(420.0))
		{
			EasingFunction = new BackEase
			{
				EasingMode = EasingMode.EaseOut,
				Amplitude = 0.35
			}
		};
		DoubleAnimation settle = new DoubleAnimation(1.05, 1.0, TimeSpan.FromMilliseconds(180.0));
		CardScale.BeginAnimation(ScaleTransform.ScaleXProperty, animation);
		CardScale.BeginAnimation(ScaleTransform.ScaleYProperty, animation);
		await Task.Delay(420);
		CardScale.BeginAnimation(ScaleTransform.ScaleXProperty, settle);
		CardScale.BeginAnimation(ScaleTransform.ScaleYProperty, settle);
		await Task.Delay(2200);
		DoubleAnimation animation2 = new DoubleAnimation(1.0, 0.0, TimeSpan.FromMilliseconds(350.0));
		RootBorder.BeginAnimation(UIElement.OpacityProperty, animation2);
		await Task.Delay(380);
		Close();
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/tweakedsuccessoverlay.xaml", UriKind.Relative);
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
			RootBorder = (Border)target;
			break;
		case 2:
			Card = (Border)target;
			break;
		case 3:
			CardScale = (ScaleTransform)target;
			break;
		case 4:
			TxtTitle = (TextBlock)target;
			break;
		case 5:
			TxtSub = (TextBlock)target;
			break;
		case 6:
			TxtProc = (TextBlock)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
