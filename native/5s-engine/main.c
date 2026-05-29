#define WIN32_LEAN_AND_MEAN
#define _CRT_SECURE_NO_WARNINGS
#include <windows.h>
#include <tlhelp32.h>
#include <psapi.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#pragma comment(lib, "psapi.lib")

static const char* kExactBloat[] = {
    "SearchHost", "SearchIndexer", "SearchProtocolHost", "SearchFilterHost", "SearchApp",
    "StartMenuExperienceHost", "WidgetService", "Widgets", "ShellExperienceHost",
    "GameBar", "GameBarPresenceWriter", "GameBarFTServer", "XboxPcApp", "XboxApp", "XboxGameBarWidgets",
    "YourPhoneAppProxy", "PhoneExperienceHost", "CrossDeviceResume", "CrossDeviceService", "PhoneLink",
    "MicrosoftEdgeUpdate", "MicrosoftEdge", "msedge", "msedgewebview2", "identity_helper",
    "elevation_service", "MicrosoftEdgeCP", "browser_broker", "pwahelper",
    "OneDrive", "OneDriveStandaloneUpdater", "FileCoAuth",
    "Copilot", "WidgetsPlatform", "WebExperienceHost", "Cortana", "MicrosoftStartFeedProvider",
    "OmenCommandCenter", "OmenCap", "OmenInstallMonitor", "HPSystemEventUtilityHost",
    "TouchpointAnalyticsClient", "HPAudioSwitch", "SysInfoCap", "HPCommRecovery",
    "WildTangentHelperService", "HPJumpStartBridge", "HPSupportSolutionsFramework",
    "MusNotification", "MusNotificationUx", "DeviceCensus", "CompatTelRunner",
    "Teams", "ms-teams", "SkypeApp", "SkypeBackgroundHost",
    "WinStore.App", "backgroundTaskHost", "BackgroundTransferHost",
    "TextInputHost", "Video.UI", "LockApp",
    "AdobeUpdateService", "AdobeARM", "CCXProcess", "CoreSync", "AGSService",
    "EpicGames", "EpicWebHelper", "Origin",
    "Zoom", "Slack", "Dropbox", "Spotify", "SpotifyWebHelper", "iTunesHelper",
    "SDXHelper", "WINWORD", "EXCEL", "POWERPNT", "MSACCESS", "MSPUB", "ONENOTE",
    "OUTLOOK", "olk", "OfficeClickToRun", "OfficeC2RClient", "AppVShNotify",
    "msedgewebview2", "MicrosoftEdgeSH", "edgeupdate", "edgeupdatem",
    NULL
};

static const char* kSubBloat[] = {
    "edge", "onedrive", "xbox", "widget", "search", "copilot", "phone", "teams",
    "office", "outlook", "winword", "excel", "powerpnt", "onenote", "msaccess",
    "omen", "touchpoint", "wildtangent", "mcafee", "webadvisor", "hpcomm",
    "gamebar", "cortana", "bing", "skype", "clipchamp", "solitaire",
    "feedback", "gethelp", "zune", "mixedreality", "yourphone", "store",
    NULL
};

static const char* kProtected[] = {
    "csrss", "winlogon", "lsass", "services", "svchost", "dwm", "explorer",
    "5sTweaks", "5s-engine", "System", "Registry", "smss", "fontdrvhost",
    "MsMpEng", "NisSrv", "audiodg", "conhost",
    "powershell", "pwsh", "cmd", "WmiPrvSE",
    NULL
};

static int is_protected(const char* name) {
    int i;
    for (i = 0; kProtected[i]; i++)
        if (_stricmp(name, kProtected[i]) == 0) return 1;
    if (_strnicmp(name, "5s", 2) == 0) return 1;
    if (_stricmp(name, "RuntimeBroker") == 0) return 1;
    if (_stricmp(name, "dllhost") == 0) return 1;
    return 0;
}

static int is_bloat(const char* name) {
    int i;
    if (is_protected(name)) return 0;
    for (i = 0; kExactBloat[i]; i++)
        if (_stricmp(name, kExactBloat[i]) == 0) return 1;
    for (i = 0; kSubBloat[i]; i++)
        if (strstr(name, kSubBloat[i]) != NULL) return 1;
    if (strstr(name, "HP") || strstr(name, "Omen")) return 1;
    return 0;
}

static int count_processes(void) {
    HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (snap == INVALID_HANDLE_VALUE) return 0;
    PROCESSENTRY32 pe;
    pe.dwSize = sizeof(pe);
    int n = 0;
    if (Process32First(snap, &pe)) {
        do { n++; } while (Process32Next(snap, &pe));
    }
    CloseHandle(snap);
    return n;
}

static int trim_working_set(DWORD pid) {
    HANDLE h = OpenProcess(PROCESS_QUERY_INFORMATION | PROCESS_SET_QUOTA, FALSE, pid);
    if (!h) return 0;
    if (SetProcessWorkingSetSize(h, (SIZE_T)-1, (SIZE_T)-1)) {
        CloseHandle(h);
        return 1;
    }
    CloseHandle(h);
    return 0;
}

