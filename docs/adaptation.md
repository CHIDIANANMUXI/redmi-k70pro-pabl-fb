# Redmi K70 Pro（manet）PABL-FB 适配记录

## 设备与固件基线

- 机型：Redmi K70 Pro，国行型号 `23117RK66C`，代号 `manet`，SM8650（Pineapple v2 / Lanai）
- 显示：1440×3200 CMD-Mode OLED，`Panel_N11u_42_02_0a_amoled_dsc_cmd.xml` / `sprconfig_n11u_42_02_0a_dsc_cmd.xml`，顶栏安全区 120px
- 固件基线：HyperOS 4 `OS4.0.3.0.XNMCNXM`；测试机当前 Android 为移植系统，boot / abl / GPT 以本机实际转储为准
- 平台包：`LanaiPkg` + `Silicon/QC/Sm8650`，基于 [zhangtielei1-alt/redmi-k80-pabl-fb](https://github.com/zhangtielei1-alt/redmi-k80-pabl-fb) 的 SM8650 平台适配

锁定哈希（`config/devices/sm8650/xiaomi-manet.json`）：

| 项目 | SHA-256 |
| --- | --- |
| `uefi.elf`（去尾零，配置锁定值） | `3fb561afe98be25a2a4a46019261dfbc54a3646cbaed8c7d980f5f554df5f901` |
| `vendor_boot` | `79b42cf5e9fbf9352b30550fb7b7419cc0f32f0f0f1b9fb18a2b8e41dae405d1` |
| Android DTB | `0081ca8efacbdb49c29a4d79f5d2fd096019635b969c0d6fb129701c782a715e` |
| 本机当前 `boot_a` 完整转储 | `0b917313210fbbcba46642d5b43533b16df30a8c691325506ba9c825a399a094` |
| 本机当前 `abl_a` 转储 | `7fd2693932246758f61b71a67f2ae1bdb116ffea5c4568b3b49db1cc11746eb7` |
| 旧版 `abl`（OS3.0.9.0，NO_AVB 用） | `620a51cb8f035a0aec0ae2cc8136b90f56702e0a89375e19365851f4ce9e6e5a` |

## 平台与内存布局

- SMBIOS：`Xiaomi` / `Redmi K70 Pro` / `23117RK66C` / `manet`；`PcdABLProduct = manet`。
- 内存映射：
  - `FD Reserved I = 0xA7000000 / 0x00400000`（原厂 UEFI 区域，SEC 阶段 `SecProtocolFinderLib` 扫描用）
  - `FD Reserved II = 0xA7400000 / 0x00200000`
  - `Kernel = 0xA8000000 / 0x10000000`，`DXE Heap = 0xB8000000 / 0x1BA00000`
  - `Kernel Log = 0xF9000000 / 0x00200000`
  - `Display Reserved = 0xFC400000 / 0x02B00000`
  - `HWFence Shmem = 0xFF100000 / 0x002DD000`（本机 DTB 保留区，新增到内存映射）
  - `UEFI FD = 0xFF400000 / 0x00400000`，BootShim `UEFI_BASE = 0xFF400000`。
    - K80 适配使用 `0xFF300000 / 0x00400000`，但与本机 `hwfence-shmem`（`0xFF100000..0xFF3DD000`）重叠；本适配把 UEFI FD 与 BootShim 基址一起移到 `0xFF400000`，构建与校验均通过。
- 配置映射：`SharedIMEMBaseAddr = 0x146AA000`、`PilSubsysDbgCookieAddr = 0x146AA6DC`、`EarlyInitCoreCnt = 1`、`LoadAutoImageInPILFlag = 1`、`PrimaryLogoIndex = 3`、`SecondaryLogoIndex = 2`、`DloadCookieAddr = 0x01FD9000`、`MaxCoreCnt = 8` 等，采用 SM8650 / K80 同源值。
- 显示 PCD：`PcdDisplayCallerExitDisableDisplay = TRUE`、`PcdDisplayCallerStallBeforeEnable = 1000`、`PcdPablTopSafeAreaPx = 120`；控制台 180×168。
- 没有 EXFG 外置电量计：`QcomChargerDxeLA` 固定 25 °C、默认电池 ID 50000 Ω，并让 `ProjectInfo` 返回项目代号 3（`PlatformN11U`）。

## DXE 补丁

`verify.dxe_binary_patches` 与 `firmware_extract.patched_dxe_sha256` 中的偏移均为 PE 文件偏移：

| 驱动 | 偏移 -> 补丁字节 | 作用 |
| --- | --- | --- |
| `ClockDxe` | `0x0A6F4 -> 000080d2c0035fd6` | `Clock_InitCESTA` 直接返回成功 |
| `SPMIDxe` | `0x0154C -> 00008052c0035fd6`；`0x02E58 -> 00008052c0035fd6` | SPMI 长读写包装器与每通道二次初始化改为成功返回 |
| `QcomWDogDxe` | `0x022A4 -> 00008052c0035fd6` | 看门狗协议初始化辅助函数直接返回成功 |
| `UFSDxe` | `0x0B008 -> 210080d2db060094`；`0x12164 -> e00313aa0100805259fcff9703000014`；`0x1A4B0 -> 00008052c0035fd6` | 保留 ABL UFS 状态、跳过二次 IOMMU/复位分支、`ExitBootServices` 回调成功返回 |
| `UsbConfigDxe` | `0x041E8 -> 96000014`；`0x0561C -> 0d000014` | 跳过二次 USB IOMMU 绑定与 `ExitBootServices` 中 detach USB0 域分支 |
| `PmicDxe` | `0x143EC -> 00008052c0035fd6`；`0x1DAB4 -> 00008052c0035fd6` | `pm_post_pmic_initialization` 与 SPMI 长写包装器入口直接返回成功 |
| `QcomChargerDxe`（`QcomChargerDxeLA.efi`） | `0x08684 -> 68008052080000b9e0031faac0035fd6`；`0x0E454 -> 086a9852080000b9e0031faac0035fd6`；`0x0EBC0 -> e0031faa`；`0x0EBC8 -> 22038052` | `ChargerPlatform_GetProjectType` 写 3（`PlatformN11U`）；`ChargerLibTarget_GetBatteryID` 写 50000 Ω；跳过 `BATT_THERM` ADC 调用并强制 25 °C |

补丁后哈希：

| 驱动 | SHA-256 |
| --- | --- |
| `UFSDxe` | `3b63e65533ff8bfeca3e4c3b47de0174d788fee70b1077e2e51fac4021350872` |
| `UsbConfigDxe` | `3a56a600921f05fa9b30dc9cd410f02b57643c159b06239bda00483809a77a23` |
| `ClockDxe` | `e6a924e8d294548b7e70ff83e2216e40262710af2a5e5816b546c8989b1e9994` |
| `QcomWDogDxe` | `a46318a52aa819d6711c4d418a6886effb8843b91aa2dc1788a6808604d664a3` |
| `SPMIDxe` | `92d56a018f295fb78e75aee272b27ea1e70466996c8d92194a9d088a95377562` |
| `PmicDxe` | `29d990b2924bdf8079da2dbcc29cc70927e3958ecfb26433f8d7b29ee969786f` |
| `QcomChargerDxe` | `9e4e189623d093207eb2100fe366d74e20f92187e67d2a8253bd0e7baf68fb40` |

说明：

- K80 的 7 个补丁中有 5 个（`ClockDxe`、`SPMIDxe`、`QcomWDogDxe`、`UFSDxe`、`UsbConfigDxe`）在本机驱动上字节级一致。
- 本机 `PmicDxe` 与 K80 版本不同但补丁偏移恰好相同（`0x143EC` / `0x1DAB4`）；根据 `mov w1, #0x871; mov w2, #9` 与 `ldr x7, [x8, #0x10] ... br x7` 特征确认函数入口，补丁后哈希与 K80 不同，因此使用本机哈希。
- 本机 `QcomChargerDxeLA` 与 K80 版本有布局偏移：`ChargerPlatform_GetProjectType` 在 `0x08684`（比 K80 的 `0x08A80` 早 `0x3FC`），电量/温度区间整体早 `0x44C`（`0x0E454` / `0x0EBC0` / `0x0EBC8` 对应 K80 的 `0x0E8A0` / `0x0F00C` / `0x0F014`）；通过 `BATT_ID_OHMS`、`BATT_THERM` 字符串 xref 与函数入口确认。

## 提取、构建与校验

- 固件来源：本机 `uefi_a` 与 `vendor_boot_a` 分区转储（也可使用与锁定哈希一致的官方解包目录）。`extract_dxe.py` 结果：
  - 64 个原厂 DXE（7 个严格按补丁表改写）
  - 72 个 RawFiles
  - Android DTB 校验通过（来自 `vendor_boot`）
- 构建：EDK2（clang-14 / lld-link / LLVM objcopy），`mu_aloha_platforms` 加入 `mu_aloha_sm8650` 平台种子并提交；`silicon_seed_from = git_checkout`。
- 校验：`python3 scripts/verify_rebuilt_images.py --device-spec sm8650/xiaomi-manet` 输出 `ALL VERIFICATION CHECKS PASSED.`。
- 构建产物哈希（参考）：
  - `uefi_manet_nosb_v4.img`：`cd93dcb3f06878a1b715e3614b1221069bb20b53c6d65b8d9d962f9ba4a792aa`
  - `K70Pro_PABL-FB_lossless_boot.img`：`e06b6b75f93e91cac535491d96ef8efcc845c8c30e383a82a11f3daaa0d5e7f4`
  - `Fastboot_GPT_both4_A.bin`（NO_AVB）：`33300a94365733dba0570d111a9c95d70c18e542b0d8eca95c0de102bd403a12`
  - `Fastboot_GPT_both4_stock_A.bin`（stock）：`26ad81eb4bdf1e9399ba80d6c57ce206a1e66f38d85b40cc19322bd64089f6b6`
- `build_cfg/sm8650.json` 的 `UEFI_BASE` 与设备档案中的 `bootshim.uefi_base` 均为 `0xFF400000`；BootShim 相同，改变该值会重新生成 FD，因此请保持两者一致。

## GPT 与引导包

- 本机 LUN4：4096 B 扇区，主 GPT 5 个扇区（PMBR + 头部 + 3 个 entry 扇区），备份 GPT 7 个扇区（3 个 entry 扇区 + 填充 + 头部）。`gpt_main4_device.bin` 20,480 B，`gpt_backup4_device.bin` 28,672 B。
- 本机 stock GPT：active slot `a`，`vbmeta_a` 存在；`last_parti` 是零长度占位项（LBA 497086..497085，位于 `xbl_sc_logs` 内）。上游 `gpt_tool.py` 的严格校验会把它当成非法/重叠项；本适配提供 `patches/gpt_tool-last-parti.patch`，把零长度 `last_parti` 当 warning 处理，再生成：
  - NO_AVB A 槽：`vbmeta_a -> xbmeta_a`，`xbmeta_a` 使用 inactive TypeGUID；`pvmfw` 不存在，无需改名；
  - stock 还原 A 槽：保持原布局。
- 旧 ABL：`OS3.0.9.0.WNMCNXM` 的 `abl.img`（307,200 B）的 LinuxLoader 中 `LoadImageAndAuthVB1`（偏移 806,916）与 `LoadImageNoAuth`（偏移 786,235）存在；`OS3.0.307.0` 与 `OS4.0.4.0` 的 ABL 仅有 VB2，不带 NO_AVB，不能用于本流程。
- 尾随引导：`tools/pack_trailing.c` 将 PABL-FB 前段与本机当前 `boot_a`（96 MiB，boot header v4）合并；打包时回读校验 `roundtrip=EXACT`，原 boot SHA-256 保持一致。

## 引导脚本行为

- `[2]` 只读备份：ADB + root 导出 A 槽关键分区到 `/sdcard/Download/manet_backup`，脚本会拉回 `backup_manet/`。
- `[1]` 非破坏性测试：`fastboot boot firmware/uefi_manet_nosb_v4.img`。
- `[3]` 正式写入：依次 `fastboot flash abl`（旧 ABL）、`fastboot flash boot`（单文件尾随镜像）、`fastboot flash partition:4`（NO_AVB GPT4 A 槽）。
- 写入前校验：`current-slot=a`、`product=manet/23117RK66C`、`unlocked=yes`、`anti=1`、且 `backup_manet/boot_a.img` 与 `abl_a.img` 存在。
- 还原：`[4]`/`一键还原原厂.bat`，依次刷 stock GPT4、当前 boot、当前 ABL；输入 `RESTORE` 确认。
- 安全红线：不要 `fastboot -w`、清 `userdata`/`metadata`、`fastboot --set-active`；恢复原厂并确认能开机前不要 `fastboot oem lock`。

## 已知限制

- 本适配尚未在真机上完成 `fastboot boot`、PABL-FB 菜单/显示目检、旧 ABL 的 NO_AVB 判定、Android 启动与 FBE 解密测试；首次刷入前务必先做 `fastboot boot` 非破坏性测试。
- 当前 `init_boot` 为 KernelSU 修补版；PABL-FB 的 Xiaomi init 修补路径支持 `init.real`（KSU-LKM），若实际测试发现 init 修补失败，需换回对应 ROM 的原厂 `init_boot`。
- 本构建未启用 `no_avb_vbh` 静态基线；若首启 GREEN 无法解密 `/data`，在 PABL Fastboot 使用 `fastboot oem noavb-orange 1` 后 `boot-android`，不要清数据。
- 尾随内核为本机当前移植系统的 `boot_a`；如更换 ROM/内核，需重新生成尾随引导镜像（或按新系统重新适配）。
- 仅处理 A 槽；B 槽未适配。
- 需要 `anti=1`；如果设备 `fastboot getvar anti` 不是 1，旧 ABL（OS3.0.9.0）可能因回滚索引被拒绝，请勿强行刷入。

## 致谢

- 上游项目：[WASDDestroy/post-abl-fastboot](https://github.com/WASDDestroy/post-abl-fastboot)（coolapk@WASD_Destroy）
- SM8650 / LanaiPkg 平台与自动化脚本模板：[zhangtielei1-alt/redmi-k80-pabl-fb](https://github.com/zhangtielei1-alt/redmi-k80-pabl-fb)
- [Project-Aloha/mu_aloha_platforms](https://github.com/Project-Aloha/mu_aloha_platforms)
- [xuyi726/pabl-fb-auto-relock](https://github.com/xuyi726/pabl-fb-auto-relock)（coolapk@許憶）
- 许可：见仓库根目录 `LICENSE`、`THIRD_PARTY_NOTICES.md` 与 `LICENSE-AUTO-RELOCK.txt`。
