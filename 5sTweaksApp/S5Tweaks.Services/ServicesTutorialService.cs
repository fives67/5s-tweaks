namespace S5Tweaks.Services;

public sealed class ServicesTutorialService
{
	public string BuildServicesFixGuide()
	{
		return "FIX SERVICES — WHEN TO USE THIS\r\n================================\r\n5s FULL OPTI disables SysMain (Superfetch) and other services to lower process count and disk noise while gaming.\r\n\r\nWHEN YOU MIGHT NEED TO TURN SERVICES BACK ON\r\n------------------------------------------\r\n• Games or apps feel sluggish loading the second time you open them\r\n• Windows Search feels broken (if you re-enabled indexing elsewhere)\r\n• You want telemetry/DiagTrack back for troubleshooting\r\n• A program tells you a service is missing\r\n\r\nOPTION A — ENABLE SYSMAIN ONLY (most common)\r\n--------------------------------------------\r\n1. Tutorials → Fix services →「Enable SysMain only」\r\n2. Or run in Admin CMD:\r\n   sc config SysMain start= auto\r\n   net start SysMain\r\n3. Reboot once\r\n\r\nOPTION B — RUN UPDATED SERVICES (full restore script)\r\n-----------------------------------------------------\r\nEnables: SysMain, Dnscache, DiagTrack, PcaSvc, DPS, EventLog\r\n1. Tutorials → Fix services →「Run Updated Services.bat」\r\n2. Click Yes on UAC\r\n3. Reboot after it finishes\r\n\r\nTO DISABLE SYSMAIN AGAIN (after gaming opti)\r\n--------------------------------------------\r\n• Lower processes tab or FULL OPTI already sets SysMain off\r\n• Admin CMD: sc config SysMain start= disabled\r\n• Or apply ELITE process pack again\r\n\r\nNOTE\r\n----\r\nDnscache (DNS Client) is required for internet — Updated Services turns it back on.\r\nIf you only need Superfetch, use Option A.";
	}

	public string BuildSysMainOnlySteps()
	{
		return "ENABLE SYSMAIN (SUPERFETCH) — QUICK STEPS\r\n=======================================\r\n1. Close FiveM / heavy games\r\n2. In 5s Tweaks: Tutorials → Fix services → Enable SysMain only\r\n3. Wait for green OK in live log\r\n4. Restart PC\r\n\r\nManual (Admin Command Prompt):\r\n  sc config SysMain start= auto\r\n  net start SysMain\r\n\r\nTo turn OFF again later:\r\n  sc stop SysMain\r\n  sc config SysMain start= disabled";
	}
}
