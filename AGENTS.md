# Redmi 5 Plus (vince) Port Notes

## Goal and safety

- Port Mu-Silicium UEFI for Xiaomi Redmi 5 Plus, codename `vince`, MSM8953.
- Owner reports the target unit is the 4 GB RAM / 64 GB storage variant.
- Keep the Status entry inactive until a real device boot test passes.
- Do not recommend flashing an untested image. Prefer a confirmed non-writing
  boot method and keep the stock fastboot ROM available for recovery.
- Do not treat successful compilation as evidence that firmware can boot.

## Local firmware and verified boot metadata

Stock fastboot firmware is in
`vince_images_V11.0.3.0.OEGCNXM_20191118.0000.00_8.1_cn/images/`.
The image directory is not suffixed with the archive hash in this checkout.
The stock `boot.img` was inspected with AOSP `unpack_bootimg.py`; it is
Android boot header v0, page size 2048, Android 8.1.0, patch level 2019-10.

Verified active load values:

- Kernel: `0x80008000`
- Ramdisk: `0x81000000`
- Tags: `0x80000100`
- Second-stage size: zero
- Stock command line:
  `console=ttyHSL0,115200,n8 androidboot.console=ttyHSL0 androidboot.hardware=qcom msm_rtb.filter=0x237 ehci-hcd.park=3 lpm_levels.sleep_disabled=1 androidboot.bootdevice=7824900.sdhci earlycon=msm_hsl_uart,0x78af000 buildvariant=user`

These are configured in `Resources/Configs/vince.toml`. The current boot
image output header was compared against these stock fields and matches.

The stock kernel is Linux `3.18.71-perf-g1f58d47`, gzip-compressed with an appended Qualcomm FDT collection.
Sixteen bounded FDT blobs were extracted for inspection. The MSM8953 entries
identify generic simulator/RUMI/CDP boards, not Xiaomi vince. No standalone
vince DTB was found in the stock `images/` inventory.

## Internet references

- AOSP boot image header documentation:
  https://source.android.com/docs/core/architecture/bootloader/boot-image-header
- AOSP DTB placement documentation:
  https://source.android.com/docs/core/architecture/bootloader/dtb-images
- AOSP `unpack_bootimg.py`:
  https://android.googlesource.com/platform/system/tools/mkbootimg/+/refs/heads/main/unpack_bootimg.py
- LineageOS vince device tree (Lineage 18.1):
  https://github.com/LineageOS/android_device_xiaomi_vince/tree/lineage-18.1
- LineageOS MSM8953 common boot settings:
  https://raw.githubusercontent.com/LineageOS/android_device_xiaomi_msm8953-common/lineage-18.1/BoardConfigCommon.mk
- Public Linux vince DTS reference (BSD-3-Clause):
  https://raw.githubusercontent.com/koenkooi/linux/master/arch/arm64/boot/dts/qcom/msm8953-xiaomi-vince.dts
- Public Linux MSM8953 SoC DTSI reference (BSD-3-Clause):
  https://raw.githubusercontent.com/koenkooi/linux/master/arch/arm64/boot/dts/qcom/msm8953.dtsi

The Linux vince DTS reports `compatible = "xiaomi,vince", "qcom,msm8953"`,
Qualcomm MSM ID 293 / 0, and board ID `0x1000b` / `0x08`. It is useful for
board identification and reserved-memory research, but is not a substitute for
the active baseline DTB.

The public Linux DTS reserves `0x9ff00000..0xa0000000` for ramoops. This
differs from the supplied baseline FDT and `/proc/iomem`; do not treat the
public DTS as the active baseline map.

The user currently cannot boot stock, but can use a custom ROM. A live FDT
from a vince-specific custom ROM is useful evidence, especially if its root
compatible is `xiaomi,vince`; record its kernel version and compare it with
the stock 3.18.71 findings. Kernel-version changes can alter reserved-memory,
so do not treat a custom-ROM memory map as an exact stock map without checking.

## Baseline-ROM live data

