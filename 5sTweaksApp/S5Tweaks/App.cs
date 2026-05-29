using System;
using System.CodeDom.Compiler;
using System.Collections.Generic;
using System.Diagnostics;
using System.Linq;
using System.Runtime.InteropServices;
using System.Threading;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Threading;
using S5Tweaks.Services;
using S5Tweaks.Windows;

namespace S5Tweaks;

public class App : System.Windows.Application
{
	private delegate bool EnumWindowsProc(nint hWnd, nint lParam);

	private const string MutexName = "Global\\5sTweaks_SingleInstance_v34";

	private static Mutex? _mutex;

	private static bool _mutexOwned;

	private bool _contentLoaded;

	private async void Application_Startup(object sender, StartupEventArgs e)
	{
		ShutdownMode = ShutdownMode.OnExplicitShutdown;
		base.DispatcherUnhandledException += OnDispatcherUnhandledException;
		AppDomain.CurrentDomain.UnhandledException += OnDomainUnhandledException;
		TaskScheduler.UnobservedTaskException += delegate(object? _, UnobservedTaskExceptionEventArgs args)
		{
			AppLogger.Write("Unobserved task exception", args.Exception);
			args.SetObserved();
		};
		AppLogger.Initialize();
		string applyQueueArg = GetApplyQueueArg(e.Args);
		bool flag = !string.IsNullOrEmpty(applyQueueArg);
		bool num = HasArg(e.Args, "--restart-countdown");
		bool shutdownAlreadyScheduled = HasArg(e.Args, "--shutdown-scheduled");
		bool headless = HasArg(e.Args, "--headless-apply");
		if (num)
		{
			try
			{
				AppPaths.Initialize();
			}
			catch
			{
			}
			new RestartCountdownSplashWindow(shutdownAlreadyScheduled).ShowDialog();
			Shutdown();
			return;
		}
		if (!flag && !TryAcquireSingleInstance(e.Args))
		{
			Shutdown();
			return;
		}
		AppLogger.Write("Startup args: " + string.Join(' ', e.Args));
		try
		{
			AppPaths.Initialize();
			if (!AppPaths.ValidateRuntime())
			{
				MessageBox.Show("5s Tweaks needs 64-bit Windows 10 or 11.\n\nThis build does not run on 32-bit Windows or non-Windows systems.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
				Shutdown();
				return;
			}
			if (!flag)
			{
				AppFootprintService.ApplyLightFootprint();
			}
			AppLogger.Write("App root: " + AppPaths.AppRoot);
		}
		catch (Exception ex)
		{
			AppLogger.Write("AppPaths initialization failed", ex);
			if (flag && !string.IsNullOrEmpty(applyQueueArg))
			{
				try
				{
					ApplyCompletionService.SetConfigRootFromQueue(applyQueueArg);
					ApplyCompletionService.WriteFailed("Startup: " + ex.Message, 0, 0);
				}
				catch
				{
				}
				Shutdown();
			}
			else
			{
				MessageBox.Show("5s Tweaks failed to start.\n\n" + ex.Message + "\n\nLog: " + AppLogger.LogPath, "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Hand);
				Shutdown();
			}
			return;
		}
		if (flag)
		{
			RunApplyQueueMode(applyQueueArg, headless);
			Shutdown();
			return;
		}
		AppLogger.Write("Opening main UI");
		MonitorPlacementService.CaptureLaunchMonitor();
		StartupSplashWindow splash = new StartupSplashWindow();
		MonitorPlacementService.PlaceOnLaunchMonitor(splash, 560.0, 340.0);
		splash.Show();
		splash.Activate();
		await PumpUiAsync(splash);
		splash.SetProgress(8.0, "Starting engine…", "INIT");
		await PumpUiAsync(splash);
		splash.SetProgress(18.0, "Cleaning stale temp files…", "CLEAN");
		int cleaned = await Task.Run(() => SessionHygieneService.RunQuickCleanup());
		splash.SetProgress(30.0, $"Cleanup done ({cleaned} items)", "CLEAN");
		await PumpUiAsync(splash);
		splash.SetProgress(42.0, "Loading tweak catalog…", "DATA");
		MainWindow? main = null;
		try
		{
			splash.SetProgress(55.0, "Building dashboard…", "UI");
			main = await Dispatcher.InvokeAsync(() =>
			{
				MainWindow w = new MainWindow();
				Current.MainWindow = w;
				MonitorPlacementService.PlaceOnLaunchMonitor(w, 1320.0, 920.0);
				w.Opacity = 0.01;
				w.ShowInTaskbar = true;
				w.Show();
				return w;
			});
			splash.SetProgress(75.0, "Finishing UI setup…", "UI");
			await WaitForWindowReadyAsync(main, splash);
			splash.SetProgress(95.0, "Opening…", "LIVE");
			await Dispatcher.InvokeAsync(() =>
			{
				main.Opacity = 1.0;
				main.ShowInTaskbar = true;
				main.Activate();
				main.Focus();
			}, DispatcherPriority.ApplicationIdle);
			await splash.CloseSplashAsync();
			ShutdownMode = ShutdownMode.OnMainWindowClose;
			AppLogger.Write("Main window shown");
		}
		catch (Exception ex2)
		{
			try { splash.Close(); } catch { }
			AppLogger.Write("Main window failed", ex2);
			MessageBox.Show("5s Tweaks failed to open:\n\n" + ex2.Message + "\n\nLog:\n" + AppLogger.LogPath, "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Hand);
			Shutdown();
		}
	}

	private static async Task PumpUiAsync(Window w)
	{
		await w.Dispatcher.InvokeAsync(() => { }, DispatcherPriority.Render);
		await Task.Delay(40);
	}

	private static async Task WaitForWindowReadyAsync(MainWindow main, StartupSplashWindow splash)
	{
		if (main.IsLoaded)
		{
			return;
		}
		var tcs = new TaskCompletionSource<bool>();
		void OnLoaded(object? s, RoutedEventArgs e)
		{
			main.Loaded -= OnLoaded;
			tcs.TrySetResult(true);
		}
		main.Loaded += OnLoaded;
		var deadline = DateTime.UtcNow.AddSeconds(90);
		double waitPct = 76.0;
		while (!tcs.Task.IsCompleted)
		{
			if (DateTime.UtcNow > deadline)
			{
				throw new TimeoutException("Main window took too long to load.");
			}
			waitPct = Math.Min(93.0, waitPct + 0.35);
			splash.SetProgress(waitPct, "Still loading…", "UI");
			await Task.Delay(50);
			await main.Dispatcher.InvokeAsync(() => { }, DispatcherPriority.Background);
		}
		await tcs.Task;
	}

	private static bool HasArg(string[] args, string flag)
	{
		return args.Any((string a) => a.Equals(flag, StringComparison.OrdinalIgnoreCase));
	}

	private static string? GetApplyQueueArg(string[] args)
	{
		for (int i = 0; i < args.Length; i++)
		{
			if (args[i].Equals("--apply-queue", StringComparison.OrdinalIgnoreCase) && i + 1 < args.Length)
			{
				return args[i + 1].Trim('"');
			}
			if (args[i].StartsWith("--apply-queue=", StringComparison.OrdinalIgnoreCase))
			{
				string text = args[i];
				int length = "--apply-queue=".Length;
				return text.Substring(length, text.Length - length).Trim('"');
			}
		}
		return null;
	}

	private static void RunApplyQueueMode(string queuePath, bool headless)
	{
		ApplyCompletionService.SetConfigRootFromQueue(queuePath);
		ApplyQueuePayload applyQueuePayload = AdminElevationService.LoadApplyQueue(queuePath);
		List<string> list = applyQueuePayload?.TweakIds ?? new List<string>();
		int num = Process.GetProcesses().Length;
		try
		{
			if (!AdminElevationService.IsAdministrator())
			{
				if (!headless)
				{
					MessageBox.Show("Elevated apply failed — not running as Administrator.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
				}
				ApplyCompletionService.WriteFailed("Not administrator", num, list.Count, list);
				return;
			}
			if (applyQueuePayload == null || list.Count == 0)
			{
				if (!headless)
				{
					MessageBox.Show("Apply queue missing or empty.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
				}
				ApplyCompletionService.WriteFailed("Empty queue", num, 0);
				return;
			}
			if (headless)
			{
				ApplyCompletionService.WriteRunning();
			}
			TweakExecutorService tweakExecutorService = new TweakExecutorService(new TerminalLogService());
			bool createRestorePoint = applyQueuePayload.CreateRestorePoint;
			bool preserveMonitorLayout = applyQueuePayload.PreserveMonitorLayout;
			bool restoreBrightnessAfterOpti = applyQueuePayload.RestoreBrightnessAfterOpti;
			tweakExecutorService.ApplyTweaksAsync(list, createRestorePoint, null, default(CancellationToken), preserveMonitorLayout, restoreBrightnessAfterOpti).GetAwaiter().GetResult();
			int num2 = Process.GetProcesses().Length;
			if (headless)
			{
				ApplyCompletionService.WriteSuccess(num, num2, list.Count, list);
				return;
			}
			ReadyForRestartWindow readyForRestartWindow = new ReadyForRestartWindow(list.Count, num, num2, "Your PC (elevated apply)");
			readyForRestartWindow.ShowDialog();
			if (readyForRestartWindow.WantsRestart)
			{
				RestartLaunchService.LaunchCountdownWindowAndExitApplication();
			}
			else if (readyForRestartWindow.WantsRevert)
			{
				tweakExecutorService.RevertSessionBackupsAsync().GetAwaiter().GetResult();
				MessageBox.Show("Apply was reverted (registry & services from this session).\n\nRemoved apps stay removed — use System Restore if needed.", "5s Tweaks — Reverted", MessageBoxButton.OK, MessageBoxImage.Asterisk);
			}
		}
		catch (Exception ex)
		{
			AppLogger.Write("Apply queue failed", ex);
			ApplyCompletionService.WriteFailed(ex.Message, num, list.Count, list);
			if (!headless)
			{
				MessageBox.Show("Apply failed:\n" + ex.Message, "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Hand);
			}
		}
		finally
		{
			ApplyCompletionService.ClearConfigRootOverride();
			if (!headless)
			{
				AdminElevationService.DeleteApplyQueue(queuePath);
			}
		}
	}

	protected override void OnExit(ExitEventArgs e)
	{
		AppShutdownService.PerformShutdown();
		ReleaseMutex();
		base.OnExit(e);
	}

	private static bool TryAcquireSingleInstance(string[] args)
	{
		if (args.Any((string a) => a.Equals("--force", StringComparison.OrdinalIgnoreCase)))
		{
			KillOtherInstances();
		}
		try
		{
			_mutex = new Mutex(initiallyOwned: true, "Global\\5sTweaks_SingleInstance_v34", out var createdNew);
			_mutexOwned = createdNew;
			if (createdNew)
			{
				return true;
			}
			if (TryFocusExistingInstance())
			{
				MessageBox.Show("5s Tweaks is already open — brought it to the front.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Asterisk);
				return false;
			}
			if (MessageBox.Show("5s Tweaks thinks another copy is still running.\n\nEnd the stuck copy and open again?", "5s Tweaks", MessageBoxButton.YesNo, MessageBoxImage.Question) != MessageBoxResult.Yes)
			{
				return false;
			}
			KillOtherInstances();
			ReleaseMutex();
			_mutex = new Mutex(initiallyOwned: true, "Global\\5sTweaks_SingleInstance_v34", out var createdNew2);
			_mutexOwned = createdNew2;
			return createdNew2;
		}
		catch (Exception ex)
		{
			AppLogger.Write("Mutex failed", ex);
			return true;
		}
	}

	private static void KillOtherInstances()
	{
		int id = Process.GetCurrentProcess().Id;
		Process[] processes = Process.GetProcesses();
		foreach (Process process in processes)
		{
			if (process.Id == id)
			{
				continue;
			}
			try
			{
				if (process.ProcessName.StartsWith("5sTweaks", StringComparison.OrdinalIgnoreCase))
				{
					process.Kill();
					process.WaitForExit(3000);
				}
			}
			catch
			{
			}
		}
	}

	private static void ReleaseMutex()
	{
		if (_mutex == null)
		{
			return;
		}
		try
		{
			if (_mutexOwned)
			{
				_mutex.ReleaseMutex();
			}
		}
		catch
		{
		}
		finally
		{
			_mutex.Dispose();
			_mutex = null;
			_mutexOwned = false;
		}
	}

	private static bool TryFocusExistingInstance()
	{
		int id = Process.GetCurrentProcess().Id;
		Process[] processes = Process.GetProcesses();
		foreach (Process process in processes)
		{
			if (process.Id == id)
			{
				continue;
			}
			try
			{
				if (process.ProcessName.StartsWith("5sTweaks", StringComparison.OrdinalIgnoreCase))
				{
					nint num = process.MainWindowHandle;
					if (num == IntPtr.Zero)
					{
						num = FindBestWindow(process.Id);
					}
					if (num != IntPtr.Zero)
					{
						ShowWindow(num, 9);
						SetForegroundWindow(num);
						return true;
					}
				}
			}
			catch
			{
			}
		}
		return false;
	}

	private static nint FindBestWindow(int pid)
	{
		nint found = IntPtr.Zero;
		EnumWindows(delegate(nint h, nint _)
		{
			GetWindowThreadProcessId(h, out var lpdwProcessId);
			if (lpdwProcessId != pid || !IsWindowVisible(h))
			{
				return true;
			}
			found = h;
			return false;
		}, IntPtr.Zero);
		return found;
	}

	[DllImport("user32.dll")]
	private static extern bool ShowWindow(nint hWnd, int nCmdShow);

	[DllImport("user32.dll")]
	private static extern bool SetForegroundWindow(nint hWnd);

	[DllImport("user32.dll")]
	private static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, nint lParam);

	[DllImport("user32.dll")]
	private static extern bool IsWindowVisible(nint hWnd);

	[DllImport("user32.dll")]
	private static extern uint GetWindowThreadProcessId(nint hWnd, out int lpdwProcessId);

	private static void OnDispatcherUnhandledException(object sender, DispatcherUnhandledExceptionEventArgs e)
	{
		AppLogger.Write("UI thread crash", e.Exception);
		MessageBox.Show("5s Tweaks hit an error:\n\n" + e.Exception.Message + "\n\nLog: " + AppLogger.LogPath, "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Hand);
		e.Handled = true;
	}

	private static void OnDomainUnhandledException(object sender, UnhandledExceptionEventArgs e)
	{
		if (e.ExceptionObject is Exception ex)
		{
			AppLogger.Write("Fatal crash", ex);
		}
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			base.Startup += Application_Startup;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/app.xaml", UriKind.Relative);
			Application.LoadComponent(this, resourceLocator);
		}
	}

	[STAThread]
	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public static void Main()
	{
		App app = new App();
		app.InitializeComponent();
		app.Run();
	}
}
