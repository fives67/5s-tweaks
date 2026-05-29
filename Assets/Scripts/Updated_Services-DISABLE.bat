@echo off
REM 5s Tweaks — DISABLE bloat services (opposite of Updated_Services RESTORE)
REM Run as Administrator. Reboot after.

sc config SysMain start= disabled
sc stop SysMain 2>nul

sc config DiagTrack start= disabled
sc stop DiagTrack 2>nul

sc config dmwappushservice start= disabled
sc stop dmwappushservice 2>nul

sc config WSearch start= disabled
sc stop WSearch 2>nul

sc config MapsBroker start= disabled
sc stop MapsBroker 2>nul

sc config RetailDemo start= disabled
sc stop RetailDemo 2>nul

sc config XboxGipSvc start= disabled
sc stop XboxGipSvc 2>nul
sc config XblAuthManager start= disabled
sc stop XblAuthManager 2>nul
sc config XblGameSave start= disabled
sc stop XblGameSave 2>nul
sc config XboxNetApiSvc start= disabled
sc stop XboxNetApiSvc 2>nul

sc config CDPSvc start= disabled
sc stop CDPSvc 2>nul
sc config WpnService start= disabled
sc stop WpnService 2>nul
sc config OneSyncSvc start= disabled
sc stop OneSyncSvc 2>nul

sc config WerSvc start= disabled
sc stop WerSvc 2>nul
sc config PcaSvc start= disabled
sc stop PcaSvc 2>nul
sc config Fax start= disabled
sc stop Fax 2>nul
sc config Spooler start= disabled
sc stop Spooler 2>nul

sc config PhoneSvc start= disabled
sc stop PhoneSvc 2>nul
sc config wisvc start= disabled
sc stop wisvc 2>nul

echo 5s: Bloat services disabled. Full shutdown + reboot PC now.
timeout /t 3