The user identifies LineageOS 20 with kernel `4.19.325-cip136-st20-Pearl` as
the intended baseline; stock Android is not required as the runtime baseline.
The earlier ADB capture confirms device `vince`, model Redmi 5 Plus, Qualcomm
hardware, and `MemTotal` of 3,647,228 kB, consistent with the reported 4 GB
variant. Fresh ADB data reports Android release 13 / SDK 33 and the same
kernel, though the build fingerprint still says Android 8.1
`V11.0.2.0.OEGMIXM`; treat that fingerprint as inconsistent/stale and do not
use it to identify the running ROM.

The live FDT was parsed with `dtc`. Its root model is
`Qualcomm Technologies, Inc. E7 QRD SKU3`; the compatible list ends in
`xiaomi,vince`, with MSM ID 293 / 0 and board ID `0x1000b` / `0x08`, matching
the public vince DTS identifiers. The FDT memory banks are
`0x10000000+0x70000000` and `0x80000000+0x80000000`.

The FDT's fixed reserved-memory entries include:

- `0x84a00000..0x86800000` (other/DMA pool)
- `0x86c00000..0x8d600000` (modem firmware)
- `0x8d600000..0x8e800000` (ADSP firmware)
- `0x8e800000..0x8ef00000` (WCNSS firmware)
- `0x90001000..0x91400000` (continuous display splash)

Several shared DMA/CMA pools specify size and alignment but no fixed address;
do not assign static ranges to those without runtime allocation evidence.
`PcdSystemMemoryBase` is set to `0x10000000`, matching the lower FDT RAM bank
and its use by PEI memory-map validation and SMBIOS reporting. The live FDT
identifies GICv2 distributor and CPU interface windows at `0x0b000000` and
`0x0b002000`.

The baseline `/proc/iomem` System RAM ranges are
`0x10000000..0x849fffff`, `0x86800000..0x86bfffff`, and
`0x8ef00000..0xffffffff`. The kernel marks several subranges reserved,
including `0xecc38000..0xffd9cfff`; the configured stack at `0x9ff90000`
is not inside a listed reserved interval. This differs from
the public Linux DTS ramoops reservation at `0x9ff00000..0xa0000000`; the
live FDT's reserved-memory node contains no ramoops reservation at that
address. The stack address does not overlap any fixed reserved-memory node
in the supplied live FDT. Preserve the caution that the public DTS is not
the active baseline DTB, and do not copy the chosen bootargs verbatim because
they include a device serial.

## Current implementation state

- Device package: `Platforms/Xiaomi/vincePkg/`
- Boot config: `Resources/Configs/vince.toml`
- The supplied LineageOS 20 FDT is copied to `Resources/DTBs/vince.dtb` for
  the Android kernel payload. Its `/chosen/bootargs` and stale initrd address
  properties are removed; the original local `vince-live.dtb` is unchanged.
  `append_dtb` is now enabled.
- The provided `Mu-vince-working.img` is a same-model artifact reported to
  boot UEFI. It uses a 3 MiB UEFI FD base of `0x50000000`; the earlier local
  image used `0x9FC00000` and fell back to Android. The vince config and
  memory map now use the known-working base, with RAM split around the FD.
  Its FDT has `/chosen/bootargs`; do not reuse that property because it may
  contain the friend's device serial.
- The user tested the rebuilt local `Mu-vince.img` with `fastboot boot`; it
  was accepted but returned to Android. This is not a successful UEFI boot.
  A local `Mu-vince-working-sanitized.img` was created from the friend's image:
  the Android header and UEFI firmware payload are byte-for-byte unchanged,
  while the FDT's `/chosen/bootargs` property is removed. SHA-256:
  `3f0764731fc6e825b36378102a5ebca268e0ec24349dc8b4e4390b0b83e24373`.
  The user booted this sanitized candidate with `fastboot boot` and reached
  `UEFI Shell>`; this confirms UEFI execution but not eMMC visibility or
  Windows boot. The user reports a USB-OTG keyboard does not work in the
  shell. The Shell mapping display shows `FS0`–`FS1` and `BLK0`–`BLK46`;
  the OCR identifies `BLK44` as GPT partition 49 (`system`) and `BLK46` as
  GPT partition 50 (`userdata`) on the same vendor hardware path. This confirms
  UEFI Block I/O access to the target eMMC partitions. `FS0` maps GPT
  partition 1 (`modem`, FAT16); do not modify it. `FS1` maps a separate MBR
  device whose purpose is not identified. The shell displays a startup.nsh
  countdown and then returns directly to `Shell>` with no visible output;
  its source and contents are unknown, so do not rely on it or modify
  `FS0`/`FS1`.
  Do not flash it without explicit approval.
