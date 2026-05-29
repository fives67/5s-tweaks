using System;
using System.CodeDom.Compiler;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public class NvidiaGuideWindow : Window, IComponentConnector
{
	private readonly string? _imagePath;

	private BitmapImage? _bitmap;

	private bool _fitToWindow = true;

	internal Button BtnZoomFit;

	internal Button BtnZoom100;

	internal Button BtnOpenFull;

	internal ScrollViewer ImgScroll;

	internal Image ImgGuide;

	internal TextBlock TxtChecklist;

	internal Button BtnNvidiaPanel;

	internal Button BtnDriver;

	internal Button BtnClose;

	private bool _contentLoaded;

	public NvidiaGuideWindow()
	{
		InitializeComponent();
		_imagePath = NvidiaGuideImageService.ResolveFilePath();
		TxtChecklist.Text = NvidiaGuideService.GetControlPanelGuide();
		LoadImage();
		BtnClose.Click += delegate
		{
			Close();
		};
		BtnDriver.Click += delegate
		{
			Process.Start(new ProcessStartInfo("https://www.nvidia.com/Download/index.aspx")
			{
				UseShellExecute = true
			});
		};
		BtnNvidiaPanel.Click += delegate
		{
			string[] array = new string[2]
			{
				Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "NVIDIA Corporation", "Control Panel Client", "nvcplui.exe"),
				"C:\\Windows\\System32\\nvcplui.exe"
			};
			foreach (string text in array)
			{
				if (File.Exists(text))
				{
					Process.Start(new ProcessStartInfo(text)
					{
						UseShellExecute = true
					});
					return;
				}
			}
			Process.Start(new ProcessStartInfo("ms-settings:display")
			{
				UseShellExecute = true
			});
		};
		BtnOpenFull.Click += delegate
		{
			OpenFullImage();
		};
		BtnZoomFit.Click += delegate
		{
			_fitToWindow = true;
			ApplyZoom();
		};
		BtnZoom100.Click += delegate
		{
			_fitToWindow = false;
			ApplyZoom();
		};
	}

	private void LoadImage()
	{
		_bitmap = NvidiaGuideImageService.LoadBitmap(out string _);
		if (_bitmap == null)
		{
			ImgGuide.Visibility = Visibility.Collapsed;
			TxtChecklist.Text = "Screenshot missing from portable package.\n\nRe-download 5s Tweaks v6.5+ or place nvidia-3d-settings-guide.png in the Assets folder next to 5sTweaks.exe.\n\n" + TxtChecklist.Text;
		}
		else
		{
			ImgGuide.Source = _bitmap;
			ImgGuide.Visibility = Visibility.Visible;
			ApplyZoom();
		}
	}

	private void ApplyZoom()
	{
		if (_bitmap != null)
		{
			if (_fitToWindow)
			{
				ImgGuide.Stretch = Stretch.Uniform;
				ImgGuide.Width = double.NaN;
				ImgGuide.Height = double.NaN;
				ImgGuide.MaxWidth = double.PositiveInfinity;
				ImgGuide.MaxHeight = double.PositiveInfinity;
			}
			else
			{
				ImgGuide.Stretch = Stretch.None;
				ImgGuide.Width = _bitmap.PixelWidth;
				ImgGuide.Height = _bitmap.PixelHeight;
			}
		}
	}

	private void OpenFullImage()
	{
		if (!string.IsNullOrEmpty(_imagePath) && File.Exists(_imagePath))
		{
			Process.Start(new ProcessStartInfo(_imagePath)
			{
				UseShellExecute = true
			});
		}
		else
		{
			MessageBox.Show("Use Fit window / 100% zoom in this guide, or update to the latest 5s portable build.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Asterisk);
		}
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/nvidiaguidewindow.xaml", UriKind.Relative);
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
			BtnZoomFit = (Button)target;
			break;
		case 2:
			BtnZoom100 = (Button)target;
			break;
		case 3:
			BtnOpenFull = (Button)target;
			break;
		case 4:
			ImgScroll = (ScrollViewer)target;
			break;
		case 5:
			ImgGuide = (Image)target;
			break;
		case 6:
			TxtChecklist = (TextBlock)target;
			break;
		case 7:
			BtnNvidiaPanel = (Button)target;
			break;
		case 8:
			BtnDriver = (Button)target;
			break;
		case 9:
			BtnClose = (Button)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
