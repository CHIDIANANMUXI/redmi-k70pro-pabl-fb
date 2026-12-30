restore/ 目录说明

本目录不随源码仓库提供二进制文件。刷入前请从自己设备备份/转储：

- `Fastboot_GPT_both4_stock_A.bin`：本机 stock GPT4 A 槽（`gpt_tool.py patch --mode fix-crc --slot a --fastboot-both`）
- `boot_manet_current.img`：本机当前 `boot_a` 完整转储（96 MiB，boot header v4）
- `abl_manet_current.img`：本机当前 `abl_a` 转储（8 MiB）
- `gpt_main4_device.bin` / `gpt_backup4_device.bin`：本机 LUN4 主/备份 GPT 原始转储（可选，仅参考）

注意：`last_parti` 零长度占位项需要先应用 `patches/gpt_tool-last-parti.patch`（详见 `docs/adaptation.md`）。
