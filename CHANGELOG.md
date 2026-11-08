# Changelog

Newest first. Applies to the Xubuntu 24.04 based image built by the scripts in `build/`.

## 2026-11-08 — version sweep, new programs, xrdp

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

## 2026-10-29 — graphical installer
* **`hddlive-installer`** (6-step wizard) and **`hddlive-install` v2**: erase a whole disk **or** install into one partition next to Windows (EFI partition reused, `os-prober`, GParted button, text mode). See [docs/INSTALL-TO-DISK.md](docs/INSTALL-TO-DISK.md).
* Prompt fixes: the example disk is a real one; floppy and disks under 12 GB are not listed.

## Earlier (October 2026)
* First public release of the build scripts and documentation; install-to-disk script, persistence boot entry, software list and package list.
