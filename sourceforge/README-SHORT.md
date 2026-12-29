# HDDLive 2.5.2

Bootable live system for **data recovery, disk cloning and hardware diagnosis**. Xubuntu 24.04.5, kernel 7.0, BIOS and UEFI, English.

* **Clone failing drives:** OpenSuperClone 2.6.0, GNU ddrescue 1.30, Guymager, Clonezilla
* **Recover files:** TestDisk, PhotoRec, and DMDE, R-Studio, R-Linux and UFS Explorer in their free/trial editions (no license included)
* **Open and repair:** RAID, LVM, LUKS, BitLocker, ZFS, APFS, NTFS, ext4, Btrfs, XFS
* **Test the hardware:** assistant with 24 tests and a report

**Changed in 2.5.2:** R-Studio, R-Linux, UFS Explorer and the original HDDSuperClone 2.3.3 are back in the ISO, and Claude (desktop and terminal), ChatGPT and Grok Build were added, with the authorization of their vendors.

**New in 2.5.0:** hardware test bench, every shortcut reviewed, OpenSuperClone 2.6.0 final, version numbers, updated programs.

**Use:** write the ISO to a USB stick of 8 GB or more (Rufus in *DD image* mode, balenaEtcher or `dd`; this erases the stick), boot from it, and clone the failing disk before anything else.

`hddlive-2.5.2-EN-amd64.iso` — 5,199,089,664 bytes
SHA-256 `98c4b7ed6b547da2a0775bb30bb4cebca43a5f385d73e17de9d184ab63fea119`

Full README, changelog and program list: https://github.com/hawkinf/hddlive-osc
