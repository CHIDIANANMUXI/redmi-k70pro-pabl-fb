# Redmi K70 Pro（manet / 23117RK66C）PABL-FB 离线引导包

适用于国行 Redmi K70 Pro、SM8650、A 槽。PABL-FB 基于上游 v3.1.0，使用 K80 同源 `LanaiPkg`/`Silicon/QC/Sm8650` 平台适配，7 个 DXE 补丁均已应用；本次已修复 UEFI FD 链接基址（`Lanai.fdf` 0xA7000000 -> 0xFF400000）导致的 PABL-FB 黑屏问题，并按 OS3.0.307 固件基线重建。

## 文件与校验

```text
firmware/
  uefi_manet_nosb_v4.img              806ec91a98a58e6456297ff07a349867c59cb18b2af3a5779ae0a6664ed4ed26
  K70Pro_PABL-FB_lossless_boot.img    3fd9c9742ea44009283b61cfc4494dc95fe4ba0954deaf3651db27f8a68310a9
  abl_OS3.0.9.0.WNMCNXM.img           620a51cb8f035a0aec0ae2cc8136b90f56702e0a89375e19365851f4ce9e6e5a
  Fastboot_GPT_both4_A.bin            33300a94365733dba0570d111a9c95d70c18e542b0d8eca95c0de102bd403a12
restore/
  Fastboot_GPT_both4_stock_A.bin      26ad81eb4bdf1e9399ba80d6c57ce206a1e66f38d85b40cc19322bd64089f6b6
  boot_manet_current.img              0b917313210fbbcba46642d5b43533b16df30a8c691325506ba9c825a399a094
  abl_manet_current.img               7fd2693932246758f61b71a67f2ae1bdb116ffea5c4568b3b49db1cc11746eb7
  gpt_main4_device.bin                ed3b2d12ba5030d1b28f88c946ae69c90f86dfc6e95900551def0a110b628e97
  gpt_backup4_device.bin              438ee2a1bc49441d1f92dd10170281dc13dbd25ecc4e928ab4082e9ed723f2ee
scripts/
  backup_manet.sh
```

- `uefi_manet_nosb_v4.img`：PABL-FB 前段（BootShim + UEFI FD），用于 `fastboot boot` 非破坏性测试。
- `K70Pro_PABL-FB_lossless_boot.img`：PABL-FB 前段 + 本机当前 boot 的无损尾随引导镜像，96 MiB，boot header v4；打包时已做原 boot 字节级回读校验（roundtrip=EXACT）。
- `abl_OS3.0.9.0.WNMCNXM.img`：带 `LoadImageAndAuthVB1`/`LoadImageNoAuth` 的旧版官方 ABL，用于打开 NO_AVB。
- `Fastboot_GPT_both4_A.bin`：NO_AVB GPT4（A 槽，`vbmeta_a -> xbmeta_a`，`xbmeta_a` 使用 inactive TypeGUID，已通过 fastboot-both 校验）。
- `restore/`：本机当前 A 槽 GPT4、boot、ABL 及原始 GPT 转储，用于还原。

## 本次修复（v1.0.2）

- 黑屏原因：`Lanai.fdf` 的 `FD BaseAddress` 仍为 0xA7000000，与 BootShim/UEFI FD 实际加载地址 0xFF400000 及内存映射不一致，导致 PrePi 用错误地址构建 FV HOB、DXE 无法启动。已改为 0xFF400000 并验证 `PcdFdBaseAddress/PcdFvBaseAddress = 0xFF400000`、`ALL VERIFICATION CHECKS PASSED.`。
- 旧 ABL 继续使用此前已验证带 `LoadImageAndAuthVB1` / `LoadImageNoAuth` 的 `abl_OS3.0.9.0.WNMCNXM.img`（SHA-256 `620a51cb8f035a0aec0ae2cc8136b90f56702e0a89375e19365851f4ce9e6e5a`），未更换。
- 固件基线更新为 OS3.0.307.0.WNMCNXM：`uefi.elf` `57baa4fb...`、`vendor_boot` `5cb0f9ed...`、Android DTB `b41af668...`；7 个 DXE 补丁字节级不变。
- 新的 PABL 前段与单文件尾随引导哈希见上；`restore/` 仍为本机当前 A 槽转储（boot/abl/GPT 未变）。

## 安全红线