- The user supplied a rounded GPT map for the 62.5 GB eMMC: `boot` at
  405–472 MB, `recovery` at 472–539 MB, `system` at 4698 MB–11.7 GB, and
  `userdata` at 11.7–62.5 GB. Exact sector boundaries are still needed.
  The user's goal is Windows ARM64 as the only OS. Do not repartition or
  flash until UEFI works on this device, device recovery is confirmed, and
  an exact sector-level layout has been reviewed. Preserve firmware and
  modem partitions; keep the recovery partition if it is the UEFI entrypoint.
- The exact read-only GPT listing reports 122142720 total sectors, 512-byte
  sectors, and last usable sector 122142686. Partitions 1–48 include critical
  firmware, modem, recovery, and device data and must be preserved. Partition
  49 (`system`) is 9176080–22807567; partition 50 (`userdata`) is
  22807568–122142686. The user now prefers dual-boot and explicitly permits
  wiping `/data`; they report no important data and have a backup. Their
  `df -h /data` shows ~124 MiB used. A candidate split keeps Android `system`
  and recreates p50 as 10 GiB ext4 userdata (22808576–43780095), a 300 MiB
  FAT32 ESP (43780096–44394495), and Windows (44394496–122142686, ~37.07 GiB).
  This is a calculated plan, not an instruction to repartition until the user
  confirms the layout and the PC data-transfer/mass-storage method is tested.
  The official Project Silicium Full-Windows guide is marked outdated and its
  userdata recreation step wipes data. Its Snapdragon mass-storage list does
  not include MSM8953/vince; do not assume those scripts work on this device.
  The user approved erasing `/data`, reports no important files, and has a
  backup. Current `df -h /data` shows ~124 MiB used. They selected a 10 GiB
  Android userdata + 300 MiB ESP + remaining ~37.07 GiB Windows split.
  The user re-ran `parted` and confirmed the expected GPT bounds. Their prompt
  was the running Android shell (`vince:/ #`), not TWRP; never repartition
  while Android has `/data` mounted. Perform GPT edits only from recovery
  after unmounting `/data`.
  The user attempted `rm 50` from TWRP ADB while p50 was in use. Parted wrote
  the GPT deletion but could not notify the kernel. They chose Cancel and quit;
  a subsequent read-only GPT print confirms p50 is now absent on disk, while
  the device has not rebooted to clear the kernel's stale p50. Do not boot
  Android or make further edits in this session. Reboot recovery to refresh
  the table, verify p50 is absent and p1–49 unchanged, then create p50–52
  without another `rm 50`.
  The user then created p50–52 successfully. GPT now shows p50 userdata
  22808576–43780095, p51 ESP 43780096–44394495
  (`boot, esp`), and p52 win 44394496–122142686 (`msftdata`). A mistyped
  Windows end sector was rejected without creating a partition; the corrected
  command succeeded. p50 and p51 are not formatted; the `ntfs` label on p52
  from `mkpart` does not mean the filesystem has been formatted. Reboot TWRP,
  format only p50 as ext4, then verify Android fallback before Windows work.
  TWRP-to-PC whole-disk mass storage capability is unknown; verify it before
  repartitioning so the user is not left with a reduced Android partition and
  no confirmed Windows deployment path.
  The user's TWRP `Mount USB Storage` test, including `Select Storage` set to
  Internal Memory, exposed only the microSD card as a Windows USB drive; MTP
  is separate. Whole-eMMC mass-storage exposure is not available through the
  tested TWRP path. Do not repartition until a different verified Windows
  deployment route is established.
  Read-only TWRP ADB inspection reports `sys.usb.config` and `sys.usb.state`
  as `mtp,adb`; `/sys/class/android_usb/android0` exists, but its
  `f_mass_storage` path is absent, and `/sys/kernel/config/usb_gadget` is
  absent. Do not guess `setprop` values to enable mass storage; the current
  recovery does not expose a mass-storage function.
  The friend supplied only the earlier generic dual-boot checklist, not exact
  partition commands or the actual DISM/BCDBoot procedure.
