using System;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Media.Effects;
using System.Windows.Shapes;
using System.Windows.Threading;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public sealed class StartupSplashWindow : Window
{
    private readonly TextBlock _status;
    private readonly TextBlock _phase;
    private readonly TextBlock _percent;
    private readonly Border _fill;
    private readonly Border _glow;
    private readonly Ellipse _thumb;
    private readonly Ellipse _pulse;
    private readonly Grid _trackHost;
    private double _trackWidth = 420;
    private double _target;
    private double _shown;
    private double _shimmer;
    private readonly DispatcherTimer _tick = new() { Interval = TimeSpan.FromMilliseconds(16) };

    public StartupSplashWindow()
    {
        Title = "5s Tweaks";
        Width = 560;
        Height = 340;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        WindowStyle = WindowStyle.None;
        ResizeMode = ResizeMode.NoResize;
        Topmost = true;
        ShowInTaskbar = true;
        Background = new SolidColorBrush(Color.FromRgb(0x04, 0x08, 0x06));

        var root = new Grid { Margin = new Thickness(36) };
        for (int i = 0; i < 5; i++)
        {
            root.RowDefinitions.Add(new RowDefinition { Height = i == 2 ? new GridLength(1, GridUnitType.Star) : GridLength.Auto });
        }

        var header = new StackPanel();
        _pulse = new Ellipse
        {
            Width = 11,
            Height = 11,
            Fill = new SolidColorBrush(Color.FromRgb(0x4A, 0xDE, 0x80)),
            Margin = new Thickness(0, 0, 0, 12),
            HorizontalAlignment = HorizontalAlignment.Left,
            Effect = new DropShadowEffect
            {
                Color = Color.FromRgb(0x4A, 0xDE, 0x80),
                BlurRadius = 14,
                ShadowDepth = 0,
                Opacity = 0.85
            }
        };
        _pulse.BeginAnimation(OpacityProperty, new DoubleAnimation(0.3, 1.0, TimeSpan.FromMilliseconds(650))
        {
            AutoReverse = true,
            RepeatBehavior = RepeatBehavior.Forever,
            EasingFunction = new SineEase()
        });
        header.Children.Add(_pulse);
        header.Children.Add(new TextBlock
        {
            Text = "5s Tweaks",
            FontSize = 30,
            FontWeight = FontWeights.Bold,
            Foreground = new SolidColorBrush(Color.FromRgb(0x4A, 0xDE, 0x80))
        });
        header.Children.Add(new TextBlock
        {
            Text = AppPaths.GetVersionDisplay() + " · loading",
            FontSize = 12,
            Foreground = new SolidColorBrush(Color.FromRgb(0x8F, 0xA3, 0x96)),
            Margin = new Thickness(0, 8, 0, 0)
        });
        Grid.SetRow(header, 0);
        root.Children.Add(header);

        _status = new TextBlock
        {
            Text = "Starting…",
            TextWrapping = TextWrapping.Wrap,
            FontSize = 15,
            Foreground = new SolidColorBrush(Color.FromRgb(0xEE, 0xF8, 0xF0)),
            Margin = new Thickness(0, 4, 0, 0)
        };
        Grid.SetRow(_status, 2);
        root.Children.Add(_status);

        _trackHost = new Grid { Height = 18, Margin = new Thickness(0, 20, 0, 10), ClipToBounds = true };
        var trackBg = new Border
        {
            Height = 10,
            VerticalAlignment = VerticalAlignment.Center,
            CornerRadius = new CornerRadius(8),
            Background = new SolidColorBrush(Color.FromRgb(0x12, 0x1A, 0x16)),
            BorderBrush = new SolidColorBrush(Color.FromRgb(0x1E, 0x2E, 0x26)),
            BorderThickness = new Thickness(1)
        };
        _glow = new Border
        {
            Height = 14,
            VerticalAlignment = VerticalAlignment.Center,
            HorizontalAlignment = HorizontalAlignment.Left,
            Width = 16,
            CornerRadius = new CornerRadius(8),
            Background = new SolidColorBrush(Color.FromArgb(60, 0x4A, 0xDE, 0x80)),
            Effect = new DropShadowEffect
            {
                Color = Color.FromRgb(0x4A, 0xDE, 0x80),
                BlurRadius = 22,
                ShadowDepth = 0,
                Opacity = 0.9
            },
            IsHitTestVisible = false
        };
        _fill = new Border
        {
            Height = 10,
            Width = 12,
            VerticalAlignment = VerticalAlignment.Center,
            CornerRadius = new CornerRadius(8),
            HorizontalAlignment = HorizontalAlignment.Left,
            RenderTransformOrigin = new Point(0, 0.5),
            Background = new LinearGradientBrush(
                Color.FromRgb(0x16, 0xA3, 0x4A),
                Color.FromRgb(0x6E, 0xF7, 0x9A),
                new Point(0, 0.5),
                new Point(1, 0.5))
            {
                GradientStops =
                {
                    new GradientStop(Color.FromRgb(0x22, 0xC5, 0x5E), 0),
                    new GradientStop(Color.FromRgb(0x4A, 0xDE, 0x80), 0.45),
                    new GradientStop(Color.FromRgb(0xA7, 0xF3, 0xC0), 0.55),
                    new GradientStop(Color.FromRgb(0x4A, 0xDE, 0x80), 1)
                }
            },
            Effect = new DropShadowEffect
            {
                Color = Color.FromRgb(0x4A, 0xDE, 0x80),
                BlurRadius = 16,
                ShadowDepth = 0,
                Opacity = 0.75
            }
        };
        _fill.RenderTransform = new ScaleTransform(1, 1);
        _thumb = new Ellipse
        {
            Width = 16,
            Height = 16,
            Fill = new SolidColorBrush(Color.FromRgb(0xE8, 0xFF, 0xF0)),
            Stroke = new SolidColorBrush(Color.FromRgb(0x4A, 0xDE, 0x80)),
            StrokeThickness = 2,
            HorizontalAlignment = HorizontalAlignment.Left,
            VerticalAlignment = VerticalAlignment.Center,
            Margin = new Thickness(0),
            Effect = new DropShadowEffect
            {
                Color = Colors.White,
                BlurRadius = 10,
                ShadowDepth = 0,
                Opacity = 0.6
            }
        };
        _trackHost.Children.Add(trackBg);
        _trackHost.Children.Add(_glow);
        _trackHost.Children.Add(_fill);
        _trackHost.Children.Add(_thumb);
        Grid.SetRow(_trackHost, 3);
        root.Children.Add(_trackHost);

        var foot = new Grid();
        _phase = new TextBlock
        {
            Text = "INIT",
            FontSize = 11,
            Foreground = new SolidColorBrush(Color.FromRgb(0x5C, 0x6F, 0x64)),
            HorizontalAlignment = HorizontalAlignment.Left
        };
        _percent = new TextBlock
        {
            Text = "0%",
            FontSize = 13,
            FontWeight = FontWeights.SemiBold,
            Foreground = new SolidColorBrush(Color.FromRgb(0x4A, 0xDE, 0x80)),
            HorizontalAlignment = HorizontalAlignment.Right
        };
        foot.Children.Add(_phase);
        foot.Children.Add(_percent);
        Grid.SetRow(foot, 4);
        root.Children.Add(foot);

        Content = root;

        Loaded += (_, _) => _trackWidth = Math.Max(240, _trackHost.ActualWidth);

        _tick.Tick += (_, _) =>
        {
            if (_shown < _target)
            {
                _shown = Math.Min(_target, _shown + (_target - _shown > 12 ? 2.4 : 1.1));
            }
            _shimmer += 0.04;
            if (_shimmer > 1.0)
            {
                _shimmer = 0;
            }
            UpdateBar();
        };
        _tick.Start();
    }

    public void SetProgress(double percent, string status, string? phase = null)
    {
        void Apply()
        {
            _target = Math.Clamp(percent, 0, 100);
            _status.Text = status;
            if (!string.IsNullOrWhiteSpace(phase))
            {
                _phase.Text = phase;
            }
            if (_trackHost.ActualWidth > 0)
            {
                _trackWidth = _trackHost.ActualWidth;
            }
            UpdateBar();
        }
        if (Dispatcher.CheckAccess())
        {
            Apply();
        }
        else
        {
            Dispatcher.Invoke(Apply);
        }
    }

    private void UpdateBar()
    {
        double w = Math.Max(14, _trackWidth * (_shown / 100.0));
        _fill.Width = w;
        _glow.Width = w + 8;
        double pulse = 1.0 + 0.06 * Math.Sin(_shimmer * Math.PI * 2);
        if (_fill.RenderTransform is ScaleTransform st)
        {
            st.ScaleY = pulse;
        }
        double thumbX = Math.Max(0, w - 8);
        _thumb.Margin = new Thickness(thumbX, 0, 0, 0);
        double thumbPulse = 1.0 + 0.12 * Math.Sin(_shimmer * Math.PI * 2 + 0.5);
        _thumb.RenderTransform = new ScaleTransform(thumbPulse, thumbPulse, 8, 8);
        _percent.Text = $"{Math.Round(_shown):0}%";
    }

    public async Task CloseSplashAsync()
    {
        SetProgress(100, "Ready — opening 5s Tweaks", "LIVE");
        _shown = 100;
        UpdateBar();
        await Task.Delay(420);
        await Dispatcher.InvokeAsync(Close);
    }
}
