# HDDLive 2.5.2 — data-recovery live ISO (Xubuntu 24.04 + OpenSuperClone)

**HDDLive** is a bootable rescue system for **data recovery, disk cloning and hardware diagnosis**. It starts from a USB stick, runs from RAM and does not touch the computer's disks unless you tell it to. It is Xubuntu 24.04.5 with kernel 7.0 and a ready-to-use toolbox for the whole job: **diagnose → clone first → recover files → analyze images → repair safely**.

The central tool is **[OpenSuperClone](https://github.com/ISpillMyDrink/OpenSuperClone) 2.6.0** (GPLv2 fork of HDDSuperClone), a cloner made for drives with bad sectors, together with GNU ddrescue, TestDisk/PhotoRec, the Sleuth Kit, SMART/NVMe tools and the usual file-system, RAID, LVM, LUKS, BitLocker and ZFS tools.

* What changed: [CHANGELOG](https://github.com/hawkinf/hddlive-osc/blob/main/CHANGELOG.md)
* Every program and version: [SOFTWARE-LIST](https://github.com/hawkinf/hddlive-osc/blob/main/docs/SOFTWARE-LIST.md)
* Build scripts and documentation: https://github.com/hawkinf/hddlive-osc

## Changed in 2.5.2

R-Studio, R-Linux, UFS Explorer and the original HDDSuperClone 2.3.3, removed in 2.5.1, are back in the ISO, and Claude (desktop and terminal), ChatGPT and Grok Build were added, with the authorization of their vendors.

## New in 2.5.0

* **Hardware test bench:** an assistant with 24 tests (screen, video card, motherboard, CPU, RAM, keyboard, mouse, audio, battery, network, power supply, optical, USB) that explains each test and writes a report.
* **Every shortcut reviewed:** programs that need administrator rights now ask for the password in a window, help shortcuts no longer run commands, and about 100 icons were fixed.
* **OpenSuperClone 2.6.0 final**, kernel 7.0.0-56 and new versions of R-Studio, ntfs-3g, nvme-cli, xfsprogs, partclone, cryptsetup, rclone and Firefox.
* **Version number** in the file name, the boot menu and the `hddlive-version` command.
* ClamAV, offline Windows registry tools, Opal/SED drives, macOS APFS, Boot-Repair, OpenCode and Codex CLI.

## What is in the ISO

| Stage | What you get |
|---|---|
| **Diagnose** | smartmontools 7.5, GSmartControl, Hard Disk Sentinel, nvme-cli 3.3, hdparm, sg3_utils, GNOME Disks, HardInfo, CPU-X, KDiskMark, fio, f3 |
| **Clone a failing drive** | **OpenSuperClone 2.6.0** (virtual disk mode, 65 ATA/Seagate/WD scripts), **GNU ddrescue 1.30**, ddrescueview, ddrutility, myrescue, Guymager, Clonezilla, Partclone, FSArchiver, E01 tools |
| **Recover files and partitions** | TestDisk and PhotoRec 7.2, QPhotoRec, Foremost, Scalpel, bulk_extractor, extundelete, dvdisaster, plus DMDE, R-Studio, R-Linux and UFS Explorer (free/trial editions) |
| **Analyze images** | Sleuth Kit 4.15, libewf, ExifTool, YARA, binwalk, hashdeep, wxHexEditor, offline Windows registry, ClamAV |
| **File systems, RAID, encryption** | e2fsprogs, btrfs-progs 7.3, xfsprogs 7.3, ntfs-3g tools, exfatprogs, mdadm 4.6, LVM, cryptsetup 2.8.9, dislocker (BitLocker), FileVault2, APFS, OpenZFS, VMFS, sedutil |
| **Repair safely** | GParted, TestDisk, Boot-Repair, read-only `fsck` recipes, `hddlive-vmboot` (boots a clone in a virtual machine without writing to it) |
| **Test the hardware** | `hddlive-tests`, keyboard/mouse/USB/power supply testers, fwts, psensor, stress-ng, glmark2, vkmark, QpxTool |
| **Network** | rclone, sshfs, SMB/NFS, Firefox, optional RDP remote desktop (off by default) |
| **Install** | graphical installer that erases a whole disk **or uses one partition next to Windows**; or keep it on the USB stick with persistence |

**Safe by default:** nothing auto-mounts, RAID/ZFS/multipath are never assembled by themselves, no screensaver, suspend or automatic updates during a long clone, and a **disable ataX** boot entry keeps Linux away from a bad drive.

## How to use it

1. Write the ISO to a USB stick of 8 GB or more: Rufus (choose **DD image**), balenaEtcher, Ventoy or `dd`. This **erases the stick**.
2. Boot from it (BIOS or UEFI). Other menu entries: persistent, disable ataX, load into RAM, safe graphics, check disc, memory test.
3. Find the failing disk with `lsblk` and **clone it first**, then work on the clone.
4. To make it permanent, use the Desktop shortcut **Install HDDLive to disk**.

**Requirements:** 64-bit PC, 4 GB of RAM (8 GB recommended). OpenSuperClone's *Virtual Disk* mode needs **Secure Boot off**.

## Limitations

* Nothing is kept after shutdown unless you install it or use persistence. Save images and logs to another disk.
* Software cannot fix hardware: drives that click or do not spin need a clean-room lab.
* Several tools erase data by design (partition editors, wipe tools, ATA scripts, `mkfs`, `dd`). Check the disk twice and work on a clone.
* amd64 only, English only, no official support.

## Tested
* Boots to the desktop in BIOS and UEFI (QEMU virtual machine), booting the ISO as a disc.
* Built-in self-test: **114 OK, 0 failed**.
* All 227 Desktop shortcuts were opened one by one: 227 opened, 0 failed.
* The build scanned the image: no DMDE license.

## Third-party software and licenses

Most of the image is free software. It also contains third-party programs in their free or trial editions, **with no license included**: **DMDE** (Free Edition), **R-Studio** and **R-Linux** (R-Tools Technology), **UFS Explorer Professional Recovery** (SysDev Laboratories), **Hard Disk Sentinel** Linux console edition, and the legacy **HDDSuperClone 2.3.3**. R-Studio, R-Linux, UFS Explorer, HDDSuperClone, Claude (desktop and terminal), ChatGPT and Grok Build are distributed here with the authorization of their vendors. The DMDE Free Edition is for non-commercial use (license in `/opt/dmde/eula.txt`). The full versions need a license from their vendors. Names and logos belong to their owners; this project is not affiliated with them.

## Checksum
`hddlive-2.5.2-EN-amd64.iso` — 5,199,089,664 bytes
SHA-256 `98c4b7ed6b547da2a0775bb30bb4cebca43a5f385d73e17de9d184ab63fea119`
