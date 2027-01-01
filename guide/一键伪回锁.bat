@echo off
setlocal EnableExtensions EnableDelayedExpansion
chcp 65001 >nul 2>&1
cd /d "%~dp0"
title Redmi K70 Pro (manet) PABL-FB 一键伪回锁

set "FB=fastboot"
set "ADB=adb"
if exist "platform-tools\fastboot.exe" set "FB=platform-tools\fastboot.exe"
if exist "platform-tools\adb.exe" set "ADB=platform-tools\adb.exe"

set "IMG=firmware\uefi_manet_nosb_v4.img"
set "PACK=firmware\K70Pro_PABL-FB_lossless_boot.img"
set "OLDABL=firmware\abl_OS3.0.9.0.WNMCNXM.img"
set "GPTA=firmware\Fastboot_GPT_both4_A.bin"
set "RGPT=restore\Fastboot_GPT_both4_stock_A.bin"
set "RBOOT=restore\boot_manet_current.img"
set "RABL=restore\abl_manet_current.img"
set "BACKUP=backup_manet"

if /i "%~1"=="--restore-action" goto :DO_RESTORE
if /i "%~1"=="--test-only" goto :TEST_BOOT

cls
echo ================================================================================
echo Redmi K70 Pro (manet) PABL-FB 一键伪回锁
echo 仅适用于国行 Redmi K70 Pro / manet / 23117RK66C / A 槽
echo 本流程不会执行 oem lock；伪回锁完成后保持 Bootloader unlocked 即可。
echo ================================================================================
echo.

for %%F in ("%IMG%" "%PACK%" "%OLDABL%" "%GPTA%") do (
  if not exist %%F (
    echo [已拦截] 缺少文件：%%F
    echo 请先完整解压离线引导包，不要只单独复制 .bat。
    goto :FAIL
  )
)

echo [1/5] 检查设备连接与备份...
call :ENSURE_BACKUP
if errorlevel 1 goto :FAIL

echo [2/5] 进入原厂 Fastboot...
call :TO_FASTBOOT
if errorlevel 1 goto :FAIL
call :CHECK_FASTBOOT
if errorlevel 1 goto :FAIL

echo [3/5] 确认刷入信息...
echo.
echo   设备 product : !PRODUCT!
echo   当前槽位     : !SLOT!
echo   旧 ABL       : %OLDABL%
echo   单文件引导   : %PACK%
echo   NO_AVB GPT4  : %GPTA%
echo.
echo 严禁在刷入过程中拔线或断电。确认继续请输入 MANET：
set "CONFIRM="
set /p "CONFIRM=请输入 MANET 确认："
if /i not "!CONFIRM!"=="MANET" (
  echo 已取消。
  goto :FAIL
)

echo [4/5] 写入分区...
echo   - 刷入旧版 ABL（兼容 NO_AVB）...
%FB% flash abl "%OLDABL%"
if errorlevel 1 goto :FLASH_FAIL
echo   - 刷入单文件无损尾随引导镜像（PABL-FB + 当前 boot）...
%FB% flash boot "%PACK%"
if errorlevel 1 goto :FLASH_FAIL
echo   - 刷入 NO_AVB 零空洞 GPT4...
%FB% flash partition:4 "%GPTA%"
if errorlevel 1 goto :FLASH_FAIL

echo [5/5] 重启进入 PABL-FB...
%FB% reboot
echo.
echo [OK] 写入完成，手机将重启进入 PABL-FB。
echo.
echo 首次进入 PABL-FB 后手动完成：
echo   1) 等待 10 秒并同意非商业许可协议；
echo   2) 进入 PABL Settings，把 Primary Boot OS 设为 Android (Trailing Boot)；
echo   3) 返回选择 START。
echo   若默认状态无法解密 /data：不要清数据，在 PABL Fastboot 执行
echo     fastboot oem noavb-orange 1
echo     fastboot oem boot-android
echo.
echo 伪回锁完成后不需要执行 oem lock，也不需要还原原厂；Bootloader 保持 unlocked 即可。
echo 如需恢复原厂，双击 一键还原原厂.bat。
goto :DONE

