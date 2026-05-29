using System;
using System.CodeDom.Compiler;
using System.ComponentModel;
using System.Diagnostics;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;

namespace S5Tweaks.Windows;

using S5Tweaks.Services;

public class FivemGuideWindow : Window, IComponentConnector
{
	internal TextBlock TxtTierBanner;

	internal TextBlock TxtGuide;

	internal Button BtnCopy;

	internal Button BtnClose;

	private bool _contentLoaded;

	public FivemGuideWindow(string guideText, string tierBanner)
	{
		FivemGuideWindow fivemGuideWindow = this;
		InitializeComponent();
		TxtGuide.Text = guideText;
		TxtTierBanner.Text = tierBanner;
		BtnClose.Click += delegate
		{
			fivemGuideWindow.Close();
		};
		BtnCopy.Click += delegate
		{
			Clipboard.SetText(guideText);
			MessageBox.Show("FiveM guide copied to clipboard.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Asterisk);
		};
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/fivemguidewindow.xaml", UriKind.Relative);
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
			TxtTierBanner = (TextBlock)target;
			break;
		case 2:
			TxtGuide = (TextBlock)target;
			break;
		case 3:
			BtnCopy = (Button)target;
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
