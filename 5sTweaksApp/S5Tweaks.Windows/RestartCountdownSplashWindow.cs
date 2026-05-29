using System;
using System.Diagnostics;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Media.Effects;
using System.Windows.Shapes;
using System.Windows.Threading;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public sealed class RestartCountdownSplashWindow : Window
{
    private readonly TextBlock _bigCount;
    private readonly TextBlock _status;
    private readonly TextBlock _hint;
    private readonly Border _fill;
    private readonly Border _glow;
    private readonly Ellipse _thumb;
    private readonly Grid _trackHost;
    private readonly DispatcherTimer _tick;
    private readonly bool _shutdownScheduled;
    private int _secondsLeft = 15;
    private const int TotalSeconds = 15;
    private double _trackWidth = 400;
    private double _shimmer;

    public RestartCountdownSplashWindow(bool shutdownAlreadyScheduled)
    {
        _shutdownScheduled = shutdownAlreadyScheduled;
        Title = "5s Tweaks — Restart";
        Width = 520;
        Height = 360;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        WindowStyle = WindowStyle.None;
        ResizeMode = ResizeMode.NoResize;
        Topmost = true;
        ShowInTaskbar = true;
        Background = new SolidColorBrush(Color.FromRgb(0x04, 0x08, 0x06));

        var root = new Grid { Margin = new Thickness(36) };
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        root.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });

        var title = new TextBlock
        {
            Text = "Restarting your PC",
            FontSize = 26,
            FontWeight = FontWeights.Bold,
            Foreground = new SolidColorBrush(Color.FromRgb(0x4A, 0xDE, 0x80))
        };
        Grid.SetRow(title, 0);
        root.Children.Add(title);

        _bigCount = new TextBlock
        {
            Text = "15",
            FontSize = 72,
            FontWeight = FontWeights.Bold,
            Foreground = new SolidColorBrush(Color.FromRgb(0xEE, 0xF8, 0xF0)),
            HorizontalAlignment = HorizontalAlignment.Center,
            Margin = new Thickness(0, 12, 0, 0),
            Effect = new DropShadowEffect
            {
                Color = Color.FromRgb(0x4A, 0xDE, 0x80),
                BlurRadius = 28,
                ShadowDepth = 0,
                Opacity = 0.7
            }
        };
        Grid.SetRow(_bigCount, 1);
        root.Children.Add(_bigCount);

        _status = new TextBlock
        {
            Text = "Finishing tweaks — Windows applies everything on boot",
            TextWrapping = TextWrapping.Wrap,
            FontSize = 14,
            Foreground = new SolidColorBrush(Color.FromRgb(0xB8, 0xCC, 0xC0)),
            Margin = new Thickness(0, 8, 0, 0)
        };
        Grid.SetRow(_status, 2);
        root.Children.Add(_status);

        _trackHost = new Grid { Height = 20, Margin = new Thickness(0, 16, 0, 8) };
        var trackBg = new Border
        {
            Height = 10,
            VerticalAlignment = VerticalAlignment.Center,
            CornerRadius = new CornerRadius(8),
            Background = new SolidColorBrush(Color.FromRgb(0x12, 0x1A, 0x16)),
            BorderBrush = new SolidColorBrush(Color.FromRgb(0x2A, 0x3D, 0x34)),
            BorderThickness = new Thickness(1)
        };
        _glow = new Border
        {
            Height = 16,
            VerticalAlignment = VerticalAlignment.Center,
            HorizontalAlignment = HorizontalAlignment.Left,
            Width = 20,
            CornerRadius = new CornerRadius(8),
            Background = new SolidColorBrush(Color.FromArgb(70, 0x4A, 0xDE, 0x80)),
            Effect = new DropShadowEffect
            {
                Color = Color.FromRgb(0x4A, 0xDE, 0x80),
                BlurRadius = 24,
                ShadowDepth = 0,
                Opacity = 0.95
            }
        };
        _fill = new Border
        {
            Height = 10,
            Width = 14,
            VerticalAlignment = VerticalAlignment.Center,
            CornerRadius = new CornerRadius(8),
            HorizontalAlignment = HorizontalAlignment.Left,
            RenderTransformOrigin = new Point(0, 0.5),
            Background = new LinearGradientBrush(
                Color.FromRgb(0x16, 0xA3, 0x4A),
                Color.FromRgb(0x6E, 0xF7, 0x9A),
                new Point(0, 0.5),
                new Point(1, 0.5)),
            Effect = new DropShadowEffect
            {
                Color = Color.FromRgb(0x4A, 0xDE, 0x80),
                BlurRadius = 18,
                ShadowDepth = 0,
                Opacity = 0.8
            }
        };
        _fill.RenderTransform = new ScaleTransform(1, 1);
        _thumb = new Ellipse
        {
            Width = 18,
            Height = 18,
            Fill = new SolidColorBrush(Color.FromRgb(0xE8, 0xFF, 0xF0)),
            Stroke = new SolidColorBrush(Color.FromRgb(0x4A, 0xDE, 0x80)),
            StrokeThickness = 2,
            HorizontalAlignment = HorizontalAlignment.Left,
            VerticalAlignment = VerticalAlignment.Center,
            Effect = new DropShadowEffect { BlurRadius = 12, ShadowDepth = 0, Opacity = 0.7 }
        };
        _trackHost.Children.Add(trackBg);
        _trackHost.Children.Add(_glow);
        _trackHost.Children.Add(_fill);
        _trackHost.Children.Add(_thumb);
        Grid.SetRow(_trackHost, 3);
        root.Children.Add(_trackHost);

        _hint = new TextBlock
        {
            Text = "Cancel: shutdown /a  ·  or press Cancel below",
            FontSize = 11,
            Foreground = new SolidColorBrush(Color.FromRgb(0x5C, 0x6F, 0x64)),
            Margin = new Thickness(0, 0, 0, 12)
        };
        Grid.SetRow(_hint, 4);
        root.Children.Add(_hint);

        var cancel = new Button
        {
            Content = "Cancel restart",
            Padding = new Thickness(20, 10, 20, 10),
            Cursor = System.Windows.Input.Cursors.Hand,
            Background = new SolidColorBrush(Color.FromRgb(0x1A, 0x24, 0x1E)),
            Foreground = new SolidColorBrush(Color.FromRgb(0xCC, 0xDD, 0xD4)),
            BorderBrush = new SolidColorBrush(Color.FromRgb(0x3A, 0x52, 0x44)),
            BorderThickness = new Thickness(1)
        };
        cancel.Click += (_, _) => CancelRestart();
        Grid.SetRow(cancel, 5);
        root.Children.Add(cancel);

        Content = root;
        Loaded += (_, _) => _trackWidth = Math.Max(220, _trackHost.ActualWidth);

        if (!_shutdownScheduled)
        {
            Process.Start(new ProcessStartInfo
            {
                FileName = "shutdown.exe",
                Arguments = $"/r /t {TotalSeconds} /c \"5s Tweaks — restarting in {TotalSeconds} seconds.\"",
                UseShellExecute = true
            });
        }

        _tick = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(16) };
        _tick.Tick += OnTick;
        _tick.Start();
    }

    private void OnTick(object? sender, EventArgs e)
    {
        _shimmer += 0.035;
        if (_shimmer > 1.0)
        {
            _shimmer = 0;
        }
        UpdateBar();
    }

    private void OnSecondTick(object? sender, EventArgs e)
    {
        _secondsLeft--;
        _bigCount.Text = _secondsLeft.ToString();
        if (_secondsLeft <= 0)
        {
            Close();
            return;
        }
        UpdateBar();
    }

    protected override void OnContentRendered(EventArgs e)
    {
        base.OnContentRendered(e);
        var secondTimer = new DispatcherTimer { Interval = TimeSpan.FromSeconds(1) };
        secondTimer.Tick += OnSecondTick;
        secondTimer.Start();
        Closed += (_, _) => secondTimer.Stop();
    }

    private void UpdateBar()
    {
        double pct = _secondsLeft / (double)TotalSeconds;
        double w = Math.Max(14, _trackWidth * pct);
        _fill.Width = w;
        _glow.Width = w + 10;
        double pulse = 1.0 + 0.08 * Math.Sin(_shimmer * Math.PI * 2);
        if (_fill.RenderTransform is ScaleTransform st)
        {
            st.ScaleY = pulse;
        }
        double thumbX = Math.Max(0, w - 9);
        _thumb.Margin = new Thickness(thumbX, 0, 0, 0);
        double thumbPulse = 1.0 + 0.15 * Math.Sin(_shimmer * Math.PI * 2 + 0.4);
        _thumb.RenderTransform = new ScaleTransform(thumbPulse, thumbPulse, 9, 9);
        _status.Text = $"Reboot in {_secondsLeft}s — tweaks finish after restart";
    }

    private void CancelRestart()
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
        _tick.Stop();
        Close();
    }
}
