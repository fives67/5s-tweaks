using System;
using System.CodeDom.Compiler;
using System.ComponentModel;
using System.Diagnostics;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using System.Windows.Media;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public class SafetyConsentWindow : Window, IComponentConnector
{
	internal TextBlock TxtIntro;

	internal ItemsControl ProtectedList;

	internal ItemsControl GroupsList;

	internal CheckBox ChkUnderstand;

	internal Button BtnCancel;

	internal Button BtnContinue;

	private bool _contentLoaded;

	public bool UserConfirmed { get; private set; }

	public SafetyConsentWindow(SafetyConsentReport report, int tweakCount)
	{
		InitializeComponent();
		TxtIntro.Text = $"You selected {tweakCount} tweak(s). The items below change apps, processes, or system settings. " + "Nothing runs until you press continue.";
		foreach (string item in report.AlwaysProtected)
		{
			ProtectedList.Items.Add(MakeBullet(item, "#7DD3A8"));
		}
		foreach (SafetyConsentGroup group in report.Groups)
		{
			GroupsList.Items.Add(BuildGroupPanel(group));
		}
		ChkUnderstand.Checked += delegate
		{
			BtnContinue.IsEnabled = ChkUnderstand.IsChecked == true;
		};
		ChkUnderstand.Unchecked += delegate
		{
			BtnContinue.IsEnabled = false;
		};
		BtnCancel.Click += delegate
		{
			UserConfirmed = false;
			base.DialogResult = false;
			Close();
		};
		BtnContinue.Click += delegate
		{
			if (ChkUnderstand.IsChecked == true)
			{
				UserConfirmed = true;
				base.DialogResult = true;
				Close();
			}
		};
	}

	private static TextBlock MakeBullet(string text, string color)
	{
		return new TextBlock
		{
			Text = "•  " + text,
			FontSize = 11.0,
			Foreground = new SolidColorBrush(ParseColor(color)),
			Margin = new Thickness(0.0, 2.0, 0.0, 2.0),
			TextWrapping = TextWrapping.Wrap
		};
	}

	private static Border BuildGroupPanel(SafetyConsentGroup group)
	{
		StackPanel stackPanel = new StackPanel();
		stackPanel.Children.Add(new TextBlock
		{
			Text = group.Title,
			FontWeight = FontWeights.SemiBold,
			FontSize = 13.0,
			Foreground = new SolidColorBrush(ParseColor("#F0FFF4"))
		});
		stackPanel.Children.Add(new TextBlock
		{
			Text = group.Explanation,
			TextWrapping = TextWrapping.Wrap,
			FontSize = 11.0,
			Foreground = new SolidColorBrush(ParseColor("#94A89E")),
			Margin = new Thickness(0.0, 6.0, 0.0, 8.0),
			LineHeight = 16.0
		});
		foreach (string item in group.TweakLabels.Take(12))
		{
			stackPanel.Children.Add(MakeBullet(item, "#B8C8BE"));
		}
		if (group.TweakLabels.Count > 12)
		{
			stackPanel.Children.Add(MakeBullet($"+ {group.TweakLabels.Count - 12} more in this category", "#6B7F74"));
		}
		return new Border
		{
			Background = new SolidColorBrush(ParseColor("#121816")),
			BorderBrush = new SolidColorBrush(ParseColor("#243028")),
			BorderThickness = new Thickness(1.0),
			CornerRadius = new CornerRadius(12.0),
			Padding = new Thickness(14.0),
			Margin = new Thickness(0.0, 0.0, 0.0, 10.0),
			Child = stackPanel
		};
	}

	private static System.Windows.Media.Color ParseColor(string hex)
	{
		string text = hex.TrimStart('#');
		if (text.Length == 6)
		{
			return System.Windows.Media.Color.FromRgb(Convert.ToByte(text.Substring(0, 2), 16), Convert.ToByte(text.Substring(2, 2), 16), Convert.ToByte(text.Substring(4, 2), 16));
		}
		return Colors.White;
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/safetyconsentwindow.xaml", UriKind.Relative);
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
			TxtIntro = (TextBlock)target;
			break;
		case 2:
			ProtectedList = (ItemsControl)target;
			break;
		case 3:
			GroupsList = (ItemsControl)target;
			break;
		case 4:
			ChkUnderstand = (CheckBox)target;
			break;
		case 5:
			BtnCancel = (Button)target;
			break;
		case 6:
			BtnContinue = (Button)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
