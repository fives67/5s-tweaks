@echo off                                           Credit: Xuhly

REM --- Enable SysMain (Superfetch for Windows 10 Pro Users) ---
sc config SysMain start=auto
net start SysMain

REM --- Enable Dnscache ---
sc config Dnscache start=auto
net start Dnscache

REM --- Enable DiagTrack ---
sc config DiagTrack start=auto
net start DiagTrack

REM --- Enable Explorer ---
sc config Explorer start=auto
net start Explorer

REM --- Enable Program Compatibility Assistant Service ---
sc config PcaSvc start=auto
net start PcaSvc

REM --- Enable DPS ---
sc config DPS start=auto
net start DPS

REM --- Enable EventLog ---
sc config EventLog start=auto
net start EventLog

echo All services have been enabled.
pause                                               