using System;
using System.CodeDom.Compiler;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.Linq;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Markup;
using S5Tweaks.Services;

namespace S5Tweaks.Windows;

public class ProcessAuditWindow : Window, IComponentConnector
{
	private sealed class ProcessRowVm
	{
		public string Name { get; init; } = "";

		public int Pid { get; init; }

		public string Category { get; init; } = "";

		public string RamMb { get; init; } = "";

		public string CanKillLabel { get; init; } = "";
	}

	internal TextBlock TxtSummary;

	internal TextBlock TxtBloat;

	internal TextBlock TxtKeep;

	internal TextBlock TxtTotal;

	internal DataGrid GridProcesses;

	internal Button BtnKillBloat;

	internal Button BtnAddTrim;

	internal Button BtnClose;

	private bool _contentLoaded;

	public bool AddOmniscientToQueue { get; private set; }

	public bool RequestKillBloat { get; private set; }

	public ProcessAuditWindow(ProcessAuditSummary summary)
	{
		InitializeComponent();
		TxtSummary.Text = "Like Task Manager → Details: marks what 5s considers useful vs bloat. Protected apps come from your keep list (Brave, Discord, FiveM, etc.).";
		TxtBloat.Text = $"Bloat running: {summary.BloatCount}";
		TxtKeep.Text = $"Protected: {summary.KeepCount}";
		TxtTotal.Text = $"Total: {summary.Total}";
		List<ProcessRowVm> itemsSource = summary.Entries.Select((ProcessAuditEntry e) => new ProcessRowVm
		{
			Name = e.Name,
			Pid = e.Pid,
			Category = e.Category,
			RamMb = e.RamMb.ToString("0.0"),
			CanKillLabel = (e.CanKill ? "Yes" : "—")
		}).ToList();
		GridProcesses.ItemsSource = itemsSource;
		BtnClose.Click += delegate
		{
			Close();
		};
		BtnAddTrim.Click += delegate
		{
			AddOmniscientToQueue = true;
			base.DialogResult = true;
			Close();
		};
		BtnKillBloat.Click += delegate
		{
			RequestKillBloat = true;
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
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/windows/processauditwindow.xaml", UriKind.Relative);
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
			TxtSummary = (TextBlock)target;
			break;
		case 2:
			TxtBloat = (TextBlock)target;
			break;
		case 3:
			TxtKeep = (TextBlock)target;
			break;
		case 4:
			TxtTotal = (TextBlock)target;
			break;
		case 5:
			GridProcesses = (DataGrid)target;
			break;
		case 6:
			BtnKillBloat = (Button)target;
			break;
		case 7:
			BtnAddTrim = (Button)target;
			break;
		case 8:
			BtnClose = (Button)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
