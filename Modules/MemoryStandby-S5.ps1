$script:Root = $global:S5Root

function Invoke-S5MemoryStandbyPurge {
    param(
        [ValidateSet('silent', 'normal', 'max')]
        [string]$Mode = 'normal'
    )

    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $freeBefore = if ($os) { [double]$os.FreePhysicalMemory } else { 0 }

    $typeDef = @'
using System;
using System.Diagnostics;
using System.Runtime.InteropServices;
public static class S5MemNative {
    [StructLayout(LayoutKind.Sequential)]
    public struct MEMORY_LIST_COMMAND { public int Command; }
    [DllImport("ntdll.dll")]
    public static extern int NtSetSystemInformation(int cls, ref MEMORY_LIST_COMMAND cmd, int len);
    [DllImport("psapi.dll")]
    public static extern bool EmptyWorkingSet(IntPtr h);
    [DllImport("advapi32.dll", SetLastError=true)]
    public static extern bool OpenProcessToken(IntPtr h, uint acc, out IntPtr tok);
    [DllImport("advapi32.dll", CharSet=CharSet.Unicode)]
    public static extern bool LookupPrivilegeValue(string s, string n, out long luid);
    [DllImport("advapi32.dll", SetLastError=true)]
    public static extern bool AdjustTokenPrivileges(IntPtr tok, bool dis, ref TokPriv tp, int len, IntPtr p, IntPtr r);
    [StructLayout(LayoutKind.Sequential)]
    public struct TokPriv { public uint Count; public long Luid; public uint Attr; }
    [DllImport("kernel32.dll")]
    public static extern bool CloseHandle(IntPtr h);
    public static bool EnableQuota() {
        IntPtr tok;
        if (!OpenProcessToken(Process.GetCurrentProcess().Handle, 0x28, out tok)) return false;
        try {
            long luid;
            if (!LookupPrivilegeValue(null, "SeIncreaseQuotaPrivilege", out luid)) return false;
            var tp = new TokPriv { Count = 1, Luid = luid, Attr = 2 };
            return AdjustTokenPrivileges(tok, false, ref tp, 0, IntPtr.Zero, IntPtr.Zero);
        } finally { CloseHandle(tok); }
    }
    public static bool Purge(int cmd) {
        var c = new MEMORY_LIST_COMMAND { Command = cmd };
        return NtSetSystemInformation(80, ref c, Marshal.SizeOf(c)) == 0;
    }
}
'@
    try { Add-Type -TypeDefinition $typeDef -Language CSharp -ErrorAction Stop } catch { }

    $standbyOk = $false
    if ([S5MemNative]::EnableQuota()) {
        [void][S5MemNative]::Purge(5)
        if ($Mode -ne 'silent') { [void][S5MemNative]::Purge(4) }
        else { Start-Sleep -Milliseconds 50; [void][S5MemNative]::Purge(4) }
        $standbyOk = $true
    }

    $skip = @('System','Idle','Registry','smss','csrss','wininit','services','lsass','dwm','winlogon')
    $trimmed = 0
    Get-Process -ErrorAction SilentlyContinue | ForEach-Object {
        if ($_.Id -le 4 -or ($skip -contains $_.ProcessName)) { return }
        if ($Mode -eq 'silent') {
            if ($_.PriorityClass -notin @('Idle','BelowNormal')) { return }
            if ($_.WorkingSet64 -lt 12MB) { return }
        }
        try {
            if ([S5MemNative]::EmptyWorkingSet($_.Handle)) { $script:trimmed++ }
        } catch { }
    }

    Start-Sleep -Milliseconds 150
    $os2 = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $freeAfter = if ($os2) { [double]$os2.FreePhysicalMemory } else { 0 }
    $mb = if ($freeBefore -gt 0 -and $freeAfter -gt $freeBefore) {
        [math]::Round(($freeAfter - $freeBefore) / 1024, 1)
    } else { 0 }

    if ($mb -gt 0) {
        Write-S5Log "Memory purge: +${mb} MB free (standby=$standbyOk, trimmed=$trimmed)" 'OK'
    } else {
        Write-S5Log "Memory purge done (standby=$standbyOk, trimmed=$trimmed)" 'OK'
    }
    return @{ FreedMb = $mb; Standby = $standbyOk; Trimmed = $trimmed }
}
