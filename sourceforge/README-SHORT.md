# HDDLive 2.5.1

Bootable live system for **data recovery, disk cloning and hardware diagnosis**. Xubuntu 24.04.5, kernel 7.0, BIOS and UEFI, English.

* **Clone failing drives:** OpenSuperClone 2.6.0, GNU ddrescue 1.30, Guymager, Clonezilla
* **Recover files:** TestDisk, PhotoRec, DMDE Free Edition
* **Open and repair:** RAID, LVM, LUKS, BitLocker, ZFS, APFS, NTFS, ext4, Btrfs, XFS
* **Test the hardware:** assistant with 24 tests and a report

**Changed in 2.5.1:** R-Studio, R-Linux, UFS Explorer and the original HDDSuperClone 2.3.3 were removed, because their licenses forbid or do not grant redistribution.

**New in 2.5.0:** hardware test bench, every shortcut reviewed, OpenSuperClone 2.6.0 final, version numbers, updated programs.

**Use:** write the ISO to a USB stick of 8 GB or more (Rufus in *DD image* mode, balenaEtcher or `dd`; this erases the stick), boot from it, and clone the failing disk before anything else.

`hddlive-2.5.1-EN-amd64.iso` — 4,120,326,144 bytes
SHA-256 `64ec2b5b649c51987df3d58e5a9751157d03b4e5e1cd11e6184bbbc94cfefd6d`

Full README, changelog and program list: https://github.com/hawkinf/hddlive-osc