- Status: inactive in `Status.md`
- `MemoryMapLib` includes FDT RAM, fixed reservations, the boot image, UEFI
  heaps/stack, and GICv2 windows. Unfixed shared DMA pools remain unresolved.
- The Android boot image at `0x80000000` is reserved for 4 MiB based on the
  configured kernel load address and 3 MiB UEFI FD payload; this conservative
  reservation still needs device handoff validation. The SEC heap/page tables
  are placed below the configured stack in the available `0x9ff00000` gap.
- `ConfigurationMapLib` returns no entries; Qualcomm shim config keys remain
  unverified.
- Generic Qualcomm XHCI host and PCI-emulation binaries are included in vince.
  The XHCI binary contains an SDM670 build path and looks up Qualcomm
  `PmicUsbProtocol`/`UsbConfig`; vince does not include a vince-matched
  `UsbConfigDxe` or verified PMIC USB provider. The available UsbConfig
  binary is under the lavender (SDM660) package and is not confirmed
  transferable. Therefore UEFI USB host/boot is not implemented or proven.
  The live FDT identifies the DWC3 block at `0x07000000` (`0xfc000` bytes)
  and its child IRQ as SPI 140. No generic `SdccDxe` is present; the
  lavender-specific binary is not evidence of vince storage support.
- Simple framebuffer GOP is configured for the active FDT panel dimensions
  (1080x2160x32) and the reserved splash range at `0x90001000`.
- Minimal vince FADT/MADT/GTDT sources and DSDT AML are packaged in the
  `AcpiTables` freeform file. The FV now includes `AcpiPlatformDxe` and
  `AcpiTableDxe`, and `PcdAcpiTableStorageFile` matches the FFS GUID.
  `AcpiPlatformDxe` installs the raw ACPI/AML sections; the table protocol
  patches the FADT when DSDT is installed. The build includes these modules,
  but table installation has not been observed on hardware. ACPI device
  resources and Windows USB/storage/display paths remain incomplete.
- The user's first `fastboot boot` attempt failed with `dtb not found`, because
  the image did not include a DTB. After appending the sanitized live FDT, the
  image was accepted but returned to Android. The friend image has the same
  Android header and a matching 3 MiB payload; its BootShim FD base is
  `0x50000000`. The current local image uses that base and the matching
  BootShim binary, but the user's test still returned to Android. Current
  `Mu-vince.img` SHA-256 is
  `3207586630c6927d901178cc176221a098525635ebdbc169cd9e8fbc2a349099`.
  Do not recommend flashing to recovery.
- Errata choices remain provisional.
- `python3 build_uefi.py -d vince` has compiled successfully in this workspace.
- Generated `Mu-vince.img` and `SILICIUM_UEFI.fd` have not been tested on hardware.

## Next required evidence

The OTG keyboard currently does not work in `UEFI Shell>`, so shell commands
cannot yet be run interactively. UEFI Block I/O access to eMMC partitions 49
and 50 is confirmed; USB host/input support remains unresolved. Determine
whether the observed `startup.nsh` can safely support unattended boot without
touching the modem partition, or resolve USB input. The existing GPT listing
is exact at the sector level; the friend's precise partition and Windows
deployment steps are still unknown. Before any write or repartition:

1. Verify a recovery path. The stock fastboot firmware is on disk, even though
   stock Android is not the runtime baseline.
2. Confirm a tested UEFI boot on the user's own device and whether it can see
   the intended storage and input devices.
3. Review exact sector boundaries and preserve critical firmware partitions.
   Never run a write/flash command without explicit approval.

The user has confirmed the bootloader is unlocked. Do not ask for that
confirmation again. A successful build is not device boot evidence; do not
recommend flashing.

Keep personal identifiers (IMEI, serial number, MAC addresses) out of shared
logs. Use live device data to establish RAM banks, reserved memory, and actual
board identity; do not infer them from storage size or a generic Qualcomm DTB.

## Build and verification

- Main build: `python3 build_uefi.py -d vince`
- Target config parse: `python3 -m py_compile Platforms/Xiaomi/vincePkg/DeviceBuild.py`
  and parse `Resources/Configs/vince.toml` with Python `tomllib`.
