# Changelog

Newest first. Applies to the Xubuntu 24.04 based image built by the scripts in `build/`.

Numbering: `MAJOR.MINOR.PATCH`. MAJOR = new system base, MINOR = new programs or features, PATCH = fixes only. Versions before 2.5.0 were numbered afterwards; those ISOs do not show a number. 2.4.0 was an internal version and was not published.

## 2.6.0 — 2026-12-29 — update an installed HDDLive, and disable ATA ports from the boot menu

ISO: `hddlive-2.6.0-EN-amd64.iso` — 5,199,108,096 bytes, SHA-256 `f7d61de07de5cb694120500aea8159c321da03bfb2dd4fa68bfcf9c375ee7982`. [Download](https://sourceforge.net/projects/hawkinf/files/2.6.0/).

Brazilian Portuguese ISO: `hddlive-2.6.0-PT-BR-amd64.iso` — 5,209,327,616 bytes, SHA-256 `8726bfc57a9043056467ee2a867e0e28010f2c419542cf38cd5881570ce3fbde`. Same programs and versions; no paid license is included.

* **Boot menu:** entries that disable ATA1, ATA2, ATA3 or ATA4, and a submenu that marks several ports (ATA1 to ATA8) at once. They replace the "disable ataX" entry, which had to be edited by hand.
* **`hddlive-update`** and the "Update the installed HDDLive" shortcut: start from the new USB stick and update an HDDLive that is already on a disk. It keeps users, passwords, `/home`, networks, language, SSH and activated licenses. The old system is kept, so you can go back with `--restore`; if something fails, the update is undone by itself. See [docs/INSTALL-TO-DISK.md](docs/INSTALL-TO-DISK.md).
* **Wallpaper:** "by Aguinaldo Liesack Baptistini".
* **Fixed:** on a system set to another language the Desktop shortcuts could disappear; installing next to Windows (UEFI) replaced an existing fallback boot file `EFI/BOOT/BOOTX64.EFI`; on the installed system SSH could not start (missing server keys) and the live media check showed as a failed service on every boot.
* Programs and versions are those of 2.5.2.

### Tests (QEMU virtual machine)
* Boot to the desktop in BIOS and UEFI. Self-test: **115 OK, 0 failed**. All 228 Desktop shortcuts opened, 0 failed. The Brazilian Portuguese ISO: **112 OK, 0 failed**, all 228 shortcuts ran, BIOS and UEFI.
* Boot submenu with ATA1 and ATA3 marked: the disks on those ports did not appear; the disc on ATA2 did.
* `hddlive-update`: 2.3.0 → 2.5.2 → 2.6.0 in UEFI; rollback, clean-up, a simulated GRUB failure (undone by itself), a separate `/home`, and a disk shared with a simulated Windows partition (identical before and after).

## 2.5.2 — 2026-12-28 — R-Studio, R-Linux, UFS Explorer and HDDSuperClone back in the ISO, and more AI assistants

ISO: `hddlive-2.5.2-EN-amd64.iso` — 5,199,089,664 bytes, SHA-256 `98c4b7ed6b547da2a0775bb30bb4cebca43a5f385d73e17de9d184ab63fea119`. Replaced by 2.6.0.

* **R-Studio, R-Linux, UFS Explorer and the original HDDSuperClone 2.3.3** (removed in 2.5.1) are back in the published ISO. No paid license is included: R-Studio runs as a demo and UFS Explorer as a trial until you activate your own license.
* **AI assistants:** Claude (desktop and terminal), ChatGPT and Grok Build are now in the published ISO too. They need internet and your own account.
* All other programs and versions are those of 2.5.1.

### Tests (QEMU virtual machine)
* Boot to the desktop in BIOS and UEFI. Self-test: **114 OK, 0 failed**. All 227 Desktop shortcuts opened, 0 failed.

## 2.5.1 — 2026-12-28 — smaller ISO, without R-Studio, R-Linux, UFS Explorer and HDDSuperClone

ISO: `hddlive-2.5.1-EN-amd64.iso` — 4,120,326,144 bytes, SHA-256 `64ec2b5b649c51987df3d58e5a9751157d03b4e5e1cd11e6184bbbc94cfefd6d`. Replaced by 2.5.2.

This version replaces 2.5.0 and the ISO of October 2026, which were taken off the download page.

### Removed
* R-Studio, R-Linux, UFS Explorer (with its Sentinel service) and the original HDDSuperClone 2.3.3 with HDDSCViewer and their scripts. They are back in 2.5.2.
* About 97 MB of build leftovers.

### Unchanged
* All other programs, versions and shortcuts are those of 2.5.0.

### Build scripts
* `REDISTRIBUTABLE=1` makes `04-configure.sh` skip R-Linux and the legacy HDDSuperClone. An image you build for yourself can still include every program.
* The self-test only checks R-Studio and R-Linux when they are installed.

### Tests (QEMU virtual machine)
* Boot to the desktop in BIOS and UEFI. Self-test: **103 OK, 0 failed**. All 210 Desktop shortcuts opened, 0 failed.

## 2.5.0 — 2026-12-28 — hardware test bench, version numbers and a full review of every shortcut

ISO: `hddlive-2.5.0-EN-amd64.iso` — 4,342,231,040 bytes, SHA-256 `fcb60f477c95b77cfe133b330b0da7fd83864211d1f449d903c0c60e718126c1`. Replaced by 2.5.1.

### New
* **Version number.** HDDLive now follows `MAJOR.MINOR.PATCH`. The version is in the file name, the boot menu, the USB stick label, the self-test and the new `hddlive-version` command (`--changelog`, `--programs`). Desktop shortcut "Version and what's new".
* **Hardware test bench.** Folder `10-Hardware-Tests` with 12 categories (screen, video card, motherboard, CPU, RAM, input, audio, battery, network, power supply, optical, USB) and the **`hddlive-tests`** assistant: 24 tests; each one explains how to test, what to expect and the signs of a defect, then records the result in a report.
* **HDDLive's own testers:** on-screen keyboard (`hddlive-kbtest`), mouse (`hddlive-mousetest`), USB port and stick (`hddlive-usbtest`), power supply stress with a sensor log (`hddlive-psu-stress`).
* **`hddlive-vmboot`:** boots a clone or an image in a UEFI virtual machine without writing to it, to check whether it starts.
* **More programs:** ClamAV and ClamTk, offline Windows registry (hivexsh, reglookup), sedutil (Opal drives), apfs-fuse (macOS APFS), Boot-Repair, fwts, psensor, rasdaemon, flashrom, ipmitool, tpm2-tools, hwloc, vkmark, clpeak, ddcutil, QpxTool, cdrskin, usbview, uhubctl, usbtop, TLP (report only) and others.
* **Open source AI assistants:** OpenCode (desktop and terminal) and Codex CLI. They need internet and your own account.
* **`hddlive-get`:** downloads mprime, OCCT and FurMark from their vendors on demand, after you accept the vendor's terms. They are not in the ISO.
* **Double Commander (administrator)**, to open recovered files that were written as root.

### Fixed
* **Programs that need administrator rights.** 13 graphical shortcuts used `sudo` without a terminal. On an installed HDDLive or over RDP, where a password is needed, they did not open and showed no message. They now ask for the password in a window and show the reason if they fail (R-Studio, R-Linux, UFS Explorer, GParted, GSmartControl, Guymager, QPhotoRec, wxHexEditor and others).
* **Opened without permission to see the hardware:** UFS Explorer, CuteCom, QpxTool, HardInfo and USBView.
* **14 help shortcuts executed part of their own text.** Opening "Turn on SSH" really turned SSH on. They now only show the text.
* "Disable Screensaver" turned the screensaver back on when it closed.
* dvdisaster had no window (Ubuntu ships it without a GUI); replaced by the official GUI build. xsensors closed silently on a PC without sensors.
* Missing or generic icons on about 100 shortcuts.
* The build now checks every shortcut (`hddlive-check-shortcuts`) and stops if one is broken.

### Updated
| Program | Before | Now |
|---|---|---|
| **OpenSuperClone** | 2.6.0-alpha1 (driver 2.6.8) | **2.6.0 final** (driver 2.6.9) |
| Kernel | 7.0.0-42 | 7.0.0-56 |
| R-Studio | 5.5.191803 | 5.5.191869 |
| Double Commander | 1.2.11 | 1.2.13 |
| ntfs-3g tools | 2026.9.28 | 2026.12.17 (fixes bugs that could corrupt compressed files) |
| nvme-cli | 3.2 | 3.3 |
| xfsprogs | 7.2.1 | 7.3.0 |
| partclone | 0.3.52 | 0.3.56 |
| cryptsetup | 2.8.8 | 2.8.9 |
| exfatprogs | 1.4.3 | 1.4.5 |
| rclone | 1.76.0 | 1.76.1 |
| dvdisaster | 0.79.10 (no window) | 0.79.10-pl6 (GUI) |
| Firefox | 159.0.1 | 162.0.2 |
| Ubuntu packages | — | updated on 2026-12-28 |

Already current: DMDE 4.4.4 and 4.5.0 beta, R-Linux 6.5, HD Sentinel 0.20c, ddrescue 1.30, TestDisk 7.2, smartmontools 7.5, GParted 1.8.1, GSmartControl 2.0.2, Sleuth Kit 4.15, bulk_extractor 2.2.0, libewf 20260924, mdadm 4.6, btrfs-progs 7.3, e2fsprogs 1.47.4, fsarchiver 0.8.9, sg3_utils 1.49, hdparm 9.65, nilfs-utils 2.3.1. UFS Explorer was not updated in this version.

### Tested
* Boots to the desktop in BIOS and UEFI (QEMU virtual machine), booting the ISO as a disc.
* Built-in self-test: **112 OK, 0 failed**.
* All 223 Desktop shortcuts were opened one by one: 223 opened, 0 failed.
* The build scanned the image: no DMDE license.

## 2.3.0 — 2026-11-08 — version sweep, new programs, xrdp

### Updated
| Program | Before | After | Note |
|---|---|---|---|
| Kernel (HWE) | 7.0.0-38 | **7.0.0-42** | `oscdriver 2.6.8` rebuilt by DKMS for the new kernel; old kernel removed |
| Firefox (Mozilla deb) | 158.0.1 | **159.0.1** | the Ubuntu snap stays blocked (the update script aborts if apt would pick it) |
| Double Commander | 1.2.9 | **1.2.11** | GTK2, upstream binary |
| nvme-cli | 3.1 | **3.2** | built from source |
| btrfs-progs | 7.1 | **7.3** | built from source |
| partclone | 0.3.50 | **0.3.52** | built from source |
| cryptsetup | 2.8.0 | **2.8.8** | built into `/opt/cryptsetup` |
| rclone | 1.75.2 | **1.76.0** | upstream binary |
| apt packages | — | **56 (48 upgraded + 8 new kernel packages)** | security fixes (apt, zlib, ca-certificates, sqlite, ghostscript, bind9, libsoup, gvfs, …) |

### Already current (nothing to do)
DMDE 4.4.4 and 4.5.0 beta, R-Studio 5.5, R-Linux 6.5, HD Sentinel 0.20c, TestDisk 7.2 and 7.3-WIP, OpenSuperClone 2.6.0-alpha1, ddrescue 1.30, e2fsprogs 1.47.4, xfsprogs 7.2.1, sg3_utils 1.49, mdadm 4.6, fsarchiver 0.8.9, exfatprogs 1.4.3, nilfs-utils 2.3.1, libewf 20260924, bulk_extractor 2.2.0, Sleuth Kit 4.15.0, GParted 1.8.1, GSmartControl 2.0.2, smartmontools 7.5.

### New programs
* **xrdp 0.9.24 + xorgxrdp** — remote desktop over RDP. **Installed but off by default** (the live user has no password, like SSH). Turn it on with `hddlive-rdp` (creates the `rdp` user, asks for a password, starts the service, prints the address; port 3389; `hddlive-rdp off` to stop). Desktop shortcut in `8-Network-Internet`. The Xfce session comes from `/etc/skel/.xsession`.
* **wimtools** (Windows WIM images) · **libfvde-utils** (macOS FileVault2) · **hashdeep** (hash audit) · **dvdisaster** (damaged CD/DVD, GUI) · **myrescue** · **ddpt** · **bmap-tools** · **fatresize** · **KDiskMark** (disk benchmark, GUI) · **btop** · **vmfs6-tools / vmfs-tools** (VMware datastores).
* New shortcuts in folders 1, 3, 4, 5, 8 and 9; three new selftest checks.

### Not done
* **Hetman Data Recovery Pack** is not included: the vendor site refused automated access (HTTP 403) so its page could not be read, and the Hetman products are, as far as is known, **Windows-only** commercial programs. DMDE, R-Studio, UFS Explorer, R-Linux, TestDisk/PhotoRec, ddrescue and OpenSuperClone already cover the same ground natively.
* **UFS Explorer** (commercial) was not bumped: its installer requires accepting the vendor EULA, which is the owner's decision.

### How to reproduce
`02-download.sh` (new versions) → `16-update.sh` (apt, kernel, DKMS, Firefox) → `08-newer.sh` with `ONLY="rclone nvme_cli btrfs_progs partclone cryptsetup apt_new"` → `04-configure.sh` → `05-pack.sh`.

## 2.2.0 — 2026-10-29 — graphical installer
* **`hddlive-installer`** (6-step wizard) and **`hddlive-install` v2**: erase a whole disk **or** install into one partition next to Windows (EFI partition reused, `os-prober`, GParted button, text mode). See [docs/INSTALL-TO-DISK.md](docs/INSTALL-TO-DISK.md).
* Prompt fixes: the example disk is a real one; floppy and disks under 12 GB are not listed.

## 2.0.0 and 2.1.0 — October 2026
* First public release of the build scripts and documentation; install-to-disk script, persistence boot entry, software list and package list.
