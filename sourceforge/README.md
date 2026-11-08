# HDDLive — data-recovery live ISO (Xubuntu 24.04 + OpenSuperClone)

**HDDLive** is a bootable rescue system for **data recovery and disk cloning**. It starts from a USB stick or DVD, runs from RAM and does not touch the computer's disks unless you tell it to. It is Xubuntu 24.04.5 with a recent kernel (7.0) and a ready-to-use toolbox for the whole recovery workflow: **diagnose → clone first → recover files → analyze images → repair safely**.

The central tool is **[OpenSuperClone](https://github.com/ISpillMyDrink/OpenSuperClone)** (GPLv2 fork of HDDSuperClone) — a cloner made for drives with bad sectors, with direct AHCI/IDE/USB access and a *virtual disk* mode (kernel driver built through DKMS) — together with GNU ddrescue, TestDisk/PhotoRec, the Sleuth Kit, SMART/NVMe diagnostic tools and the usual file-system, RAID, LVM, LUKS, BitLocker and ZFS tools.

* Latest version: **2026-11-08** (kernel 7.0.0-42, Firefox 159, 56 package updates, new tools, xrdp) — see [CHANGELOG](CHANGELOG.md).
* Complete list of programs and versions: [SOFTWARE-LIST](SOFTWARE-LIST.md).
* Build scripts and full documentation: https://github.com/hawkinf/hddlive-osc

## What the ISO does

| Stage | What you get |
|---|---|
| **Diagnose** | SMART (smartmontools 7.5, GSmartControl, Hard Disk Sentinel), NVMe (nvme-cli 3.2), hdparm, sg3_utils, GNOME Disks, HardInfo, CPU-X, memtester, KDiskMark, fio, f3 (fake flash check) |
| **Clone / image a failing drive** | **OpenSuperClone 2.6** (virtual disk mode, 65 ATA/Seagate/WD scripts), **GNU ddrescue 1.30** + ddrescueview + ddrutility, myrescue, Guymager, Clonezilla, Partclone 0.3.52, FSArchiver, libewf/E01 tools, dc3dd |
| **Recover files and partitions** | TestDisk & PhotoRec 7.2 (+7.3-WIP), QPhotoRec, Foremost, Scalpel, recoverjpeg, bulk_extractor, ntfsundelete, extundelete, dvdisaster (optical media), plus the commercial suites DMDE, R-Studio/R-Linux and UFS Explorer |
| **Analyze images / forensics** | Sleuth Kit 4.15, libewf, exiftool, yara, binwalk, hashdeep, wxHexEditor, GHex |
| **File systems, RAID, encryption** | newest e2fsprogs, btrfs-progs 7.3, xfsprogs, ntfsprogs, exfatprogs, mdadm 4.6, LVM, cryptsetup 2.8.8, dislocker (BitLocker), libfvde (macOS FileVault2), OpenZFS, VMFS tools, wimtools |
| **Repair safely** | GParted, TestDisk, read-only `fsck` recipes, gdisk/sgdisk, partclone |
| **Network / transfer** | rclone, sshfs, SMB/NFS mounts, Firefox, optional **RDP remote desktop (xrdp)** |
| **Install on demand** | a **graphical step-by-step installer** that can erase a whole disk **or install into just one partition next to Windows** (EFI partition reused, Windows kept in the boot menu, GParted button); text mode `sudo hddlive-install`; or keep it on the USB stick with persistence |

### Safe by default
Nothing auto-mounts, software RAID/ZFS/multipath are never auto-assembled, no screensaver/suspend/auto-updates during a long clone, a **`disable ataX`** boot entry keeps Linux away from a bad drive, and the built-in cheat sheets use read-only recipes first.

### Guided desktop
Nine numbered Desktop folders follow the bench workflow (Diagnose → Clone first → Recover → RAID/Encryption → Analyze → Repair → Scripts → Network → Utilities). Every GUI tool has a launcher, and the important terminal tools open a terminal that shows example commands. There are 7 cheat sheets and a self-test (`hddlive-selftest`) that checks the tools, the driver and every GUI.

## Using it
1. Write the ISO to a USB stick (8 GB or more) with `dd`, Rufus in *DD image* mode, or balenaEtcher. It is a BIOS + UEFI hybrid image.
2. Boot the computer from the stick. Boot menu entries: **Try without installing**, **persistent** (needs a partition labeled `casper-rw`), **disable ataX**, **load into RAM**, **safe graphics (nomodeset)**, check disc, memory test.
3. Identify the failing disk with `lsblk`, **clone it first** (OpenSuperClone or ddrescue), then work on the clone.
4. To make it permanent: Desktop shortcut **Install HDDLive to disk**.

**Requirements:** 64-bit x86 PC (BIOS or UEFI), 4 GB RAM or more (8 GB recommended), USB stick or DVD. OpenSuperClone's *Virtual Disk* mode needs the unsigned DKMS module, so **Secure Boot must be off** for that mode.

## Limitations
* It is a live system: nothing persists after shutdown unless you install it or use persistence — save images and logs to an external disk.
* OpenSuperClone 2.6.0-alpha1 is a pre-release (the stable 2.5.0 package is included as a fallback).
* Software cannot fix hardware: clicking or non-spinning drives, failed heads or damaged platters need a clean-room lab. Dedicated hardware imagers remain the right tool for severely damaged drives.
* Several tools are destructive by design (partition editors, wipe tools, ATA security scripts, `mkfs`, `dd`). Always identify the disk with `lsblk` and work on a clone.
* amd64 only; English-only edition; no official support.

## Third-party software and licenses
Most of the image is free software (GPL and similar). It also contains **third-party programs that belong to their vendors and run in their free or trial editions**, which need their own license for full functionality: **DMDE** (Free Edition), **R-Studio** and **R-Linux** (R-Tools Technology), **UFS Explorer Professional Recovery** (SysDev Laboratories), **Hard Disk Sentinel** Linux console edition (free) and the legacy **HDDSuperClone 2.3.3** modules. The names and logos belong to their owners. OpenSuperClone is GPLv2.

## Checksum
`hddlive-osc-24.04.5-amd64.iso` — 3,963,258,880 bytes
SHA-256 `017d3959a3ad91749cbc653fcdd1619bce5700ce31212ea6908cd613568c40df`
