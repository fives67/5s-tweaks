using System;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public sealed class GpuVendorGuideWindow : Window
{
    public GpuVendorGuideWindow(string vendor)
    {
        Title = $"5s Tweaks — {vendor} GPU guide";
        Width = 940;
        Height = 820;
        WindowStartupLocation = WindowStartupLocation.CenterScreen;
        Background = new SolidColorBrush(Color.FromRgb(0x0C, 0x10, 0x0E));

        var dock = new DockPanel { Margin = new Thickness(16) };

        var header = new TextBlock
        {
            Text = vendor.Equals("Intel", StringComparison.OrdinalIgnoreCase)
                ? "Match these in Intel HD Graphics / Graphics Command Center"
                : "Match these in AMD Adrenalin — then use AMD TWEAKS for registry",
            Foreground = new SolidColorBrush(Color.FromRgb(0xEE, 0xF8, 0xF0)),
            TextWrapping = TextWrapping.Wrap,
            FontSize = 14,
            Margin = new Thickness(0, 0, 0, 10)
        };
        DockPanel.SetDock(header, Dock.Top);
        dock.Children.Add(header);

        if (vendor.Equals("AMD", StringComparison.OrdinalIgnoreCase))
        {
            var note = new TextBlock
            {
                Text = "Radeon Boost can crash some games — test first. Anti-Lag helps input lag. FreeSync off = less lag.",
                Foreground = new SolidColorBrush(Color.FromRgb(0x8F, 0xA3, 0x96)),
                TextWrapping = TextWrapping.Wrap,
                FontSize = 12,
                Margin = new Thickness(0, 0, 0, 8)
            };
            DockPanel.SetDock(note, Dock.Top);
            dock.Children.Add(note);

            var amdBtn = new Button
            {
                Content = "AMD TWEAKS — apply registry",
                Padding = new Thickness(16, 10, 16, 10),
                FontWeight = FontWeights.Bold,
                Background = new SolidColorBrush(Color.FromRgb(0x22, 0xC5, 0x5E)),
                Foreground = new SolidColorBrush(Color.FromRgb(0x06, 0x10, 0x08)),
                BorderThickness = new Thickness(0),
                Margin = new Thickness(0, 0, 0, 12),
                Cursor = System.Windows.Input.Cursors.Hand
            };
            amdBtn.Click += (_, _) =>
            {
                var n = GpuAmdTweakService.ApplyRegistryTweaks();
                MessageBox.Show(
                    n > 0 ? $"Applied {n} registry values. Reboot if anything looks off." : "No AMD GPU class keys found — set Adrenalin manually.",
                    "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Information);
            };
            DockPanel.SetDock(amdBtn, Dock.Top);
            dock.Children.Add(amdBtn);
        }

        var scroll = new ScrollViewer { VerticalScrollBarVisibility = ScrollBarVisibility.Auto };
        DockPanel.SetDock(scroll, Dock.Top);
        var stack = new StackPanel();

        var files = vendor.Equals("Intel", StringComparison.OrdinalIgnoreCase)
            ? GpuGuideImageService.IntelImages
            : GpuGuideImageService.AmdImages;

        var step = 1;
        foreach (var file in files)
        {
            stack.Children.Add(new TextBlock
            {
                Text = $"Step {step}",
                Foreground = new SolidColorBrush(Color.FromRgb(0x4A, 0xDE, 0x80)),
                FontWeight = FontWeights.Bold,
                Margin = new Thickness(0, 12, 0, 6)
            });
            var path = GpuGuideImageService.Resolve(file);
            if (path != null)
            {
                try
                {
                    var bmp = new BitmapImage();
                    bmp.BeginInit();
                    bmp.UriSource = new Uri(path, UriKind.Absolute);
                    bmp.CacheOption = BitmapCacheOption.OnLoad;
                    bmp.CreateOptions = BitmapCreateOptions.IgnoreImageCache;
                    bmp.EndInit();
                    bmp.Freeze();
                    stack.Children.Add(new Border
                    {
                        Background = new SolidColorBrush(Color.FromRgb(0x14, 0x1A, 0x16)),
                        CornerRadius = new CornerRadius(8),
                        Padding = new Thickness(8),
                        Margin = new Thickness(0, 0, 0, 12),
                        Child = new Image
                        {
                            Source = bmp,
                            Stretch = Stretch.Uniform,
                            MaxWidth = 880
                        }
                    });
                }
                catch (Exception ex)
                {
                    stack.Children.Add(new TextBlock
                    {
                        Text = $"Could not load image: {file}\n{ex.Message}",
                        Foreground = Brushes.OrangeRed,
                        TextWrapping = TextWrapping.Wrap
                    });
                }
            }
            else
            {
                stack.Children.Add(new TextBlock
                {
                    Text = $"Missing: {file}",
                    Foreground = Brushes.OrangeRed
                });
            }
            step++;
        }

        scroll.Content = stack;
        dock.Children.Add(scroll);

        var close = new Button
        {
            Content = "Close",
            HorizontalAlignment = HorizontalAlignment.Right,
            Margin = new Thickness(0, 12, 0, 0),
            Padding = new Thickness(12, 8, 12, 8)
        };
        close.Click += (_, _) => Close();
        DockPanel.SetDock(close, Dock.Bottom);
        dock.Children.Add(close);

        Content = dock;
    }
}
