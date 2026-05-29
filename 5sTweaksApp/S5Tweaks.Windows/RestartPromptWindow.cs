using System;
using System.CodeDom.Compiler;
using System.ComponentModel;
using System.Diagnostics;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Shapes;
using System.Windows.Threading;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public class RestartPromptWindow : Window, IComponentConnector
{
	private readonly DispatcherTimer _countdown = new DispatcherTimer
	{
		Interval = TimeSpan.FromSeconds(1.0)
	};

	private readonly DispatcherTimer _spin = new DispatcherTimer
	{
		Interval = TimeSpan.FromMilliseconds(40.0)
	};

	private readonly bool _autoStart;

	private readonly bool _shutdownAlreadyScheduled;

	private int _secondsLeft;

	private int _totalSeconds;

	private bool _scheduled;

	private const double RingSize = 168.0;

	private const double RingStroke = 10.0;

	internal System.Windows.Shapes.Path ArcProgress;

	internal RotateTransform RingSpin;

	internal TextBlock TxtBigCount;

	internal TextBlock TxtMessage;

	internal TextBlock TxtCountdown;

	internal Border CountdownBarFill;

	internal Button BtnLater;

	internal Button BtnRestart;

	private bool _contentLoaded;

	public bool RestartNow { get; private set; }

	public RestartPromptWindow(string? processNote = null, bool autoStartCountdown = false, bool shutdownAlreadyScheduled = false)
	{
		InitializeComponent();
		MonitorPlacementService.CenterOnCursorMonitor(this);
		_autoStart = autoStartCountdown;
		_shutdownAlreadyScheduled = shutdownAlreadyScheduled;
		_totalSeconds = 15;
		_secondsLeft = _totalSeconds;
		TxtMessage.Text = (string.IsNullOrWhiteSpace(processNote) ? "Windows finishes the heavy lifting on boot — lower processes, tighter network, faster response." : processNote);
		UpdateCountdownUi();
		BtnLater.Content = (autoStartCountdown ? "Cancel restart (shutdown /a)" : "Restart later");
		BtnLater.Click += delegate
		{
			if (_scheduled || _shutdownAlreadyScheduled)
			{
				try
				{
					Process.Start(new ProcessStartInfo
					{
						FileName = "shutdown.exe",
						Arguments = "/a",
						UseShellExecute = true
					});
				}
				catch
				{
				}
			}
			_countdown.Stop();
			_spin.Stop();
			RestartNow = false;
			Close();
		};
		BtnRestart.Click += delegate
		{
			BeginRestartCountdown();
		};
		_countdown.Tick += OnCountdownTick;
		_spin.Tick += delegate
		{
			RingSpin.Angle = (RingSpin.Angle + 2.5) % 360.0;
		};
		base.Loaded += delegate
		{
			_spin.Start();
			PulseBigCount();
			if (_autoStart)
			{
				BeginRestartCountdown();
			}
		};
		base.Closed += delegate
		{
			_countdown.Stop();
			_spin.Stop();
		};
	}

	private void PulseBigCount()
	{
		DoubleAnimation animation = new DoubleAnimation(1.0, 1.06, TimeSpan.FromMilliseconds(600.0))
		{
			AutoReverse = true,
			RepeatBehavior = RepeatBehavior.Forever
		};
		TxtBigCount.RenderTransform = new ScaleTransform(1.0, 1.0);
		TxtBigCount.RenderTransformOrigin = new Point(0.5, 0.5);
		TxtBigCount.RenderTransform.BeginAnimation(ScaleTransform.ScaleXProperty, animation);
		((ScaleTransform)TxtBigCount.RenderTransform).BeginAnimation(ScaleTransform.ScaleYProperty, animation);
	}

	private void BeginRestartCountdown()
	{
		if (!_scheduled)
		{
			_scheduled = true;
			RestartNow = true;
			BtnRestart.IsEnabled = false;
			if (!_shutdownAlreadyScheduled)
			{
				Process.Start(new ProcessStartInfo
				{
					FileName = "shutdown.exe",
					Arguments = $"/r /t {15} /c \"5s Tweaks — restarting in {15} seconds.\"",
					UseShellExecute = true
				});
			}
			_secondsLeft = _totalSeconds;
			UpdateCountdownUi();
			_countdown.Start();
		}
	}

	private void OnCountdownTick(object? sender, EventArgs e)
	{
		_secondsLeft--;
		if (_secondsLeft <= 0)
		{
			_countdown.Stop();
			Close();
		}
		else
		{
			UpdateCountdownUi();
		}
	}

	private void UpdateCountdownUi()
	{
		TxtBigCount.Text = _secondsLeft.ToString();
		double num = ((_totalSeconds > 0) ? ((double)_secondsLeft / (double)_totalSeconds) : 0.0);
		SetArcProgress(num);
		CountdownBarFill.Width = Math.Max(0.0, 300.0 * num);
		TxtCountdown.Text = (_scheduled ? $"Reboot in {_secondsLeft}s — cancel anytime: shutdown /a" : $"Press the green button — {_totalSeconds}s countdown starts");
		BtnRestart.Content = (_scheduled ? $"Restarting… {_secondsLeft}s" : $"Go — restart in {_totalSeconds}s");
	}

	private void SetArcProgress(double fractionRemaining)
	{
		fractionRemaining = Math.Clamp(fractionRemaining, 0.0, 1.0);
		double num = 79.0;
		double num2 = 84.0;
		double num3 = 360.0 * fractionRemaining;
		if (num3 < 0.5)
		{
			ArcProgress.Data = null;
			return;
		}
		Point startPoint = new Point(num2, 5.0);
		double num4 = (num3 - 90.0) * Math.PI / 180.0;
		Point point = new Point(num2 + num * Math.Cos(num4), num2 + num * Math.Sin(num4));
		bool isLargeArc = num3 > 180.0;
		PathFigure pathFigure = new PathFigure
		{
			StartPoint = startPoint,
			IsClosed = false
		};
		pathFigure.Segments.Add(new ArcSegment(point, new Size(num, num), 0.0, isLargeArc, SweepDirection.Clockwise, isStroked: true));
		ArcProgress.Data = new PathGeometry(new PathFigure[1] { pathFigure });
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/restartpromptwindow.xaml", UriKind.Relative);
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
			ArcProgress = (Path)target;
			break;
		case 2:
			RingSpin = (RotateTransform)target;
			break;
		case 3:
			TxtBigCount = (TextBlock)target;
			break;
		case 4:
			TxtMessage = (TextBlock)target;
			break;
		case 5:
			TxtCountdown = (TextBlock)target;
			break;
		case 6:
			CountdownBarFill = (Border)target;
			break;
		case 7:
			BtnLater = (Button)target;
			break;
		case 8:
			BtnRestart = (Button)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
