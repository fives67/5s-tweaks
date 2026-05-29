using System;
using System.CodeDom.Compiler;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Threading;
using System.Threading.Tasks;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Shapes;
using System.Windows.Threading;
using S5Tweaks.Models;
using S5Tweaks.Services;
using S5Tweaks.Windows;

namespace S5Tweaks;

public class MainWindow : Window, IComponentConnector
{
	private readonly AppState _state = new AppState();

	private readonly TerminalLogService _terminal = new TerminalLogService();

	private readonly TweakCatalogService _catalogSvc = new TweakCatalogService();

	private readonly SystemScanService _scanSvc = new SystemScanService();

	private readonly TweakExecutorService _executor;

	private readonly ProcessCountService _procSvc = new ProcessCountService();

	private readonly DiskCleanerService _diskCleaner = new DiskCleanerService();

	private readonly MemoryTrimService _memoryTrim = new MemoryTrimService();

	private readonly MemoryAutoGuardService _memoryGuard = new MemoryAutoGuardService();

	private readonly GpuDriverService _gpuDriver = new GpuDriverService();

	private readonly UserStateService _userStateSvc = new UserStateService();

	private readonly BiosGuideService _biosSvc = new BiosGuideService();

	private readonly FivemGuideService _fivemGuideSvc = new FivemGuideService();

	private readonly GtaFiveMSettingsService _gtaSettingsSvc = new GtaFiveMSettingsService();

	private readonly SafeApplyService _safeApply = new SafeApplyService();

	private readonly WindowsBuildTweakService _buildTweaks = new WindowsBuildTweakService();

	private readonly PersonalTipsService _tipsSvc = new PersonalTipsService();

	private readonly ThemeService _themeSvc = new ThemeService();

	private readonly BestPresetService _bestPreset = new BestPresetService();

	private readonly FullOptiPlanService _fullOptiPlan = new FullOptiPlanService();

	private readonly FullOptiSelectionService _fullOptiSelect = new FullOptiSelectionService();

	private readonly AppTutorialService _tutorialSvc = new AppTutorialService();

	private readonly NetworkProfileService _netSvc = new NetworkProfileService();

	private readonly AppliedTweaksService _appliedSvc = new AppliedTweaksService();

	private readonly OptimizationHealthService _healthSvc = new OptimizationHealthService();

	private readonly DisplayBrightnessService _displayBrightness = new DisplayBrightnessService();

	private NetworkProfile? _network;

	private HashSet<string> _appliedActiveIds = new HashSet<string>(StringComparer.OrdinalIgnoreCase);

	private TrayHostService? _tray;

	private bool _exitRequested;

	private GtaSettingsApplyResult? _lastGtaApply;

	private readonly Dictionary<string, bool> _selectedIds = new Dictionary<string, bool>(StringComparer.OrdinalIgnoreCase);

	private List<TweakItem> _catalogAll = new List<TweakItem>();

	private List<TweakItem> _catalogFiltered = new List<TweakItem>();

	private string _sidebarCategory = "(All Categories)";

	private bool _lastApplyNeedsReboot;

	private List<string> _pendingRebootIds = new List<string>();

	private bool _initialAutoSelectDone;

	private bool _restartFlowHandled;

	private DispatcherTimer? _applyWatchTimer;

	private DispatcherTimer? _selectionBannerTimer;

	private int _applyWatchBefore;

	private int _applyWatchTweakCount;

	private int _applyWatchTicks;

	private List<string> _lastAppliedIds = new List<string>();

	private DispatcherTimer? _livePulseTimer;

	private double _pulsePhase;

	private int _displayedProcessCount;

	private static readonly HashSet<string> AdvancedWarnIds = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
	{
		"vbs-disable", "memory-integrity-disable", "advanced-edge-remove", "advanced-onedrive-remove", "services-aggressive-tier", "services-ultra-trim-pack", "gpu-disable-mpo", "background-trim-moderate", "process-ultra-55-pack", "windows-update-lock-pack",
		"master-full-control-pack", "5s-unused-apps-pack", "5s-real-opti-pack", "5s-background-nuke-pack"
	};

	internal Canvas AmbientCanvas;

	internal Ellipse AmbientOrb1;

	internal Ellipse AmbientOrb2;

	internal Ellipse AmbientOrb3;

	internal Border SidebarAccentBar;

	internal TextBlock TxtDeviceHeader;

	internal Ellipse LogoPulseRing;

	internal TextBlock TxtVersion;

	internal ListBox NavList;

	internal Button BtnTheme;

	internal Button BtnScanTop;

	internal Border BadgeDevice;

	internal TextBlock TxtDeviceBadge;

	internal Border BadgeOptiHealth;

	internal TextBlock TxtOptiHealth;

	internal TextBlock TxtHeroSubtitle;

	internal TextBlock TxtBloatHud;

	internal TextBlock TxtKeepHud;

	internal TextBlock TxtLiveStatus;

	internal TextBlock TxtProcessExplain;

	internal TextBlock TxtOptiScore;

	internal TextBlock TxtProcessBig;

	internal Border ProcessBarFill;

	internal TextBlock TxtProcessGoal;

	internal Border SelectionBanner;

	internal TextBlock TxtSelectionCountBadge;

	internal TextBlock TxtSelectionSummary;

	internal WrapPanel SelectionChipsPanel;

	internal TextBlock TxtPageTitle;

	internal TextBlock TxtPageHint;

	internal ScrollViewer PageHome;

	internal TextBlock TxtAdminBanner;

	internal Border HeroCard;

	internal Button BtnFullOpti;

	internal Button BtnSingularityOnly;

	internal Button BtnQuickIntel;

	internal Button BtnReviewApply;

	internal TextBlock TxtBrightnessStatus;

	internal Slider SliderBrightness;

	internal TextBlock TxtBrightnessPercent;

	internal Button BtnBright25;

	internal Button BtnBright50;

	internal Button BtnBright75;

	internal Button BtnBright100;

	internal Button BtnBrightnessApply;

	internal Button BtnBrightnessFix;

	internal CheckBox ChkRestoreBrightnessAfterOpti;

	internal CheckBox ChkPreserveMonitorLayout;

	internal Button BtnProFortnite;

	internal Button BtnProFivem;

	internal Button BtnLaptopSilent;

	internal Button BtnApplyBig;

	internal TextBlock TxtSelectedCount;

	internal CheckBox ChkRestorePoint;

	internal CheckBox ChkAskBeforeDestructive;

	internal CheckBox ChkPreserveDisplay;

	internal CheckBox ChkAutoRestartAfterApply;

	internal CheckBox ChkRestartOnExit;

	internal Button BtnBestForPc;

	internal Button BtnBackgroundNuke;

	internal Button BtnOfficeOff;

	internal Button BtnCopilotOff;

	internal Button BtnEdgeOff;

	internal Button BtnRemoveUnused;

	internal TextBlock TxtWelcome;

	internal TextBlock TxtPendingReboot;

	internal Button BtnAppliedTweaks;

	internal Button BtnRevertAllApplied;

	internal Button BtnInstantApply;

	internal ScrollViewer PageTutorials;

	internal TextBlock TxtTutSpecCard;

	internal TextBlock TxtTutTarget;

	internal StackPanel TutorialStepsPanel;

	internal Button BtnTutMyPath;

	internal Button BtnTutMistakes;

	internal Button BtnTutApp;

	internal Button BtnTutPerformance;

	internal Button BtnTutServicesFix;

	internal Button BtnTutNvidia;

	internal Button BtnTutBios;

	internal TextBlock TxtTutBiosSub;

	internal Button BtnTutCpuPark;

	internal Button BtnTutProcesses;

	internal Button BtnTutLaptopSilent;

	internal Button BtnTutFivem;

	internal Button BtnTutBrave;

	internal Button BtnTutNvClean;

	internal ScrollViewer PageProcess;

	internal Button BtnProcessIntel;

	internal Button BtnRealOpti;

	internal Button BtnServiceAudit;

	internal Button BtnProcess42;

	internal Button BtnSpaceMax;

	internal Button BtnUnder10Quest;

	internal Button BtnProcess50;

	internal Button BtnLaptopSilentProcess;

	internal Button BtnSvcHostMega;

	internal Button BtnJunk;

	internal Button BtnSystem5s;

	internal ScrollViewer PageGaming;

	internal Button BtnProFortniteGaming;

	internal Button BtnProFivemGaming;

	internal Button BtnProValorant;

	internal Button BtnProApex;

	internal Button BtnProCs2;

	internal Button BtnProCod;

	internal Button BtnProRoblox;

	internal Button BtnFivem;

	internal Button BtnFortnite;

	internal Button BtnBottleneck;

	internal Button BtnGta;

	internal Button BtnGtaAudio;

	internal Button BtnFivemGuide;

	internal ScrollViewer PageMemory;

	internal TextBlock TxtMemoryHud;

	internal Button BtnMemFlush;

	internal Button BtnMemStandby;

	internal Button BtnMemMemreduct;

	internal ScrollViewer PageCpu;

	internal Button BtnCpuParkGame;

	internal Button BtnCpuParkQuiet;

	internal Button BtnCpuGuide;

	internal Button BtnLaptopDesktopCpu;

	internal ScrollViewer PageDisk;

	internal Button BtnDiskInsane;

	internal Button BtnDiskWindows;

	internal Button BtnDiskSpaceMax;

	internal ScrollViewer PageGpu;

	internal Button BtnNvidiaGuide;

	internal Button BtnNvidiaSafe;

	internal Button BtnNvidiaDriver;

	internal Button BtnLaptopDesktop;

	internal Button BtnDesktopMax;

	internal Button BtnBiosMaster;

	internal ScrollViewer PageNetwork;

	internal TextBlock TxtNetworkStatus;

	internal Button BtnNetFlatZero;

	internal Button BtnNetWifiZero;

	internal Button BtnNetEthernetZero;

	internal Button BtnNetEthernetOmega;

	internal Button BtnNetUltra;

	internal Button BtnNetZero;

	internal Button BtnLatency;

	internal Button BtnMouseKb;

	internal ScrollViewer PageApps;

	internal Button BtnKeepApps;

	internal Button BtnDiscord;

	internal Button BtnBrave;

	internal Button BtnCpuFix;

	internal TextBlock TxtPersonalTips;

	internal Grid PageTweaks;

	internal TextBox TxtSearch;

	internal ComboBox CmbCategory;

	internal ComboBox CmbRisk;

	internal ListBox LstSidebar;

	internal StackPanel TweakPanel;

	internal TextBlock TxtPinnedSelectionCount;

	internal Button BtnClearAllPinned;

	internal StackPanel PinnedSelectionPanel;

	internal Button BtnClearAll;

	internal Border LogPanel;

	internal Button BtnToggleLog;

	internal TextBox TxtLog;

	internal ProgressBar ProgressApply;

	internal TextBlock TxtProgress;

	internal TextBlock TxtBottomStatus;

	internal CheckBox ChkMinimizeToTray;

	internal Button BtnApply;

	internal Button BtnSafeApplyAll;

	internal Button BtnScan;

	private bool _contentLoaded;

