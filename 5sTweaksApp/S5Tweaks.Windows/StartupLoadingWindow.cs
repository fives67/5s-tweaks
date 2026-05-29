using System;
using System.CodeDom.Compiler;
using System.ComponentModel;
using System.Diagnostics;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Threading;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public class StartupLoadingWindow : Window, IComponentConnector
{
	private readonly DispatcherTimer _shimmer = new DispatcherTimer
	{
		Interval = TimeSpan.FromMilliseconds(40.0)
	};

	private double _trackWidth = 440.0;

	private double _targetPercent;

	private double _displayPercent;

	internal TextBlock TxtSplashVer;

	internal TextBlock TxtSplashStatus;

	internal Border SplashProgressFill;

	internal Border SplashProgressShimmer;

	internal TranslateTransform ShimmerTranslate;

	internal TextBlock TxtSplashPhase;

	internal TextBlock TxtSplashPct;

	private bool _contentLoaded;

	public StartupLoadingWindow()
	{
		InitializeComponent();
		Topmost = true;
		ShowInTaskbar = true;
		Background = new SolidColorBrush(Color.FromRgb(0x06, 0x0A, 0x08));
		TxtSplashVer.Text = AppPaths.GetVersionDisplay();
		base.Loaded += delegate
		{
			_trackWidth = Math.Max(120.0, base.ActualWidth - 80.0);
			UpdateProgressVisual();
		};
		base.Closed += delegate
		{
			_shimmer.Stop();
		};
		_shimmer.Tick += delegate
		{
			if (_displayPercent < _targetPercent)
			{
				_displayPercent = Math.Min(_targetPercent, _displayPercent + 2.5);
				UpdateProgressVisual();
			}
			if (SplashProgressShimmer != null && _trackWidth > 80.0)
			{
				double num = Math.Max(0.0, _trackWidth - 48.0);
				double num2 = ShimmerTranslate.X + 6.0;
				if (num2 > num)
				{
					num2 = 0.0;
				}
				ShimmerTranslate.X = num2;
			}
		};
		_shimmer.Start();
	}

	public void SetProgress(double percent, string status, string? phaseLabel = null)
	{
		_targetPercent = Math.Clamp(percent, 0.0, 100.0);
		if (_trackWidth < 80.0 && base.ActualWidth > 0.0)
		{
			_trackWidth = base.ActualWidth - 80.0;
		}
		TxtSplashPct.Text = $"{_targetPercent:0}%";
		TxtSplashStatus.Text = status;
		if (!string.IsNullOrWhiteSpace(phaseLabel))
		{
			TxtSplashPhase.Text = phaseLabel;
		}
		if (!(_displayPercent < _targetPercent - 8.0))
		{
			_displayPercent = _targetPercent;
			UpdateProgressVisual();
		}
	}

	private void UpdateProgressVisual()
	{
		double width = Math.Max(4.0, _trackWidth * (_displayPercent / 100.0));
		SplashProgressFill.Width = width;
		TxtSplashPct.Text = $"{_displayPercent:0}%";
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/startuploadingwindow.xaml", UriKind.Relative);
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
			TxtSplashVer = (TextBlock)target;
			break;
		case 2:
			TxtSplashStatus = (TextBlock)target;
			break;
		case 3:
			SplashProgressFill = (Border)target;
			break;
		case 4:
			SplashProgressShimmer = (Border)target;
			break;
		case 5:
			ShimmerTranslate = (TranslateTransform)target;
			break;
		case 6:
			TxtSplashPhase = (TextBlock)target;
			break;
		case 7:
			TxtSplashPct = (TextBlock)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
