[PcdsFixedAtBuild.common]
  gArmTokenSpaceGuid.PcdSystemMemorySize|0x400000000        # 16GB baseline (RamPartitionDxe probes full RAM)

  # Redmi K70 Pro (manet) 1440x3200 CMD-Mode OLED (Panel_N11u_42_02_0a_amoled_dsc_cmd)
  gAndromedaPkgTokenSpaceGuid.PcdMipiFrameBufferWidth|1440
  gAndromedaPkgTokenSpaceGuid.PcdMipiFrameBufferHeight|3200

  # Display Caller
  gAndromedaPkgTokenSpaceGuid.PcdDisplayCallerExitDisableDisplay|TRUE
  gAndromedaPkgTokenSpaceGuid.PcdDisplayCallerStallBeforeEnable|1000

  # SMBIOS Info (Redmi K70 Pro / manet)
  gAndromedaPkgTokenSpaceGuid.PcdSmbiosSystemBrand|"Xiaomi"
  gAndromedaPkgTokenSpaceGuid.PcdSmbiosSystemRetailSku|"23117RK66C"
  gAndromedaPkgTokenSpaceGuid.PcdSmbiosSystemRetailModel|"Redmi K70 Pro"
  gAndromedaPkgTokenSpaceGuid.PcdSmbiosSystemModel|"Redmi K70 Pro"
  gAndromedaPkgTokenSpaceGuid.PcdSmbiosBoardModel|"manet"

  gAndromedaPkgTokenSpaceGuid.PcdABLProduct|"manet"
  gAndromedaPkgTokenSpaceGuid.PcdBootHwWdogGuard|TRUE

  # Top safe-area inset for centered punch-hole camera cutout (1440x3200)
  gQcomTokenSpaceGuid.PcdPablTopSafeAreaPx|120

[PcdsDynamicDefault.common]
  gEfiMdeModulePkgTokenSpaceGuid.PcdVideoHorizontalResolution|1440
  gEfiMdeModulePkgTokenSpaceGuid.PcdVideoVerticalResolution|3200
  gEfiMdeModulePkgTokenSpaceGuid.PcdSetupVideoHorizontalResolution|1440
  gEfiMdeModulePkgTokenSpaceGuid.PcdSetupVideoVerticalResolution|3200
  gEfiMdeModulePkgTokenSpaceGuid.PcdSetupConOutColumn|180  # 1440 / 8
  gEfiMdeModulePkgTokenSpaceGuid.PcdSetupConOutRow|168     # 3200 / 19
  gEfiMdeModulePkgTokenSpaceGuid.PcdConOutColumn|180       # 1440 / 8
  gEfiMdeModulePkgTokenSpaceGuid.PcdConOutRow|168          # 3200 / 19