:ENSURE_BACKUP
if exist "%BACKUP%\boot_a.img" if exist "%BACKUP%\abl_a.img" (
  echo   已有备份：%BACKUP%\boot_a.img 和 %BACKUP%\abl_a.img
  exit /b 0
)
%ADB% devices | findstr /r /i "device$" >nul
if errorlevel 1 (
  echo [已拦截] 没有找到备份 %BACKUP%\boot_a.img / %BACKUP%\abl_a.img。
  echo 当前不在 Android（无法执行 ADB Root 备份），请先开机完成备份后再刷入。
  exit /b 1
)
echo   未找到备份，正在通过 ADB Root 自动备份当前 A 槽...
%ADB% push "scripts\backup_manet.sh" /data/local/tmp/backup_manet.sh >nul
if errorlevel 1 (
  echo [失败] 推送备份脚本失败。
  exit /b 1
)
%ADB% shell su -c "sh /data/local/tmp/backup_manet.sh"
if errorlevel 1 (
  echo [失败] 备份命令失败。请确认 KernelSU 已给 Shell Root 权限。
  exit /b 1
)
if exist "%BACKUP%" ren "%BACKUP%" "%BACKUP%_old_%RANDOM%"
%ADB% pull /sdcard/Download/manet_backup "%BACKUP%" >nul
if errorlevel 1 (
  echo [失败] 拉取备份失败，请检查手机 /sdcard/Download/manet_backup。
  exit /b 1
)
if not exist "%BACKUP%\boot_a.img" (
  echo [失败] 备份中没有 boot_a.img。
  exit /b 1
)
if not exist "%BACKUP%\abl_a.img" (
  echo [失败] 备份中没有 abl_a.img。
  exit /b 1
)
echo   备份完成：%BACKUP%
exit /b 0

:TEST_BOOT
for %%F in ("%IMG%") do (
  if not exist %%F (
    echo [已拦截] 缺少文件：%%F
    goto :FAIL
  )
)
call :TO_FASTBOOT
if errorlevel 1 goto :FAIL
call :CHECK_FASTBOOT
if errorlevel 1 goto :FAIL
echo.
echo 即将执行：%FB% boot %IMG%
echo 该命令只从内存引导 PABL-FB，不写入手机闪存。
pause
%FB% boot "%IMG%"
if errorlevel 1 (
  echo [失败] fastboot boot 返回错误。手机分区未被修改。
  goto :FAIL
)
echo [OK] 已发送内存引导指令。观察手机是否出现 PABL-FB 菜单。
echo 测试完毕后长按电源键重启；若无法重启，按音量下+电源进入 Fastboot。
goto :DONE

:DO_RESTORE
for %%F in ("%RGPT%" "%RBOOT%" "%RABL%") do (
  if not exist %%F (
    echo [已拦截] 缺少还原文件：%%F
    goto :FAIL
  )
)
call :TO_FASTBOOT
if errorlevel 1 goto :FAIL
call :CHECK_FASTBOOT
if errorlevel 1 goto :FAIL
echo.
echo ================================================================================
echo 即将恢复原厂分区：原厂 GPT4、原厂 boot、原厂 ABL。
echo 该操作不主动清除 userdata；输入 RESTORE 确认继续：
set "CONFIRM="
set /p "CONFIRM=请输入 RESTORE 确认："
if /i not "!CONFIRM!"=="RESTORE" (
  echo 已取消。
  goto :FAIL
)
echo [1/3] 恢复原厂 GPT4...
%FB% flash partition:4 "%RGPT%"
if errorlevel 1 goto :RESTORE_FAIL
echo [2/3] 恢复原厂 boot...
%FB% flash boot "%RBOOT%"
if errorlevel 1 goto :RESTORE_FAIL
echo [3/3] 恢复原厂 ABL...
%FB% flash abl "%RABL%"
if errorlevel 1 goto :RESTORE_FAIL
echo.
echo [OK] 分区已恢复，正在重启...
%FB% reboot
goto :DONE

