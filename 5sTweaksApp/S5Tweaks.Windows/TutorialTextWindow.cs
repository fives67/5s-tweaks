using System;
using System.CodeDom.Compiler;
using System.ComponentModel;
using System.Diagnostics;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;

namespace S5Tweaks.Windows;

using S5Tweaks.Services;

public class TutorialTextWindow : Window, IComponentConnector
{
	private readonly string _body;

	internal TextBlock TxtTitle;

	internal TextBlock TxtSubtitle;

	internal Border SpecBannerBorder;

	internal TextBlock TxtSpecBanner;

	internal TextBlock TxtBody;

	internal Button BtnCopy;

	internal Button BtnClose;

	private bool _contentLoaded;

	public TutorialTextWindow(string title, string body, string? subtitle = null, string? specBanner = null)
	{
		_body = body;
		InitializeComponent();
		base.Title = "5s Tweaks — " + title;
		TxtTitle.Text = title;
		TxtSubtitle.Text = subtitle ?? "Personalized from your last scan — re-scan if you changed hardware.";
		TxtBody.Text = body;
		if (!string.IsNullOrWhiteSpace(specBanner))
		{
			TxtSpecBanner.Text = specBanner;
			SpecBannerBorder.Visibility = Visibility.Visible;
		}
		BtnClose.Click += delegate
		{
			Close();
		};
		BtnCopy.Click += delegate
		{
			Clipboard.SetText(_body);
			MessageBox.Show("Copied to clipboard.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Asterisk);
		};
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/tutorialtextwindow.xaml", UriKind.Relative);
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
			TxtTitle = (TextBlock)target;
			break;
		case 2:
			TxtSubtitle = (TextBlock)target;
			break;
		case 3:
			SpecBannerBorder = (Border)target;
			break;
		case 4:
			TxtSpecBanner = (TextBlock)target;
			break;
		case 5:
			TxtBody = (TextBlock)target;
			break;
		case 6:
			BtnCopy = (Button)target;
			break;
		case 7:
			BtnClose = (Button)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
