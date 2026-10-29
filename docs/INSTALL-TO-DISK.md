# Making HDDLive permanent: install to a disk (graphical wizard), or keep it on the USB stick

HDDLive normally runs as a **live system**: it boots from the USB stick or DVD, runs from RAM, and forgets everything at shutdown. To make it permanent there is a **graphical installer** (`hddlive-installer`, Desktop shortcut "Install HDDLive to disk") and a text/CLI engine (`hddlive-install`). The installer can **erase a whole disk** or use **just one partition** and leave Windows (or any other system) untouched.

| | Install to a disk | Persistence on the USB stick |
|---|---|---|
| What you get | A normal installed system, boots by itself, can share the disk with Windows | The live USB keeps your changes (settings, licenses, files) |
| Effort | the wizard (6 pages) | create one partition + pick a boot entry |
| Windows next to it | yes (boot menu lists both) | n/a |

## 1. The graphical wizard
1. **Welcome** — language (PT/EN), keyboard layout, time zone.
2. **Install type** — *Use existing partitions (coexist with Windows/other systems)* or *Erase the entire disk (automatic)*. A button opens **GParted** to shrink Windows and create partitions first.
3. **Disk** (erase) or **Partitions**: a table of every partition (Windows shows as "Windows / data (NTFS)", the live stick as "HDDLIVE USB STICK"). You pick:
   * the **HDDLive partition** — it is **formatted** as ext4 (only partitions ≥ 8 GB that are not mounted and do not hold NTFS/BitLocker/FAT are offered);
   * the **EFI partition** (UEFI only) — Windows' one is **reused without formatting**;
   * an optional **swap** partition, and a checkbox to **list Windows/other systems in the boot menu** (on by default).
   *Next* runs `hddlive-install --plan`; if something is wrong the reason is shown and **nothing** was changed.
4. **User** — user name, computer name, password.
5. **Summary** — what will be formatted and what stays intact; **INSTALL** is enabled only after you tick "I understand the target's data will be lost".
6. **Install** — progress bar and log, then **Reboot now**.

## 2. Coexisting with Windows
* **UEFI:** Windows' EFI partition is mounted **without formatting**; only `EFI/HDDLive` is added and `EFI/Microsoft` is untouched. `os-prober` is on, so the GRUB menu lists **HDDLive** and **Windows Boot Manager**. The removable-media fallback (`EFI/BOOT/BOOTX64.EFI`) is created only if nobody owns it yet.
* **Legacy/BIOS:** **MBR** disks work as they are (GRUB in the disk's MBR, Windows listed in the menu). On a **GPT** disk a 1 MiB `bios_grub` partition is required (create it unformatted with GParted); the installer tells you if it is missing.
* **Making room:** *Open GParted* → right-click the Windows NTFS partition → *Resize/Move* (shrink) → create a new partition (ext4 or unformatted, **8 GB or more**) → *Apply* → *Refresh list* in the wizard. **Back up first**, and turn **BitLocker** and Windows hibernation / fast start-up off, otherwise the NTFS may be flagged dirty and GParted refuses.
* The installer **refuses** the live stick, mounted partitions, partitions under 8 GB and partitions holding NTFS/BitLocker/exFAT/FAT (probably Windows). Only `--allow-overwrite-fs` (CLI) lifts that, on purpose.
* Only the chosen root partition (and the swap, if chosen) is wiped/formatted. No other partition is touched.

## 3. Text mode and scripting — `hddlive-install`
```bash
sudo hddlive-install                         # text wizard (menu: use partitions / erase a disk / open GParted)
sudo hddlive-install --root /dev/sda5 --user tech --plan         # print the plan and safety checks, change nothing
sudo hddlive-install --root /dev/sda5 --efi /dev/sda1 --user tech --hostname hddlive \
     --locale en_US.UTF-8 --kbd us --tz UTC
sudo hddlive-install /dev/sdb --user tech                        # erase the whole disk (GPT: bios_grub + 512 MiB EFI + ext4)
```
More options: `--swap PART`, `--grub-disk DISK`, `--os-prober on|off`, `--password-stdin`, `--yes`, `--squashfs PATH` (use it if you booted with "load into RAM"), `--target-dir`, `--progress`. See `--help`.
In *erase* mode `os-prober` is **off** by default (rescue bench machine); in *partition* mode it is **on**.

## 4. After installing
* Reboot, remove the USB stick and pick **HDDLive** (or Windows) in the boot menu (8 s timeout).
* The bench protections stay on (no auto-mount, RAID/ZFS not assembled automatically). Normal auto-mount: `sudo rm /etc/udev/rules.d/99-disable-udisk-automount.rules`.
* The OpenSuperClone driver is built for the image kernel; if `apt` installs a newer kernel, DKMS rebuilds it.

## 5. Alternative: persistence on the USB stick
1. Write the ISO to the stick (dd / Rufus DD mode); free space remains after the image.
2. Create a partition labeled `casper-rw` in the free space (check `sdX` with `lsblk`):
   `sudo parted /dev/sdX mkpart persist ext4 <end-of-last-partition> 100%` and `sudo mkfs.ext4 -L casper-rw /dev/sdX3`.
3. Boot the entry **"HDDLive - persistent (needs a partition labeled casper-rw)"**. Nothing is saved without that partition. Do not use persistence for a failing customer disk's session.

## 6. How it was tested
QEMU/KVM (OVMF and SeaBIOS) with a "Windows-like" disk: an EFI partition with a fake `bootmgfw.efi` + an NTFS partition with a marker file, a free Linux partition and a data partition. Verified: the NTFS partition is **untouched** (hash of its start and the marker), Windows' EFI files are preserved, `grub.cfg` lists Windows, `fstab`/locale/keyboard/time zone/user are right, and the installed disk boots. Refusals checked: NTFS as target, smaller than 8 GB, no EFI partition, GPT without `bios_grub` in Legacy mode.