- Build host previously required NASM, Mono, and LLVM 18 `lld-link`, in addition
  to the repository Python requirements and initialized submodules.
- After any build failure, check and reverse only the Mu_Basecore patches that
  `build_uefi.py` applies (`Auth-Service.patch`, `Boot-Manager.patch`,
  `Timer.patch`, `Usb-Bus.patch`); do not leave generated submodule changes.

## Latest Windows install state

- The user reports Android booted successfully after restoring userdata with
  the new p50–52 layout. Android fallback is confirmed; ESP/Windows install
  and boot are still pending.
- TWRP ADB reports USB mode `mtp,adb`, but no Android USB mass-storage
  function/configfs gadget is present. TWRP exposes the microSD, not the
  eMMC, to the PC. Do not repartition again. A Windows deployment route is
  still required, and no UEFI/Windows partition image has been flashed.
- The user has a Windows `install.wim` with indexes 1 (Windows 10 Enterprise
  LTSC) and 2 (Windows 10 IoT Enterprise LTSC), expanded image sizes around
  13.9 GB. Windows DISM verified index 2 as ARM64, IoTEnterpriseS, version
  10.0.19041.1288. Their 8 GB microSD has only 313 MB free. Android
  `command -v` found `mkfs.fat` and `mkfs.ntfs`, but not `wimlib-imagex`,
  `ntfs-3g`, `dd`, `gzip`, or `zstd`; `/proc/filesystems` showed no NTFS
  driver. This does not currently provide an on-device WIM deployment path.
- Read-only Fastboot queries recognize `esp` at 300 MiB and `win` at
  39807073792 bytes (~37.073 GiB), matching the GPT bounds exactly. This makes
  a host-prepared raw-partition-image route worth evaluating. DISM has applied
  index 2 to the host staging VHDX, but its ESP/BCD boot path and Fastboot
  image workflow still need verification. No `fastboot flash` has been run.
- The target reports Fastboot `max-download-size` as `0x1fe00000` (510 MiB);
  do not assume direct `fastboot flash` or on-device DISM deployment will
  work. On-device `sgdisk --print` and
  `--info=51/52` succeeded; the GPT disk GUID is
  `98101B32-BBE2-4BF2-A06E-2BB33D000C20`, p51 unique GUID is
  `D01CD25D-DF15-4F4E-B53F-860901BBC5DD`, and p52 unique GUID is
  `316A3B51-5688-4B19-8E2E-3EB2AB4723D4`.
- Current AOSP Fastboot source shows the client can re-sparsify oversized raw
  images to the target's reported `max-download-size`. A Fastboot partition
  image route may therefore avoid UMS, but the user's platform-tools version,
  bootloader sparse handling, raw NTFS image construction, and BCD partition
  identifiers still need verification. User's fastboot is 34.0.4; it
  recognizes p51/p52 with sizes exactly matching GPT. Latest read-only
  queries reconfirmed max-download-size 510 MiB, ESP 300 MiB, and Windows
  partition size 39807073792 bytes. Fastboot flash of p51 ESP succeeded.
  Attempted p52 write failed with host sparse alignment warnings and remote
  `size too large`; p52 must be treated as incomplete/possibly modified.
