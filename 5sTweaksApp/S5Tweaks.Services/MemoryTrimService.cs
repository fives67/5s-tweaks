using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Threading;
using System.Threading.Tasks;

namespace S5Tweaks.Services;

public enum MemoryFlushMode
{
	SilentAuto,
	Normal,
	Aggressive
}

public sealed class MemoryFlushResult
{
	public bool Success { get; init; }
	public long FreedMb { get; init; }
	public long FreeMbAfter { get; init; }
	public int UsedPercentAfter { get; init; }
	public string Detail { get; init; } = "";
}

public sealed class MemoryTrimService
{
	private const int SystemMemoryListInformation = 80;
	private const int MemoryPurgeLowPriorityStandbyList = 5;
	private const int MemoryPurgeStandbyList = 4;
	private static readonly HashSet<string> NeverTrimProcessNames = new(StringComparer.OrdinalIgnoreCase)
	{
		"System", "Idle", "Registry", "smss", "csrss", "wininit", "services", "lsass", "svchost", "dwm", "winlogon"
	};

	private readonly ProcessCountService _proc = new();
	private long _lastFreeMb;
	private long _lastFreedMb;
	private DateTime _lastFlushUtc = DateTime.MinValue;
	private string _lastDetail = "";

	public int AutoFlushThresholdPercent { get; set; } = 65;
	public TimeSpan AutoFlushCooldown { get; set; } = TimeSpan.FromSeconds(90);

	public (long totalMb, long freeMb, int usedPercent) GetMemorySnapshot()
	{
		MEMORYSTATUSEX status = new() { dwLength = (uint)Marshal.SizeOf<MEMORYSTATUSEX>() };
		if (!GlobalMemoryStatusEx(ref status))
		{
			return (0, 0, 0);
		}
		long totalMb = (long)(status.ullTotalPhys / 1048576UL);
		long freeMb = (long)(status.ullAvailPhys / 1048576UL);
		int usedPercent = (totalMb > 0) ? (int)Math.Clamp(100.0 * (totalMb - freeMb) / totalMb, 0, 100) : 0;
		return (totalMb, freeMb, usedPercent);
	}

	public string FormatHud(MemoryFlushResult? last = null)
	{
		var (totalMb, freeMb, usedPercent) = GetMemorySnapshot();
		if (totalMb <= 0)
		{
			return "RAM: unavailable — run as administrator for full flush";
		}
		long usedMb = totalMb - freeMb;
		string freed = (_lastFreedMb > 0) ? $" · last flush +{_lastFreedMb:N0} MB" : "";
		if (last != null && last.FreedMb > 0)
		{
			freed = $" · freed +{last.FreedMb:N0} MB";
		}
		return $"RAM {usedMb:N0} / {totalMb:N0} MB ({usedPercent}% used) · {freeMb:N0} MB free{freed} · {_proc.GetProcessCount()} proc";
	}

	public bool ShouldAutoFlush()
	{
		var (_, _, usedPercent) = GetMemorySnapshot();
		if (usedPercent < AutoFlushThresholdPercent)
		{
			return false;
		}
		return DateTime.UtcNow - _lastFlushUtc >= AutoFlushCooldown;
	}

	public Task<MemoryFlushResult> FlushAsync(MemoryFlushMode mode, CancellationToken cancellationToken = default)
	{
		return Task.Run(() => FlushCore(mode, cancellationToken), cancellationToken);
	}

	private MemoryFlushResult FlushCore(MemoryFlushMode mode, CancellationToken cancellationToken)
	{
		var (totalMb, freeBefore, usedBefore) = GetMemorySnapshot();
		if (totalMb <= 0)
		{
			return new MemoryFlushResult { Success = false, Detail = "Could not read memory stats." };
		}

		bool privileged = TryEnableIncreaseQuotaPrivilege();
		bool standbyOk = false;
		bool lowStandbyOk = false;
		if (privileged)
		{
			standbyOk = PurgeStandby(MemoryPurgeLowPriorityStandbyList);
			if (mode != MemoryFlushMode.SilentAuto)
			{
				standbyOk = PurgeStandby(MemoryPurgeStandbyList) || standbyOk;
			}
			else
			{
				lowStandbyOk = standbyOk;
				Thread.Sleep(40);
				standbyOk = PurgeStandby(MemoryPurgeStandbyList) || standbyOk;
			}
		}

		int trimmed = 0;
		if (mode == MemoryFlushMode.Aggressive)
		{
			trimmed = TrimWorkingSets(aggressive: true, cancellationToken);
		}
		else if (mode == MemoryFlushMode.Normal)
		{
			trimmed = TrimWorkingSets(aggressive: false, cancellationToken);
		}
		else
		{
			trimmed = TrimWorkingSets(aggressive: false, cancellationToken, idleOnly: true);
		}

		Thread.Sleep(mode == MemoryFlushMode.SilentAuto ? 80 : 200);
		var (_, freeAfter, usedAfter) = GetMemorySnapshot();
		long freed = Math.Max(0, freeAfter - freeBefore);
		_lastFreeMb = freeAfter;
		_lastFreedMb = freed;
		_lastFlushUtc = DateTime.UtcNow;
		_lastDetail = BuildDetail(privileged, standbyOk, lowStandbyOk, trimmed, freed);

		return new MemoryFlushResult
		{
			Success = privileged || trimmed > 0,
			FreedMb = freed,
			FreeMbAfter = freeAfter,
			UsedPercentAfter = usedAfter,
			Detail = _lastDetail
		};
	}

