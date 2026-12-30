firmware/ 目录说明

本目录不随源码仓库提供二进制文件。请自行生成/提取，或从成品引导包获取：

- `uefi_manet_nosb_v4.img`：按仓库 README 构建（`sm8650/xiaomi-manet`）生成的 PABL-FB 前段镜像
- `K70Pro_PABL-FB_lossless_boot.img`：`tools/pack_trailing.c` 将上述前段与本机当前 `boot_a` 合并生成
- `abl_OS3.0.9.0.WNMCNXM.img`：带 `LoadImageAndAuthVB1` / `LoadImageNoAuth` 的旧版官方 ABL（OS3.0.9.0 全量 OTA 的 abl 分区），用于打开 NO_AVB
- `Fastboot_GPT_both4_A.bin`：由本机 LUN4 stock GPT 生成的 NO_AVB A 槽 GPT4（`gpt_tool.py patch --mode noavb-rename --slot a --fastboot-both`）

参考哈希见 `guide/README.md` 与 `docs/adaptation.md`。