static int trim_bloat_memory(void) {
    HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (snap == INVALID_HANDLE_VALUE) return 0;
    PROCESSENTRY32 pe;
    pe.dwSize = sizeof(pe);
    int n = 0;
    if (Process32First(snap, &pe)) {
        do {
            if (!is_bloat(pe.szExeFile)) continue;
            n += trim_working_set(pe.th32ProcessID);
        } while (Process32Next(snap, &pe));
    }
    CloseHandle(snap);
    return n;
}

static int kill_bloat_once(void) {
    HANDLE snap = CreateToolhelp32Snapshot(TH32CS_SNAPPROCESS, 0);
    if (snap == INVALID_HANDLE_VALUE) return 0;
    PROCESSENTRY32 pe;
    pe.dwSize = sizeof(pe);
    int killed = 0;
    if (Process32First(snap, &pe)) {
        do {
            if (!is_bloat(pe.szExeFile)) continue;
            trim_working_set(pe.th32ProcessID);
            HANDLE h = OpenProcess(PROCESS_TERMINATE, FALSE, pe.th32ProcessID);
            if (h) {
                if (TerminateProcess(h, 1)) killed++;
                CloseHandle(h);
            }
        } while (Process32Next(snap, &pe));
    }
    CloseHandle(snap);
    return killed;
}

static int run_cmd(const char* cmd) {
    STARTUPINFOA si;
    PROCESS_INFORMATION pi;
    char buf[2048];
    memset(&si, 0, sizeof(si));
    si.cb = sizeof(si);
    si.dwFlags = STARTF_USESHOWWINDOW;
    si.wShowWindow = SW_HIDE;
    memset(&pi, 0, sizeof(pi));
    strncpy(buf, cmd, sizeof(buf) - 1);
    if (!CreateProcessA(NULL, buf, NULL, NULL, FALSE, CREATE_NO_WINDOW, NULL, NULL, &si, &pi))
        return 0;
    WaitForSingleObject(pi.hProcess, 20000);
    CloseHandle(pi.hProcess);
    CloseHandle(pi.hThread);
    return 1;
}

static void run_tcp_tune(void) {
    const char* cmds[] = {
        "netsh int tcp set global autotuninglevel=disabled",
        "netsh int tcp set global chimney=disabled",
        "netsh int tcp set global dca=enabled",
        "netsh int tcp set global rss=enabled",
        "netsh int tcp set global timestamps=disabled",
        "netsh int tcp set global ecncapability=disabled",
        "netsh int tcp set global rsc=disabled",
        "netsh int tcp set supplemental internet congestionprovider=ctcp",
        NULL
    };
    int i;
    for (i = 0; cmds[i]; i++) run_cmd(cmds[i]);
}

static void emit_result(int before, int killed, int trimmed, const char* engine) {
    printf("{\"ok\":true,\"before\":%d,\"after\":%d,\"killed\":%d,\"trimmed\":%d,\"engine\":\"%s\"}\n",
           before, count_processes(), killed, trimmed, engine);
    fflush(stdout);
}

static void run_hyperion(int passes) {
    int before = count_processes();
    int total = 0;
    int p;
    for (p = 0; p < passes; p++) {
        total += kill_bloat_once();
        Sleep(100);
    }
    emit_result(before, total, 0, "5s-native-c-v4");
}

static void run_omega(int passes) {
    int before = count_processes();
    int killed = 0, trimmed = 0;
    int p;
    run_tcp_tune();
    for (p = 0; p < passes; p++) {
        trimmed += trim_bloat_memory();
        killed += kill_bloat_once();
        Sleep(80);
    }
    trimmed += trim_bloat_memory();
    emit_result(before, killed, trimmed, "5s-native-omega-v4");
}

static void run_annihilate(int passes) {
    run_omega(passes);
}

int main(int argc, char** argv) {
    int passes = 10;
    int mode = 0;

    for (int i = 1; i < argc; i++) {
        if (strcmp(argv[i], "--hyperion") == 0) mode = 1;
        else if (strcmp(argv[i], "--full") == 0) mode = 2;
        else if (strcmp(argv[i], "--annihilate") == 0) mode = 5;
        else if (strcmp(argv[i], "--omega") == 0) mode = 6;
        else if (strcmp(argv[i], "--tcp") == 0) mode = 3;
        else if (strcmp(argv[i], "--count") == 0) mode = 4;
        else if (strncmp(argv[i], "--passes=", 9) == 0) {
            passes = atoi(argv[i] + 9);
            if (passes < 1) passes = 1;
            if (passes > 32) passes = 32;
        }
    }

    if (mode == 4) { printf("{\"count\":%d}\n", count_processes()); return 0; }
    if (mode == 3) { run_tcp_tune(); printf("{\"ok\":true,\"tcp\":true}\n"); return 0; }
    if (mode == 1) { run_hyperion(passes); return 0; }
    if (mode == 6) { run_omega(passes); return 0; }
    if (mode == 2 || mode == 5) { run_annihilate(passes); return 0; }

    fprintf(stderr, "5s-engine: --omega | --annihilate | --hyperion | --tcp | --count\n");
    return 1;
}
