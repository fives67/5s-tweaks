using System;
using System.CodeDom.Compiler;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.Linq;
using System.Text;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public class ApplyConfirmWindow : Window, IComponentConnector
{
	internal TextBlock TxtCount;

	internal TextBlock TxtSummary;

	internal TextBlock TxtSafetyPreview;

	internal TextBlock TxtUacHint;

	internal Button BtnCancel;

	internal Button BtnApply;

	private bool _contentLoaded;

	public bool Confirmed { get; private set; }

	public ApplyConfirmWindow(ApplyPlan plan, IReadOnlyList<string>? compactBullets = null, SafetyConsentReport? safety = null)
	{
		InitializeComponent();
		TxtCount.Text = $"{plan.TweakCount} tweaks selected";
		List<string> values = compactBullets?.Take(2).ToList() ?? new List<string> { plan.DeviceSummary };
		TxtSummary.Text = string.Join(" · ", values);
		if (plan.NeedsReboot)
		{
			TxtSummary.Text += " · reboot recommended after";
		}
		StringBuilder stringBuilder = new StringBuilder();
		if (safety != null && safety.NeedsConsent)
		{
			stringBuilder.AppendLine("The next screen asks you to confirm anything that removes apps or stops background processes.");
			stringBuilder.AppendLine();
			foreach (SafetyConsentGroup group in safety.Groups)
			{
				StringBuilder stringBuilder2 = stringBuilder;
				StringBuilder stringBuilder3 = stringBuilder2;
				StringBuilder.AppendInterpolatedStringHandler handler = new StringBuilder.AppendInterpolatedStringHandler(2, 1, stringBuilder2);
				handler.AppendLiteral("• ");
				handler.AppendFormatted(group.Title);
				stringBuilder3.AppendLine(ref handler);
				foreach (string item in group.TweakLabels.Take(4))
				{
					stringBuilder2 = stringBuilder;
					StringBuilder stringBuilder4 = stringBuilder2;
					handler = new StringBuilder.AppendInterpolatedStringHandler(5, 1, stringBuilder2);
					handler.AppendLiteral("   — ");
					handler.AppendFormatted(item);
					stringBuilder4.AppendLine(ref handler);
				}
				if (group.TweakLabels.Count > 4)
				{
					stringBuilder2 = stringBuilder;
					StringBuilder stringBuilder5 = stringBuilder2;
					handler = new StringBuilder.AppendInterpolatedStringHandler(11, 1, stringBuilder2);
					handler.AppendLiteral("   — +");
					handler.AppendFormatted(group.TweakLabels.Count - 4);
					handler.AppendLiteral(" more");
					stringBuilder5.AppendLine(ref handler);
				}
			}
			stringBuilder.AppendLine();
			stringBuilder.AppendLine("Protected: Steam, Discord, Brave, Cursor, games, drivers.");
		}
		else
		{
			stringBuilder.AppendLine("Registry, services, and performance tweaks only — no app removal in this selection.");
		}
		TxtSafetyPreview.Text = stringBuilder.ToString().TrimEnd();
		BtnCancel.Click += delegate
		{
			Confirmed = false;
			base.DialogResult = false;
			Close();
		};
		BtnApply.Click += delegate
		{
			Confirmed = true;
			base.DialogResult = true;
			Close();
		};
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/applyconfirmwindow.xaml", UriKind.Relative);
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
			TxtCount = (TextBlock)target;
			break;
		case 2:
			TxtSummary = (TextBlock)target;
			break;
		case 3:
			TxtSafetyPreview = (TextBlock)target;
			break;
		case 4:
			TxtUacHint = (TextBlock)target;
			break;
		case 5:
			BtnCancel = (Button)target;
			break;
		case 6:
			BtnApply = (Button)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