	public MainWindow()
	{
		_executor = new TweakExecutorService(_terminal);
		try
		{
			InitializeComponent();
			Background = new SolidColorBrush(Color.FromRgb(0x0A, 0x0E, 0x0C));
		}
		catch (Exception ex)
		{
			AppLogger.Write("InitializeComponent failed", ex);
			MessageBox.Show("5s Tweaks could not load the window.\n\n" + ex.Message + "\n\nLog: " + AppLogger.LogPath, "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Hand);
			throw;
		}
		_terminal.OnLine += delegate(string line)
		{
			base.Dispatcher.BeginInvoke((Action)delegate
			{
				TxtLog.AppendText(line + Environment.NewLine);
				TxtLog.ScrollToEnd();
			});
		};
		base.Loaded += OnLoaded;
		base.Closing += OnClosing;
	}

	private void StartLivePulse()
	{
		_displayedProcessCount = _procSvc.GetProcessCount();
		_livePulseTimer = new DispatcherTimer
		{
			Interval = TimeSpan.FromMilliseconds(1200.0)
		};
		_livePulseTimer.Tick += LivePulse_Tick;
		_livePulseTimer.Start();
		_memoryGuard.Start();
		UpdateHealthUi();
		UpdateProcessIntelHud();
	}

	private void LivePulse_Tick(object? sender, EventArgs e)
	{
		_pulsePhase += 0.1;
		if ((int)(_pulsePhase * 3.0) % 3 == 0)
		{
			UpdateProcessIntelHud();
		}
		int processCount = _procSvc.GetProcessCount();
		if (processCount != _displayedProcessCount)
		{
			AnimateProcessBar(processCount);
			_displayedProcessCount = processCount;
		}
		if ((int)(_pulsePhase * 5.0) % 5 == 0)
		{
			UpdateHealthUi();
		}
		if (PageMemory?.Visibility == Visibility.Visible && (int)(_pulsePhase * 2.0) % 2 == 0)
		{
			RefreshMemoryHud(null);
		}
	}

	private void AnimateProcessBar(int proc)
	{
		TxtProcessBig.Text = proc.ToString();
		UpdateProcessMeter(proc);
		int num = 12;
		double num2 = Math.Clamp((220.0 - (double)proc) / (220.0 - (double)num), 0.05, 1.0);
		double toValue = Math.Max(24.0, num2 * 200.0);
		ProcessBarFill.BeginAnimation(FrameworkElement.WidthProperty, new DoubleAnimation(toValue, TimeSpan.FromMilliseconds(450.0))
		{
			EasingFunction = new QuadraticEase
			{
				EasingMode = EasingMode.EaseOut
			}
		});
	}

	private void UpdateProcessIntelHud()
	{
		if (TxtBloatHud == null || TxtKeepHud == null)
		{
			return;
		}
		try
		{
			ProcessAuditSummary processAuditSummary = ProcessAuditService.Scan();
			TxtBloatHud.Text = $"Bloat: {processAuditSummary.BloatCount}";
			TxtKeepHud.Text = $"Protected: {processAuditSummary.KeepCount}";
		}
		catch
		{
			TxtBloatHud.Text = "Bloat: —";
			TxtKeepHud.Text = "Protected: —";
		}
	}

	private void UpdateHealthUi()
	{
		if (TxtOptiHealth != null && BadgeOptiHealth != null)
		{
			SystemProfile? profile = _state.Profile;
			int targetIdle = ((profile != null && profile.IsLaptop) ? 45 : 35);
			OptiHealthReport bestReport = _healthSvc.GetBestReport(targetIdle);
			TxtOptiHealth.Text = _healthSvc.StatusLine(bestReport);
			if (TxtOptiScore != null)
			{
				TxtOptiScore.Text = $"HEALTH {bestReport.Score}% · {bestReport.Grade}";
			}
			Brush brush = ThemeBrush("BrushAccent");
			Brush brush2 = ThemeBrush("WarnAmber");
			Brush brush3 = ThemeBrush("BrushTextMuted");
			BadgeOptiHealth.BorderBrush = ((bestReport.Score >= 75) ? brush : ((bestReport.Score >= 55) ? brush2 : brush3));
			TxtOptiHealth.Foreground = ((bestReport.Score >= 75) ? brush : ((bestReport.Score >= 55) ? brush2 : brush3));
		}
	}

	private async Task RunAutoHealIfNeededAsync()
	{
		if (!AdminElevationService.IsAdministrator())
		{
			return;
		}
		int target = ((_state.Profile?.IsLaptop ?? false) ? 45 : 35);
		if (_healthSvc.AnalyzeLive(target).Score >= 82)
		{
			return;
		}
		WriteLog("[Engine] Auto-heal — 5s fixing your PC (no manual checks)…");
		TxtLiveStatus.Text = "Auto-healing… tamper · services · processes";
		try
		{
			await _executor.RunAutoHealAsync();
			UpdateHealthUi();
			OptiHealthReport optiHealthReport = _healthSvc.AnalyzeLive(target);
			WriteLog($"[Engine] Health {optiHealthReport.Score}% {optiHealthReport.Grade} · {optiHealthReport.ProcessCount} processes");
			TxtLiveStatus.Text = _healthSvc.StatusLine(optiHealthReport);
		}
		catch (Exception ex)
		{
			WriteLog("[Auto-heal] " + ex.Message);
		}
	}

	private void OnLoaded(object sender, RoutedEventArgs e)
	{
		try
		{
			base.Title = "5s Tweaks " + AppPaths.GetVersionDisplay();
			TxtVersion.Text = " " + AppPaths.GetVersionDisplay();
			_state.VersionDisplay = "5s Tweaks " + AppPaths.GetVersionDisplay();
			_catalogAll = _catalogSvc.LoadAll();
			UserState userState = _userStateSvc.Load();
			_themeSvc.Apply(userState.Theme, Application.Current.Resources);
			BtnTheme.Content = _themeSvc.ToggleLabel;
			WireEvents();
			WireGpuVendorGuideButtons();
			ApplyFriendlyNavLabels();
			InitFilters();
			LoadUserState();
			WriteLog("5s Tweaks " + _state.VersionDisplay + " — ready");
			WriteDebug($"Catalog: {_catalogAll.Count} tweaks | log file: {AppLogger.LogPath}");
			NavList.SelectionChanged += NavList_OnSelectionChanged;
			ShowNavPage("home");
			NavList.SelectedIndex = 0;
			UpdateAdminBanner();
			ReloadAppliedIds();
			RunSystemScan();
			RefreshBrightnessUi();
			RefreshTweakList();
			UpdatePendingRebootBanner();
			UpdateDeviceHeader();
			StartLivePulse();
			EnsureTrayIcon(showTip: true);
			RunAutoHealIfNeededAsync();
		}
		catch (Exception ex)
		{
			AppLogger.Write("MainWindow load failed", ex);
			MessageBox.Show("Failed to initialize UI.\n\n" + ex.Message + "\n\nLog: " + AppLogger.LogPath, "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Hand);
			Close();
		}
	}

	private void WireGpuVendorGuideButtons()
	{
		if (PageGpu?.Content is not StackPanel gpuStack)
		{
			return;
		}

		var wrap = new WrapPanel { Margin = new Thickness(0, 0, 0, 14) };

		var btnIntel = new Button
		{
			Content = "Intel GPU guide",
			Margin = new Thickness(0, 0, 8, 8),
			Padding = new Thickness(14, 8, 14, 8),
			Cursor = System.Windows.Input.Cursors.Hand
		};
		btnIntel.Click += (_, _) =>
		{
			new GpuVendorGuideWindow("Intel") { Owner = this }.ShowDialog();
		};

		var btnAmd = new Button
		{
			Content = "AMD GPU guide (3 steps)",
			Margin = new Thickness(0, 0, 8, 8),
			Padding = new Thickness(14, 8, 14, 8),
			Cursor = System.Windows.Input.Cursors.Hand
		};
		btnAmd.Click += (_, _) =>
		{
			new GpuVendorGuideWindow("AMD") { Owner = this }.ShowDialog();
		};

		var btnAmdReg = new Button
		{
			Content = "AMD TWEAKS",
			Margin = new Thickness(0, 0, 8, 8),
			Padding = new Thickness(16, 8, 16, 8),
			FontWeight = FontWeights.Bold,
			Cursor = System.Windows.Input.Cursors.Hand
		};
		try
		{
			btnAmdReg.Background = (Brush)FindResource("BrushAccent");
			btnAmdReg.Foreground = new SolidColorBrush(Color.FromRgb(0x06, 0x10, 0x08));
		}
		catch { /* theme optional */ }
		btnAmdReg.Click += (_, _) =>
		{
			var n = GpuAmdTweakService.ApplyRegistryTweaks();
			WriteLog(n > 0 ? $"[GPU] AMD registry: {n} values" : "[GPU] AMD registry: no adapter keys");
			MessageBox.Show(
				n > 0 ? $"AMD registry: {n} values set. Reboot if FPS acts odd." : "No AMD adapter keys found — use the visual guide.",
				"5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Information);
		};

		wrap.Children.Add(btnIntel);
		wrap.Children.Add(btnAmd);
		wrap.Children.Add(btnAmdReg);
		gpuStack.Children.Insert(0, wrap);

		var hint = new TextBlock
		{
			Text = "Open your vendor guide, match the screenshots, then AMD TWEAKS for tessellation + ULPS off.",
			TextWrapping = TextWrapping.Wrap,
			FontSize = 12,
			Foreground = (Brush)FindResource("BrushTextMuted"),
			Margin = new Thickness(0, 0, 0, 12)
		};
		gpuStack.Children.Insert(0, hint);

		if (!GpuGuideImageService.HasAllImages("Intel") || !GpuGuideImageService.HasAllImages("AMD"))
		{
			gpuStack.Children.Insert(0, new TextBlock
			{
				Text = "Tip: GPU screenshots load from the app folder. If a step says Missing, restart 5s Tweaks once after updating.",
				TextWrapping = TextWrapping.Wrap,
				Foreground = (Brush)FindResource("WarnAmber"),
				FontSize = 11,
				Margin = new Thickness(0, 0, 0, 8)
			});
		}
	}

	private void ApplyFriendlyNavLabels()
	{
		if (NavList == null)
		{
			return;
		}
		var friendly = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
		{
			["home"] = "① Start here",
			["tutorials"] = "How-to guides",
			["process"] = "Fewer processes",
			["memory"] = "Free RAM",
			["cpu"] = "CPU speed",
			["disk"] = "Disk cleanup",
			["gaming"] = "Game packs",
			["gpu"] = "GPU (Intel/AMD)",
			["network"] = "Network / ping",
			["apps"] = "Apps to keep",
			["tweaks"] = "All tweaks"
		};
		foreach (var item in NavList.Items.OfType<ListBoxItem>())
		{
			if (item.Tag is string tag && friendly.TryGetValue(tag, out string? label))
			{
				item.Content = label;
			}
		}
	}

	private void WireEvents()
	{
		BtnScan.Click += delegate
		{
			Scan();
		};
		BtnScanTop.Click += delegate
		{
			Scan();
		};
		BtnClearAll.Click += delegate
		{
			_selectedIds.Clear();
			RefreshTweakList();
			RefreshSelectionBanner();
			WriteLog("[Clear] Selection emptied");
		};
		BtnSpaceMax.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-space-max-pack"));
		};
		BtnApply.Click += async delegate
		{
			await ApplySelectedAsync();
		};
		BtnApplyBig.Click += async delegate
		{
			await ApplySelectedAsync();
		};
		BtnSafeApplyAll.Click += async delegate
		{
			await ApplySafeAllAsync();
		};
		BtnAppliedTweaks.Click += delegate
		{
			ShowAppliedTweaksWindow();
		};
		BtnRevertAllApplied.Click += async delegate
		{
			await RevertAllAppliedQuickAsync();
		};
		TxtSearch.TextChanged += delegate
		{
			RefreshTweakList();
		};
		CmbCategory.SelectionChanged += delegate
		{
			RefreshTweakList();
		};
		CmbRisk.SelectionChanged += delegate
		{
			RefreshTweakList();
		};
		LstSidebar.SelectionChanged += delegate
		{
			if (LstSidebar.SelectedItem is string text)
			{
				_sidebarCategory = text;
				CmbCategory.SelectedItem = text;
				RefreshTweakList();
			}
		};
		ChkRestartOnExit.Checked += delegate
		{
			UpdateRestartCheckboxStyle();
			SaveUserState();
		};
		ChkRestartOnExit.Unchecked += delegate
		{
			UpdateRestartCheckboxStyle();
			SaveUserState();
		};
		ChkRestorePoint.Checked += delegate
		{
			SaveUserState();
		};
		ChkRestorePoint.Unchecked += delegate
		{
			SaveUserState();
		};
		ChkAutoRestartAfterApply.Checked += delegate
		{
			SaveUserState();
		};
		ChkAutoRestartAfterApply.Unchecked += delegate
		{
			SaveUserState();
		};
		ChkRestoreBrightnessAfterOpti.Checked += delegate
		{
			SaveUserState();
		};
		ChkRestoreBrightnessAfterOpti.Unchecked += delegate
		{
			SaveUserState();
		};
		ChkPreserveMonitorLayout.Checked += delegate
		{
			SaveUserState();
		};
		ChkPreserveMonitorLayout.Unchecked += delegate
		{
			SaveUserState();
		};
		ChkAskBeforeDestructive.Checked += delegate
		{
			SaveUserState();
		};
		ChkAskBeforeDestructive.Unchecked += delegate
		{
			SaveUserState();
		};
		SliderBrightness.ValueChanged += delegate
		{
			UpdateBrightnessLabel();
		};
		BtnBrightnessApply.Click += async delegate
		{
			await ApplyBrightnessFromSliderAsync();
		};
		BtnBrightnessFix.Click += async delegate
		{
			await FixBrightnessControlAsync();
		};
		BtnBright25.Click += delegate
		{
			SetBrightnessSlider(25);
		};
		BtnBright50.Click += delegate
		{
			SetBrightnessSlider(50);
		};
		BtnBright75.Click += delegate
		{
			SetBrightnessSlider(75);
		};
		BtnBright100.Click += delegate
		{
			SetBrightnessSlider(100);
		};
		BtnProcess50.Click += delegate
		{
			ApplyProcess50();
		};
		BtnSvcHostMega.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-svchost-mega-pack"));
		};
		BtnJunk.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-junk-cleanup-pack"));
		};
		BtnSystem5s.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-system-pack"));
		};
		BtnFivem.Click += delegate
		{
			LoadProFivemPack();
		};
		BtnFortnite.Click += delegate
		{
			LoadProFortnitePack();
		};
		BtnBottleneck.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-bottleneck-pack"));
		};
		BtnGta.Click += async delegate
		{
			await ApplyGtaSettingsAsync();
		};
		BtnGtaAudio.Click += async delegate
		{
			await ApplySingleAsync("5s-gta-fivem-audio-repair-pack");
		};
		BtnFivemGuide.Click += delegate
		{
			ShowFivemGuide();
		};
		BtnNvidiaGuide.Click += delegate
		{
			NvidiaGuideWindow nvidiaGuideWindow = new NvidiaGuideWindow();
			nvidiaGuideWindow.Owner = this;
			nvidiaGuideWindow.ShowDialog();
		};
		BtnNvidiaDriver.Click += delegate
		{
			OpenDriverUpgradeWizard();
		};
		BtnNvidiaSafe.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-nvidia-safe-pack"));
		};
		BtnLaptopDesktop.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-laptop-desktop-feel-pack"));
		};
		BtnDesktopMax.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-desktop-max-pack"));
		};
		BtnCpuParkGame.Click += async delegate
		{
			await ApplySingleAsync("5s-cpu-park-gaming-pack");
		};
		BtnCpuParkQuiet.Click += async delegate
		{
			await ApplySingleAsync("5s-cpu-park-quiet-pack");
		};
		BtnCpuGuide.Click += delegate
		{
			if (_state.Profile == null)
			{
				RunSystemScan();
			}
			MessageBox.Show(CpuParkingGuideService.BuildForProfile(_state.Profile), "5s — CPU parking", MessageBoxButton.OK, MessageBoxImage.Asterisk);
		};
		BtnLaptopDesktopCpu.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-laptop-desktop-feel-pack"));
		};
		BtnMemFlush.Click += async delegate
		{
			await RunMemoryFlushUiAsync(MemoryFlushMode.Aggressive, "Flush MAX");
		};
		BtnMemStandby.Click += async delegate
		{
			await RunMemoryFlushUiAsync(MemoryFlushMode.Normal, "Standby clear");
		};
		BtnMemMemreduct.Click += async delegate
		{
			await RunMemoryFlushUiAsync(MemoryFlushMode.Aggressive, "Mem trim");
		};
		BtnDiskInsane.Click += async delegate
		{
			await ApplySingleAsync("5s-disk-insane-clean-pack");
		};
		BtnDiskWindows.Click += delegate
		{
			try
			{
				_diskCleaner.OpenWindowsDiskCleanup();
				TxtLiveStatus.Text = "Windows Disk Cleanup opened";
			}
			catch (Exception ex)
			{
				MessageBox.Show(ex.Message, "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
			}
		};
		BtnDiskSpaceMax.Click += async delegate
		{
			await ApplySingleAsync("5s-space-max-pack");
		};
		BtnUnder10Quest.Click += delegate
		{
			ApplyUnder10Quest();
		};
		BtnBiosMaster.Click += delegate
		{
			ShowBiosMaster();
		};
		BtnFullOpti.Click += delegate
		{
			LoadFullOptiForDevice();
		};
		BtnSingularityOnly.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-singularity-pack"));
		};
		BtnQuickIntel.Click += delegate
		{
			ShowProcessIntel();
		};
		BtnProFortnite.Click += delegate
		{
			LoadProFortnitePack();
		};
		BtnProFivem.Click += delegate
		{
			LoadProFivemPack();
		};
		BtnProFortniteGaming.Click += delegate
		{
			LoadProFortnitePack();
		};
		BtnProFivemGaming.Click += delegate
		{
			LoadProFivemPack();
		};
		BtnProValorant.Click += delegate
		{
			LoadProGamePack("Valorant", GamingPackSelectionService.GetProValorantForCatalog(_catalogAll), BtnProValorant);
		};
		BtnProApex.Click += delegate
		{
			LoadProGamePack("Apex", GamingPackSelectionService.GetProApexForCatalog(_catalogAll), BtnProApex);
		};
		BtnProCs2.Click += delegate
		{
			LoadProGamePack("CS2", GamingPackSelectionService.GetProCs2ForCatalog(_catalogAll), BtnProCs2);
		};
		BtnProCod.Click += delegate
		{
			LoadProGamePack("Call of Duty", GamingPackSelectionService.GetProCodForCatalog(_catalogAll), BtnProCod);
		};
		BtnProRoblox.Click += delegate
		{
			LoadProGamePack("Roblox", GamingPackSelectionService.GetProRobloxForCatalog(_catalogAll), BtnProRoblox);
		};
		BtnNetFlatZero.Click += async delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-network-flat-zero-pack"));
			await ApplySingleAsync("5s-network-flat-zero-pack");
		};
		BtnLaptopSilent.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-laptop-silent-whisper-pack"));
		};
		BtnLaptopSilentProcess.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-laptop-silent-whisper-pack"));
		};
		BtnProcess42.Click += delegate
		{
			ApplyProcess42();
		};
		BtnTutMyPath.Click += delegate
		{
			ShowPersonalizedTutorial(_tutorialSvc.GetPerformanceTitle(_state.Profile), _tutorialSvc.BuildPerformancePath(_state.Profile, GetProcessCount()));
		};
		BtnTutMistakes.Click += delegate
		{
			ShowPersonalizedTutorial(_tutorialSvc.GetMistakesTitle(_state.Profile), _tutorialSvc.BuildMistakesGuide(_state.Profile));
		};
		BtnTutApp.Click += delegate
		{
			ShowPersonalizedTutorial(_tutorialSvc.GetAppGuideTitle(_state.Profile), _tutorialSvc.BuildAppGuide(_state.Profile, GetProcessCount()));
		};
		BtnTutPerformance.Click += delegate
		{
			ShowPersonalizedTutorial(_tutorialSvc.GetPerformanceTitle(_state.Profile), _tutorialSvc.BuildPerformancePath(_state.Profile, GetProcessCount()));
		};
		BtnTutNvidia.Click += delegate
		{
			OpenNvidiaTutorial();
		};
		BtnTutBios.Click += delegate
		{
			ShowBiosMaster();
		};
		BtnTutCpuPark.Click += delegate
		{
			if (_state.Profile == null)
			{
				RunSystemScan();
			}
			ShowPersonalizedTutorial("CPU parking — your CPU", CpuParkingGuideService.BuildForProfile(_state.Profile));
		};
		BtnTutProcesses.Click += delegate
		{
			ShowPersonalizedTutorial(_tutorialSvc.GetProcessTitle(_state.Profile), _tutorialSvc.BuildProcessGuide(_state.Profile, GetProcessCount()));
		};
		BtnTutLaptopSilent.Click += delegate
		{
			ShowPersonalizedTutorial(_tutorialSvc.GetLaptopSilentTitle(_state.Profile), _tutorialSvc.BuildLaptopSilentGuide(_state.Profile));
		};
		BtnTutFivem.Click += delegate
		{
			ShowFivemGuide();
		};
		BtnTutBrave.Click += delegate
		{
			ShowBraveGuide();
		};
		BtnTutServicesFix.Click += delegate
		{
			if (_state.Profile == null)
			{
				RunSystemScan();
			}
			ServicesFixWindow servicesFixWindow = new ServicesFixWindow(_executor);
			servicesFixWindow.Owner = this;
			servicesFixWindow.ShowDialog();
		};
		BtnTutNvClean.Click += delegate
		{
			NvCleanstallGuideWindow nvCleanstallGuideWindow = new NvCleanstallGuideWindow(this);
			nvCleanstallGuideWindow.Owner = this;
			nvCleanstallGuideWindow.ShowDialog();
		};
		BtnReviewApply.Click += async delegate
		{
			await ApplySelectedAsync();
		};
		BtnToggleLog.Click += delegate
		{
			ToggleLogPanel();
		};
		BtnBestForPc.Click += delegate
		{
			LoadFullOptiForDevice();
		};
		BtnOfficeOff.Click += delegate
		{
			AddDestructiveSelection(new string[1] { "5s-office-annihilate-pack" }, "Removes Microsoft Office and Outlook completely (processes, services, Appx, Win32 uninstall).\n\nSteam, Discord, Brave, Cursor, and games stay protected.");
		};
		BtnCopilotOff.Click += delegate
		{
			AddDestructiveSelection(new string[1] { "5s-copilot-annihilate-pack" }, "Disables Copilot, Widgets, Bing feeds, and related background services.");
		};
		BtnEdgeOff.Click += delegate
		{
			AddDestructiveSelection(new string[2] { "5s-edge-annihilate-pack", "5s-edge-remove-complete-pack" }, "Removes Microsoft Edge browser, update services, and blocks reinstall.\n\nBrave becomes your browser. Discord/Cursor WebView2 may remain.");
		};
		BtnBackgroundNuke.Click += delegate
		{
			AddDestructiveSelection(new string[1] { "5s-background-nuke-pack" }, "Stops many background apps to lower process count.\n\nProtected: Discord, Brave, Cursor, Steam, games.");
		};
		BtnRemoveUnused.Click += delegate
		{
			AddDestructiveSelection(new string[1] { "5s-unused-apps-pack" }, "Uninstalls optional Store apps (Xbox, Copilot, etc.).\n\nYou will confirm again before Apply.");
		};
		BtnRealOpti.Click += delegate
		{
			AddDestructiveSelection(new string[1] { "5s-process-omniscient-pack" }, "Aggressive process trim for lowest idle count.\n\nKeep-list apps are never killed.");
		};
		BtnProcessIntel.Click += delegate
		{
			ShowProcessIntel();
		};
		BtnNetWifiZero.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlyArray<string>(new string[2] { "5s-network-laptop-zero-latency-pack", "5s-wifi-zero-ping-pack" }));
		};
		BtnServiceAudit.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-service-deep-audit-pack"));
		};
		BtnClearAllPinned.Click += delegate
		{
			_selectedIds.Clear();
			RefreshTweakList();
			RefreshSelectionBanner();
			WriteLog("[Selection] Cleared all tweaks");
		};
		BtnInstantApply.Click += delegate
		{
			InstallInstantApply();
		};
		BtnNetUltra.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-network-ultra-pack"));
		};
		BtnNetEthernetZero.Click += async delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlyArray<string>(new string[2] { "5s-ethernet-zero-ping-pack", "5s-ethernet-omega-pack" }));
			await ApplySingleAsync("5s-ethernet-zero-ping-pack");
		};
		BtnNetEthernetOmega.Click += async delegate
		{
			await ApplySingleAsync("5s-ethernet-omega-pack");
		};
		BtnNetZero.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-network-zero-ping-pack"));
		};
		BtnLatency.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-latency-pack"));
		};
		BtnMouseKb.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-mouse-keyboard-pack"));
		};
		BtnTheme.Click += delegate
		{
			ToggleTheme();
		};
		BtnKeepApps.Click += delegate
		{
			AppKeepListWindow appKeepListWindow = new AppKeepListWindow();
			appKeepListWindow.Owner = this;
			appKeepListWindow.ShowDialog();
		};
		BtnDiscord.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("discord-optimize-pack"));
		};
		BtnBrave.Click += delegate
		{
			ShowBraveGuide();
		};
		BtnCpuFix.Click += delegate
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("cpu-idle-fix-pack"));
		};
		base.StateChanged += OnStateChanged;
		void Scan()
		{
			RunSystemScan();
			RefreshTweakList();
		}
	}

	private void NavList_OnSelectionChanged(object sender, SelectionChangedEventArgs e)
	{
		if (PageHome != null && NavList.SelectedItem is ListBoxItem listBoxItem)
		{
			ShowNavPage((listBoxItem.Tag as string) ?? "home");
		}
	}

	private void ShowNavPage(string tag)
	{
		PageHome.Visibility = ((!(tag == "home")) ? Visibility.Collapsed : Visibility.Visible);
		PageTutorials.Visibility = ((!(tag == "tutorials")) ? Visibility.Collapsed : Visibility.Visible);
		PageProcess.Visibility = ((!(tag == "process")) ? Visibility.Collapsed : Visibility.Visible);
		PageMemory.Visibility = ((!(tag == "memory")) ? Visibility.Collapsed : Visibility.Visible);
		PageCpu.Visibility = ((!(tag == "cpu")) ? Visibility.Collapsed : Visibility.Visible);
		PageDisk.Visibility = ((!(tag == "disk")) ? Visibility.Collapsed : Visibility.Visible);
		PageGaming.Visibility = ((!(tag == "gaming")) ? Visibility.Collapsed : Visibility.Visible);
		PageGpu.Visibility = ((!(tag == "gpu")) ? Visibility.Collapsed : Visibility.Visible);
		PageNetwork.Visibility = ((!(tag == "network")) ? Visibility.Collapsed : Visibility.Visible);
		PageApps.Visibility = ((!(tag == "apps")) ? Visibility.Collapsed : Visibility.Visible);
		PageTweaks.Visibility = ((!(tag == "tweaks")) ? Visibility.Collapsed : Visibility.Visible);
		if (tag == "tutorials")
		{
			RefreshTutorialsPage();
		}
		if (tag == "network")
		{
			RefreshNetworkStatus();
		}
		if (tag == "memory")
		{
			RefreshMemoryHud(null);
		}
		(TxtPageTitle.Text, TxtPageHint.Text) = tag switch
		{
			"tutorials" => ("How-to guides", "Step-by-step for BIOS, Brave, FiveM, NVIDIA — open what you need"), 
			"process" => ("Fewer background apps", "Lowers process count — cold reboot after apply for best results"), 
			"memory" => ("Free RAM now", "Real standby purge — auto-silent above 65% while app is open"), 
			"cpu" => ("CPU responsiveness", "Gaming = unpark cores · Quiet mode = save power on laptop"), 
			"disk" => ("Disk cleanup", "Deep clean temp/junk — run before a big gaming session"), 
			"gaming" => ("Game packs", "Pick your game — Fortnite, FiveM, Valorant, etc."), 
			"gpu" => ("GPU setup", "Intel guide · AMD guide (3 pics) · AMD TWEAKS button for registry"), 
			"network" => ("Network & ping", "Best for gaming — use FLAT ZERO on Home or apply network pack here"), 
			"apps" => ("Apps to keep", "Tell 5s what NOT to remove — Steam, Discord, drivers, etc."), 
			"tweaks" => ("Every tweak", "Search by name — for advanced users only"), 
			_ => ("Start here", "1) Scan PC  2) Load recommended build  3) Review & Apply  4) Restart when asked"), 
		};
	}

	private void UpdateAdminBanner()
	{
		if (AdminElevationService.IsAdministrator())
		{
			TxtAdminBanner.Visibility = Visibility.Collapsed;
			BtnInstantApply.Visibility = Visibility.Collapsed;
		}
		else
		{
			TxtAdminBanner.Visibility = Visibility.Visible;
			TxtAdminBanner.Text = (AdminElevationService.IsElevatedTaskInstalled() ? "Instant apply is on — Apply runs without opening UAC each time." : "App opens without UAC. When you Apply, click Yes once — or enable instant apply below.");
			BtnInstantApply.Visibility = (AdminElevationService.IsElevatedTaskInstalled() ? Visibility.Collapsed : Visibility.Visible);
		}
	}

	private void InstallInstantApply()
	{
		if (AdminElevationService.TryInstallElevatedTask(out string message))
		{
			MessageBox.Show(message + "\n\nNote: Apply always shows the restart prompt in 5s Tweaks after UAC finishes.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Asterisk);
		}
		else
		{
			MessageBox.Show(message, "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
		}
		UpdateAdminBanner();
	}

	private void LoadFullOptiForDevice()
	{
		if (_state.Profile == null)
		{
			RunSystemScan();
		}
		_selectedIds.Clear();
		ClearAllModeCardHighlights();
		SetModeCardHighlighted(BtnFullOpti, on: true);
		IReadOnlyList<string> readOnlyList = _fullOptiSelect.BuildForProfile(_state.Profile, _catalogAll);
		AddToSelection(readOnlyList);
		TxtWelcome.Text = "";
		IReadOnlyList<string> source = _fullOptiSelect.BuildCompactBullets(_state.Profile, readOnlyList.Count);
		TxtLiveStatus.Text = $"Full opti — {readOnlyList.Count} tweaks (TRANSCEND v21, ESPORTS net, memory guard, drivers)";
		TxtPageHint.Text = string.Join(" · ", source.Take(3));
		WriteLog($"[FULL OPTI] {readOnlyList.Count} tweaks loaded");
		MessageBox.Show(
			$"Loaded {readOnlyList.Count} tweaks for your PC.\n\n" +
			"• TRANSCEND + bloat scrub + Win11 slim + pro perf\n" +
			"• Network ESPORTS + TURBO · memory guard · system polish\n" +
			"• NVIDIA driver upgrade is manual (GPU tab) — not in Full Opti\n\n" +
			"Review & Apply → accept UAC → cold reboot when done.",
			"Full opti ready",
			MessageBoxButton.OK,
			MessageBoxImage.Information);
		NavigateToTweaksPage();
		RefreshSelectionBanner();
	}

	private void LoadProFortnitePack()
	{
		LoadProGamePack("Fortnite", GamingPackSelectionService.GetProFortniteForCatalog(_catalogAll), BtnProFortnite, BtnProFortniteGaming);
	}

	private void LoadProFivemPack()
	{
		LoadProGamePack("FiveM", GamingPackSelectionService.GetProFivemForCatalog(_catalogAll), BtnProFivem, BtnProFivemGaming);
	}

	private void LoadProGamePack(string title, IReadOnlyList<string> ids, params Button[] highlight)
	{
		if (_state.Profile == null)
		{
			RunSystemScan();
		}
		ClearAllModeCardHighlights();
		for (int i = 0; i < highlight.Length; i++)
		{
			SetModeCardHighlighted(highlight[i], on: true);
		}
		AddToSelection(ids);
		TxtWelcome.Text = "PRO " + title + " — highlighted rows show what will apply. Run FULL OPTI first if you have not.";
		TxtLiveStatus.Text = $"PRO {title} — {ids.Count} tweaks selected";
		WriteLog($"[PRO {title}] {ids.Count} tweaks highlighted");
		NavigateToTweaksPage();
	}

	private void NavigateToTweaksPage()
	{
		for (int i = 0; i < NavList.Items.Count; i++)
		{
			if (NavList.Items[i] is ListBoxItem listBoxItem && listBoxItem.Tag as string == "tweaks")
			{
				NavList.SelectedIndex = i;
				break;
			}
		}
		ShowNavPage("tweaks");
		RefreshTweakList();
	}

	private void ClearAllModeCardHighlights()
	{
		foreach (Button modeCardButton in GetModeCardButtons())
		{
			SetModeCardHighlighted(modeCardButton, on: false);
		}
	}

	private IEnumerable<Button> GetModeCardButtons()
	{
		return new _003C_003Ez__ReadOnlyArray<Button>(new Button[21]
		{
			BtnProFortnite, BtnProFivem, BtnProFortniteGaming, BtnProFivemGaming, BtnProValorant, BtnProApex, BtnProCs2, BtnProCod, BtnProRoblox, BtnFullOpti,
			BtnLaptopSilent, BtnBrightnessFix, BtnBackgroundNuke, BtnEdgeOff, BtnRemoveUnused, BtnFortnite, BtnFivem, BtnNetUltra, BtnNetZero, BtnNetFlatZero,
			BtnLatency
		});
	}

	private static void SetModeCardHighlighted(Button btn, bool on)
	{
		if (on)
		{
			btn.BorderBrush = new SolidColorBrush(Color.FromRgb(94, 179, 140));
			btn.BorderThickness = new Thickness(2.0);
			btn.Background = new SolidColorBrush(Color.FromArgb(102, 94, 179, 140));
		}
		else
		{
			btn.ClearValue(Control.BorderBrushProperty);
			btn.ClearValue(Control.BorderThicknessProperty);
			btn.ClearValue(Control.BackgroundProperty);
		}
	}

	private int GetProcessCount()
	{
		return _procSvc.GetProcessCount();
	}

	private int GetThreadCount()
	{
		return _procSvc.GetThreadCount();
	}

	private void ShowPersonalizedTutorial(string title, string body)
	{
		if (_state.Profile == null)
		{
			RunSystemScan();
		}
		string specBanner = _tutorialSvc.BuildSpecBanner(_state.Profile, GetProcessCount());
		TutorialTextWindow tutorialTextWindow = new TutorialTextWindow(title, body, null, specBanner);
		tutorialTextWindow.Owner = this;
		tutorialTextWindow.ShowDialog();
	}

	public void OpenNvidiaTutorialPublic()
	{
		OpenNvidiaTutorial();
	}

	private void OpenDriverUpgradeWizard()
	{
		if (_state.Profile == null)
		{
			RunSystemScan();
		}
		string body = _gpuDriver.BuildUpgradeGuide(_state.Profile);
		GpuDriverInfo gpu = _gpuDriver.GetForProfile(_state.Profile);
		bool nvidia = gpu.Vendor.Contains("NVIDIA", StringComparison.OrdinalIgnoreCase);
		bool hasNv = GpuDriverService.ResolveNvCleanstallPath() != null;
		MessageBoxResult messageBoxResult = MessageBox.Show(
			body,
			"Driver upgrade — " + gpu.GpuName,
			(nvidia && hasNv) ? MessageBoxButton.YesNoCancel : MessageBoxButton.OKCancel,
			MessageBoxImage.Information);
		if (messageBoxResult == MessageBoxResult.Cancel)
		{
			return;
		}
		if (messageBoxResult == MessageBoxResult.Yes && nvidia && hasNv)
		{
			if (!_gpuDriver.LaunchNvCleanstall())
			{
				MessageBox.Show("NVCleanstall not found in Assets\\Tools.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Warning);
				return;
			}
			new NvCleanstallGuideWindow(this).ShowDialog();
			return;
		}
		if (nvidia)
		{
			GpuDriverService.OpenNvidiaDownloadPage(gpu.GpuName);
		}
		else if (gpu.Vendor.Contains("AMD", StringComparison.OrdinalIgnoreCase))
		{
			Process.Start(new ProcessStartInfo("https://www.amd.com/en/support/download/drivers.html") { UseShellExecute = true });
		}
		else
		{
			Process.Start(new ProcessStartInfo("https://www.intel.com/content/www/us/en/download-center/home.html") { UseShellExecute = true });
		}
	}

	private void OpenNvidiaTutorial()
	{
		if (_state.Profile == null)
		{
			RunSystemScan();
		}
		if (!_state.Profile.GpuVendor.Contains("NVIDIA", StringComparison.OrdinalIgnoreCase))
		{
			ShowPersonalizedTutorial("GPU guide — not NVIDIA", "Your GPU is: " + _state.Profile.GpuName + "\n\nUse AMD Adrenalin or Intel Arc control panel instead.\n\nAMD: Gaming → Global → Anti-Lag On, Chill Off when gaming.\nIntel: Max performance when plugged in.");
			return;
		}
		NvidiaGuideWindow nvidiaGuideWindow = new NvidiaGuideWindow();
		nvidiaGuideWindow.Owner = this;
		nvidiaGuideWindow.ShowDialog();
	}

	private void RefreshTutorialsPage()
	{
		if (_state.Profile == null)
		{
			return;
		}
		SystemProfile profile = _state.Profile;
		int processCount = GetProcessCount();
		TxtTutSpecCard.Text = _tutorialSvc.BuildSpecBanner(profile, processCount);
		TxtTutTarget.Text = ((processCount <= 35) ? $"✓ Pro gamer zone ({processCount} processes)." : $"→ After FULL OPTI + reboot: aim {12}–{35} idle (now {processCount}).");
		BtnTutNvidia.Visibility = ((!profile.GpuVendor.Contains("NVIDIA", StringComparison.OrdinalIgnoreCase)) ? Visibility.Collapsed : Visibility.Visible);
		BtnTutLaptopSilent.Visibility = ((!profile.IsLaptop) ? Visibility.Collapsed : Visibility.Visible);
		TutorialStepsPanel.Children.Clear();
		foreach (TutorialStep item in _tutorialSvc.BuildInteractiveSteps(profile))
		{
			Border element = new Border
			{
				Background = ThemeBrush("BrushCard"),
				BorderBrush = ThemeBrush("BrushBorder"),
				BorderThickness = new Thickness(1.0),
				CornerRadius = new CornerRadius(10.0),
				Padding = new Thickness(14.0, 10.0, 14.0, 10.0),
				Margin = new Thickness(0.0, 0.0, 0.0, 8.0),
				Child = BuildTutorialStepRow(item)
			};
			TutorialStepsPanel.Children.Add(element);
		}
	}

	private UIElement BuildTutorialStepRow(TutorialStep step)
	{
		Grid grid = new Grid();
		grid.ColumnDefinitions.Add(new ColumnDefinition
		{
			Width = new GridLength(1.0, GridUnitType.Star)
		});
		grid.ColumnDefinitions.Add(new ColumnDefinition
		{
			Width = GridLength.Auto
		});
		StackPanel stackPanel = new StackPanel();
		stackPanel.Children.Add(new TextBlock
		{
			Text = step.Title,
			FontWeight = FontWeights.SemiBold,
			FontSize = 13.0,
			Foreground = ThemeBrush("BrushText")
		});
		stackPanel.Children.Add(new TextBlock
		{
			Text = step.Detail,
			TextWrapping = TextWrapping.Wrap,
			FontSize = 11.0,
			Foreground = ThemeBrush("BrushTextMuted"),
			Margin = new Thickness(0.0, 4.0, 0.0, 0.0)
		});
		Grid.SetColumn(stackPanel, 0);
		grid.Children.Add(stackPanel);
		if (step.Action != TutorialAction.None)
		{
			Button button = new Button
			{
				Content = step.ButtonLabel,
				Style = (Style)FindResource("GhostBtn"),
				Margin = new Thickness(12.0, 0.0, 0.0, 0.0),
				VerticalAlignment = VerticalAlignment.Center,
				Cursor = Cursors.Hand
			};
			button.Click += delegate
			{
				RunTutorialAction(step.Action);
			};
			Grid.SetColumn(button, 1);
			grid.Children.Add(button);
		}
		return grid;
	}

	private void RunTutorialAction(TutorialAction action)
	{
		if (_state.Profile == null)
		{
			RunSystemScan();
		}
		switch (action)
		{
		case TutorialAction.Scan:
			RunSystemScan();
			RefreshTutorialsPage();
			TxtLiveStatus.Text = "Scan complete — check your process count above";
			break;
		case TutorialAction.LoadFullOpti:
			NavList.SelectedIndex = 0;
			LoadFullOptiForDevice();
			TxtLiveStatus.Text = "FULL OPTI loaded — tap Review & apply on Home";
			break;
		case TutorialAction.GoHomeApply:
			NavList.SelectedIndex = 0;
			TxtLiveStatus.Text = "Tap APPLY SELECTED or Review & apply when ready";
			break;
		case TutorialAction.LoadLaptopSilent:
			NavList.SelectedIndex = 0;
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-laptop-silent-whisper-pack"));
			TxtLiveStatus.Text = "SILENT pack queued — apply when browsing (not gaming)";
			break;
		case TutorialAction.OpenNvidiaGuide:
			OpenNvidiaTutorial();
			break;
		case TutorialAction.OpenAmdNote:
			ShowPersonalizedTutorial("AMD GPU — your card", "GPU: " + _state.Profile.GpuName + "\n\n1. Open AMD Software: Adrenalin\n2. Gaming → Global Graphics\n3. Radeon Anti-Lag: Enabled\n4. Radeon Chill: Disabled when gaming\n5. Texture filtering: Performance\n6. Wait for Vertical Refresh: Off unless tearing bothers you");
			break;
		case TutorialAction.GoGaming:
		{
			ShowNavPage("gaming");
			for (int i = 0; i < NavList.Items.Count; i++)
			{
				if (NavList.Items[i] is ListBoxItem listBoxItem && listBoxItem.Tag as string == "gaming")
				{
					NavList.SelectedIndex = i;
					break;
				}
			}
			TxtLiveStatus.Text = "Pick PRO Fortnite or PRO FiveM — after FULL OPTI + reboot";
			break;
		}
		case TutorialAction.OpenMistakes:
			ShowPersonalizedTutorial(_tutorialSvc.GetMistakesTitle(_state.Profile), _tutorialSvc.BuildMistakesGuide(_state.Profile));
			break;
		case TutorialAction.OpenNvCleanstall:
			OpenDriverUpgradeWizard();
			break;
		case TutorialAction.OpenDriverUpgrade:
			OpenDriverUpgradeWizard();
			break;
		}
		RefreshTweakList();
	}

	private void ApplyProcess42()
	{
		AddToSelection(new _003C_003Ez__ReadOnlyArray<string>(new string[2] { "restore-point", "5s-process-real-opti-pack" }));
		TxtWelcome.Text = "";
		MessageBox.Show($"REAL process OPTI:\n• Hard-disables 150+ services (persists after reboot)\n\nCold reboot required.\nTarget idle ~{12}–{35}. Do NOT run Restore services in Tutorials.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Asterisk);
	}

	private void ApplyProcess50()
	{
		AddToSelection(new _003C_003Ez__ReadOnlyArray<string>(new string[2] { "restore-point", "5s-process-50-pack" }));
		TxtWelcome.Text = "5s Process 50 added. Apply → restart → scan again.";
		MessageBox.Show("Process 50 trim:\n• SvcHost mega + services + background\n\nFor lowest count use UNDER 10 QUEST instead.\nReboot required.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Asterisk);
	}

	private void ApplyUnder10Quest()
	{
		AddToSelection(new _003C_003Ez__ReadOnlyArray<string>(new string[2] { "restore-point", "5s-under-10-quest-pack" }));
		MessageBox.Show($"UNDER 10 QUEST — maximum trim:\n\n• UNDER 50 REAL + elite process packs + SvcHost merge\n• Windows always needs core processes — realistic idle target ~{12}–{35} after a cold reboot\n• Apply as Administrator → cold reboot (shutdown, then power on)\n\n" + "Do NOT run Restore services afterward.", "5s Tweaks — UNDER 10 QUEST", MessageBoxButton.OK, MessageBoxImage.Exclamation);
	}

	private void UpdatePendingRebootBanner()
	{
		UserState userState = _userStateSvc.Load();
		if (userState.PendingReboot || _lastApplyNeedsReboot)
		{
			TxtPendingReboot.Visibility = Visibility.Visible;
			TxtPendingReboot.Text = "Restart recommended — enable「Restart when I close」on Home, apply, then close 5s Tweaks.";
			_lastApplyNeedsReboot = userState.PendingReboot || _lastApplyNeedsReboot;
			_pendingRebootIds = ((userState.PendingRebootTweakIds.Count > 0) ? userState.PendingRebootTweakIds : _pendingRebootIds);
		}
		else
		{
			TxtPendingReboot.Visibility = Visibility.Collapsed;
		}
	}

	private void ToggleTheme()
	{
		_themeSvc.Toggle(Application.Current.Resources);
		BtnTheme.Content = _themeSvc.ToggleLabel;
		UserState userState = _userStateSvc.Load();
		userState.Theme = _themeSvc.Current;
		_userStateSvc.Save(userState);
		base.Background = (Brush)FindResource("BrushBgDark");
		base.Foreground = (Brush)FindResource("BrushText");
		RefreshTweakList();
	}

	private Brush ThemeBrush(string key)
	{
		return (Brush)FindResource(key);
	}

	private void ShowProcessIntel()
	{
		ProcessAuditWindow processAuditWindow = new ProcessAuditWindow(ProcessAuditService.Scan())
		{
			Owner = this
		};
		if (processAuditWindow.ShowDialog() != true)
		{
			return;
		}
		if (processAuditWindow.AddOmniscientToQueue)
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("5s-process-omniscient-pack"));
			WriteLog("[Process INTEL] Added OMNISCIENT trim to apply queue.");
		}
		if (processAuditWindow.RequestKillBloat)
		{
			if (!AdminElevationService.IsAdministrator())
			{
				MessageBox.Show("Kill bloat needs Administrator.\n\nRight-click 5s Tweaks → Run as administrator, then try again.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
			}
			else
			{
				ApplySingleAsync("5s-process-omniscient-pack");
			}
		}
	}

	private void ShowBiosMaster()
	{
		if (_state.Profile == null)
		{
			RunSystemScan();
		}
		BiosGuideWindow biosGuideWindow = new BiosGuideWindow(_biosSvc.BuildDeviceOnlyGuide(_state.Profile))
		{
			Owner = this
		};
		if (MessageBox.Show($"BIOS guide is ONLY for this PC:\n{_state.Profile.Manufacturer} {_state.Profile.Model}\n\nDo FULL OPTI + reboot first, then BIOS.\n\nOpen your device guide?", "5s Tweaks — BIOS (this device only)", MessageBoxButton.YesNo, MessageBoxImage.Exclamation) == MessageBoxResult.Yes)
		{
			biosGuideWindow.ShowDialog();
		}
	}

	private void UpdateProcessMeter(int proc)
	{
		int threadCount = GetThreadCount();
		TxtProcessBig.Text = proc.ToString();
		bool isLaptop = _state.Profile?.IsLaptop ?? false;
		TxtProcessGoal.Text = _procSvc.TargetHint(proc, isLaptop) + ((threadCount > 0) ? $"\nThreads: {threadCount}" : "");
		int num = 12;
		double num2 = Math.Clamp((220.0 - (double)proc) / (220.0 - (double)num), 0.05, 1.0);
		ProcessBarFill.Width = Math.Max(24.0, num2 * 200.0);
		TxtLiveStatus.Text = ((proc <= num + 5) ? $"Pro zone — {proc} processes" : ((proc <= 35) ? $"Strong — {proc}" : ((proc <= 55) ? $"OK with apps — {proc}" : $"Run FULL OPTI → reboot (now {proc})")));
		TxtProcessExplain.Text = ((proc > 35) ? "5s verifies health automatically — badge shows MAXED when optimized. Universal MAX as Admin → shutdown → power on." : "Health verified. Keep Brave only for lowest process count.");
		if (PageTutorials.Visibility == Visibility.Visible)
		{
			RefreshTutorialsPage();
		}
	}

	private async void ShowBraveGuide()
	{
		BraveGuideWindow braveGuideWindow = new BraveGuideWindow();
		braveGuideWindow.Owner = this;
		braveGuideWindow.ShowDialog();
		if (braveGuideWindow.ApplyBraveTweaksRequested)
		{
			AddToSelection(new _003C_003Ez__ReadOnlySingleElementList<string>("brave-switch-pack"));
			await ApplySingleAsync("brave-switch-pack");
		}
	}

	private void EnsureTrayIcon(bool showTip = false)
	{
		if (_tray == null)
		{
			_tray = new TrayHostService(
				this,
				_terminal,
				() => _exitRequested = true,
				() => _memoryTrim.FlushAsync(MemoryFlushMode.SilentAuto));
			AppShutdownService.RegisterTrayDispose(() =>
			{
				_tray?.Dispose();
				_tray = null;
			});
		}
		_tray.EnsureVisible();
		if (showTip)
		{
			_tray.ShowBalloon("5s Tweaks", "Running — find the 5s icon in the hidden icons arrow (^) near the clock.", System.Windows.Forms.ToolTipIcon.Info);
		}
	}

	private void OnStateChanged(object? sender, EventArgs e)
	{
		if (ChkMinimizeToTray.IsChecked == true && base.WindowState == WindowState.Minimized)
		{
			EnsureTrayIcon();
			_tray?.ShowInTray();
		}
	}

	private void AddToSelection(IEnumerable<string> ids)
	{
		int num = 0;
		List<string> list = new List<string>();
		foreach (string id in ids)
		{
			bool value;
			if (!_catalogAll.Any((TweakItem t) => t.Id.Equals(id, StringComparison.OrdinalIgnoreCase)))
			{
				WriteDebug("Pack not in catalog (skipped): " + id);
			}
			else if (!_selectedIds.TryGetValue(id, out value) || !value)
			{
				_selectedIds[id] = true;
				num++;
				list.Add(id);
			}
		}
		RefreshTweakList();
		RefreshSelectionBanner();
		if (num > 0)
		{
			WriteDebug($"Selected +{num}: {string.Join(", ", list)} (total {GetSelectedIds().Count})");
		}
	}

	private void ScheduleSelectionBannerRefresh()
	{
		if (_selectionBannerTimer == null)
		{
			_selectionBannerTimer = new DispatcherTimer
			{
				Interval = TimeSpan.FromMilliseconds(120.0)
			};
		}
		_selectionBannerTimer.Stop();
		_selectionBannerTimer.Tick -= SelectionBannerTimer_Tick;
		_selectionBannerTimer.Tick += SelectionBannerTimer_Tick;
		_selectionBannerTimer.Start();
	}

	private void SelectionBannerTimer_Tick(object? sender, EventArgs e)
	{
		_selectionBannerTimer?.Stop();
		RefreshSelectionBannerCore();
	}

	private void RefreshSelectionBanner()
	{
		ScheduleSelectionBannerRefresh();
	}

	private void RefreshSelectionBannerCore()
	{
		if (SelectionBanner == null || TxtSelectionSummary == null || SelectionChipsPanel == null)
		{
			return;
		}
		List<string> selectedIds = GetSelectedIds();
		RefreshPinnedSelectionPanel(selectedIds);
		if (selectedIds.Count == 0)
		{
			SelectionBanner.Visibility = Visibility.Collapsed;
			return;
		}
		SelectionBanner.Visibility = Visibility.Visible;
		if (TxtSelectionCountBadge != null)
		{
			TxtSelectionCountBadge.Text = $"{selectedIds.Count} selected";
		}
		TxtSelectionSummary.Text = SelectionDisplayService.BuildSummary(selectedIds, _catalogAll);
		SelectionChipsPanel.Children.Clear();
		int num = 0;
		foreach (string id in selectedIds)
		{
			if (num >= 6)
			{
				break;
			}
			TweakItem tweakItem = _catalogAll.FirstOrDefault((TweakItem t) => t.Id.Equals(id, StringComparison.OrdinalIgnoreCase));
			if (tweakItem != null)
			{
				SelectionChipsPanel.Children.Add(CreateSelectionChip(tweakItem));
				num++;
			}
		}
		if (selectedIds.Count > 6)
		{
			SelectionChipsPanel.Children.Add(new TextBlock
			{
				Text = $"+{selectedIds.Count - 6} more → see All tweaks panel",
				FontSize = 11.0,
				Foreground = ThemeBrush("BrushTextMuted"),
				Margin = new Thickness(4.0, 4.0, 0.0, 0.0),
				VerticalAlignment = VerticalAlignment.Center
			});
		}
	}

	private Border CreateSelectionChip(TweakItem item)
	{
		return new Border
		{
			Background = ThemeBrush("BrushBgElevated"),
			BorderBrush = ThemeBrush("BrushBorder"),
			BorderThickness = new Thickness(1.0),
			CornerRadius = new CornerRadius(6.0),
			Padding = new Thickness(8.0, 4.0, 8.0, 4.0),
			Margin = new Thickness(0.0, 0.0, 6.0, 4.0),
			Child = new TextBlock
			{
				Text = SelectionDisplayService.FriendlyName(item),
				FontSize = 11.0,
				Foreground = ThemeBrush("BrushText")
			}
		};
	}

	private void RefreshPinnedSelectionPanel(IReadOnlyList<string> ids)
	{
		if (PinnedSelectionPanel == null || TxtPinnedSelectionCount == null)
		{
			return;
		}
		TxtPinnedSelectionCount.Text = ((ids.Count == 0) ? "0" : ids.Count.ToString());
		PinnedSelectionPanel.Children.Clear();
		foreach (string id in ids)
		{
			TweakItem item = _catalogAll.FirstOrDefault((TweakItem t) => t.Id.Equals(id, StringComparison.OrdinalIgnoreCase));
			if (item == null)
			{
				continue;
			}
			Border border = new Border
			{
				Background = ThemeBrush("BrushRow"),
				BorderBrush = ThemeBrush("BrushBorder"),
				BorderThickness = new Thickness(1.0),
				CornerRadius = new CornerRadius(8.0),
				Padding = new Thickness(8.0, 6.0, 8.0, 6.0),
				Margin = new Thickness(0.0, 0.0, 0.0, 6.0),
				Cursor = Cursors.Hand,
				Tag = item.Id
			};
			Grid grid = new Grid();
			grid.ColumnDefinitions.Add(new ColumnDefinition
			{
				Width = new GridLength(1.0, GridUnitType.Star)
			});
			grid.ColumnDefinitions.Add(new ColumnDefinition
			{
				Width = GridLength.Auto
			});
			TextBlock element = new TextBlock
			{
				Text = item.Name,
				FontSize = 11.0,
				TextWrapping = TextWrapping.Wrap,
				Foreground = ThemeBrush("BrushText")
			};
			Grid.SetColumn(element, 0);
			grid.Children.Add(element);
			Button button = new Button
			{
				Content = "×",
				Style = (Style)FindResource("GhostBtn"),
				Padding = new Thickness(6.0, 0.0, 6.0, 0.0),
				Margin = new Thickness(6.0, 0.0, 0.0, 0.0),
				Tag = item.Id,
				ToolTip = "Remove from selection"
			};
			button.Click += delegate
			{
				_selectedIds[item.Id] = false;
				UpdateSelectedCount();
				RefreshSelectionBanner();
				RefreshTweakList();
			};
			Grid.SetColumn(button, 1);
			grid.Children.Add(button);
			border.Child = grid;
			border.MouseLeftButtonUp += delegate(object _, MouseButtonEventArgs e)
			{
				if (!(e.OriginalSource is Button))
				{
					_selectedIds[item.Id] = false;
					UpdateSelectedCount();
					RefreshSelectionBanner();
					RefreshTweakList();
				}
			};
			PinnedSelectionPanel.Children.Add(border);
		}
		if (ids.Count == 0)
		{
			PinnedSelectionPanel.Children.Add(new TextBlock
			{
				Text = "Select tweaks on the left — they stay visible here.",
				TextWrapping = TextWrapping.Wrap,
				FontSize = 11.0,
				Foreground = ThemeBrush("BrushTextMuted")
			});
		}
	}

	private void AddPresetToSelection(string profileName, string label)
	{
		if (_state.Profile == null)
		{
			RunSystemScan();
		}
		List<string> profileIdsExtended = _catalogSvc.GetProfileIdsExtended(_catalogAll, profileName, _state.Profile);
		AddToSelection(profileIdsExtended);
		WriteLog($"[+] {label}: +{profileIdsExtended.Count} tweaks");
	}

	private void AddGameToSelection(string gameId)
	{
		GameProfileInfo gameProfileInfo = GameProfileService.Profiles.FirstOrDefault((GameProfileInfo p) => p.Id.Equals(gameId, StringComparison.OrdinalIgnoreCase));
		if (gameProfileInfo != null)
		{
			AddToSelection(gameProfileInfo.TweakIds);
			WriteLog($"[+] {gameProfileInfo.Title}: +{gameProfileInfo.TweakIds.Count} tweaks");
		}
	}

	private void ApplyFivemComplete()
	{
		if (_state.Profile == null)
		{
			RunSystemScan();
		}
		List<string> list = GameProfileService.FivemAllTweakIds.Where((string id) => _catalogAll.Any((TweakItem t) => t.Id.Equals(id, StringComparison.OrdinalIgnoreCase))).ToList();
		AddToSelection(list);
		TxtWelcome.Text = $"FiveM quiet-insane: {list.Count} tweaks added ({GetSelectedIds().Count} total). Plug charger → GTA graphics → Apply → guide.";
		TxtLiveStatus.Text = "FiveM mode ready — no core-parking (keeps fans quieter)";
		WriteLog("[FiveM] Quiet + insane pack added (no fan-scream CPU tweaks)");
	}

	private void ShowBiosGuide()
	{
		if (_state.Profile == null)
		{
			RunSystemScan();
		}
		BiosGuideWindow biosGuideWindow = new BiosGuideWindow(_biosSvc.BuildGuide(_state.Profile))
		{
			Owner = this
		};
		if (MessageBox.Show("BIOS guide includes how much faster you can expect (XMP + 5s software).\n\nOpen guide? (read gains section first)", "5s Tweaks — BIOS", MessageBoxButton.YesNo, MessageBoxImage.Exclamation) == MessageBoxResult.Yes)
		{
			biosGuideWindow.ShowDialog();
		}
	}

	private void InitFilters()
	{
		CmbCategory.Items.Add("(All Categories)");
		CmbRisk.Items.Add("(All Risks)");
		LstSidebar.Items.Add("(All Categories)");
		foreach (string category in _catalogSvc.GetCategories(_catalogAll))
		{
			CmbCategory.Items.Add(category);
			LstSidebar.Items.Add(category);
		}
		string[] array = new string[3] { "Safe", "Moderate", "Advanced" };
		foreach (string newItem in array)
		{
			CmbRisk.Items.Add(newItem);
		}
		CmbCategory.SelectedIndex = 0;
		CmbRisk.SelectedIndex = 0;
		LstSidebar.SelectedIndex = 0;
	}

	private void LoadUserState()
	{
		UserState userState = _userStateSvc.Load();
		ChkRestorePoint.IsChecked = userState.CreateRestorePoint;
		ChkPreserveMonitorLayout.IsChecked = userState.PreserveMonitorLayout;
		ChkRestoreBrightnessAfterOpti.IsChecked = userState.RestoreBrightnessAfterOpti;
		ChkPreserveDisplay.IsChecked = userState.PreserveMonitorLayout;
		ChkAutoRestartAfterApply.IsChecked = userState.AutoRestartAfterApply;
		ChkAskBeforeDestructive.IsChecked = userState.AskBeforeDestructiveActions;
		ChkRestartOnExit.IsChecked = userState.RestartOnExit;
		_lastApplyNeedsReboot = userState.PendingReboot;
		_pendingRebootIds = userState.PendingRebootTweakIds;
		UpdateRestartCheckboxStyle();
	}

	private void SaveUserState()
	{
		UserState userState = _userStateSvc.Load();
		userState.CreateRestorePoint = ChkRestorePoint.IsChecked == true;
		userState.PreserveMonitorLayout = ChkPreserveMonitorLayout.IsChecked == true;
		userState.RestoreBrightnessAfterOpti = ChkRestoreBrightnessAfterOpti.IsChecked == true;
		userState.PreserveDisplayUserPrefs = userState.PreserveMonitorLayout;
		userState.AutoRestartAfterApply = ChkAutoRestartAfterApply.IsChecked == true;
		userState.AskBeforeDestructiveActions = ChkAskBeforeDestructive.IsChecked != false;
		userState.RestartOnExit = ChkRestartOnExit.IsChecked == true;
		userState.Theme = _themeSvc.Current;
		userState.PendingReboot = _lastApplyNeedsReboot;
		userState.PendingRebootTweakIds = _pendingRebootIds;
		_userStateSvc.Save(userState);
	}

	private bool WantsAutoRestartAfterApply()
	{
		return ChkAutoRestartAfterApply.IsChecked == true;
	}

	private void PersistPendingReboot()
	{
		SaveUserState();
		UpdatePendingRebootBanner();
	}

	private async Task ApplyGtaSettingsAsync()
	{
		if (_state.Profile == null)
		{
			RunSystemScan();
		}
		if (MessageBox.Show("Close FiveM and GTA V completely.\n\n5s Tweaks will patch your GTA settings.xml for max FiveM FPS (backup saved).\n\nContinue?", "5s Tweaks — GTA auto settings", MessageBoxButton.YesNo, MessageBoxImage.Question) != MessageBoxResult.Yes)
		{
			return;
		}
		BtnGta.IsEnabled = false;
		try
		{
			_lastGtaApply = _gtaSettingsSvc.ApplyForProfile(_state.Profile);
			WriteLog(_lastGtaApply.Success ? ("[GTA] " + _lastGtaApply.Message) : ("[GTA] " + _lastGtaApply.Message));
			if (_lastGtaApply.Success)
			{
				if (MessageBox.Show(_lastGtaApply.Message + "\n\nOpen your personalized FiveM FPS guide for ESC menu + GPU panel steps?", "5s Tweaks — GTA settings applied", MessageBoxButton.YesNo, MessageBoxImage.Asterisk) == MessageBoxResult.Yes)
				{
					ShowFivemGuide();
				}
			}
			else
			{
				MessageBox.Show(_lastGtaApply.Message, "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
			}
		}
		finally
		{
			BtnGta.IsEnabled = true;
		}
	}

	private void ShowFivemGuide()
	{
		if (_state.Profile == null)
		{
			RunSystemScan();
		}
		string text = _gtaSettingsSvc.ClassifyTier(_state.Profile);
		string guideText = _fivemGuideSvc.BuildGuide(_state.Profile, _lastGtaApply);
		string tierBanner = $"Profile: {text.ToUpperInvariant()} · GPU ~{GtaFiveMSettingsService.EstimateVramGb(_state.Profile.GpuName):0}GB VRAM · {_state.Profile.RamGb}GB RAM";
		FivemGuideWindow fivemGuideWindow = new FivemGuideWindow(guideText, tierBanner);
		fivemGuideWindow.Owner = this;
		fivemGuideWindow.ShowDialog();
	}

	private void RunSystemScan()
	{
		_state.Profile = _scanSvc.Scan();
		SystemProfile profile = _state.Profile;
		int processCount = _procSvc.GetProcessCount();
		_state.ProcessCountBefore = processCount;
		UpdateProcessMeter(processCount);
		TxtPersonalTips.Text = _tipsSvc.BuildTips(profile);
		string drv = string.IsNullOrWhiteSpace(profile.GpuDriverVersion) ? "" : $" · drv {profile.GpuDriverVersion}";
		TxtHeroSubtitle.Text = $"{profile.WindowsBuildLabel} · {profile.RamGb} GB RAM · {profile.GpuName}{drv}";
		TxtDeviceBadge.Text = (profile.IsLaptop ? "LAPTOP MODE" : "DESKTOP MODE");
		UpdateDeviceHeader();
		TxtLiveStatus.Text = (profile.IsLaptop ? "Plug in for max FPS" : "Ready for FULL OPTI");
		TxtWelcome.Text = "";
		_catalogFiltered = _catalogSvc.FilterForSystem(_catalogAll, profile).ToList();
		if (!_initialAutoSelectDone)
		{
			AutoSelectForSystem(profile);
			_initialAutoSelectDone = true;
		}
		else
		{
			RefreshTweakList();
		}
		_network = _netSvc.Scan();
		WriteLog($"[Scan] {processCount} processes | {profile.WindowsBuildLabel} | {profile.HardwareTier}");
		WarnIfBloatServicesReEnabled(processCount);
		WriteDebug("Network: " + _network.Summary);
		RefreshTutorialsPage();
		RefreshNetworkStatus();
		if (TxtTutBiosSub != null)
		{
			bool flag = profile.Manufacturer.Contains("HP", StringComparison.OrdinalIgnoreCase) || profile.Model.Contains("OMEN", StringComparison.OrdinalIgnoreCase) || profile.Model.Contains("Pavilion", StringComparison.OrdinalIgnoreCase);
			TxtTutBiosSub.Text = (flag ? "HP detected — full Omen/Pavilion guide inside (ESC→F10)" : "XMP · ReBAR · dGPU — board-specific paths inside");
		}
	}

	private static bool IsWindowsServiceRunning(string name)
	{
		try
		{
			using Process process = Process.Start(new ProcessStartInfo(System.IO.Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.System), "sc.exe"), "query \"" + name + "\"")
			{
				RedirectStandardOutput = true,
				UseShellExecute = false,
				CreateNoWindow = true
			});
			if (process == null)
			{
				return false;
			}
			string text = process.StandardOutput.ReadToEnd();
			process.WaitForExit(2500);
			return text.Contains("RUNNING", StringComparison.Ordinal);
		}
		catch
		{
			return false;
		}
	}

	private void WarnIfBloatServicesReEnabled(int proc)
	{
		List<string> list = new List<string>();
		string[] array = new string[3] { "SysMain", "DiagTrack", "WSearch" };
		foreach (string text in array)
		{
			if (IsWindowsServiceRunning(text))
			{
				list.Add(text);
			}
		}
		if (list.Count != 0)
		{
			string text2 = "Bloat services RUNNING again: " + string.Join(", ", list) + ".\n\nThis usually means you ran「Restore services」in Tutorials — it UNDOES low processes.\n\nRun LOAD FULL OPTI → APPLY again, reboot, and do NOT use Restore services.";
			TxtPendingReboot.Visibility = Visibility.Visible;
			TxtPendingReboot.Text = text2;
			WriteLog("[WARN] " + text2.Replace("\n", " "));
			if (proc > 35)
			{
				TxtLiveStatus.Text = $"High processes ({proc}) — bloat services on. Re-apply REAL OPTI.";
			}
		}
	}

	private void RefreshNetworkStatus()
	{
		if (TxtNetworkStatus != null)
		{
			if (_network == null)
			{
				_network = _netSvc.Scan();
			}
			NetworkProfile network = _network;
			TxtNetworkStatus.Text = network.Summary + "\n\nEthernet OMEGA runs on any active wired link — Nagle off, RSS, Cloudflare+Quad9 DNS, LSO/RSC off.\n" + (network.QualifiesZeroPing ? "Fast link detected — maximum wired profile." : "Wi‑Fi: use WI-FI ZERO-PING. Plug in Ethernet for OMEGA wired stack.");
			if (BtnNetEthernetZero != null)
			{
				BtnNetEthernetZero.Opacity = 1.0;
			}
			if (BtnNetEthernetOmega != null)
			{
				BtnNetEthernetOmega.Opacity = 1.0;
			}
		}
	}

	private void AutoSelectForSystem(SystemProfile p)
	{
		List<string> item = _buildTweaks.GetForSystem(p.OsBuild, p.DisplayVersion).TweakIds;
		AddToSelection(item);
		TxtWelcome.Text = $"Scan done — {item.Count} Windows compatibility tweak(s) pre-selected. Tap ★ Best for my PC, then Apply.";
	}

	private async Task ApplySafeAllAsync()
	{
		if (_state.Profile == null)
		{
			RunSystemScan();
		}
		List<string> safeApplyAllIds = _safeApply.GetSafeApplyAllIds(_catalogAll, _state.Profile);
		if (safeApplyAllIds.Count == 0)
		{
			MessageBox.Show("No safe tweaks found for this system.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
		}
		else if (MessageBox.Show($"Apply {safeApplyAllIds.Count} SAFE + MODERATE tweaks (no Advanced items)?\n\nCreates restore point if checked.\nReboot may be recommended after.", "5s Tweaks — Safe apply all", MessageBoxButton.YesNo, MessageBoxImage.Question) == MessageBoxResult.Yes)
		{
			AddToSelection(safeApplyAllIds);
			await RunApplyAsync(GetSelectedIds(), ChkRestorePoint.IsChecked == true);
		}
	}

	private void RefreshTweakList()
	{
		string value = TxtSearch.Text.Trim().ToLowerInvariant();
		string text = CmbCategory.SelectedItem as string;
		string text2 = CmbRisk.SelectedItem as string;
		TweakPanel.Children.Clear();
		foreach (TweakItem item in _catalogFiltered)
		{
			if ((string.IsNullOrEmpty(value) || item.Name.Contains(value, StringComparison.OrdinalIgnoreCase) || item.Description.Contains(value, StringComparison.OrdinalIgnoreCase) || item.Id.Contains(value, StringComparison.OrdinalIgnoreCase)) && (text == null || text == "(All Categories)" || !(item.Category != text)) && (_sidebarCategory == "(All Categories)" || !(item.Category != _sidebarCategory)) && (text2 == null || text2 == "(All Risks)" || !(item.Risk != text2)))
			{
				TweakPanel.Children.Add(BuildTweakRow(item));
			}
		}
		UpdateSelectedCount();
	}

	private static bool IsTweakSelected(IReadOnlyDictionary<string, bool> selected, string id)
	{
		bool value;
		return selected.TryGetValue(id, out value) && value;
	}

	private static void ApplyTweakRowChrome(Border border, Border? accentBar, bool selected, bool applied, Brush rowBg, Brush rowHover, Brush borderBrush, Brush accent)
	{
		if (accentBar != null)
		{
			accentBar.Visibility = ((!selected) ? Visibility.Collapsed : Visibility.Visible);
		}
		if (selected)
		{
			border.Background = new SolidColorBrush(Color.FromArgb(byte.MaxValue, 26, 46, 40));
			border.BorderBrush = accent;
			border.BorderThickness = new Thickness(2.0);
		}
		else if (applied)
		{
			border.Background = rowBg;
			border.BorderBrush = new SolidColorBrush(Color.FromArgb(153, 94, 179, 140));
			border.BorderThickness = new Thickness(1.0);
		}
		else
		{
			border.Background = rowBg;
			border.BorderBrush = borderBrush;
			border.BorderThickness = new Thickness(1.0);
		}
	}

	private UIElement BuildTweakRow(TweakItem tweak)
	{
		Brush rowBg = ThemeBrush("BrushRow");
		Brush rowHover = ThemeBrush("BrushRowHover");
		Brush borderBrush = ThemeBrush("BrushBorder");
		Brush accent = ThemeBrush("BrushAccent");
		bool flag = IsTweakSelected(_selectedIds, tweak.Id);
		bool flag2 = _appliedActiveIds.Contains(tweak.Id);
		Border accentBar = new Border
		{
			Width = 5.0,
			Margin = new Thickness(0.0, 0.0, 0.0, 6.0),
			CornerRadius = new CornerRadius(4.0, 0.0, 0.0, 4.0),
			Background = accent,
			Visibility = ((!flag) ? Visibility.Collapsed : Visibility.Visible)
		};
		Border border = new Border
		{
			Margin = new Thickness(0.0, 0.0, 0.0, 6.0),
			Padding = new Thickness(12.0, 10.0, 12.0, 10.0),
			CornerRadius = new CornerRadius(10.0),
			Tag = tweak.Id,
			Cursor = Cursors.Hand
		};
		ApplyTweakRowChrome(border, accentBar, flag, flag2, rowBg, rowHover, borderBrush, accent);
		border.MouseEnter += delegate
		{
			if (!IsTweakSelected(_selectedIds, tweak.Id))
			{
				border.Background = rowHover;
			}
		};
		border.MouseLeave += delegate
		{
			RefreshRowChrome();
		};
		Grid grid = new Grid();
		grid.ColumnDefinitions.Add(new ColumnDefinition
		{
			Width = GridLength.Auto
		});
		grid.ColumnDefinitions.Add(new ColumnDefinition
		{
			Width = new GridLength(1.0, GridUnitType.Star)
		});
		grid.ColumnDefinitions.Add(new ColumnDefinition
		{
			Width = GridLength.Auto
		});
		bool value;
		CheckBox chk = new CheckBox
		{
			Margin = new Thickness(0.0, 2.0, 12.0, 0.0),
			Tag = tweak.Id,
			IsChecked = (_selectedIds.TryGetValue(tweak.Id, out value) && value)
		};
		chk.Checked += delegate
		{
			_selectedIds[tweak.Id] = true;
			UpdateSelectedCount();
			ScheduleSelectionBannerRefresh();
			RefreshRowChrome();
		};
		chk.Unchecked += delegate
		{
			_selectedIds[tweak.Id] = false;
			UpdateSelectedCount();
			ScheduleSelectionBannerRefresh();
			RefreshRowChrome();
		};
		border.MouseLeftButtonUp += delegate(object _, MouseButtonEventArgs e)
		{
			if (!(e.OriginalSource is Button))
			{
				chk.IsChecked = !chk.IsChecked;
			}
		};
		Grid.SetColumn(chk, 0);
		grid.Children.Add(chk);
		StackPanel stackPanel = new StackPanel();
		StackPanel stackPanel2 = new StackPanel
		{
			Orientation = Orientation.Horizontal
		};
		stackPanel2.Children.Add(new TextBlock
		{
			Text = tweak.Name,
			FontWeight = FontWeights.SemiBold,
			Foreground = ThemeBrush("BrushText"),
			FontSize = 13.0
		});
		stackPanel2.Children.Add(new TextBlock
		{
			Text = "  [" + tweak.Risk + "]",
			Foreground = RiskBrush(tweak.Risk),
			FontSize = 10.0,
			VerticalAlignment = VerticalAlignment.Center
		});
		if (tweak.RequiresReboot)
		{
			stackPanel2.Children.Add(new TextBlock
			{
				Text = "  [reboot]",
				Foreground = ThemeBrush("WarnAmber"),
				FontSize = 9.0,
				VerticalAlignment = VerticalAlignment.Center
			});
		}
		if (flag)
		{
			stackPanel2.Children.Add(new Border
			{
				Background = accent,
				CornerRadius = new CornerRadius(4.0),
				Padding = new Thickness(6.0, 2.0, 6.0, 2.0),
				Margin = new Thickness(8.0, 0.0, 0.0, 0.0),
				VerticalAlignment = VerticalAlignment.Center,
				Child = new TextBlock
				{
					Text = "SELECTED",
					FontSize = 9.0,
					FontWeight = FontWeights.Bold,
					Foreground = new SolidColorBrush(Color.FromRgb(10, 14, 20))
				}
			});
		}
		if (flag2)
		{
			stackPanel2.Children.Add(new Border
			{
				Background = new SolidColorBrush(Color.FromArgb(68, 94, 179, 140)),
				BorderBrush = ThemeBrush("BrushSuccess"),
				BorderThickness = new Thickness(1.0),
				CornerRadius = new CornerRadius(4.0),
				Padding = new Thickness(6.0, 2.0, 6.0, 2.0),
				Margin = new Thickness(8.0, 0.0, 0.0, 0.0),
				VerticalAlignment = VerticalAlignment.Center,
				Child = new TextBlock
				{
					Text = "APPLIED",
					FontSize = 9.0,
					FontWeight = FontWeights.Bold,
					Foreground = ThemeBrush("BrushSuccess")
				}
			});
		}
		stackPanel.Children.Add(stackPanel2);
		string text = ((!string.IsNullOrWhiteSpace(tweak.PlainEnglish)) ? tweak.PlainEnglish : tweak.Description);
		stackPanel.Children.Add(new TextBlock
		{
			Text = text,
			TextWrapping = TextWrapping.Wrap,
			Foreground = ThemeBrush("BrushTextMuted"),
			FontSize = 11.0,
			Margin = new Thickness(0.0, 4.0, 0.0, 0.0)
		});
		Grid.SetColumn(stackPanel, 1);
		grid.Children.Add(stackPanel);
		Button button = new Button
		{
			Content = "Apply",
			Tag = tweak.Id,
			Margin = new Thickness(8.0, 0.0, 0.0, 0.0),
			Padding = new Thickness(12.0, 5.0, 12.0, 5.0),
			Background = new SolidColorBrush(Color.FromRgb(53, 58, 56)),
			Foreground = new SolidColorBrush(Color.FromRgb(94, 179, 140)),
			BorderBrush = new SolidColorBrush(Color.FromRgb(94, 179, 140)),
			BorderThickness = new Thickness(1.0),
			Cursor = Cursors.Hand
		};
		button.Click += async delegate
		{
			await ApplySingleAsync(tweak.Id);
		};
		Grid.SetColumn(button, 2);
		grid.Children.Add(button);
		border.Child = grid;
		Grid obj = new Grid
		{
			ColumnDefinitions = 
			{
				new ColumnDefinition
				{
					Width = GridLength.Auto
				},
				new ColumnDefinition
				{
					Width = new GridLength(1.0, GridUnitType.Star)
				}
			}
		};
		Grid.SetColumn(accentBar, 0);
		Grid.SetColumn(border, 1);
		obj.Children.Add(accentBar);
		obj.Children.Add(border);
		return obj;
		void RefreshRowChrome()
		{
			ApplyTweakRowChrome(border, accentBar, IsTweakSelected(_selectedIds, tweak.Id), _appliedActiveIds.Contains(tweak.Id), rowBg, rowHover, borderBrush, accent);
		}
	}

	private void ReloadAppliedIds()
	{
		_appliedActiveIds = _appliedSvc.GetActiveIds();
	}

	private void RecordLastApply(IReadOnlyList<string> ids)
	{
		_lastAppliedIds = ids.ToList();
		_appliedSvc.RecordApplied(ids, _catalogAll);
		ReloadAppliedIds();
		RefreshTweakList();
		WriteLog($"[Applied] Recorded {ids.Count} pack(s) — open View applied to manage.");
	}

	private void ShowAppliedTweaksWindow()
	{
		AppliedTweaksWindow appliedTweaksWindow = new AppliedTweaksWindow(_executor, _terminal);
		appliedTweaksWindow.Owner = this;
		appliedTweaksWindow.RequestLogLine += delegate(string line)
		{
			WriteLog(line);
		};
		appliedTweaksWindow.RequestEditSelection += delegate(IReadOnlyList<string> ids)
		{
			foreach (string id in ids)
			{
				_selectedIds[id] = true;
			}
			RefreshTweakList();
			RefreshSelectionBanner();
			NavList.SelectedIndex = NavList.Items.Count - 1;
			ShowNavPage("tweaks");
			WriteLog($"[Applied] Loaded {ids.Count} pack(s) into selection for editing.");
		};
		appliedTweaksWindow.ShowDialog();
		ReloadAppliedIds();
		RefreshTweakList();
	}

	private async Task RevertAllAppliedQuickAsync()
	{
		IReadOnlyList<AppliedTweakEntry> activeEntries = _appliedSvc.GetActiveEntries();
		if (activeEntries.Count == 0)
		{
			MessageBox.Show("No applied tweaks recorded yet.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Asterisk);
		}
		else
		{
			if (MessageBox.Show($"Remove ALL currently applied tweaks?\n\nRestores every registry backup ({activeEntries.Count} pack(s) tracked).\n\nRemoved apps stay removed. Reboot strongly recommended.", "5s Tweaks — Remove all", MessageBoxButton.YesNo, MessageBoxImage.Exclamation) != MessageBoxResult.Yes)
			{
				return;
			}
			TxtProgress.Text = "Reverting all…";
			BtnApplyBig.IsEnabled = false;
			try
			{
				WriteLog("[Revert] Remove ALL — restoring all backups…");
				await _executor.RevertAllBackupsAsync();
				_appliedSvc.MarkAllReverted();
				ReloadAppliedIds();
				RefreshTweakList();
				WriteLog("[Revert] All applied tweaks removed from tracking. Reboot once.");
				MessageBox.Show("All registry backups were restored.\n\nReboot once. Removed apps are not reinstalled automatically.", "5s Tweaks — Reverted", MessageBoxButton.OK, MessageBoxImage.Asterisk);
			}
			catch (Exception ex)
			{
				WriteLog("[Revert] Error: " + ex.Message);
				AppLogger.Write("Revert all failed", ex);
			}
			finally
			{
				TxtProgress.Text = "Ready";
				BtnApplyBig.IsEnabled = true;
			}
		}
	}

	private Brush RiskBrush(string risk)
	{
		return risk switch
		{
			"Safe" => ThemeBrush("BrushSuccess"), 
			"Moderate" => ThemeBrush("WarnAmber"), 
			"Advanced" => ThemeBrush("BrushDanger"), 
			_ => ThemeBrush("BrushTextMuted"), 
		};
	}

	private void UpdateSelectedCount()
	{
		int num = _selectedIds.Count<KeyValuePair<string, bool>>((KeyValuePair<string, bool> kv) => kv.Value);
		TxtSelectedCount.Text = ((num == 0) ? "" : $"{num} pack(s) selected — APPLY below");
		RefreshSelectionBanner();
	}

	private void UpdateRestartCheckboxStyle()
	{
		ChkRestartOnExit.Foreground = ((ChkRestartOnExit.IsChecked == true) ? new SolidColorBrush(Color.FromRgb(94, 179, 140)) : new SolidColorBrush(Color.FromRgb(200, 200, 200)));
	}

	private void WriteLog(string line)
	{
		_terminal.Log(line);
		base.Dispatcher.Invoke(delegate
		{
			TxtLog.AppendText(line + Environment.NewLine);
			TxtLog.ScrollToEnd();
			if (TxtBottomStatus != null && line.Length < 120)
			{
				TxtBottomStatus.Text = line.TrimStart('[', ']');
			}
		});
		AppLogger.Write(line);
	}

	private void WriteDebug(string message)
	{
		string line = "[DEBUG] " + message;
		WriteLog(line);
	}

	private List<string> GetSelectedIds()
	{
		return (from kv in _selectedIds
			where kv.Value
			select kv.Key).ToList();
	}

	private void AddDestructiveSelection(string[] ids, string explanation)
	{
		if (ChkAskBeforeDestructive.IsChecked == false || MessageBox.Show(explanation + "\n\nAdd these to your selection? You will review everything again before Apply runs.", "5s Tweaks — Add to selection?", MessageBoxButton.YesNo, MessageBoxImage.Question) == MessageBoxResult.Yes)
		{
			AddToSelection(ids);
		}
	}

	private async Task ApplySingleAsync(string tweakId)
	{
		if (ConfirmReboot(new _003C_003Ez__ReadOnlySingleElementList<string>(tweakId)))
		{
			await RunApplyAsync(new List<string>(1) { tweakId }, ChkRestorePoint.IsChecked == true && tweakId != "restore-point");
		}
	}

	private async Task ApplySelectedAsync()
	{
		List<string> selectedIds = GetSelectedIds();
		if (selectedIds.Count == 0)
		{
			MessageBox.Show("Select at least one tweak.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
		}
		else
		{
			if ((selectedIds.Contains<string>("laptop-daily-quiet-pack", StringComparer.OrdinalIgnoreCase) && selectedIds.Contains<string>("fivem-laptop-quiet-insane-pack", StringComparer.OrdinalIgnoreCase) && MessageBox.Show("You have BOTH Daily quiet and FiveM gaming tweaks.\n\nUse Daily quiet when browsing.\nUse FiveM only when playing (plugged in).\n\nApply anyway?", "5s Tweaks", MessageBoxButton.YesNo, MessageBoxImage.Question) != MessageBoxResult.Yes) || !ConfirmReboot(selectedIds))
			{
				return;
			}
			selectedIds = FivemAutoFixService.EnsureAutoFix(selectedIds);
			if (_state.Profile == null)
			{
				RunSystemScan();
			}
			ApplyPlan plan = _fullOptiPlan.BuildPlan(selectedIds, _catalogAll, _state.Profile);
			List<string> compactBullets = _fullOptiSelect.BuildCompactBullets(_state.Profile, selectedIds.Count).Take(2).ToList();
			SafetyConsentReport safetyConsentReport = SafetyConsentService.Analyze(selectedIds, _catalogAll);
			if (new ApplyConfirmWindow(plan, compactBullets, safetyConsentReport)
			{
				Owner = this,
				WindowStartupLocation = WindowStartupLocation.CenterScreen,
				Topmost = false
			}.ShowDialog() != true)
			{
				return;
			}
			if (ChkAskBeforeDestructive.IsChecked != false && safetyConsentReport.NeedsConsent && new SafetyConsentWindow(safetyConsentReport, selectedIds.Count)
			{
				Owner = this
			}.ShowDialog() != true)
			{
				WriteLog("[Apply] Cancelled — user declined destructive actions");
				return;
			}
			List<string> list = selectedIds.Where((string id) => AdvancedWarnIds.Contains(id)).ToList();
			if (list.Count <= 0 || MessageBox.Show("Advanced tweaks: " + string.Join(", ", list) + ".\nContinue?", "5s Tweaks", MessageBoxButton.YesNo, MessageBoxImage.Exclamation) == MessageBoxResult.Yes)
			{
				WriteDebug($"Apply queue ({selectedIds.Count}): {string.Join(", ", selectedIds)}");
				PrepareWindowForUac();
				try
				{
					await RunApplyAsync(selectedIds, ChkRestorePoint.IsChecked == true);
				}
				finally
				{
					RestoreWindowAfterUac();
				}
			}
		}
	}

	private void ToggleLogPanel()
	{
		if (LogPanel != null)
		{
			if (LogPanel.Height > 40.0)
			{
				LogPanel.Height = 28.0;
				TxtLog.Visibility = Visibility.Collapsed;
				BtnToggleLog.Content = "▸ Terminal";
			}
			else
			{
				LogPanel.Height = 76.0;
				TxtLog.Visibility = Visibility.Visible;
				BtnToggleLog.Content = "▾ Terminal";
			}
		}
	}

	private void PrepareWindowForUac()
	{
		base.WindowState = WindowState.Minimized;
		base.ShowInTaskbar = true;
	}

	private void RestoreWindowAfterUac()
	{
		base.WindowState = WindowState.Normal;
		Activate();
	}

	private bool ConfirmReboot(IReadOnlyList<string> ids)
	{
		List<string> list = ids.Where((string id) => _catalogAll.Any((TweakItem t) => t.Id.Equals(id, StringComparison.OrdinalIgnoreCase) && t.RequiresReboot)).ToList();
		if (list.Count == 0)
		{
			return true;
		}
		return MessageBox.Show("These tweaks recommend a reboot after apply:\n\n" + string.Join("\n", list) + "\n\nContinue?", "5s Tweaks — Reboot", MessageBoxButton.YesNo, MessageBoxImage.Question) == MessageBoxResult.Yes;
	}

	private void RefreshBrightnessUi()
	{
		int? percent = _displayBrightness.TryGetBrightnessPercent();
		if (percent.HasValue)
		{
			SliderBrightness.Value = percent.Value;
			TxtBrightnessPercent.Text = $"{percent.Value}%";
		}
		else
		{
			TxtBrightnessPercent.Text = "—";
		}
		TxtBrightnessStatus.Text = _displayBrightness.DescribeAvailability(percent);
	}

	private void UpdateBrightnessLabel()
	{
		int value = (int)Math.Round(SliderBrightness.Value);
		TxtBrightnessPercent.Text = $"{value}%";
	}

	private void SetBrightnessSlider(int percent)
	{
		SliderBrightness.Value = Math.Clamp(percent, 1, 100);
		UpdateBrightnessLabel();
	}

	private async Task ApplyBrightnessFromSliderAsync()
	{
		int pct = (int)Math.Round(SliderBrightness.Value);
		BtnBrightnessApply.IsEnabled = false;
		try
		{
			if (_displayBrightness.TrySetBrightnessPercent(pct))
			{
				WriteLog($"[Display] Brightness set to {pct}%");
				TxtLiveStatus.Text = $"Brightness: {pct}% — you can change anytime";
				RefreshBrightnessUi();
			}
			else if (!AdminElevationService.IsAdministrator())
			{
				MessageBox.Show("Could not set brightness from here.\n\nRun 5s Tweaks as Administrator, or use Fn keys / Settings → Display.", "5s Tweaks — Brightness", MessageBoxButton.OK, MessageBoxImage.Asterisk);
			}
			else
			{
				await _executor.RunDisplaySetBrightnessAsync(pct);
				RefreshBrightnessUi();
				TxtLiveStatus.Text = $"Brightness: {pct}%";
			}
		}
		catch (Exception ex)
		{
			WriteLog("[Display] " + ex.Message);
		}
		finally
		{
			BtnBrightnessApply.IsEnabled = true;
		}
	}

	private async Task FixBrightnessControlAsync()
	{
		if (!AdminElevationService.IsAdministrator())
		{
			MessageBox.Show("Fix brightness needs Administrator.\n\nRight-click 5s Tweaks → Run as administrator.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
			return;
		}
		BtnBrightnessFix.IsEnabled = false;
		TxtLiveStatus.Text = "Fixing brightness control…";
		try
		{
			WriteLog("[Display] Fixing slider, Fn keys, Settings…");
			await _executor.RunDisplayBrightnessFixAsync();
			RefreshBrightnessUi();
			TxtLiveStatus.Text = "Brightness control fixed — set any level with the slider";
			MessageBox.Show("Brightness control repaired.\n\n• Use the slider above for any level\n• Or Windows Settings → Display\n• Or your keyboard Fn keys\n\n5s will not force a brightness level unless you check「put my brightness back after OPTI」.", "5s Tweaks — Display", MessageBoxButton.OK, MessageBoxImage.Asterisk);
		}
		catch (Exception ex)
		{
			WriteLog("[Display] Fix failed: " + ex.Message);
		}
		finally
		{
			BtnBrightnessFix.IsEnabled = true;
		}
	}

	private async Task RunApplyAsync(List<string> ids, bool createRestorePoint)
	{
		bool valueOrDefault = ChkPreserveMonitorLayout.IsChecked == true;
		bool valueOrDefault2 = ChkRestoreBrightnessAfterOpti.IsChecked == true;
		BtnApply.IsEnabled = false;
		BtnApplyBig.IsEnabled = false;
		ProgressApply.Value = 0.0;
		TxtProgress.Text = ApplyStatusFormatter.Title + "…";
		TxtBottomStatus.Text = ApplyStatusFormatter.StatusForTweak(ids.FirstOrDefault());
		WriteLog($"=== Apply ({ids.Count} tweaks) ===");
		int before = _procSvc.GetProcessCount();
		if (!AdminElevationService.IsAdministrator())
		{
			string queuePath = AdminElevationService.SaveApplyQueue(ids, createRestorePoint, valueOrDefault, valueOrDefault2);
			ApplyCompletionService.SetConfigRootFromQueue(AppPaths.PendingApplyFile);
			StartApplyCompletionWatch(before, ids.Count);
			bool flag = false;
			string error2;
			if (AdminElevationService.TryElevatedApply(queuePath, out string error))
			{
				string text = ApplyRestartPolicy.ElevatedApplyStatusMessage(ids, WantsAutoRestartAfterApply());
				WriteLog("[Apply] UAC Yes — elevated apply running. " + text);
				TxtProgress.Text = ApplyStatusFormatter.Title + "…";
				TxtLiveStatus.Text = text;
				flag = true;
			}
			else if (AdminElevationService.IsElevatedTaskInstalled() && AdminElevationService.TryRunViaElevatedTask(queuePath, out error2))
			{
				WriteLog("[Apply] Instant-apply task running — waiting for completion…");
				TxtProgress.Text = ApplyStatusFormatter.Title + "…";
				TxtLiveStatus.Text = "Finishing tweaks…";
				flag = true;
			}
			if (!flag)
			{
				StopApplyCompletionWatch();
				WriteLog("[Apply] " + error);
				MessageBox.Show(error ?? "Could not elevate.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
				BtnApply.IsEnabled = true;
				BtnApplyBig.IsEnabled = true;
			}
			return;
		}
		ApplyCinematicOverlay cinema = null;
		bool flag2 = TweakHarmPolicy.IsMajorApply(ids);
		try
		{
			if (flag2)
			{
				cinema = new ApplyCinematicOverlay(this)
				{
					Owner = this
				};
				cinema.Show();
				cinema.UpdateProgress(0.0, ids[0]);
				TxtLiveStatus.Text = ((valueOrDefault || valueOrDefault2) ? (ApplyStatusFormatter.Title + " — display settings backed up…") : (ApplyStatusFormatter.Title + "…"));
			}
			Progress<(double, string)> progress = new Progress<(double, string)>(delegate((double fraction, string id) p)
			{
				base.Dispatcher.Invoke(delegate
				{
					ProgressApply.Value = Math.Min(100.0, p.fraction * 100.0);
					string text2 = ApplyStatusFormatter.BottomProgress(p.id);
					TxtProgress.Text = text2;
					TxtBottomStatus.Text = text2;
					cinema?.UpdateProgress(p.fraction, p.id);
				});
			});
			TweakExecutorService executor = _executor;
			bool preserveMonitorLayout = valueOrDefault;
			bool restoreBrightnessAfterOpti = valueOrDefault2;
			await executor.ApplyTweaksAsync(ids, createRestorePoint, progress, default(CancellationToken), preserveMonitorLayout, restoreBrightnessAfterOpti);
			RefreshBrightnessUi();
			await RunAutoHealIfNeededAsync();
			int after = _procSvc.GetProcessCount();
			_state.ProcessCountAfter = after;
			AnimateProcessBar(after);
			_displayedProcessCount = after;
			WriteLog(_procSvc.HonestMessage(before, after));
			UpdateHealthUi();
			RecordLastApply(ids);
			_pendingRebootIds = ids.Where((string id) => _catalogAll.Any((TweakItem t) => t.Id.Equals(id, StringComparison.OrdinalIgnoreCase) && t.RequiresReboot)).ToList();
			_lastApplyNeedsReboot = _pendingRebootIds.Count > 0 && !ApplyRestartPolicy.IsNetworkOnlyApply(ids);
			_state.PendingRebootTweaks = _lastApplyNeedsReboot;
			PersistPendingReboot();
			ProgressApply.Value = 100.0;
			TxtProgress.Text = ApplyStatusFormatter.Complete;
			TxtBottomStatus.Text = "5s Tweaks — ready";
			if (cinema != null)
			{
				await cinema.FinishAsync();
			}
			await HandlePostApplyRestartFlowAsync(ids.Count, before, after, ids);
		}
		catch (Exception ex)
		{
			WriteLog("ERROR: " + ex.Message);
			AppLogger.Write("Apply failed", ex);
			MessageBox.Show("Error: " + ex.Message + "\n\nLog: " + AppLogger.LogPath, "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Hand);
		}
		finally
		{
			if (cinema != null && cinema.IsVisible)
			{
				try
				{
					cinema.Close();
				}
				catch
				{
				}
			}
			BtnApply.IsEnabled = true;
			BtnApplyBig.IsEnabled = true;
		}
	}

	private void UpdateDeviceHeader()
	{
		if (TxtDeviceHeader != null)
		{
			string text = _state.Profile?.Hostname;
			if (string.IsNullOrWhiteSpace(text))
			{
				text = Environment.MachineName;
			}
			TxtDeviceHeader.Text = text;
		}
	}

	private void StartApplyCompletionWatch(int before, int tweakCount)
	{
		StopApplyCompletionWatch();
		_applyWatchBefore = before;
		_applyWatchTweakCount = tweakCount;
		_applyWatchTicks = 0;
		ApplyCompletionService.Clear();
		_applyWatchTimer = new DispatcherTimer
		{
			Interval = TimeSpan.FromMilliseconds(400.0)
		};
		_applyWatchTimer.Tick += ApplyWatchTimer_Tick;
		_applyWatchTimer.Start();
	}

	private void StopApplyCompletionWatch()
	{
		if (_applyWatchTimer != null)
		{
			_applyWatchTimer.Stop();
			_applyWatchTimer.Tick -= ApplyWatchTimer_Tick;
			_applyWatchTimer = null;
		}
	}

	private async void ApplyWatchTimer_Tick(object? sender, EventArgs e)
	{
		_applyWatchTicks++;
		ApplyCompletionResult applyCompletionResult = ApplyCompletionService.TryRead();
		if (applyCompletionResult == null)
		{
			if (_applyWatchTicks % 25 == 0)
			{
				TxtLiveStatus.Text = "Still waiting for elevated apply…";
			}
			if (_applyWatchTicks > 4500)
			{
				StopApplyCompletionWatch();
				BtnApply.IsEnabled = true;
				BtnApplyBig.IsEnabled = true;
				TxtProgress.Text = "Apply timed out";
				MessageBox.Show("Elevated apply did not report back.\n\nRun 5s Tweaks as Administrator from the same folder, or check the log file.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
			}
		}
		else if (applyCompletionResult.Status.Equals("running", StringComparison.OrdinalIgnoreCase))
		{
			if (_applyWatchTicks % 10 == 0)
			{
				TxtProgress.Text = "Applying tweaks (admin)…";
				TxtLiveStatus.Text = "Elevated apply running — please wait…";
			}
			if (_applyWatchTicks > 4500)
			{
				StopApplyCompletionWatch();
				BtnApply.IsEnabled = true;
				BtnApplyBig.IsEnabled = true;
				MessageBox.Show("Apply is taking unusually long. Check live log after reboot.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
			}
		}
		else
		{
			if (!applyCompletionResult.Status.Equals("success", StringComparison.OrdinalIgnoreCase) && !applyCompletionResult.Status.Equals("failed", StringComparison.OrdinalIgnoreCase))
			{
				return;
			}
			StopApplyCompletionWatch();
			ProcessFocusService.FocusMainAppWindow();
			Activate();
			if (applyCompletionResult.Status.Equals("failed", StringComparison.OrdinalIgnoreCase))
			{
				WriteLog("[Apply] Failed: " + applyCompletionResult.Error);
				TxtProgress.Text = "Apply failed";
				BtnApply.IsEnabled = true;
				BtnApplyBig.IsEnabled = true;
				MessageBox.Show(applyCompletionResult.Error ?? "Apply failed.", "5s Tweaks", MessageBoxButton.OK, MessageBoxImage.Exclamation);
				return;
			}
			int num = ((applyCompletionResult.ProcessAfter > 0) ? applyCompletionResult.ProcessAfter : _procSvc.GetProcessCount());
			int before = ((applyCompletionResult.ProcessBefore > 0) ? applyCompletionResult.ProcessBefore : _applyWatchBefore);
			int tweakCount = ((applyCompletionResult.TweakCount > 0) ? applyCompletionResult.TweakCount : _applyWatchTweakCount);
			_state.ProcessCountAfter = num;
			AnimateProcessBar(num);
			_displayedProcessCount = num;
			UpdateHealthUi();
			WriteLog(_procSvc.HonestMessage(before, num));
			RunAutoHealIfNeededAsync();
			if (num > 35)
			{
				WriteLog($"[Processes] {num} before reboot is normal. After restart expect ~{12}-{35} idle.");
			}
			ProgressApply.Value = 100.0;
			TxtProgress.Text = "Fully tweaked!";
			BtnApply.IsEnabled = true;
			BtnApplyBig.IsEnabled = true;
			List<string> list = applyCompletionResult.TweakIds;
			if (list.Count == 0)
			{
				List<string> list2 = AdminElevationService.LoadApplyQueue(AppPaths.PendingApplyFile)?.TweakIds;
				if (list2 != null && list2.Count > 0)
				{
					list = list2;
				}
			}
			if (list.Count > 0)
			{
				RecordLastApply(list);
			}
			_pendingRebootIds = ((list.Count > 0) ? list.Where((string id) => _catalogAll.Any((TweakItem t) => t.Id.Equals(id, StringComparison.OrdinalIgnoreCase) && t.RequiresReboot)).ToList() : new List<string>());
			_lastApplyNeedsReboot = _pendingRebootIds.Count > 0 && !ApplyRestartPolicy.IsNetworkOnlyApply(list);
			PersistPendingReboot();
			try
			{
				File.Delete(ApplyCompletionService.ResultFile);
			}
			catch
			{
			}
			await HandlePostApplyRestartFlowAsync(tweakCount, before, num, list);
		}
	}

	private async Task HandlePostApplyRestartFlowAsync(int tweakCount, int before, int after, IReadOnlyList<string>? appliedIds = null)
	{
		IReadOnlyList<string>? readOnlyList;
		if (appliedIds == null || appliedIds.Count <= 0)
		{
			IReadOnlyList<string> lastAppliedIds = _lastAppliedIds;
			readOnlyList = lastAppliedIds;
		}
		else
		{
			readOnlyList = appliedIds;
		}
		IReadOnlyList<string> ids = readOnlyList;
		_restartFlowHandled = true;
		if (ApplyRestartPolicy.ShouldAutoRestartAfterApply(WantsAutoRestartAfterApply(), ids))
		{
			UserState userState = _userStateSvc.Load();
			userState.PendingReboot = false;
			userState.PendingRebootTweakIds = new List<string>();
			_userStateSvc.Save(userState);
			_lastApplyNeedsReboot = false;
			_pendingRebootIds.Clear();
			UpdatePendingRebootBanner();
			WriteLog("[Restart] Auto — closing app, 15 second restart countdown");
			TxtLiveStatus.Text = "Apply complete — restarting in 15 seconds…";
			RestartLaunchService.LaunchCountdownWindowAndExitApplication();
			return;
		}
		string deviceLine = ((_state.Profile != null) ? $"{_state.Profile.WindowsBuildLabel} · {_state.Profile.RamGb:0} GB RAM · {(_state.Profile.IsLaptop ? "Laptop" : "Desktop")} profile" : "Your PC");
		bool flag = ApplyRestartPolicy.IsNetworkOnlyApply(ids);
		if (flag)
		{
			_pendingRebootIds.Clear();
			_lastApplyNeedsReboot = false;
			PersistPendingReboot();
		}
		ReadyForRestartWindow readyForRestartWindow = new ReadyForRestartWindow(tweakCount, before, after, deviceLine, flag)
		{
			Owner = this
		};
		readyForRestartWindow.ShowDialog();
		if (readyForRestartWindow.WantsRestart)
		{
			UserState userState2 = _userStateSvc.Load();
			userState2.PendingReboot = false;
			userState2.PendingRebootTweakIds = new List<string>();
			_userStateSvc.Save(userState2);
			_lastApplyNeedsReboot = false;
			_pendingRebootIds.Clear();
			UpdatePendingRebootBanner();
			WriteLog("[Restart] Yes — closing app, 15s countdown starting");
			RestartLaunchService.LaunchCountdownWindowAndExitApplication();
			return;
		}
		if (!readyForRestartWindow.WantsRevert)
		{
			ProgressApply.Value = 100.0;
			TxtProgress.Text = (flag ? "Network profile live!" : "Fully tweaked — tweaks kept!");
			TxtLiveStatus.Text = (flag ? "Ethernet/Wi‑Fi ZERO-PING active — no restart required." : "Reboot when ready for max process drop.");
			WriteLog(flag ? "[Apply] Network profile kept — no PC restart needed." : "[Apply] Kept — no revert. Cold reboot recommended.");
			ApplyProofResult proof = ApplyProofService.TryRead();
			await new TweakedSuccessOverlay(this, tweakCount, before, after, _lastApplyNeedsReboot && !flag, proof, flag ? "NETWORK LOCKED IN" : null).PlayAndCloseAsync();
			return;
		}
		TxtProgress.Text = "Reverting…";
		BtnApply.IsEnabled = false;
		BtnApplyBig.IsEnabled = false;
		try
		{
			WriteLog("[Revert] Restoring registry & services from this apply session…");
			await _executor.RevertSessionBackupsAsync();
			if (_lastAppliedIds.Count > 0)
			{
				_appliedSvc.MarkReverted(_lastAppliedIds);
			}
			ReloadAppliedIds();
		}
		catch (Exception ex)
		{
			WriteLog("[Revert] Error: " + ex.Message);
			AppLogger.Write("Session revert failed", ex);
		}
		_selectedIds.Clear();
		RefreshTweakList();
		NavList.SelectedIndex = 0;
		ShowNavPage("home");
		RunSystemScan();
		TxtProgress.Text = "Ready";
		TxtLiveStatus.Text = "Reverted — Home";
		WriteLog("[Revert] Session restored. Reboot once if services feel stuck.");
		MessageBox.Show("Changes from this apply were reverted (registry & services backed up during apply).\n\nRemoved apps (Xbox, Copilot, Paint, etc.) are not reinstalled automatically — use System Restore if you need those back.\n\nReboot once if anything feels off.", "5s Tweaks — Reverted", MessageBoxButton.OK, MessageBoxImage.Asterisk);
	}

	private async Task RunMemoryFlushUiAsync(MemoryFlushMode mode, string label)
	{
		TxtLiveStatus.Text = label + "…";
		MemoryFlushResult memoryFlushResult = await _memoryTrim.FlushAsync(mode);
		RefreshMemoryHud(memoryFlushResult);
		TxtLiveStatus.Text = memoryFlushResult.FreedMb > 0
			? $"{label}: +{memoryFlushResult.FreedMb:N0} MB free ({memoryFlushResult.UsedPercentAfter}% used)"
			: $"{label}: {memoryFlushResult.Detail}";
		WriteLog($"[RAM] {label} — {memoryFlushResult.Detail}");
		if (!AdminElevationService.IsAdministrator())
		{
			MessageBox.Show("For the biggest RAM drop, run 5s Tweaks as Administrator.\n\nStandby purge needs admin; working-set trim still ran.", "5s Tweaks — Memory", MessageBoxButton.OK, MessageBoxImage.Information);
		}
	}

	private void RefreshMemoryHud(MemoryFlushResult? last)
	{
		if (TxtMemoryHud != null)
		{
			TxtMemoryHud.Text = _memoryTrim.FormatHud(last);
		}
	}

	private void OnClosing(object? sender, CancelEventArgs e)
	{
		if (!_exitRequested && !_restartFlowHandled && ChkMinimizeToTray.IsChecked == true)
		{
			e.Cancel = true;
			EnsureTrayIcon();
			_tray?.ShowInTray();
			return;
		}
		_memoryGuard.Dispose();
		_livePulseTimer?.Stop();
		_tray?.Dispose();
		_tray = null;
		AppShutdownService.PerformShutdown();
		if (_restartFlowHandled)
		{
			return;
		}
		UserState userState = _userStateSvc.Load();
		bool num = ChkRestartOnExit.IsChecked == true || userState.RestartOnExit;
		bool flag = _lastApplyNeedsReboot || userState.PendingReboot || _pendingRebootIds.Count > 0;
		SaveUserState();
		if (num && flag)
		{
			string text = ((_pendingRebootIds.Count > 0) ? (string.Join(", ", _pendingRebootIds.Take(5)) + ((_pendingRebootIds.Count > 5) ? "…" : "")) : "process/service tweaks");
			RestartPromptWindow restartPromptWindow = new RestartPromptWindow("Finishing tweaks: " + text);
			restartPromptWindow.ShowDialog();
			if (restartPromptWindow.RestartNow)
			{
				userState.PendingReboot = false;
				userState.PendingRebootTweakIds = new List<string>();
				_userStateSvc.Save(userState);
			}
		}
	}

	[DebuggerNonUserCode]
	[GeneratedCode("PresentationBuildTasks", "10.0.7.0")]
	public void InitializeComponent()
	{
		if (!_contentLoaded)
		{
			_contentLoaded = true;
			Uri resourceLocator = new Uri("/5sTweaks;V9.1.0.0;component/mainwindow.xaml", UriKind.Relative);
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
			AmbientCanvas = (Canvas)target;
			break;
		case 2:
			AmbientOrb1 = (Ellipse)target;
			break;
		case 3:
			AmbientOrb2 = (Ellipse)target;
			break;
		case 4:
			AmbientOrb3 = (Ellipse)target;
			break;
		case 5:
			SidebarAccentBar = (Border)target;
			break;
		case 6:
			TxtDeviceHeader = (TextBlock)target;
			break;
		case 7:
			LogoPulseRing = (Ellipse)target;
			break;
		case 8:
			TxtVersion = (TextBlock)target;
			break;
		case 9:
			NavList = (ListBox)target;
			break;
		case 10:
			BtnTheme = (Button)target;
			break;
		case 11:
			BtnScanTop = (Button)target;
			break;
		case 12:
			BadgeDevice = (Border)target;
			break;
		case 13:
			TxtDeviceBadge = (TextBlock)target;
			break;
		case 14:
			BadgeOptiHealth = (Border)target;
			break;
		case 15:
			TxtOptiHealth = (TextBlock)target;
			break;
		case 16:
			TxtHeroSubtitle = (TextBlock)target;
			break;
		case 17:
			TxtBloatHud = (TextBlock)target;
			break;
		case 18:
			TxtKeepHud = (TextBlock)target;
			break;
		case 19:
			TxtLiveStatus = (TextBlock)target;
			break;
		case 20:
			TxtProcessExplain = (TextBlock)target;
			break;
		case 21:
			TxtOptiScore = (TextBlock)target;
			break;
		case 22:
			TxtProcessBig = (TextBlock)target;
			break;
		case 23:
			ProcessBarFill = (Border)target;
			break;
		case 24:
			TxtProcessGoal = (TextBlock)target;
			break;
		case 25:
			SelectionBanner = (Border)target;
			break;
		case 26:
			TxtSelectionCountBadge = (TextBlock)target;
			break;
		case 27:
			TxtSelectionSummary = (TextBlock)target;
			break;
		case 28:
			SelectionChipsPanel = (WrapPanel)target;
			break;
		case 29:
			TxtPageTitle = (TextBlock)target;
			break;
		case 30:
			TxtPageHint = (TextBlock)target;
			break;
		case 31:
			PageHome = (ScrollViewer)target;
			break;
		case 32:
			TxtAdminBanner = (TextBlock)target;
			break;
		case 33:
			HeroCard = (Border)target;
			break;
		case 34:
			BtnFullOpti = (Button)target;
			break;
		case 35:
			BtnSingularityOnly = (Button)target;
			break;
		case 36:
			BtnQuickIntel = (Button)target;
			break;
		case 37:
			BtnReviewApply = (Button)target;
			break;
		case 38:
			TxtBrightnessStatus = (TextBlock)target;
			break;
		case 39:
			SliderBrightness = (Slider)target;
			break;
		case 40:
			TxtBrightnessPercent = (TextBlock)target;
			break;
		case 41:
			BtnBright25 = (Button)target;
			break;
		case 42:
			BtnBright50 = (Button)target;
			break;
		case 43:
			BtnBright75 = (Button)target;
			break;
		case 44:
			BtnBright100 = (Button)target;
			break;
		case 45:
			BtnBrightnessApply = (Button)target;
			break;
		case 46:
			BtnBrightnessFix = (Button)target;
			break;
		case 47:
			ChkRestoreBrightnessAfterOpti = (CheckBox)target;
			break;
		case 48:
			ChkPreserveMonitorLayout = (CheckBox)target;
			break;
		case 49:
			BtnProFortnite = (Button)target;
			break;
		case 50:
			BtnProFivem = (Button)target;
			break;
		case 51:
			BtnLaptopSilent = (Button)target;
			break;
		case 52:
			BtnApplyBig = (Button)target;
			break;
		case 53:
			TxtSelectedCount = (TextBlock)target;
			break;
		case 54:
			ChkRestorePoint = (CheckBox)target;
			break;
		case 55:
			ChkAskBeforeDestructive = (CheckBox)target;
			break;
		case 56:
			ChkPreserveDisplay = (CheckBox)target;
			break;
		case 57:
			ChkAutoRestartAfterApply = (CheckBox)target;
			break;
		case 58:
			ChkRestartOnExit = (CheckBox)target;
			break;
		case 59:
			BtnBestForPc = (Button)target;
			break;
		case 60:
			BtnBackgroundNuke = (Button)target;
			break;
		case 61:
			BtnOfficeOff = (Button)target;
			break;
		case 62:
			BtnCopilotOff = (Button)target;
			break;
		case 63:
			BtnEdgeOff = (Button)target;
			break;
		case 64:
			BtnRemoveUnused = (Button)target;
			break;
		case 65:
			TxtWelcome = (TextBlock)target;
			break;
		case 66:
			TxtPendingReboot = (TextBlock)target;
			break;
		case 67:
			BtnAppliedTweaks = (Button)target;
			break;
		case 68:
			BtnRevertAllApplied = (Button)target;
			break;
		case 69:
			BtnInstantApply = (Button)target;
			break;
		case 70:
			PageTutorials = (ScrollViewer)target;
			break;
		case 71:
			TxtTutSpecCard = (TextBlock)target;
			break;
		case 72:
			TxtTutTarget = (TextBlock)target;
			break;
		case 73:
			TutorialStepsPanel = (StackPanel)target;
			break;
		case 74:
			BtnTutMyPath = (Button)target;
			break;
		case 75:
			BtnTutMistakes = (Button)target;
			break;
		case 76:
			BtnTutApp = (Button)target;
			break;
		case 77:
			BtnTutPerformance = (Button)target;
			break;
		case 78:
			BtnTutServicesFix = (Button)target;
			break;
		case 79:
			BtnTutNvidia = (Button)target;
			break;
		case 80:
			BtnTutBios = (Button)target;
			break;
		case 81:
			TxtTutBiosSub = (TextBlock)target;
			break;
		case 82:
			BtnTutCpuPark = (Button)target;
			break;
		case 83:
			BtnTutProcesses = (Button)target;
			break;
		case 84:
			BtnTutLaptopSilent = (Button)target;
			break;
		case 85:
			BtnTutFivem = (Button)target;
			break;
		case 86:
			BtnTutBrave = (Button)target;
			break;
		case 87:
			BtnTutNvClean = (Button)target;
			break;
		case 88:
			PageProcess = (ScrollViewer)target;
			break;
		case 89:
			BtnProcessIntel = (Button)target;
			break;
		case 90:
			BtnRealOpti = (Button)target;
			break;
		case 91:
			BtnServiceAudit = (Button)target;
			break;
		case 92:
			BtnProcess42 = (Button)target;
			break;
		case 93:
			BtnSpaceMax = (Button)target;
			break;
		case 94:
			BtnUnder10Quest = (Button)target;
			break;
		case 95:
			BtnProcess50 = (Button)target;
			break;
		case 96:
			BtnLaptopSilentProcess = (Button)target;
			break;
		case 97:
			BtnSvcHostMega = (Button)target;
			break;
		case 98:
			BtnJunk = (Button)target;
			break;
		case 99:
			BtnSystem5s = (Button)target;
			break;
		case 100:
			PageGaming = (ScrollViewer)target;
			break;
		case 101:
			BtnProFortniteGaming = (Button)target;
			break;
		case 102:
			BtnProFivemGaming = (Button)target;
			break;
		case 103:
			BtnProValorant = (Button)target;
			break;
		case 104:
			BtnProApex = (Button)target;
			break;
		case 105:
			BtnProCs2 = (Button)target;
			break;
		case 106:
			BtnProCod = (Button)target;
			break;
		case 107:
			BtnProRoblox = (Button)target;
			break;
		case 108:
			BtnFivem = (Button)target;
			break;
		case 109:
			BtnFortnite = (Button)target;
			break;
		case 110:
			BtnBottleneck = (Button)target;
			break;
		case 111:
			BtnGta = (Button)target;
			break;
		case 112:
			BtnGtaAudio = (Button)target;
			break;
		case 113:
			BtnFivemGuide = (Button)target;
			break;
		case 114:
			PageMemory = (ScrollViewer)target;
			break;
		case 115:
			TxtMemoryHud = (TextBlock)target;
			break;
		case 116:
			BtnMemFlush = (Button)target;
			break;
		case 117:
			BtnMemStandby = (Button)target;
			break;
		case 118:
			BtnMemMemreduct = (Button)target;
			break;
		case 119:
			PageCpu = (ScrollViewer)target;
			break;
		case 120:
			BtnCpuParkGame = (Button)target;
			break;
		case 121:
			BtnCpuParkQuiet = (Button)target;
			break;
		case 122:
			BtnCpuGuide = (Button)target;
			break;
		case 123:
			BtnLaptopDesktopCpu = (Button)target;
			break;
		case 124:
			PageDisk = (ScrollViewer)target;
			break;
		case 125:
			BtnDiskInsane = (Button)target;
			break;
		case 126:
			BtnDiskWindows = (Button)target;
			break;
		case 127:
			BtnDiskSpaceMax = (Button)target;
			break;
		case 128:
			PageGpu = (ScrollViewer)target;
			break;
		case 129:
			BtnNvidiaGuide = (Button)target;
			break;
		case 130:
			BtnNvidiaSafe = (Button)target;
			break;
		case 131:
			BtnNvidiaDriver = (Button)target;
			break;
		case 132:
			BtnLaptopDesktop = (Button)target;
			break;
		case 133:
			BtnDesktopMax = (Button)target;
			break;
		case 134:
			BtnBiosMaster = (Button)target;
			break;
		case 135:
			PageNetwork = (ScrollViewer)target;
			break;
		case 136:
			TxtNetworkStatus = (TextBlock)target;
			break;
		case 137:
			BtnNetFlatZero = (Button)target;
			break;
		case 138:
			BtnNetWifiZero = (Button)target;
			break;
		case 139:
			BtnNetEthernetZero = (Button)target;
			break;
		case 140:
			BtnNetEthernetOmega = (Button)target;
			break;
		case 141:
			BtnNetUltra = (Button)target;
			break;
		case 142:
			BtnNetZero = (Button)target;
			break;
		case 143:
			BtnLatency = (Button)target;
			break;
		case 144:
			BtnMouseKb = (Button)target;
			break;
		case 145:
			PageApps = (ScrollViewer)target;
			break;
		case 146:
			BtnKeepApps = (Button)target;
			break;
		case 147:
			BtnDiscord = (Button)target;
			break;
		case 148:
			BtnBrave = (Button)target;
			break;
		case 149:
			BtnCpuFix = (Button)target;
			break;
		case 150:
			TxtPersonalTips = (TextBlock)target;
			break;
		case 151:
			PageTweaks = (Grid)target;
			break;
		case 152:
			TxtSearch = (TextBox)target;
			break;
		case 153:
			CmbCategory = (ComboBox)target;
			break;
		case 154:
			CmbRisk = (ComboBox)target;
			break;
		case 155:
			LstSidebar = (ListBox)target;
			break;
		case 156:
			TweakPanel = (StackPanel)target;
			break;
		case 157:
			TxtPinnedSelectionCount = (TextBlock)target;
			break;
		case 158:
			BtnClearAllPinned = (Button)target;
			break;
		case 159:
			PinnedSelectionPanel = (StackPanel)target;
			break;
		case 160:
			BtnClearAll = (Button)target;
			break;
		case 161:
			LogPanel = (Border)target;
			break;
		case 162:
			BtnToggleLog = (Button)target;
			break;
		case 163:
			TxtLog = (TextBox)target;
			break;
		case 164:
			ProgressApply = (ProgressBar)target;
			break;
		case 165:
			TxtProgress = (TextBlock)target;
			break;
		case 166:
			TxtBottomStatus = (TextBlock)target;
			break;
		case 167:
			ChkMinimizeToTray = (CheckBox)target;
			break;
		case 168:
			BtnApply = (Button)target;
			break;
		case 169:
			BtnSafeApplyAll = (Button)target;
			break;
		case 170:
			BtnScan = (Button)target;
			break;
		default:
			_contentLoaded = true;
			break;
		}
	}
}