- User's Windows PC reports 105 GB free on E:; Ubuntu WSL is now installed
  using the default location. `sgdisk` 1.0.10 and `qemu-img` 10.2.1 are
  available. `/mnt/e` has 106 GB available; keep large staging
  files there, not in the WSL home directory. The ARM64 Windows 10 IoT
  Enterprise LTSC 2021 `install.wim` is on Windows drive G: but that optical
  mount is not exposed under `/mnt`; it has been copied to
  `E:\vince-stage\install.wim`, and source/destination SHA256 hashes match.
  The staging VHDX was verified in Windows as Disk 2 with matching GPT GUIDs
  and partition offsets. Its p1 is formatted FAT32 as S: (ESP), and p2 NTFS
  as W: (Windows). DISM successfully applied WIM index 2 to W:\. `bcdboot
  W:\Windows /s S: /f UEFI /v` ended with "Boot files successfully created"
  but logged missing source `bootmgfw.efi` copy attempts and a secure-boot
  certificate warning. Follow-up confirmed `EFI\Boot\bootaa64.efi`,
  `EFI\Microsoft\Boot\bootmgfw.efi`, and BCD exist. `bcdedit` shows manager
  device S: and loader device/osdevice W:, matching staging ESP/Windows
  partitions with target GPT GUIDs. Windows p52 has not been successfully
  written or boot-tested on the phone.
  The original blank raw staging file was deleted after VHDX validation; E:
  now has 95 GiB free. The VHDX and WIM remain. The VHDX was detached during
  raw partition extraction and has now been reattached as Disk 2 for
  inspection. Its GPT p2 is 39807073792 bytes, while Windows volume W: is
  39807070208 bytes (3584 bytes smaller, exactly 4 KiB aligned). `cp.txt`
  was used to truncate the derived p52 raw image to 39807070208 bytes;
  `blkid` then reported NTFS FSSIZE 39807073280 bytes, 3072 bytes larger
  than the truncated file. Do not flash this truncated image. The original
  VHDX remains attached with W: intact; use Windows volume-aware resize on
  the staging VHDX before re-extracting and checking the NTFS image. A
  `Resize-Partition` request to 39807070208 bytes failed with "less than the
  minimum shrink size allowed" and made no change; query
  `Get-PartitionSupportedSize` reported minimum 8175001088 and maximum
  39807073792 bytes. A new candidate staging-only resize is 39807066112 bytes,
  one 4096-byte NTFS cluster below the aligned volume capacity, but this also
  failed as too small a shrink. `cp.txt` now proposes 39804993536 bytes,
  a 1 MiB-aligned staging target that shrinks about 2 MiB; this resize
  completed without error. New VHDX p2 is 39804993536 bytes; W: NTFS volume
  is 39804989440 bytes. Read-only `chkdsk W:` reported no problems. Dismount
  before extracting a new p52 image; `cp.txt` contains the exact aligned
  QEMU extraction range and read-only signature/metadata checks. The user
  dismounted the VHDX and extracted `vince-win-resized.img` at exactly
  39804993536 bytes. `blkid` recognizes NTFS with FSSIZE 39804993024 bytes;
  `ntfsinfo` reports 9718015 clusters (4 KiB each), and `ntfsls` lists the
  expected root (`Windows`, `Users`, `Program Files`, etc.). No retry flash
  has been attempted. User explicitly authorized a retry writing only p52
  (`win`) using this resized, aligned image; p51 does not need re-flashing.
  The first QEMU `dd` extraction attempt failed before reading
  because `count` was supplied as the requested block length; this command
  treats count as the end block when combined with skip. It also used a 512
  byte block size, making extraction very slow. `cp.txt` now uses 512 KiB
  blocks; for p52, the extra 33 sectors read through the next aligned block
  are truncated off. Distinct output names avoid partial files from the
  failed/slow attempts. Both extracted raw images report exact expected sizes:
  p51 314572800 bytes and p52 39807073792 bytes. Read-only checks recognize
  p51 as FAT32/VINCE_ESP with no reported errors and show the expected EFI
  boot manager, ARM64 fallback loader, and BCD files. NTFS metadata inspection
  recognizes p52 as VINCE_WIN and reports MFT/volume data; `ntfsls` lists the
  expected root entries including `Windows`, `Users`, and `Program Files`.
  ESP SHA-256 is
  `0a1967020676ec5d9988356dabab7b220118ebdef9bbdf87eae5e1a8314fb6f5`. A
  full SHA-256 scan of p52 took unacceptably long and was stopped; do not
  require that hash for validation. User explicitly authorized writes only to
  p51 (`esp`) and p52 (`win`). Fastboot flash of the 300 MiB ESP completed
  with `OKAY`. The p52 fastboot attempt sent the first sparse chunk but failed
  with `write_sparse_skip_chunk` alignment warnings (`39242190336` not a
  multiple of 4096; p52 image length `39807073792` has remainder 3584
  modulo 4096) and remote `size too large`; p52 state is incomplete or
  possibly partially modified. Do not retry until sparse alignment and
  bootloader size handling are understood. Android system/userdata and
  firmware partitions were not targeted. User rebooted and confirmed Android
  still boots. Keyboard support remains unproven.
