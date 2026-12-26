@echo off
chcp 65001 >nul
cd /d "%TEMP%"
title Muzamin v1.0 - Uninstaller
set "MZ_SELF=%~f0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "$raw=[IO.File]::ReadAllText($env:MZ_SELF,[Text.Encoding]::UTF8); $tag='::MUZAMIN_'+'PS1_BEGIN::'; $idx=$raw.IndexOf($tag); if($idx -lt 0){Write-Host 'Uninstaller payload missing!' -ForegroundColor Red; exit 1}; $ps=$raw.Substring($idx+$tag.Length).TrimStart([char]13,[char]10); $tmp=Join-Path $env:TEMP ('Muzamin_Uninstall_'+[guid]::NewGuid().ToString('N')+'.ps1'); [IO.File]::WriteAllText($tmp,$ps,[Text.UTF8Encoding]::new($true)); & $tmp; $ec=$LASTEXITCODE; Remove-Item -Force -ErrorAction SilentlyContinue $tmp; exit $ec"
echo.
pause
exit /b
::MUZAMIN_PS1_BEGIN::
<#
.SYNOPSIS
    Clean uninstaller for Muzamin (مُزامِن) on Windows.
    Removes ONLY Muzamin's files from DaVinci Resolve (Muzamin.lua & Muzamin.drfx),
    Start Menu shortcuts, and the installed %LOCALAPPDATA%\Muzamin folder,
    without deleting any user projects, other scripts, saved texts, or custom presets.
#>
$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new($false)
$OutputEncoding = [System.Text.UTF8Encoding]::new($false)

$ResolveSupport = Join-Path $env:APPDATA "Blackmagic Design\DaVinci Resolve\Support\Fusion"
$InstallDir = Join-Path $env:LOCALAPPDATA "Muzamin"
$AppDataDir = Join-Path $env:LOCALAPPDATA "TashkeelSync"
$StartMenuDir = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs\Muzamin"

Write-Host ""
Write-Host "=================================================================" -ForegroundColor Yellow
Write-Host "      إزالة إضافة مُزامِن (Muzamin) من DaVinci Resolve والنظام" -ForegroundColor Yellow
Write-Host "=================================================================" -ForegroundColor Yellow

# 1. Stop any running Muzamin local server process so files can be removed cleanly
try {
    $procs = Get-CimInstance Win32_Process -Filter "Name='python.exe' OR Name='pythonw.exe'" -ErrorAction SilentlyContinue
    foreach ($p in $procs) {
        if ($p.CommandLine -and ($p.CommandLine -match 'run_server\.py') -and ($p.CommandLine -match 'Muzamin')) {
            Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
            Write-Host "  [تم الإيقاف] خادم مُزامِن المحلي (PID $($p.ProcessId))" -ForegroundColor Gray
        }
    }
    Start-Sleep -Milliseconds 300
} catch {}

# 2. Remove ONLY Muzamin files from DaVinci Resolve Support folders
$ResolveTargets = @(
    (Join-Path $ResolveSupport "Scripts\Utility\Muzamin.lua"),
    (Join-Path $ResolveSupport "Scripts\Edit\Muzamin.lua"),
    (Join-Path $ResolveSupport "Templates\Muzamin.drfx"),
    (Join-Path $ResolveSupport "Scripts\Utility\TashkeelSync.lua"),
    (Join-Path $ResolveSupport "Scripts\Edit\TashkeelSync.lua"),
    (Join-Path $ResolveSupport "Templates\TashkeelSync.drfx")
)

$RemovedCount = 0
foreach ($path in $ResolveTargets) {
    if (Test-Path $path) {
        Remove-Item -Force $path
        Write-Host "  [تم الحذف] $path" -ForegroundColor Green
        $RemovedCount++
    }
}

# 3. Remove Start Menu shortcuts
if (Test-Path $StartMenuDir) {
    Remove-Item -Recurse -Force $StartMenuDir -ErrorAction SilentlyContinue
    Write-Host "  [تم الحذف] اختصارات قائمة ابدأ ($StartMenuDir)" -ForegroundColor Green
    $RemovedCount++
}

# 4. Remove bridge & install_config only (keep user's saved_texts, user_presets, sessions safe)
foreach ($runtimeItem in @((Join-Path $AppDataDir "install_config.json"), (Join-Path $AppDataDir "bridge"))) {
    if (Test-Path $runtimeItem) {
        Remove-Item -Recurse -Force $runtimeItem -ErrorAction SilentlyContinue
    }
}

# 5. Remove installed %LOCALAPPDATA%\Muzamin folder
if (Test-Path $InstallDir) {
    $selfPath = $MyInvocation.MyCommand.Path
    $insideInstall = $selfPath -and ($selfPath.StartsWith($InstallDir, [System.StringComparison]::OrdinalIgnoreCase))
    if ($insideInstall) {
        # Schedule deferred cleanup right after script exits
        Start-Process -WindowStyle Hidden -FilePath "cmd.exe" -ArgumentList "/c ping 127.0.0.1 -n 3 >nul & rmdir /s /q `"$InstallDir`""
        Write-Host "  [تم الحذف] مجلد التثبيت ($InstallDir)" -ForegroundColor Green
        $RemovedCount++
    } else {
        Remove-Item -Recurse -Force $InstallDir -ErrorAction SilentlyContinue
        Write-Host "  [تم الحذف] مجلد التثبيت ($InstallDir)" -ForegroundColor Green
        $RemovedCount++
    }
}

Write-Host ""
if ($RemovedCount -eq 0) {
    Write-Host "  لم يتم العثور على ملفات لمُزامِن (ربما تمت إزالتها مسبقاً)." -ForegroundColor Cyan
} else {
    Write-Host "  تمت إزالة مُزامِن (Muzamin) بنجاح تام." -ForegroundColor Green
}

Write-Host ""
Write-Host "ملاحظة: لم يتم مسح أي من ملفاتك الشخصية (النصوص المحفوظة، القوالب المخصصة،" -ForegroundColor Gray
Write-Host "الجلسات، أو مشاريع DaVinci Resolve). أعد تشغيل دافنشي لتحديث القوائم." -ForegroundColor Gray
Write-Host ""
