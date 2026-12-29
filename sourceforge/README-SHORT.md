# HDDLive 2.6.0

Bootable live system for **data recovery, disk cloning and hardware diagnosis**. Xubuntu 24.04.5, kernel 7.0, BIOS and UEFI, in English and Brazilian Portuguese.

* **Clone failing drives:** OpenSuperClone 2.6.0, GNU ddrescue 1.30, Guymager, Clonezilla
* **Recover files:** TestDisk, PhotoRec, and DMDE, R-Studio, R-Linux and UFS Explorer in their free/trial editions (no license included)
* **Open and repair:** RAID, LVM, LUKS, BitLocker, ZFS, APFS, NTFS, ext4, Btrfs, XFS
* **Test the hardware:** assistant with 24 tests and a report

**Two ISOs in the `2.6.0` folder, with the same programs:** `EN` is in English, `PT-BR` is in Brazilian Portuguese (*em português do Brasil*).

**New in 2.6.0:** update an HDDLive that is already installed on a disk, keeping users, files and settings; boot menu entries that disable ATA1 to ATA4 or several ports at once.

**New in 2.5.0:** hardware test bench, every shortcut reviewed, OpenSuperClone 2.6.0 final, version numbers, updated programs.

**Use:** write the ISO to a USB stick of 8 GB or more (Rufus in *DD image* mode, balenaEtcher or `dd`; this erases the stick), boot from it, and clone the failing disk before anything else.

`hddlive-2.6.0-EN-amd64.iso` — 5,199,108,096 bytes
SHA-256 `f7d61de07de5cb694120500aea8159c321da03bfb2dd4fa68bfcf9c375ee7982`

`hddlive-2.6.0-PT-BR-amd64.iso` — 5,209,327,616 bytes
SHA-256 `8726bfc57a9043056467ee2a867e0e28010f2c419542cf38cd5881570ce3fbde`

Full README, changelog and program list: https://github.com/hawkinf/hddlive-osc