	private static string BuildDetail(bool privileged, bool standbyOk, bool lowStandbyOk, int trimmed, long freedMb)
	{
		if (!privileged)
		{
			return $"Working sets trimmed ({trimmed} proc). Run as admin to purge standby cache (+visible free RAM).";
		}
		if (freedMb > 0)
		{
			return $"Standby purge OK · trimmed {trimmed} proc · +{freedMb:N0} MB free";
		}
		if (standbyOk || lowStandbyOk)
		{
			return $"Standby purge OK · trimmed {trimmed} proc (RAM already tight or in use by games)";
		}
		return $"Trimmed {trimmed} processes; standby API returned no extra free RAM";
	}

	private static bool PurgeStandby(int command)
	{
		MEMORY_LIST_COMMAND cmd = new() { Command = command };
		int status = NtSetSystemInformation(SystemMemoryListInformation, ref cmd, Marshal.SizeOf<MEMORY_LIST_COMMAND>());
		return status == 0;
	}

	private static int TrimWorkingSets(bool aggressive, CancellationToken cancellationToken, bool idleOnly = false)
	{
		int count = 0;
		Process[] processes = Process.GetProcesses();
		try
		{
			foreach (Process process in processes)
			{
				cancellationToken.ThrowIfCancellationRequested();
				if (process.Id <= 4 || NeverTrimProcessNames.Contains(process.ProcessName))
				{
					continue;
				}
				try
				{
					if (idleOnly)
					{
						if (process.PriorityClass != ProcessPriorityClass.Idle && process.PriorityClass != ProcessPriorityClass.BelowNormal)
						{
							continue;
						}
						if (process.WorkingSet64 < 12 * 1024 * 1024)
						{
							continue;
						}
					}
					else if (!aggressive)
					{
						if (process.PriorityClass == ProcessPriorityClass.High || process.PriorityClass == ProcessPriorityClass.RealTime)
						{
							continue;
						}
						string name = process.ProcessName;
						if (name.Contains("FiveM", StringComparison.OrdinalIgnoreCase) || name.Contains("GTA", StringComparison.OrdinalIgnoreCase)
							|| name.Contains("cod", StringComparison.OrdinalIgnoreCase) || name.Contains("valorant", StringComparison.OrdinalIgnoreCase)
							|| name.Contains("cs2", StringComparison.OrdinalIgnoreCase) || name.Contains("Fortnite", StringComparison.OrdinalIgnoreCase))
						{
							continue;
						}
					}
					if (EmptyWorkingSet(process.Handle))
					{
						count++;
					}
				}
				catch
				{
				}
			}
		}
		finally
		{
			foreach (Process p in processes)
			{
				try { p.Dispose(); } catch { }
			}
		}
		return count;
	}

	private static bool TryEnableIncreaseQuotaPrivilege()
	{
		try
		{
			if (!OpenProcessToken(Process.GetCurrentProcess().Handle, 0x28, out IntPtr token))
			{
				return false;
			}
			try
			{
				if (!LookupPrivilegeValue(null, "SeIncreaseQuotaPrivilege", out LUID luid))
				{
					return false;
				}
				TOKEN_PRIVILEGES tp = new()
				{
					PrivilegeCount = 1,
					Luid = luid,
					Attributes = 2
				};
				return AdjustTokenPrivileges(token, false, ref tp, 0, IntPtr.Zero, IntPtr.Zero);
			}
			finally
			{
				CloseHandle(token);
			}
		}
		catch
		{
			return false;
		}
	}

	[StructLayout(LayoutKind.Sequential)]
	private struct MEMORY_LIST_COMMAND
	{
		public int Command;
	}

	[StructLayout(LayoutKind.Sequential)]
	private struct MEMORYSTATUSEX
	{
		public uint dwLength;
		public uint dwMemoryLoad;
		public ulong ullTotalPhys;
		public ulong ullAvailPhys;
		public ulong ullTotalPageFile;
		public ulong ullAvailPageFile;
		public ulong ullTotalVirtual;
		public ulong ullAvailVirtual;
		public ulong ullAvailExtendedVirtual;
	}

	[StructLayout(LayoutKind.Sequential)]
	private struct LUID
	{
		public uint LowPart;
		public int HighPart;
	}

	[StructLayout(LayoutKind.Sequential)]
	private struct TOKEN_PRIVILEGES
	{
		public uint PrivilegeCount;
		public LUID Luid;
		public uint Attributes;
	}

	[DllImport("kernel32.dll", SetLastError = true)]
	private static extern bool GlobalMemoryStatusEx(ref MEMORYSTATUSEX lpBuffer);

	[DllImport("psapi.dll", SetLastError = true)]
	private static extern bool EmptyWorkingSet(IntPtr hProcess);

	[DllImport("ntdll.dll")]
	private static extern int NtSetSystemInformation(int systemInformationClass, ref MEMORY_LIST_COMMAND systemInformation, int systemInformationLength);

	[DllImport("advapi32.dll", SetLastError = true)]
	private static extern bool OpenProcessToken(IntPtr processHandle, uint desiredAccess, out IntPtr tokenHandle);

	[DllImport("advapi32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
	private static extern bool LookupPrivilegeValue(string? lpSystemName, string lpName, out LUID lpLuid);

	[DllImport("advapi32.dll", SetLastError = true)]
	private static extern bool AdjustTokenPrivileges(IntPtr tokenHandle, bool disableAllPrivileges, ref TOKEN_PRIVILEGES newState, int bufferLength, IntPtr previousState, IntPtr returnLength);

	[DllImport("kernel32.dll", SetLastError = true)]
	private static extern bool CloseHandle(IntPtr hObject);
}
