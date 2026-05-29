using System;
using System.CodeDom.Compiler;
using System.ComponentModel;
using System.Diagnostics;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;

namespace S5Tweaks.Windows;

using S5Tweaks.Services;

public class BiosGuideWindow : Window, IComponentConnector
{
	internal TextBlock TxtGuide;

	internal Button BtnCopy;

	internal Button BtnClose;

	private bool _contentLoaded;

	public BiosGuideWindow(string guideText)
	{
		BiosGuideWindow biosGuideWindow = this;
		InitializeComponent();
		TxtGuide.Text = guideText;
		BtnClose.Click += delegate
		{
			biosGuideWindow.Close();
		};
		BtnCopy.Click += delegate
		{
			Clipboard.SetText(guideText);
			MessageBox.Show("Guide copied to clipboard.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Asterisk);
		};
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/biosguidewindow.xaml", UriKind.Relative);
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
			TxtGuide = (TextBlock)target;
			break;
		case 2:
			BtnCopy = (Button)target;
			break;
		case 3:
			BtnClose = (Button)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