1. 只支持 A 槽。不要执行 `fastboot -w`、`fastboot erase userdata`、`fastboot erase metadata`、`fastboot --set-active`。
2. 在完整恢复当前 GPT4、boot、ABL 并确认能正常开机前，不要执行 `fastboot oem lock`。
3. 刷入前确认 `fastboot getvar unlocked` 为 `yes`、`current-slot` 为 `a`、`product` 为 `manet`/`23117RK66C`，并查看 `fastboot getvar anti`；本包脚本在 `anti != 1` 时会中止（旧 ABL 的回滚索引可能低于当前熔丝值）。
4. 首次真机写入前先做菜单 `[2]` 只读备份，再做菜单 `[1]` `fastboot boot` 非破坏性测试。测试不通过不要继续写入。
5. PABL-FB 阶段软件温控不完整，不要在高温、低温或无人看管时长时间停留充电。
6. 本包使用本机当前 boot 作为尾随内核（不是官方 OS4.0.3.0.XNMCNXM 的 boot.img）；如果之后更换 ROM/内核，需要重新打包或重建。

> 伪回锁完成后**不需要**再执行 `fastboot oem lock`，也不要求还原原厂；Bootloader 保持 unlocked，系统里的锁状态显示由 PABL-FB 处理。只有想恢复原厂时才运行 `一键还原原厂.bat`。

## 使用步骤

1. 解压整个目录到 PC 普通文件夹；把 Google `platform-tools` 放入 `platform-tools\`，或把 `adb`/`fastboot` 加入 PATH。
2. 手机开机、已解锁 Bootloader、电量 > 50%，开启 USB 调试，并在 KernelSU 中给 Shell Root（仅备份需要）。
3. 双击 `一键伪回锁.bat`（一键式，不需要菜单选择）：
   - 自动检查 `backup_manet\boot_a.img` 与 `abl_a.img`；缺失时自动通过 ADB Root 执行 `scripts/backup_manet.sh` 并拉回备份。
   - 自动重启到原厂 Fastboot，检查 `current-slot=a`、`product=manet/23117RK66C`、`unlocked=yes`、`anti=1`。
   - 输入 `MANET` 确认后自动依次刷入旧 ABL、单文件尾随引导、NO_AVB GPT4，并重启。
   - 想先只做非破坏性测试时，运行 `一键伪回锁.bat --test-only`，只执行 `fastboot boot`，不写任何分区。
4. 首次进入 PABL-FB：
   - 等待 10 秒并同意非商业协议；
   - 进入 `PABL Settings`，把 `Primary Boot OS` 设为 `Android (Trailing Boot)`；
   - 返回选择 `START`。
5. 如果默认 GREEN 无法解密 `/data`，不要清数据。在 PABL Fastboot 执行：

   ```text
   fastboot oem noavb-orange 1
   fastboot oem boot-android
   ```

6. 进入 Android 后，按需安装 `pabl_ota_bridge.zip` 支持 OTA（未随本包提供）。

## 手工命令（不使用批处理时）

```text
fastboot getvar current-slot
fastboot getvar product
fastboot getvar unlocked
fastboot getvar anti
fastboot boot firmware/uefi_manet_nosb_v4.img
fastboot flash abl firmware/abl_OS3.0.9.0.WNMCNXM.img
fastboot flash boot firmware/K70Pro_PABL-FB_lossless_boot.img
fastboot flash partition:4 firmware/Fastboot_GPT_both4_A.bin
fastboot reboot
```

备份（手机已 root）：

```text
adb push scripts/backup_manet.sh /data/local/tmp/backup_manet.sh
adb shell su -c "sh /data/local/tmp/backup_manet.sh"
adb pull /sdcard/Download/manet_backup backup_manet
```

## 还原

双击 `一键还原原厂.bat`，或在主菜单选 `[4]`，输入 `RESTORE` 确认：

```text
fastboot flash partition:4 restore/Fastboot_GPT_both4_stock_A.bin
fastboot flash boot restore/boot_manet_current.img
fastboot flash abl restore/abl_manet_current.img
fastboot reboot
```

还原后确认能正常开机，再考虑回锁 Bootloader。若无法进入 Fastboot，只能使用 9008/EDL 刷入与当前系统匹配的完整官方固件（本机基线为 OS4.0.3.0.XNMCNXM）。

## 已知说明

- 本机当前 `init_boot` 是 KernelSU 修补版；PABL-FB 的 Xiaomi init 修补路径支持 `init.real`（KSU-LKM）。若 PABL-FB 阶段发现 init 修补失败，请先换回对应 ROM 的原厂 init_boot 再测试（本包不包含原厂 init_boot）。
- 本机 GPT4 的 `last_parti` 是 Xiaomi/Qualcomm 的零长度占位项（位于 `xbl_sc_logs` 内）；生成 noavb/stock fastboot-both 时已按已知占位处理，未改动原机其他分区项。
- `no_avb_vbh` 静态基线在本构建中未启用（K80 同源配置也未启用）。若首启 GREEN 无法解密，使用上面的 `noavb-orange 1` 路径，不清数据。
- 本包仅覆盖 A 槽；B 槽未处理。
