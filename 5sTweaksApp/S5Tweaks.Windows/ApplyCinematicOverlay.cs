using System;
using System.CodeDom.Compiler;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Shapes;
using System.Windows.Threading;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public class ApplyCinematicOverlay : Window, IComponentConnector
{
	private readonly DispatcherTimer _tick = new DispatcherTimer
	{
		Interval = TimeSpan.FromMilliseconds(33.0)
	};

	private readonly List<(Ellipse dot, double angle, double speed, double radius)> _particles = new List<(Ellipse, double, double, double)>();

	private double _spin;

	private double _trackWidth = 400.0;

	private Window? _owner;

	internal Grid RootGrid;

	internal Canvas ParticleCanvas;

	internal Ellipse RingOuter;

	internal Ellipse RingMid;

	internal Ellipse RingInner;

	internal RotateTransform RingSpin;

	internal TextBlock TxtPhase;

	internal TextBlock TxtTitle;

	internal TextBlock TxtTweak;

	internal TextBlock TxtPct;

	internal Border BarFill;

	internal TextBlock TxtSub;

	private bool _contentLoaded;

	public ApplyCinematicOverlay(Window owner)
	{
		_owner = owner;
		InitializeComponent();
		base.Loaded += OnLoaded;
		base.Closed += delegate
		{
			_tick.Stop();
		};
		_tick.Tick += OnTick;
		TxtTitle.Text = ApplyStatusFormatter.Title;
	}

	private void OnLoaded(object sender, RoutedEventArgs e)
	{
		if (_owner != null)
		{
			base.Width = ((_owner.ActualWidth > 100.0) ? _owner.ActualWidth : _owner.Width);
			base.Height = ((_owner.ActualHeight > 100.0) ? _owner.ActualHeight : _owner.Height);
			base.Left = _owner.Left;
			base.Top = _owner.Top;
		}
		_trackWidth = Math.Max(200.0, base.Width - 200.0);
		SeedParticles();
		_tick.Start();
	}

	private void SeedParticles()
	{
		Random random = new Random(42);
		for (int i = 0; i < 32; i++)
		{
			Ellipse ellipse = new Ellipse
			{
				Width = random.Next(2, 5),
				Height = random.Next(2, 5),
				Fill = new SolidColorBrush((i % 2 == 0) ? Color.FromArgb(160, 74, 222, 128) : Color.FromArgb(120, 34, 197, 94))
			};
			ParticleCanvas.Children.Add(ellipse);
			_particles.Add((ellipse, random.NextDouble() * Math.PI * 2.0, 0.008 + random.NextDouble() * 0.02, 80.0 + random.NextDouble() * 200.0));
		}
	}

	private void OnTick(object? sender, EventArgs e)
	{
		_spin += 2.4;
		RingSpin.Angle = _spin;
		RingOuter.Opacity = 0.35 + 0.2 * (1.0 + Math.Sin(_spin * 0.04)) / 2.0;
		RingMid.Opacity = 0.5 + 0.25 * (1.0 + Math.Sin(_spin * 0.05 + 1.0)) / 2.0;
		double num = base.Width / 2.0;
		double num2 = base.Height / 2.0;
		foreach (var particle in _particles)
		{
			Ellipse item = particle.dot;
			double item2 = particle.angle;
			double item3 = particle.speed;
			double item4 = particle.radius;
			double num3 = item2 + _spin * item3;
			Canvas.SetLeft(item, num + Math.Cos(num3) * item4 - item.Width / 2.0);
			Canvas.SetTop(item, num2 + Math.Sin(num3) * item4 * 0.55 - item.Height / 2.0);
		}
	}

	public void UpdateProgress(double fraction, string tweakIdOrLabel)
	{
		double num = Math.Clamp(fraction, 0.0, 1.0);
		int value = (int)(num * 100.0);
		TxtPct.Text = $"{value}%";
		TxtPhase.Text = ApplyStatusFormatter.PhaseLabel(num);
		TxtTweak.Text = ApplyStatusFormatter.StatusForTweak(tweakIdOrLabel);
		BarFill.Width = Math.Max(8.0, _trackWidth * num);
	}

	public async Task FinishAsync()
	{
		TxtTitle.Text = "Almost done";
		TxtTweak.Text = ApplyStatusFormatter.Complete;
		TxtPhase.Text = "Complete";
		TxtSub.Text = "Verifying your PC…";
		await Task.Delay(500);
		DoubleAnimation animation = new DoubleAnimation(1.0, 0.0, TimeSpan.FromMilliseconds(380.0));
		BeginAnimation(UIElement.OpacityProperty, animation);
		await Task.Delay(400);
		Close();
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/applycinematicoverlay.xaml", UriKind.Relative);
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
			RootGrid = (Grid)target;
			break;
		case 2:
			ParticleCanvas = (Canvas)target;
			break;
		case 3:
			RingOuter = (Ellipse)target;
			break;
		case 4:
			RingMid = (Ellipse)target;
			break;
		case 5:
			RingInner = (Ellipse)target;
			break;
		case 6:
			RingSpin = (RotateTransform)target;
			break;
		case 7:
			TxtPhase = (TextBlock)target;
			break;
		case 8:
			TxtTitle = (TextBlock)target;
			break;
		case 9:
			TxtTweak = (TextBlock)target;
			break;
		case 10:
			TxtPct = (TextBlock)target;
			break;
		case 11:
			BarFill = (Border)target;
			break;
		case 12:
			TxtSub = (TextBlock)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
