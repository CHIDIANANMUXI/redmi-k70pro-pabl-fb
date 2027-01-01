# Redmi K70 Pro（manet）PABL-FB 适配

面向国行 Redmi K70 Pro（`manet` / `23117RK66C`）的 [PABL-FB](https://github.com/WASDDestroy/post-abl-fastboot) 设备适配源码与离线引导脚本。设备为骁龙 8 Gen 3（SM8650 / `LanaiPkg`）。

固件基线：HyperOS `OS3.0.307.0.WNMCNXM`（重新适配；旧版 4.0.3 基线曾因 FD 基址不一致在真机 `fastboot boot` 时黑屏）。测试机当前 Android 为移植系统，boot / abl / GPT 等以本机实际转储为准。

> 当前状态：SM8650 平台接入、7 个 Post-ABL DXE 补丁定位、EDK2 干净构建与 `verify_rebuilt_images.py --device-spec sm8650/xiaomi-manet` 全量校验均已完成（`ALL VERIFICATION CHECKS PASSED.`）。尚未在真机上完成 `fastboot boot` / 刷入测试；真机首次请按 [guide/README.md](guide/README.md) 先做非破坏性测试。

## 成品下载

- [K70Pro-PABL-FB-guide.zip（v1.0.1，34.3 MB）](https://github.com/CHIDIANANMUXI/redmi-k70pro-pabl-fb/releases/download/v1.0.1/K70Pro-PABL-FB-guide.zip)
- [GitHub Release v1.0.1 说明](https://github.com/CHIDIANANMUXI/redmi-k70pro-pabl-fb/releases/tag/v1.0.1)

## 本仓库包含

- `config/devices/sm8650/xiaomi-manet.json`：Redmi K70 Pro 声明式设备档案（基线哈希、7 个驱动补丁、内存映射断言等）。
- `src_overlay/Platforms/LanaiPkg/`：SM8650 平台构建脚本（`PlatformBuild*.py`）、`Lanai.fdf`、`Lanai.dsc`、`LanaiNoSb.dsc`、ACPI/FDT 清单、`SecProtocolFinderLib` 与 `Device/xiaomi-manet/`（驱动清单、APRIORI、PCD、内存与配置映射）。
- `src_overlay/build_cfg/sm8650.json`：SM8650 的 boot payload 压缩与 UEFI 基址配置。
- `mu_aloha_sm8650/`：需要并入 `mu_aloha_platforms` 的 SM8650 平台支持种子（`Silicon/QC/Sm8650/QcomPkg`、`Platforms/LanaiPkg/LanaiPkg.dec` 等）。
- `tools/pack_trailing.c`：PABL-FB + 当前 boot 的单文件无损尾随引导打包工具。
- `guide/`：Windows 离线引导脚本（`一键伪回锁.bat` / `一键还原原厂.bat`）与备份脚本；大体积闭源二进制不随仓库提供，见 `guide/README.md`。
- `patches/gpt_tool-last-parti.patch`：放宽上游 `gpt_tool.py` 对 K70 Pro 零长度 `last_parti` 占位项的校验（生成 GPT4 前应用）。
- `docs/adaptation.md`：适配细节、锁定哈希、DXE 补丁偏移与验证记录。

本仓库不含以下二进制文件：原厂 `boot`、原厂 `abl`、旧版官方 `abl`、原厂 GPT4、本机分区转储、已编译的 UEFI 镜像，以及任何闭源厂商固件。请按下方流程自行从本机/官方固件提取并构建。

## 适配要点

- 机型：Redmi K70 Pro（`manet` / `23117RK66C`），SM8650（Pineapple v2）/ `LanaiPkg`；Android DTB：`Qualcomm Technologies, Inc. Pineapple v2 SoC`。
- 显示：1440×3200 CMD-Mode OLED（`Panel_N11u_42_02_0a_amoled_dsc_cmd.xml` / `sprconfig_n11u_42_02_0a_dsc_cmd.xml`），控制台 180×168，顶部安全区 120px。
- SMBIOS：`Xiaomi` / `Redmi K70 Pro` / `23117RK66C` / `manet`。
- 内存布局：保留原厂 `0xA7000000` 的 UEFI 区域作为 `FD Reserved I`（供 SEC 阶段 `SecProtocolFinderLib` 扫描原厂 `XBLCore.te`）；PABL-FB 新 UEFI 放在 `0xFF400000 / 0x00400000`，避开本机 DTB 中 `hwfence-shmem` 的 `0xFF100000..0xFF3DD000`；`Kernel Log = 0xF9000000 / 0x00200000`；`DXE Heap = 0xB8000000 / 0x1BA00000`。`Lanai.fdf` 的 `PcdFdBaseAddress` / `PcdFvBaseAddress` 必须与 `bootshim.uefi_base`（`0xFF400000`）一致，否则 PrePi 用错误地址建 FV HOB 会导致 PABL-FB 黑屏。
- 配置映射：`SharedIMEMBaseAddr = 0x146AA000`、`PilSubsysDbgCookieAddr = 0x146AA6DC`、`EarlyInitCoreCnt = 1`、`DloadCookieAddr = 0x01FD9000` 等。
- 没有 EXFG 外置电量计：使用 PMIC 原生电量计路径，`QcomChargerDxeLA` 固定 25 °C、默认电池 ID 50000 Ω，并让 `ProjectInfo` 返回项目代号 3（`PlatformN11U`）。
- 7 个驱动补丁：`ClockDxe`、`SPMIDxe`、`QcomWDogDxe`、`UFSDxe`、`UsbConfigDxe`、`PmicDxe`、`QcomChargerDxe`（`QcomChargerDxeLA.efi`）；偏移与字节见 `docs/adaptation.md`。
- 64 个原厂 DXE、72 个 RawFiles、Android DTB 均由本机 `uefi_a` / `vendor_boot_a` 转储严格校验提取。

## 构建

1. 准备上游 PABL-FB 仓库（`WASDDestroy/post-abl-fastboot`，本适配基于 `v3.1.0` 目录）与 `mu_aloha_platforms` 工作区（PABL-FB 锁定的 `14ef986c8dd29dd82ef3067a1ebaa9cdd02450c1`）。
2. 把 `mu_aloha_sm8650/` 下的文件放入 `mu_aloha_platforms/` 对应位置（`Silicon/QC/Sm8650/` 与 `Platforms/LanaiPkg/`），提交到工作区 git，并把 `MU_ALOHA_COMMIT` 指向该提交。
3. 把本仓库的 `src_overlay/` 与 `config/` 覆盖到 PABL-FB 仓库；`tools/pack_trailing.c` 可复制到上游 `tools/`。
4. 提取并打补丁。准备一个包含匹配基线哈希的 `uefi_a.img` 与 `vendor_boot_a.img` 的固件目录（从本机分区转储，或按脚本支持的 OTA/解包目录）：

```bash
python3 scripts/extract_dxe.py --device sm8650/xiaomi-manet --firmware /path/to/manet-fw
```

脚本会按 `xiaomi-manet.json` 锁定哈希校验，并严格按 7 个补丁表改写驱动；预期输出 64 个原厂 DXE（7 个已打补丁）、72 个 RawFiles，并通过 DTB 校验。

5. 构建与校验：

```bash
WORK_DIR=/path/to/edkii_work \
MU_ALOHA_COMMIT=<含 Sm8650/LanaiPkg 的 mu_aloha 提交> \
ALLOW_SHALLOW_VERSION=1 PABL_FB_VERSION_CODE=1 \
bash scripts/build.sh --target sm8650/xiaomi-manet --clean
python3 scripts/verify_rebuilt_images.py --device-spec sm8650/xiaomi-manet
```

校验脚本应输出 `ALL VERIFICATION CHECKS PASSED.`。构建产物：

```text
output/target/product/sm8650/xiaomi-manet/nosb_debug/images/uefi_manet_nosb_v4.img
```

## 引导包与还原

`guide/` 下脚本会检查以下文件，缺失时会拒绝刷入。请由自制成品引导包提供，或按下文自行生成：

```text
guide/firmware/uefi_manet_nosb_v4.img                    # 上述构建产物
guide/firmware/K70Pro_PABL-FB_lossless_boot.img          # tools/pack_trailing.c 打包生成
guide/firmware/abl_OS3.0.9.0.WNMCNXM.img                 # 旧版 OS3.0.9.0 全量 OTA 的 abl 分区（含 VB1/NoAuth）
guide/firmware/Fastboot_GPT_both4_A.bin                  # gpt_tool.py 生成的 NO_AVB GPT4 A 槽
guide/restore/Fastboot_GPT_both4_stock_A.bin             # 本机 stock A 槽 GPT4（回滚用）
guide/restore/boot_manet_current.img                     # 本机当前 boot_a 完整转储
guide/restore/abl_manet_current.img                      # 本机当前 abl_a 转储
```

> 生成 NO_AVB / stock 的 fastboot GPT4 前，先给上游 `scripts/gpt_tool.py` 应用 `patches/gpt_tool-last-parti.patch`（K70 Pro 的 `last_parti` 是零长度占位项，上游严格校验会误报重叠）。

单文件引导镜像可以由 `tools/pack_trailing.c` 生成：

```bash
clang -O2 -I android_ota/src \
  tools/pack_trailing.c android_ota/src/trailing_boot_host.c android_ota/src/crypto_util.c \
  -lz -o pack_trailing
./pack_trailing uefi_manet_nosb_v4.img boot_manet_current.img K70Pro_PABL-FB_lossless_boot.img
```

## 使用引导脚本

1. Windows 10/11 解压自制引导包，把 Google `platform-tools` 解压到 `platform-tools\`，或把 `adb`/`fastboot` 加入 PATH。
2. 手机已解锁 Bootloader、已 Root（KernelSU 授予 Shell Root，仅备份需要）、开启 USB 调试。
3. 双击 `一键伪回锁.bat`（一键式）：自动检查/生成 `backup_manet\boot_a.img` 与 `abl_a.img` 备份，进入 Fastboot 检查设备，输入 `MANET` 确认后刷入旧 ABL、单文件引导镜像和 NO_AVB GPT4。只做非破坏性测试时运行 `一键伪回锁.bat --test-only`。
4. 首次进入 PABL-FB 同意协议后，把 `Primary Boot OS` 设为 `Android (Trailing Boot)`，再启动。
5. 若默认 GREEN 无法解密 `/data`，不要清数据，在 PABL Fastboot 尝试：

```text
fastboot oem noavb-orange 1
fastboot oem boot-android
```

6. 还原：双击 `一键还原原厂.bat`，输入 `RESTORE`。

伪回锁完成后不需要执行 `fastboot oem lock`，也不要求还原原厂；Bootloader 保持 unlocked，锁状态显示由 PABL-FB 处理。只有恢复原厂时才运行 `一键还原原厂.bat`。

仅支持 Redmi K70 Pro（manet）国行 A 槽。**不要执行** `fastboot -w`、清 `userdata`/`metadata`、`fastboot --set-active`，恢复原厂并确认能开机前不要回锁 Bootloader。PABL-FB 阶段电池温度保护不完整，不要在高温、低温或无人看管时长时间停留充电。脚本会要求 `unlocked=yes`、`current-slot=a`、`product` 为 `manet`/`23117RK66C`、`anti=1`；任一条件不满足会中止。

## 已验证构建哈希（参考）

以下哈希来自本仓库作者的构建，二进制不随源码仓库分发：

```text
uefi_manet_nosb_v4.img               806ec91a98a58e6456297ff07a349867c59cb18b2af3a5779ae0a6664ed4ed26
K70Pro_PABL-FB_lossless_boot.img     3fd9c9742ea44009283b61cfc4494dc95fe4ba0954deaf3651db27f8a68310a9
abl_OS3.0.9.0.WNMCNXM.img            620a51cb8f035a0aec0ae2cc8136b90f56702e0a89375e19365851f4ce9e6e5a
Fastboot_GPT_both4_A.bin             33300a94365733dba0570d111a9c95d70c18e542b0d8eca95c0de102bd403a12
Fastboot_GPT_both4_stock_A.bin       26ad81eb4bdf1e9399ba80d6c57ce206a1e66f38d85b40cc19322bd64089f6b6
```

## 致谢与许可

- 上游项目：[WASDDestroy/post-abl-fastboot](https://github.com/WASDDestroy/post-abl-fastboot)（原作者 coolapk@WASD_Destroy）。
- SM8650 平台适配基础与引导脚本模板：[zhangtielei1-alt/redmi-k80-pabl-fb](https://github.com/zhangtielei1-alt/redmi-k80-pabl-fb)（其 `LanaiPkg`、`mu_aloha_sm8650` 平台种子与 K80 适配文档为本适配提供了重要参考）。
- 平台基础：[Project-Aloha/mu_aloha_platforms](https://github.com/Project-Aloha/mu_aloha_platforms)。
- 自动化脚本思路：[xuyi726/pabl-fb-auto-relock](https://github.com/xuyi726/pabl-fb-auto-relock)（coolapk@許憶）。
- 本仓库遵循 PABL-FB 非商业个人使用许可协议，完整文本见 `LICENSE` 与 `THIRD_PARTY_NOTICES.md`；`LICENSE-AUTO-RELOCK.txt` 保留自动脚本的特别禁止收费声明与署名。
- 严禁使用本仓库或其衍生脚本给他人收费代刷、倒卖或删除原作者/二改作者署名；仅限个人非商业学习与自用。
