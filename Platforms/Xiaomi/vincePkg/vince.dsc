##
# Copyright (c) Microsoft Corporation.
# SPDX-License-Identifier: BSD-2-Clause-Patent
##

[Defines]
  PLATFORM_NAME                  = vince
  PLATFORM_GUID                  = 442D48A0-7DB0-4C8E-83A6-46680A271903
  PLATFORM_VERSION               = 0.1
  DSC_SPECIFICATION              = 0x00010005
  OUTPUT_DIRECTORY               = Build/vincePkg
  SUPPORTED_ARCHITECTURES        = AARCH64
  BUILD_TARGETS                  = RELEASE|DEBUG
  SKUID_IDENTIFIER               = DEFAULT
  FLASH_DEFINITION               = vincePkg/vince.fdf
  USE_CUSTOM_DISPLAY_DRIVER      = 0

  #
  # Errata flags are provisional until validated on the Snapdragon 625.
  #
  HAS_ACTLR_EL1_UNIMPLEMENTED_ERRATA         = 0
  HAS_AMCNTENSET0_EL0_UNIMPLEMENTED_ERRATA   = 0
  HAS_GIC_V3_WITHOUT_IRM_FLAG_SUPPORT_ERRATA = 0
  HAS_PSCI_MEMPROTECT_FAILING_ERRATA         = 0

!include QcomPkg/QcomPkg.dsc.inc

[PcdsFixedAtBuild]
  #
  # The baseline FDT reports RAM beginning at 0x10000000. This PCD is also
  # used as the system-memory lower bound during PEI map validation and in
  # SMBIOS memory reporting.
  #
  gArmTokenSpaceGuid.PcdSystemMemoryBase|0x10000000
  gArmPlatformTokenSpaceGuid.PcdCPUCoresStackBase|0x9FF90000
  gArmPlatformTokenSpaceGuid.PcdCPUCorePrimaryStackSize|0x40000
  gArmTokenSpaceGuid.PcdGicDistributorBase|0x0B000000
  gArmTokenSpaceGuid.PcdGicInterruptInterfaceBase|0x0B002000
  gArmTokenSpaceGuid.PcdArmArchTimerSecIntrNum|18
  gArmTokenSpaceGuid.PcdArmArchTimerIntrNum|19
  gArmTokenSpaceGuid.PcdArmArchTimerHypIntrNum|17
  gArmTokenSpaceGuid.PcdArmArchTimerVirtIntrNum|20
  gSiliciumPkgTokenSpaceGuid.PcdFrameBufferWidth|1080
  gSiliciumPkgTokenSpaceGuid.PcdFrameBufferHeight|2160
  gSiliciumPkgTokenSpaceGuid.PcdFrameBufferColorDepth|32

  #
  # SMBIOS
  #
  gSiliciumPkgTokenSpaceGuid.PcdSmbiosSystemManufacturer|"Xiaomi"
  gSiliciumPkgTokenSpaceGuid.PcdSmbiosSystemModel|"Redmi 5 Plus"
  gSiliciumPkgTokenSpaceGuid.PcdSmbiosSystemRetailModel|"vince"
  gSiliciumPkgTokenSpaceGuid.PcdSmbiosSystemRetailSku|"Redmi_5_Plus_vince"
  gSiliciumPkgTokenSpaceGuid.PcdSmbiosSystemBoardModel|"Redmi 5 Plus"
  gSiliciumPkgTokenSpaceGuid.PcdSmbiosProcessorModel|"Snapdragon (TM) 625"
  gSiliciumPkgTokenSpaceGuid.PcdSmbiosProcessorPartNumber|"MSM8953"
  gEfiMdeModulePkgTokenSpaceGuid.PcdAcpiTableStorageFile|{ 0x26, 0x7A, 0x85, 0x9E, 0x5B, 0x43, 0x78, 0x43, 0xB1, 0x21, 0x69, 0xD9, 0xA5, 0xC7, 0x94, 0x20 }

  #
  # Qualcomm platform PEI
  #
  gQcomPkgTokenSpaceGuid.PcdPlatformType|"LA"

  #
  # Snapdragon 625 MSM8953: 2 clusters of 4 Cortex-A53 cores.
  #
  gArmPlatformTokenSpaceGuid.PcdCoreCount|8
  gArmPlatformTokenSpaceGuid.PcdClusterCount|2

[LibraryClasses]
  MemoryMapLib|vincePkg/Library/MemoryMapLib/MemoryMapLib.inf
  ConfigurationMapLib|vincePkg/Library/ConfigurationMapLib/ConfigurationMapLib.inf

[Components]
  vincePkg/AcpiTables.inf