:TO_FASTBOOT
%ADB% devices | findstr /r /i "device$" >nul
if not errorlevel 1 (
  echo   检测到 ADB 设备，正在重启到 Bootloader...
  %ADB% reboot bootloader
  timeout /t 3 /nobreak >nul
)
set /a WAIT_COUNT=0
:WAIT_FB_LOOP
%FB% devices | findstr /r /i "fastboot$" >nul
if not errorlevel 1 exit /b 0
set /a WAIT_COUNT+=1
if !WAIT_COUNT! GEQ 30 (
  echo [失败] 未检测到 Fastboot 设备。
  echo 请关机后按住 音量下 + 电源 进入原厂 Fastboot，再重新运行本脚本。
  exit /b 1
)
timeout /t 2 /nobreak >nul
goto :WAIT_FB_LOOP

:CHECK_FASTBOOT
set "SLOT="
set "PRODUCT="
set "PABLDEV="
for /f "tokens=1,2 delims=:" %%A in ('%FB% getvar current-slot 2^>^&1') do (
  if /i "%%A"=="current-slot" set "SLOT=%%B"
)
if defined SLOT set "SLOT=!SLOT: =!"
for /f "tokens=1,2 delims=:" %%A in ('%FB% getvar product 2^>^&1') do (
  if /i "%%A"=="product" set "PRODUCT=%%B"
)
if defined PRODUCT set "PRODUCT=!PRODUCT: =!"
for /f "tokens=1,2 delims=:" %%A in ('%FB% getvar pabl-fb-device 2^>^&1') do (
  if /i "%%A"=="pabl-fb-device" set "PABLDEV=%%B"
)
if defined PABLDEV set "PABLDEV=!PABLDEV: =!"
echo   设备信息：product=!PRODUCT! current-slot=!SLOT! pabl-fb-device=!PABLDEV!
if defined PABLDEV (
  echo [已拦截] 当前处于 PABL-FB Fastboot。请关机后按住 音量下 + 电源 进入原厂 Fastboot 再操作。
  exit /b 1
)
if /i not "!SLOT!"=="a" (
  echo [已拦截] 当前槽位不是 A（检测到 !SLOT!）。本工具只支持 A 槽。
  exit /b 1
)
set "UNLOCKED="
set "ANTI="
for /f "tokens=1,2 delims=:" %%A in ('%FB% getvar unlocked 2^>^&1') do (
  if /i "%%A"=="unlocked" set "UNLOCKED=%%B"
)
if defined UNLOCKED set "UNLOCKED=!UNLOCKED: =!"
for /f "tokens=1,2 delims=:" %%A in ('%FB% getvar anti 2^>^&1') do (
  if /i "%%A"=="anti" set "ANTI=%%B"
)
if defined ANTI set "ANTI=!ANTI: =!"
echo   unlocked=!UNLOCKED! anti=!ANTI!
if defined UNLOCKED if /i not "!UNLOCKED!"=="yes" (
  echo [已拦截] Bootloader 未解锁（unlocked=!UNLOCKED!），不能刷入。
  exit /b 1
)
if defined ANTI if not "!ANTI!"=="" if not "!ANTI!"=="1" (
  echo [已拦截] anti=!ANTI!，旧 ABL 的回滚索引可能不够；为防变砖已中止。
  exit /b 1
)
echo !PRODUCT! | findstr /i "manet 23117RK66C" >nul
if errorlevel 1 (
  echo [已拦截] 设备 product 不是 manet（检测到 !PRODUCT!）。刷错机型可能变砖。
  exit /b 1
)
exit /b 0

:FLASH_FAIL
echo.
echo [失败] 写入阶段返回错误。若手机仍能进入 Fastboot，可双击 一键还原原厂.bat 恢复。
goto :FAIL

:RESTORE_FAIL
echo.
echo [失败] 还原原厂过程中返回错误。请勿回锁 Bootloader。
echo 若无法进入 Fastboot，请用 9008/EDL 刷入匹配的完整官方固件。
goto :FAIL

:DONE
echo.
pause
exit /b 0

:FAIL
echo.
pause
exit /b 1
