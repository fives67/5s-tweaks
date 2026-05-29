using System;
using System.Drawing;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Forms;

namespace S5Tweaks.Services;

public sealed class TrayHostService : IDisposable
{
	private readonly NotifyIcon _icon;
	private readonly Window _owner;
	private readonly ProcessCountService _proc = new ProcessCountService();
	private readonly TerminalLogService? _log;
	private readonly Func<Task<MemoryFlushResult>>? _memoryFlush;
	private readonly Action _requestExit;

	public TrayHostService(
		Window owner,
		TerminalLogService? log,
		Action requestExit,
		Func<Task<MemoryFlushResult>>? memoryFlush = null)
	{
		_owner = owner;
		_log = log;
		_memoryFlush = memoryFlush;
		_requestExit = requestExit;
		_icon = new NotifyIcon
		{
			Text = BuildTooltip(),
			Visible = false,
			Icon = TrayIconHelper.LoadTrayIcon()
		};
		var menu = new ContextMenuStrip();
		menu.Items.Add("Open 5s Tweaks", null, (_, _) => ShowMain());
		menu.Items.Add("Flush RAM now", null, async (_, _) => await FlushMemoryAsync());
		menu.Items.Add("Kill bloat processes", null, async (_, _) => await RunQuickScriptAsync("debloat-kill-processes"));
		menu.Items.Add("-");
		menu.Items.Add("Exit 5s Tweaks", null, (_, _) => ExitApp());
		_icon.ContextMenuStrip = menu;
		_icon.DoubleClick += (_, _) => ShowMain();
	}

	public void EnsureVisible()
	{
		_icon.Text = BuildTooltip();
		_icon.Visible = true;
	}

	public void ShowInTray()
	{
		EnsureVisible();
		_owner.Hide();
		_log?.Log("[Tray] Minimized to notification area — double-click icon to restore.");
		ShowBalloon("5s Tweaks", "Running in the background. Double-click the tray icon to open.", ToolTipIcon.Info);
	}

	public void ShowBalloon(string title, string text, ToolTipIcon icon = ToolTipIcon.Info)
	{
		try
		{
			_icon.ShowBalloonTip(4000, title, text, icon);
		}
		catch
		{
		}
	}

	private string BuildTooltip()
	{
		string ver = AppPaths.GetVersionDisplay();
		return $"5s Tweaks {ver} — running";
	}

	private void ShowMain()
	{
		_owner.Show();
		_owner.WindowState = WindowState.Normal;
		_owner.Activate();
		_icon.Visible = true;
	}

	private void ExitApp()
	{
		_requestExit();
		if (System.Windows.Application.Current != null)
		{
			System.Windows.Application.Current.Shutdown();
		}
		else
		{
			Environment.Exit(0);
		}
	}

	private async Task FlushMemoryAsync()
	{
		if (_memoryFlush != null)
		{
			try
			{
				MemoryFlushResult r = await _memoryFlush();
				string msg = r.FreedMb > 0 ? $"Freed ~{r.FreedMb:N0} MB RAM" : r.Detail;
				_log?.Log("[Tray] " + msg);
				ShowBalloon("5s Tweaks — RAM", msg, ToolTipIcon.Info);
				return;
			}
			catch (Exception ex)
			{
				ShowBalloon("5s Tweaks", ex.Message, ToolTipIcon.Warning);
				return;
			}
		}
		await RunQuickScriptAsync("memory-standby-clear");
	}

	private async Task RunQuickScriptAsync(string tweakId)
	{
		await new TweakExecutorService(_log ?? new TerminalLogService()).ApplyTweaksAsync(
			new[] { tweakId }, createRestorePoint: false);
		int processCount = _proc.GetProcessCount();
		_log?.Log($"[Tray] Done — {processCount} processes");
		ShowBalloon("5s Tweaks", $"Action done · {processCount} processes", ToolTipIcon.Info);
	}

	public void Dispose()
	{
		_icon.Visible = false;
		_icon.Dispose();
	}
}
