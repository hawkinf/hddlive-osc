#!/bin/bash
# Runs INSIDE the chroot: extras of the "full kit" (merged tool lists + what already existed):
#  DMDE (Free Edition: EN build has NO license, by the owner's request), Double Commander, R-Linux, TestDisk/PhotoRec 7.2,
#  smartmontools 7.5, Clonezilla/partimage/rclone/..., English guides, own hardware-test tools and self-test.
# Everything the user sees is in English and the Portuguese language packs are removed.
set -uo pipefail
export DEBIAN_FRONTEND=noninteractive
APT=(apt-get -y -o Dpkg::Options::=--force-confold -o Dpkg::Options::=--force-confdef)
X=/root/extras
warn() { echo "!!! WARNING: $*"; }

echo "##### additional apt packages (available in noble) #####"
apt-get update >/dev/null 2>&1
inst_ex() { local a="" m="" c; for p in "$@"; do c=$(apt-cache policy "$p" 2>/dev/null | sed -n 's/^ *Candidate: //p'); if [ -n "$c" ] && [ "$c" != "(none)" ]; then a="$a $p"; else m="$m $p"; fi; done
  [ -n "$m" ] && echo "(no package in noble:$m)"
  [ -z "$a" ] && return 0
  "${APT[@]}" install $a || { warn "batch apt install failed; trying one by one"; for p in $a; do "${APT[@]}" install "$p" || warn "did not install: $p"; done; }; }
inst_ex clonezilla partimage rclone ecryptfs-utils xfsdump udftools gpart nbd-client
# (24.04) rescue/forensics/network tools that were not in the original list (whatever does not exist in noble is just listed)
inst_ex gdisk zfsutils-linux bcache-tools chntpw libimage-exiftool-perl pigz fdupes rdfind squashfs-tools cabextract 7zip mtools dosfstools   libbde-utils libvshadow-utils libvhdi-utils libvmdk-utils libqcow-utils libfsapfs-utils libfsntfs-utils libvslvm-utils libluksde-utils   recoverdm dd-rescue scrounge-ntfs smem sysstat iperf3 tcpdump lftp ranger ncurses-hexedit testdisk-doc exfat-fuse yara   e2fsprogs-l10n sleuthkit-doc tre-agrep ntfs-3g-dev
# ZFS: never import/mount pools on their own (rescue work must not write to disks unless the user asks)
systemctl mask zfs-import-cache.service zfs-import-scan.service zfs-mount.service zfs-share.service zfs-zed.service zfs-volume-wait.service zfs-import.target zfs.target sysstat.service 2>&1 | tail -2 || true

echo "##### remove LibreOffice #####"
LO=$(dpkg-query -W -f='${Package}\n' 'libreoffice*' 2>/dev/null | sort -u | tr '\n' ' ')
if [ -n "$LO" ]; then
  # the xubuntu-desktop meta dependencies become MANUAL (otherwise purging LibreOffice would drag the meta along and a later autoremove would take Xfce)
  for M in xubuntu-desktop xubuntu-desktop-minimal xubuntu-core; do
    dpkg -s "$M" >/dev/null 2>&1 && apt-mark manual $(apt-cache depends "$M" 2>/dev/null | awk '/Depends:/ {print $2}' | grep -v -E 'libreoffice|^<') >/dev/null 2>&1
  done
  SIM=$(apt-get -s purge $LO 2>/dev/null | awk '/^(Remv|Purg)/ {print $2}')
  BAD=$(echo "$SIM" | grep -v -E '^(libreoffice|xubuntu-desktop|xubuntu-desktop-minimal|python3-uno|uno-libs|ure|libuno|fonts-opensymbol)' || true)
  if [ -n "$BAD" ]; then echo "WARNING: purging LibreOffice would remove other packages (kept): $BAD"
  else "${APT[@]}" purge $LO >/dev/null 2>&1 && echo "LibreOffice removed ($(echo $SIM | wc -w) packages)"; fi
fi
dpkg -l 'libreoffice*' 2>/dev/null | grep -c '^ii' | sed 's/^/remaining libreoffice packages: /'

# packages to test computers and peripherals (what does not exist in the release is only listed)
inst_ex edid-decode read-edid arandr glmark2-x11 glmark2 vulkan-tools clinfo nvtop radeontop intel-gpu-tools evtest libinput-tools xinput-calibrator jstest-gtk joystick xkbset cheese guvcview v4l-utils sox espeak-ng mpv acpi acpitool powertop brightnessctl xbacklight s-tui sysbench cpuid stressapptest i2c-tools hwinfo iw wavemon speedtest-cli minicom picocom cutecom gtkterm setserial bolt pcsc-tools wodim cdparanoia python3-tk x11-utils

echo "##### remove Portuguese language packs (English-only image) #####"
PTP=$(dpkg-query -W -f='${Package}\n' 'language-pack-pt*' 'language-pack-gnome-pt*' 'firefox-l10n-pt*' 'libreoffice-l10n-pt*' 'hunspell-pt*' 'hyphen-pt*' 'mythes-pt*' 'wbrazilian' 'wportuguese' 'manpages-pt*' 'ibrazilian' 'iportuguese' 2>/dev/null | sort -u | tr '\n' ' ')
if [ -n "$PTP" ]; then "${APT[@]}" purge $PTP >/dev/null 2>&1 && echo "removed: $PTP"; fi
rm -rf /usr/share/locale/pt /usr/share/locale/pt_BR /usr/share/locale-langpack/pt /usr/share/locale-langpack/pt_BR 2>/dev/null
printf 'LANG=C.UTF-8\n' > /etc/default/locale
echo "##### DMDE: 4.4.4 (stable) + 4.5.0 beta (GTK3: 24.04 has GLIBC 2.39) #####"
for pair in "dmde:dmde-4-4-4-842-lin64-gui.zip" "dmde-beta:dmde-4-5-0-849-beta-lin64-gtk3.zip"; do
  d=/opt/${pair%%:*}; z=$X/${pair##*:}
  [ -s "$z" ] || { warn "missing $z"; continue; }
  # CAUTION: /usr/local/bin/dmde may be a SYMLINK to the binary itself (older versions of this script): remove it BEFORE writing the wrapper,
  # otherwise the `>` overwrites /opt/dmde/dmde with the wrapper (which calls itself in an endless loop and never opens a window).
  rm -f "/usr/local/bin/${pair%%:*}"
  rm -rf "$d"; mkdir -p "$d"; unzip -q "$z" -d "$d"; chmod 755 "$d/dmde"
  file "$d/dmde" | grep -q ELF || warn "$d/dmde is not an ELF binary!"
  ldd "$d/dmde" | grep 'not found' && warn "$d has missing libs" || echo "$d: libs ok"
  # DMDE only starts with the working directory = its own folder (from any other cwd it exits silently)
  printf '#!/bin/sh\ncd %s || exit 1\nexec ./dmde "$@"\n' "$d" > "/usr/local/bin/${pair%%:*}"
  chmod 755 "/usr/local/bin/${pair%%:*}"
done
# NO license. The official zips come with an empty lickey=; check it and abort if any license shows up.
rm -f "$X/license.key"
for d in /opt/dmde /opt/dmde-beta; do
  [ -e "$d/license.key" ] && { echo "!!! ERROR: $d/license.key exists"; exit 1; }
  grep -q '^lickey=.' "$d/dmde.ini" 2>/dev/null && { echo "!!! ERROR: $d/dmde.ini contains a license"; exit 1; }
  echo "$d: no license (Free Edition)"
done

echo "##### HDDSuperClone 2.3.3.pro (legacy) + HDDSCViewer 1.0 + 47 hddscripts (optional) #####"
# OpenSuperClone already ships the equivalents (opensuperclone, oscviewer and /usr/bin/oscscripts/*.osc), but the ORIGINAL modules are
# kept as a fallback, with the same paths as the original installer (/usr/local/bin/hddsuperclone, hddscviewer, hddscripts/).
# They come from the original HDDLive ISO (see 02-download.sh) and are proprietary/freeware (EULA in /usr/local/share/doc/hddsuperclone/EULA.txt).
if [ -s /root/extras-new/legacy-hddsuperclone-2.3.3.tar.gz ]; then
  tar xzf /root/extras-new/legacy-hddsuperclone-2.3.3.tar.gz -C / && chmod 755 /usr/local/bin/hddsuperclone /usr/local/bin/hddscviewer
  ldd /usr/local/bin/hddsuperclone | grep 'not found' && warn "legacy hddsuperclone has missing libs" || echo "legacy hddsuperclone: libs ok"
  /usr/local/bin/hddsuperclone --version 2>&1 | head -1; ls /usr/local/bin/hddscripts | wc -l
else echo "(legacy HDDSuperClone not provided: skipped)"; fi

echo "##### Double Commander 1.2.13 (gtk2) #####"
rm -rf /opt/doublecmd; tar xJf "$X/doublecmd-1.2.13.gtk2.x86_64.tar.xz" -C /opt; chmod 755 /opt/doublecmd/doublecmd
ln -sf /opt/doublecmd/doublecmd /usr/local/bin/doublecmd; echo 1.2.13 > /opt/doublecmd/.hddlive-version
cat > /usr/share/applications/doublecmd.desktop <<'EOF'
[Desktop Entry]
Version=1.0
Type=Application
Name=Double Commander
GenericName=File Manager
Comment=Two-panel file manager
Exec=/opt/doublecmd/doublecmd %F
Icon=/opt/doublecmd/doublecmd.png
Terminal=false
Categories=Utility;FileTools;FileManager;
EOF
ldd /opt/doublecmd/doublecmd | grep 'not found' && warn "doublecmd has missing libs" || echo "doublecmd: libs ok"

echo "##### R-Linux 6 #####"
if [ -s "$X/RLinux6_x64.deb" ]; then "${APT[@]}" install "$X/RLinux6_x64.deb" || warn "R-Linux did not install"; ls /usr/local/R-Linux/bin 2>/dev/null | tr '\n' ' '; echo
else warn "RLinux6_x64.deb missing"; fi

echo "##### TestDisk/PhotoRec 7.2 (official static binaries) #####"
if [ -s "$X/testdisk-7.2.linux26-x86_64.tar.bz2" ]; then
  rm -rf /opt/testdisk-7.2; mkdir -p /opt; tar xjf "$X/testdisk-7.2.linux26-x86_64.tar.bz2" -C /opt
  for t in testdisk photorec fidentify; do ln -sf "/opt/testdisk-7.2/${t}_static" "/usr/local/bin/$t"; done
  /usr/local/bin/testdisk --version 2>&1 | head -2
else warn "testdisk 7.2 missing"; fi

echo "##### smartmontools 7.5 (built into /usr/local) #####"
if [ -s "$X/smartmontools-7.5.tar.gz" ]; then
  B=/usr/src/smart-build; rm -rf $B; mkdir -p $B; tar xzf "$X/smartmontools-7.5.tar.gz" -C $B; cd $B/smartmontools-7.5
  if ./configure --prefix=/usr/local --sysconfdir=/etc --with-systemdsystemunitdir=no --with-initscriptdir=no >/tmp/smart-conf.log 2>&1 \
     && make -j"$(nproc)" >/tmp/smart-make.log 2>&1 && make install >/tmp/smart-inst.log 2>&1; then
    /usr/local/sbin/smartctl --version | head -1
  else warn "smartmontools 7.5 did not build (apt's 7.1 stays)"; tail -5 /tmp/smart-make.log; fi
  cd /; rm -rf $B
else warn "smartmontools-7.5 missing"; fi
# monitoring services stay disabled (they must not touch disks on their own)
systemctl mask smartmontools.service smartd.service 2>/dev/null || true

echo "##### guides and self-test #####"
G=/usr/share/hddlive/cheatsheets; rm -rf $G; mkdir -p $G
cat > $G/1-clone-first.txt <<'EOF'
CLONE FIRST (bench rule: preserve before touching anything)
=============================================================
Never mount or repair the ORIGINAL failing disk. Clone it to another disk/file and work on the COPY.

OpenSuperClone (shortcut "OpenSuperClone"): source = bad disk, destination = image file or a good disk (same size or larger).
  Virtual driver (modprobe oscdriver) and direct AHCI/IDE access: see the program's own manual. Secure Boot must be OFF.
GNU ddrescue 1.30 (terminal) - 3 passes:
  sudo ddrescue -f -n   /dev/sdX  image.img  map.log      # pass 1: fast, skips bad areas
  sudo ddrescue -f -d -r3 /dev/sdX image.img map.log      # pass 2: direct reads + 3 retries
  ddrescueview map.log                                    # watch progress
The map (mapfile) lets you stop and resume. ALWAYS keep the map together with the image.
Guymager: forensic image (.E01/.dd) with hashes. dc3dd/dcfldd: dd with hashing/log.
rclone: copy images/files to cloud/SFTP/SMB (rclone config; rclone copy image.img remote:folder).
Partclone/FSArchiver/Clonezilla: for HEALTHY disks (backup/migration). On a disk with read errors start with ddrescue/OpenSuperClone.
Disable a SATA port at boot (keeps Linux from touching the bad drive): boot menu entries "disable ATA1" to "disable ATA4", or "disable SEVERAL ATA ports".
EOF
cat > $G/2-raid-lvm-crypto.txt <<'EOF'
RAID / LVM / ENCRYPTION (read-only access)
===========================================
This image does NOT assemble RAID/volumes by itself. Do it by hand, always read-only:
mdadm:     sudo mdadm --examine /dev/sdX1
           sudo mdadm --assemble --scan --readonly        # assemble the array read-only
LVM:       sudo vgscan ; sudo vgchange -ay ; sudo lvs      # then: sudo mount -o ro /dev/VG/LV /mnt
LUKS:      sudo cryptsetup open --readonly /dev/sdX1 name  # asks for the passphrase; needs the correct key/passphrase
BitLocker: sudo mkdir -p /mnt/bl /mnt/x ; sudo dislocker -V /dev/sdX1 -u -- /mnt/bl ; sudo mount -o ro,loop /mnt/bl/dislocker-file /mnt/x
exFAT/NILFS2: mkfs.exfat / fsck.exfat / tune.exfat (exfatprogs 1.4.5);  mkfs.nilfs2 / nilfs-tune (nilfs-utils 2.3.1)
NTFS (new tools): ntfsclone, ntfsundelete, ntfsfix, ntfsinfo... v2026.12.17 in /usr/local/bin (mount.ntfs-3g is still Ubuntu's)
Multipath: installed but OFF (multipathd masked) so it does not claim disks.
Btrfs:     sudo mount -o ro,rescue=all /dev/sdX1 /mnt      # or  btrfs restore /dev/sdX1 /dest  (btrfs-progs 7)
XFS/ext4:  sudo mount -o ro,norecovery /dev/sdX1 /mnt      # norecovery does not replay the journal (no writes)
ZFS:       sudo zpool import -o readonly=on -R /mnt/z POOL  (automatic import is OFF in this image)
Images:    sudo qemu-nbd --read-only -c /dev/nbd0 disk.vmdk ; sudo mount -o ro /dev/nbd0p1 /mnt   (modprobe nbd first)
EOF
cat > $G/3-analyze-images.txt <<'EOF'
ANALYZE IMAGES / FORENSICS
===========================
Sleuth Kit:   mmls image.img ; fls -r -o <start_sector> image.img ; icat -o <sector> image.img <inode> > file
E01/EWF:      ewfinfo img.E01 ; ewfverify img.E01 ; ewfmount img.E01 /mnt/ewf   (creates /mnt/ewf/ewf1)
Mount image:  sudo losetup -r -P -f --show image.img   (then: sudo mount -o ro /dev/loopXp1 /mnt)
Carving:      photorec /d out image.img  |  foremost -i image.img -o out  |  scalpel -o out image.img
bulk_extractor: bulk_extractor -o out image.img   (e-mails, URLs, cards, etc.; v2.2.0)
binwalk:      binwalk -e file_or_image   (signatures/firmware)
libguestfs:   guestfish --ro -a disk.vmdk -i  |  virt-ls / virt-cat / virt-df -a disk.qcow2   (VM images, read-only)
Sleuth Kit 4.15 and the new libewf live in /usr/local (they win over apt's in PATH).
Autopsy 4.23.1: only in the "full" build (not in this ISO). Needs lots of RAM; save cases outside the live session.
Hex:          wxHexEditor (GUI)  |  hexedit / dhex / bvi (terminal)  |  ghex
Deleted files on ext: extundelete / ext4magic (old tools: not a universal solution)
Photos: recoverjpeg ;  videos/files by type: magicrescue
EOF
cat > $G/4-repair-safely.txt <<'EOF'
REPAIR SAFELY
==============
1. Clone the disk (ddrescue/OpenSuperClone) and work on the COPY.
2. First only diagnose (no writes):
     sudo fsck -n /dev/sdX1          (ext*)         sudo ntfsfix -n /dev/sdX1      (NTFS, dry run)
     sudo xfs_repair -n /dev/sdX1    (XFS)          sudo btrfs check --readonly /dev/sdX1
     sudo testdisk /list /dev/sdX    (list partitions)
3. Only after confirming on the copy: fsck -y / ntfsfix / testdisk (rewrite table) / GParted.
4. GParted only on a disk you accept to lose: partition operations WRITE.
5. oscscripts/hddscripts (erase, ATA security, ROM patch) are DESTRUCTIVE.
EOF
cat > $G/5-scripts.txt <<'EOF'
OPENSUPERCLONE SCRIPTS (.osc) AND OLD HDDSUPERCLONE SCRIPTS (hddscripts)
=========================================================================
WHERE THEY ARE
  /usr/bin/oscscripts/            OpenSuperClone .osc scripts (65 files)
  /usr/bin/oscscripts/myscripts/  your own scripts (create them here)
  /usr/local/bin/hddscripts/      47 shell scripts of the original HDDSuperClone 2.3.3 (only if this image includes it)
  Shortcuts: folder 7-Scripts-and-Legacy on the Desktop.

HOW TO USE
  - Open OpenSuperClone (or OpenSuperTool: sudo opensuperclone --tool), pick the disk and use the scripts menu
    (hddmenu / hddsubmenu_*). The scripts run ATA/SCSI commands on the selected disk.
  - The legacy HDDSuperClone (sudo hddsuperclone) uses the scripts in /usr/local/bin/hddscripts.
  - Do not use both programs on the same disk at the same time.

GROUPS (file names)
  ata_identify_device, ata_scan_device, ata_smart_data, ata_status ....... information (safe)
  ata28_/ata48_read_sectors_pio|dma, ata28_readlong, ata_sct_readlong ..... sector reads
  ata28_/ata48_write_*, ata*_erase_*, ata28_makebad, ata48_write_uncorrectable  WRITE to the disk (DESTRUCTIVE)
  ata_security_set_password|remove_password|unlock ........................ ATA password (can LOCK the disk)
  ata_enable|disable_look_ahead, ata_idle_immediate_unload, ata_rebuild_assist_*, reset, reset_hard
  seagate_f3_*  (OpenSuperClone only) ........ glist, SMART, spin up/down, tune for imaging, regen translator (change firmware/state)
  wd_royl_*, wd_dump_mod42 ................. Western Digital ROM/modules (patch/write = DESTRUCTIVE)
  hddmenu, hddsubmenu_* ..................... menus

RULES
  1. Run scripts that WRITE only on a cloned/disposable disk.
  2. Check the disk first with: lsblk -o NAME,SIZE,MODEL,SERIAL
  3. Firmware scripts (seagate_f3_*, wd_royl_*) only with the right model and a ROM backup.
EOF
cat > $G/6-cli-tools.txt <<'EOF'
COMMAND-LINE TOOLS (all already installed) - quick examples
============================================================
(use sudo; replace /dev/sdX with the right disk: lsblk -o NAME,SIZE,MODEL,SERIAL)
CLONE/IMAGE
  ddrescue -f -n /dev/sdX img.img map.log ; ddrescue -f -d -r3 /dev/sdX img.img map.log ; ddrescuelog -t map.log
  ddru_findbad (affected files) | safecopy | dc3dd | dcfldd | recoverdm | partclone.extfs|ntfs|fat|btrfs -c -s /dev/sdX1 -o img
  fsarchiver savefs img.fsa /dev/sdX1 | ewfacquire /dev/sdX | ewfverify img.E01 | ewfmount img.E01 /mnt | xmount | qemu-nbd
RECOVER
  testdisk /dev/sdX | photorec img.img | foremost -i img -o out | scalpel img | bulk_extractor -o out img | recoverjpeg
  ntfsundelete /dev/sdX1 | ntfsclone | extundelete | ext4magic | scrounge-ntfs | fatcat | exiftool | binwalk | yara
DIAGNOSTICS
  smartctl -a /dev/sdX ; smartctl -t short /dev/sdX ; smartctl --scan | hdparm -I /dev/sdX | nvme smart-log /dev/nvme0
  sg_inq|sg_logs|sg_readcap /dev/sdX | sdparm /dev/sdX | lsscsi | lsblk | lshw -short | inxi -F | dmidecode | sensors
  fio | stress-ng | memtester 1024 1 | f3probe /dev/sdX (fake flash drive?) | badblocks -sv /dev/sdX (read-only)
FILE SYSTEMS (on a COPY only!)
  fsck -n | e2fsck -n | ntfsfix -n | xfs_repair -n | btrfs check --readonly | btrfs restore /dev/sdX1 /dest | debugfs
RAID / LVM / ENCRYPTION
  mdadm --examine /dev/sdX1 ; mdadm --assemble --scan --readonly | vgscan ; vgchange -ay | cryptsetup luksOpen /dev/sdX1 name
  dislocker -V /dev/sdX1 -u -- /mnt/bl (BitLocker) | zpool import -o readonly=on -R /mnt/z pool | kpartx -av img
FORENSICS (Sleuth Kit)
  mmls img | fsstat -o OFFSET img | fls -r -o OFFSET img | icat -o OFFSET img INODE > file | tsk_recover -o OFFSET img out | mactime
NETWORK / UPLOAD
  rclone config ; rclone copy /source remote:folder | sshfs user@host:/dir /mnt | rsync -avP | mount.cifs | nfs
WIPE (DESTRUCTIVE)
  nwipe | wipe | shred | hdparm --security-erase (careful!)
See also: guides 1 to 11 in /usr/share/hddlive/cheatsheets/ .
EOF
cat > $G/7-recover-files.txt <<'EOF'
RECOVER FILES - which tool to use
==================================
0. ALWAYS work on an image/clone (guide 1). Recovery destination = ANOTHER disk.
1. Partition vanished / disk "unformatted"           -> TestDisk (or DMDE: Partitions > full scan)
2. Deleted files, file system OK                      -> DMDE, R-Studio, UFS Explorer, R-Linux (ext), ntfsundelete, extundelete
3. Formatted / file system destroyed                  -> DMDE (full scan), R-Studio, UFS Explorer; then PhotoRec/QPhotoRec
4. Only photos/videos from a memory card              -> PhotoRec/QPhotoRec, recoverjpeg/recovermov, Foremost/Scalpel
5. RAID / NAS                                         -> folder 4 (assemble read-only), then DMDE/R-Studio/UFS (they rebuild RAID)
6. Which files were hit by the bad sectors            -> ddru_findbad (ddrescue mapfile)
7. Copy the result                                    -> Double Commander
Tip: DMDE and R-Studio show names and folders; PhotoRec does not (files like f1234.jpg) but finds more on a destroyed FS.
EOF
chmod 644 $G/*.txt

install -m 755 /root/assets/hddlive-install /usr/local/bin/hddlive-install
install -m 755 /root/assets/hddlive-installer /usr/local/bin/hddlive-installer
install -m 755 /root/assets/hddlive-update /usr/local/bin/hddlive-update; bash -n /usr/local/bin/hddlive-update
python3 -c "import ast; ast.parse(open('/usr/local/bin/hddlive-installer').read())" && bash -n /usr/local/bin/hddlive-install && echo 'instalador (texto + grafico) OK'
# ---- own hardware test tools (folder 10-Hardware-Tests): keyboard, mouse, USB and power supply stress ----
for t in hddlive-kbtest hddlive-mousetest hddlive-usbtest hddlive-psu-stress hddlive-tests hddlive-get hddlive-vmboot; do install -m 755 /root/assets/$t /usr/local/bin/$t; done
bash -n /usr/local/bin/hddlive-get && bash -n /usr/local/bin/hddlive-vmboot || echo '!!! WARNING: hddlive-get/vmboot with a syntax error'
for t in hddlive-kbtest hddlive-mousetest hddlive-psu-stress hddlive-tests; do python3 -c "import ast; ast.parse(open('/usr/local/bin/$t').read())" || echo "!!! WARNING: $t with a syntax error"; done
bash -n /usr/local/bin/hddlive-usbtest && echo 'hardware test tools (kb/mouse/usb/psu) OK'
# ---- xrdp (RDP remote desktop): installed but OFF (like SSH: the live user has no password). Turn it on with: hddlive-rdp
apt-get update >/dev/null 2>&1
DEBIAN_FRONTEND=noninteractive apt-get -y install --no-install-recommends xrdp xorgxrdp >/dev/null 2>&1 || echo '!!! WARNING: xrdp did not install'
systemctl disable xrdp xrdp-sesman >/dev/null 2>&1 || true
printf 'xfce4-session\n' > /etc/skel/.xsession; chmod 644 /etc/skel/.xsession
cat > /usr/local/bin/hddlive-rdp <<'HDDLIVE_RDP_EOF'
#!/bin/bash
# hddlive-rdp: turns the remote-desktop service (xrdp, RDP) of this machine on/off. Usage:  hddlive-rdp [on|off|status]
# Creates the user "rdp" (so it does not clash with the local session), asks for its password, starts the service and prints the addresses.
[ "$(id -u)" -eq 0 ] || exec sudo bash "$0" "$@"
case "${1:-on}" in
  off|stop) systemctl stop xrdp xrdp-sesman; echo "RDP is off."; exit 0 ;;
  status) systemctl is-active xrdp; exit 0 ;;
esac
U=${RDP_USER:-rdp}
if ! id "$U" >/dev/null 2>&1; then
  useradd -m -s /bin/bash -G sudo,adm,plugdev,dialout,cdrom,disk "$U" && echo "User '$U' created."
fi
echo "Set the password of user '$U' (used to log in over RDP):"
passwd "$U" || { echo "Password not set; aborting."; exit 1; }
systemctl start xrdp-sesman xrdp || { echo "Could not start xrdp."; exit 1; }
echo; echo "RDP IS ON (port 3389). Connect (mstsc / Remmina / xfreerdp) to one of these addresses, user '$U':"
ip -4 -br addr show scope global | awk '{print "  " $3}' | sed 's#/.*##'
echo; echo "To turn it off: hddlive-rdp off"
HDDLIVE_RDP_EOF
chmod 755 /usr/local/bin/hddlive-rdp; bash -n /usr/local/bin/hddlive-rdp && command -v xrdp && echo 'xrdp installed (off)'
cat > $G/8-install-to-disk.txt <<'EOF'
MAKE HDDLIVE PERMANENT: INSTALL TO A DISK, OR KEEP IT ON THE USB STICK
=======================================================================
1) GRAPHICAL INSTALLER (recommended): the "Install HDDLive to disk" shortcut on the Desktop, or:  sudo hddlive-installer
   Steps: language/keyboard/time zone -> install type -> disk or partitions -> user and password -> summary -> install.
   * "Use existing partitions" (coexists with Windows): ONLY the partition you choose is FORMATTED; the others are NOT touched.
       - UEFI: Windows' EFI partition is reused (not formatted) and the boot menu lists both Windows and HDDLive.
       - Legacy/BIOS: on a GPT disk a 1 MiB bios_grub partition is required (create it with GParted, unformatted); MBR disks work as they are.
       - No free space? "Open GParted" button: shrink the Windows NTFS partition, create a new partition (ext4 or unformatted, 8 GB or more)
         and click "Refresh list". BACK UP before resizing Windows and turn BitLocker off first.
   * "Erase the entire disk": automatic layout (GPT: bios_grub + 512 MiB EFI + ext4). ERASES everything on the chosen disk.
   * The installer REFUSES: the HDDLive USB stick, mounted partitions, partitions under 8 GB and partitions holding NTFS/BitLocker/FAT (probably Windows).
2) TEXT MODE / SCRIPT:   sudo hddlive-install     (text wizard with a menu)
     sudo hddlive-install --root /dev/sda5 --user tech --plan      only prints the plan and the safety checks, changes nothing
     sudo hddlive-install --root /dev/sda5 --efi /dev/sda1 --user tech --hostname hddlive --locale en_US.UTF-8 --kbd us --tz UTC
     sudo hddlive-install /dev/sdb                                 erase the whole disk (automatic mode)
   More options: --swap PART  --grub-disk DISK  --os-prober on|off  --password-stdin  --yes  --squashfs PATH  (see --help).
   If you booted with "load into RAM", mount the USB stick and add:  --squashfs /path/casper/filesystem.squashfs
3) Afterwards: reboot, remove the USB stick and pick HDDLive (or Windows) in the boot menu. The bench protections stay on
   (no auto-mount, RAID/ZFS not assembled automatically). To get normal auto-mount back:  sudo rm /etc/udev/rules.d/99-disable-udisk-automount.rules
   The OpenSuperClone driver is built for the image kernel; if apt installs a newer kernel DKMS rebuilds it.
4) ALTERNATIVE: KEEP IT ON THE USB STICK WITH PERSISTENCE (settings, licenses, files survive reboots)
   a. Write the ISO to the stick (dd / Rufus DD mode). Free space remains after the image.
   b. Create a partition in the free space labeled casper-rw (replace sdX; check with lsblk first):
        sudo parted /dev/sdX mkpart persist ext4 <end-of-last-partition> 100%
        sudo mkfs.ext4 -L casper-rw /dev/sdX3
   c. Boot the entry "HDDLive - persistent (needs a partition labeled casper-rw)". Nothing is saved without that partition.
5) UPDATE AN HDDLIVE THAT IS ALREADY ON A DISK (keeps users, files, networks and licenses)
   Start the PC from the USB stick of the NEW version and open the "Update the installed HDDLive" shortcut, or:  sudo hddlive-update
   Look first:  sudo hddlive-update --plan      only shows what would be done
   It needs about 13 GB free on the HDDLive partition. The old system is kept in /.hddlive-old-DATE:
     sudo hddlive-update --restore    (from the USB stick) goes back to the previous version
     sudo hddlive-update --clean      deletes the old copy and frees the space (after you checked that everything is fine)
   Programs you installed yourself must be installed again: the list is in /root/hddlive-update-packages.txt
EOF

cat > /usr/local/bin/hddlive-screentest <<'HDDLIVE_SCREEN_EOF'
#!/usr/bin/env python3
# hddlive-screentest - full-screen display test (works without internet): solid colors, gradients, grid and checkerboard.
# Keys: SPACE / right arrow = next   left arrow = previous   Esc or q = quit
import tkinter as tk

COLORS = [("Black", "#000000"), ("White", "#ffffff"), ("Red", "#ff0000"), ("Green", "#00ff00"), ("Blue", "#0000ff"),
          ("Cyan", "#00ffff"), ("Magenta", "#ff00ff"), ("Yellow", "#ffff00"), ("Gray 50%", "#808080")]
MODES = [("color", c) for c in COLORS] + [("gradient", None), ("grid", None), ("checker", None)]

root = tk.Tk()
root.attributes("-fullscreen", True)
root.configure(cursor="none", background="black")
cv = tk.Canvas(root, highlightthickness=0, bd=0)
cv.pack(fill="both", expand=True)
state = {"i": 0}

def draw(*_):
    cv.delete("all")
    w, h = root.winfo_width(), root.winfo_height()
    kind, data = MODES[state["i"]]
    if kind == "color":
        name, col = data
        cv.configure(background=col)
        label = name
    elif kind == "gradient":
        cv.configure(background="black")
        bands = [("#%02x%02x%02x", lambda v: (v, v, v)), ("#%02x%02x%02x", lambda v: (v, 0, 0)),
                 ("#%02x%02x%02x", lambda v: (0, v, 0)), ("#%02x%02x%02x", lambda v: (0, 0, v))]
        bh = h // len(bands)
        for b, (fmt, f) in enumerate(bands):
            for x in range(256):
                x0, x1 = x * w // 256, (x + 1) * w // 256 + 1
                cv.create_rectangle(x0, b * bh, x1, (b + 1) * bh, fill=fmt % f(x), outline="")
        label = "Gradient (look for visible bands)"
    elif kind == "grid":
        cv.configure(background="black")
        for x in range(0, w, 50): cv.create_line(x, 0, x, h, fill="white")
        for y in range(0, h, 50): cv.create_line(0, y, w, y, fill="white")
        cv.create_rectangle(0, 0, w - 1, h - 1, outline="red", width=2)
        label = "Grid (geometry / edges)"
    else:
        cv.configure(background="black")
        s = 8
        for y in range(0, h, s):
            for x in range(0, w, s):
                if ((x // s) + (y // s)) % 2 == 0: cv.create_rectangle(x, y, x + s, y + s, fill="white", outline="")
        label = "Checkerboard"
    t = cv.create_text(20, 20, anchor="nw", text="%d/%d  %s   [space=next  esc=quit]" % (state["i"] + 1, len(MODES), label),
                       fill="#808080", font=("sans", 14), tags="hint")
    root.after(2500, lambda: cv.delete("hint"))

def nxt(_=None): state["i"] = (state["i"] + 1) % len(MODES); draw()
def prv(_=None): state["i"] = (state["i"] - 1) % len(MODES); draw()
for k in ("<space>", "<Right>", "<Return>", "<Button-1>"): root.bind(k, nxt)
for k in ("<Left>", "<BackSpace>", "<Button-3>"): root.bind(k, prv)
for k in ("<Escape>", "q", "Q"): root.bind(k, lambda e: root.destroy())
root.after(300, draw)
root.mainloop()
HDDLIVE_SCREEN_EOF
chmod 755 /usr/local/bin/hddlive-screentest
cat > /usr/local/bin/hddlive-edid <<'HDDLIVE_EDID_EOF'
#!/bin/bash
# Shows the EDID (identification and supported modes) of each connected monitor.
n=0
for f in /sys/class/drm/*/edid; do
  [ -s "$f" ] || continue
  n=$((n+1)); echo "=================== $(basename "$(dirname "$f")") ==================="
  edid-decode "$f" 2>/dev/null | head -n 70
done
[ "$n" -gt 0 ] || echo "No monitor with a readable EDID (normal in a VM or through an adapter without EDID)."
HDDLIVE_EDID_EOF
cat > /usr/local/bin/hddlive-mic-test <<'HDDLIVE_MIC_EOF'
#!/bin/bash
# Records 5 seconds from the microphone and plays it back (tests microphone and speakers).
echo "Speak now: recording 5 seconds..."; arecord -q -d 5 -f cd /tmp/mic-test.wav && echo "Playing back..." && aplay -q /tmp/mic-test.wav
rm -f /tmp/mic-test.wav
HDDLIVE_MIC_EOF
cat > /usr/local/bin/hddlive-periph-info <<'HDDLIVE_PI_EOF'
#!/bin/bash
# Quick peripheral inventory: USB, input, video, audio, camera, battery, wireless, Bluetooth.
sec() { echo; echo "=============== $* ==============="; }
sec "USB (tree)"; lsusb -t 2>/dev/null
sec "Input devices (keyboard/mouse/touch)"; xinput list 2>/dev/null || grep -E "Name|Handlers" /proc/bus/input/devices
sec "Video (card and outputs)"; lspci 2>/dev/null | grep -iE "vga|3d|display"; xrandr --query 2>/dev/null | grep -E " connected| disconnected"
sec "Audio (playback and capture)"; aplay -l 2>/dev/null; arecord -l 2>/dev/null
sec "Camera"; v4l2-ctl --list-devices 2>/dev/null || echo "(no camera detected)"
sec "Battery / power"; acpi -V 2>/dev/null || echo "(no battery/ACPI)"
sec "Wireless and Bluetooth (rfkill)"; rfkill list 2>/dev/null
sec "Disks"; lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN 2>/dev/null
HDDLIVE_PI_EOF
cat > /usr/local/bin/hddlive-board-info <<'HDDLIVE_BOARD_EOF'
#!/bin/bash
# Motherboard, BIOS, slots, PCIe, sensors, RTC and kernel hardware errors (use with sudo for full details).
sec() { echo; echo "=============== $* ==============="; }
S=""; [ "$(id -u)" -ne 0 ] && S="sudo -n"
sec "Machine and motherboard (DMI)"; for t in system baseboard bios chassis; do echo "--- $t"; $S dmidecode -t $t 2>/dev/null | grep -E "Manufacturer|Product|Version|Serial|Release Date|Vendor|Type:" ; done
sec "Processor"; lscpu 2>/dev/null | grep -E "Model name|Socket|Core|Thread|MHz|Virtualization|L2|L3"
sec "Memory (slots)"; $S dmidecode -t memory 2>/dev/null | grep -E "Size:|Speed:|Manufacturer|Part Number|Locator:|Maximum Capacity|Number Of Devices"
sec "PCI / PCIe (negotiated slot speed)"; $S lspci -vv 2>/dev/null | grep -E "^[0-9a-f]{2}:|LnkCap:|LnkSta:" | head -n 80
sec "SATA / NVMe (link speed)"; dmesg 2>/dev/null | grep -iE "SATA link up|link down" | tail -n 15; lsblk -o NAME,SIZE,MODEL,TRAN 2>/dev/null
sec "Sensors (temperature, voltages, fans)"; sensors 2>/dev/null || echo "(no readable sensors: normal in a VM)"
sec "Board clock (RTC / CMOS battery)"; $S hwclock -r 2>&1; date
sec "Hardware errors and warnings in the kernel"; $S dmesg -T -l err,warn 2>/dev/null | tail -n 60
sec "Machine (MCE) and PCIe (AER) errors"; dmesg 2>/dev/null | grep -iE "mce|machine check|aer:|pcieport.*error|ata[0-9]+.*(error|failed)|i/o error" | tail -n 20 || true
HDDLIVE_BOARD_EOF
chmod 755 /usr/local/bin/hddlive-edid /usr/local/bin/hddlive-mic-test /usr/local/bin/hddlive-periph-info /usr/local/bin/hddlive-board-info
cat > $G/9-test-peripherals.txt <<'EOF'
TESTING COMPUTERS AND PERIPHERALS (folder 10-Hardware-Tests)
=============================================================
Subfolders: 1-Screen-and-Monitor, 2-Video-Card, 3-Motherboard-and-BIOS, 4-Processor-CPU, 5-Memory-RAM, 6-Keyboard-Mouse-Touch,
7-Audio-and-Camera, 8-Battery-and-Power, 9-Network-Ports-and-Readers, 10-Power-Supply-and-Stress, 11-CD-DVD-and-Media, 12-USB-and-Ports.
Each shortcut opens the program; the terminal ones show the command and leave the prompt ready.
START WITH THE ASSISTANT:  hddlive-tests  (shortcut 0-Test-Assistant) - you pick the tests from a list; for each one it shows HOW to test,
WHAT TO EXPECT and the SIGNS OF FAILURE, runs the test, asks for the result and writes a report to ~/hardware-test-report-DATE.txt.
  Options:  hddlive-tests --quick (quick routine)   --list (show the tests)   --card keyboard (only the instructions of one test)   --text (no menus)
hddlive-board-info     MOTHERBOARD: manufacturer, model, BIOS, memory slots, PCIe/SATA speed, sensors, CMOS battery (RTC) and kernel hardware errors

SCREEN / MONITOR
  hddlive-screentest      full screen: solid colors, gradient, grid, checkerboard (dead pixels, light bleed, geometry). Space = next, Esc = quit
  arandr                  set up monitors, resolution and position
  hddlive-edid            monitor EDID: manufacturer, model, supported resolutions and rates   (or: edid-decode /sys/class/drm/*/edid)
  glmark2-x11             3D performance of the video card      glxinfo -B  /  vulkaninfo --summary   OpenGL/Vulkan information
  nvtop / radeontop / intel_gpu_top   GPU usage (NVIDIA / AMD / Intel)
  Online test (needs internet): Lagom LCD test, in Firefox (shortcut in the folder)
KEYBOARD / MOUSE / GAMEPAD / TOUCH
  xev                     window that shows every key, button and mouse movement
  sudo evtest             low-level input events (pick the device)
  sudo libinput debug-events   processed events (touchpad, gestures, keys)
  jstest-gtk              gamepad and joystick          xinput_calibrator   calibrate the touch screen
CAMERA AND AUDIO
  cheese  /  guvcview     webcam (guvcview shows resolutions and controls)      v4l2-ctl --list-devices
  speaker-test -c2 -t wav -l1     tests the speakers (left and right)
  hddlive-mic-test        records 5 s from the microphone and plays it back
  pavucontrol             volume, inputs and outputs
BATTERY / POWER / BRIGHTNESS (laptops)
  acpi -V                 charge, state and temperatures        sudo powertop    battery consumption and health
  brightnessctl set 50%   tests the brightness control
CPU / MEMORY / MOTHERBOARD
  s-tui                   CPU stress + live temperature and frequency
  sysbench cpu run  /  sysbench memory run        CPU and memory benchmark
  stressapptest -s 120 -M 1024                    heavier RAM stress (120 s, 1 GB)
  sudo decode-dimms       memory module data (SPD)     cpuid     processor details
  hwinfo --short          detailed inventory        memtester 1024 1     user-mode RAM test
  Full RAM test: "Test memory" entry in the boot menu (BIOS only)
NETWORK / PORTS / READERS
  wavemon (Wi-Fi)  iw dev  rfkill list  speedtest-cli  ethtool eth0  iperf3
  minicom / picocom / cutecom / gtkterm           serial port (e.g. picocom -b 115200 /dev/ttyUSB0)
  pcsc_scan               smart card reader       boltctl    Thunderbolt
  wodim -scanbus / cdparanoia -Q      CD and DVD reader/writer
  lsusb -t                USB tree          hddlive-periph-info    inventory of every peripheral at once
MORE - MOTHERBOARD / BIOS / FIRMWARE
  sudo fwts --show-tests / sudo fwts -b      Firmware Test Suite: tests BIOS, ACPI and UEFI and points out firmware errors
  psensor  /  xsensors    temperatures, voltages (+12V, +5V, +3.3V when the board exposes them) and fans, live, in a window
  sudo systemctl start rasdaemon ; sudo ras-mc-ctl --summary ; sudo ras-mc-ctl --errors      memory/CPU/PCIe errors recorded by the hardware
  sudo edac-util -v       ECC memory errors            acpidump | iasl (acpica-tools)  ACPI tables
  sudo flashrom -p internal    ONLY IDENTIFIES the BIOS chip. Do NOT write (-w) unless you know what you are doing: it can brick the board
  sudo rdmsr / wrmsr (msr-tools)   CPU registers      efivar -l   UEFI variables      tpm2_getcap properties-fixed   TPM
  lstopo (hwloc)          CPU/cache/PCI topology           sudo powerstat -d 0 1 60     estimated power draw (RAPL)       sudo ipmitool sdr   servers (BMC)
POWER SUPPLY (PSU)
  NOTE: no program really measures a power supply. Software can only show INDIRECT SIGNS under load: voltage drops
  (+12V/+5V/+3.3V), reboots, freezes and memory/PCIe errors. Confirm a suspicious supply with a multimeter, a PSU tester or by swapping it.
  sudo hddlive-psu-stress -t 10                          CPU + memory + GPU at full load for 10 min; CSV sheet and report at the end
  sudo hddlive-psu-stress -t 30 -o /media/xubuntu/USBSTICK/psu     writes the log to the USB stick (survives if the PC powers off)
  sudo hddlive-psu-stress -t 20 -d /media/xubuntu/DISK           includes writes/reads on a REAL disk (more load on the supply)
  The --no-gpu and --no-ram options isolate the cause. Keep psensor open next to it to watch the voltages live.
MORE - VIDEO CARD
  vkmark                  Vulkan benchmark       clpeak   OpenCL (compute)      vainfo / vdpauinfo   hardware video decoding
MORE - SCREEN / MONITOR
  sudo modprobe i2c-dev ; sudo ddcutil detect    lists the monitors that support DDC/CI
  sudo ddcutil capabilities ; sudo ddcutil getvcp 10 ; sudo ddcutil setvcp 10 50     features, read and change the monitor brightness over the cable
MORE - KEYBOARD / MOUSE
  hddlive-kbtest          keyboard drawn on the screen: green = key tested, yellow = pressed; shows the maximum number of simultaneous keys (ghosting)
  hddlive-mousetest       buttons, wheel, cursor trail, refresh rate (Hz) and FALSE double-click (worn microswitch)
  lsinput (input-utils)   lists the /dev/input input devices
MORE - CAMERA, BATTERY AND FINGERPRINT READER
  qv4l2                   every webcam control (V4L2)      fprintd-list $USER / fprintd-verify    fingerprint reader
  sudo tlp-stat -b        battery health and cycles (TLP stays OFF: the live system does not enable power saving)
CD / DVD / OPTICAL MEDIA  (folder 11-CD-DVD-and-Media)
  qpxtool                 media quality scan (C1/C2, PI/PO errors) on supported writers (Plextor, BenQ, LiteOn...)
  dvd+rw-mediainfo /dev/sr0   media type and state          cdrdao disk-info --device /dev/sr0     CD information
  cdrskin -scanbus ; cdrskin -atip dev=/dev/sr0               writer and media (cdrskin = cdrecord-compatible writer)
  cd-discid /dev/sr0 ; lsdvd /dev/sr0 ; dvdbackup -I -i /dev/sr0     identify an audio CD / video DVD
  cdparanoia -Q ; dvdisaster (GUI)    read audio CDs and recover damaged media
USB AND PORTS  (folder 12-USB-and-Ports)
  hddlive-usbtest         negotiated port speed, reads at the start/middle/end (READ ONLY), SMART and errors of a USB stick/disk/card
  hddlive-usbtest /dev/sdX --full      reads everything looking for bad sectors     hddlive-usbtest --fill /mountpoint   real capacity (f3), without erasing
  usbview                 graphical USB tree with speed and power draw of each device     lsusb -t / lsusb -v
  sudo uhubctl            turns the POWER of each port on/off on supported hubs      sudo usbtop    live USB traffic
BENCH EXTRAS
  hddlive-get run mprime      Prime95/mprime: heavy CPU and memory stress (downloaded on demand, needs internet)
  hddlive-get run occt        OCCT: CPU, memory, 3D and power supply test, with a window (downloaded on demand, ~190 MB)
  hddlive-get run furmark     FurMark 2: video card stress (downloaded on demand). Before downloading it shows the vendor notice and asks for YES
  sudo hddlive-vmboot /dev/sdX     starts the disk/clone in a UEFI VM (QEMU) WITHOUT writing anything (snapshot): checks whether Windows/Linux boots. --bios for legacy
  kvm-ok                      tells whether the CPU/BIOS supports virtualization
  hivexsh / hivexregedit / reglookup FILE   reads and edits the Windows registry offline (e.g. Windows/System32/config/SYSTEM)
  sudo freshclam ; clamscan -r -i /mnt/win     ClamAV antivirus (the virus database comes from the internet; ClamTk is the graphical version)
  sedutil-cli --scan ; sudo sedutil-cli --query /dev/nvme0     Opal/SED encrypted disks     apfs-fuse /dev/sdX2 /mnt/apfs   macOS APFS (read-only)
  sudo boot-repair            repairs GRUB and the Linux/Windows boot (needs internet)
  iozone / blktrace           file benchmark and disk I/O trace        bchunk img.bin img.cue out   converts BIN/CUE to ISO
BLUETOOTH AND NETWORK
  bt-adapter -i / bt-device -l (bluez-tools) ; sudo hcidump -X (bluez-hcidump)       nload / iftop   live network traffic
DISKS: see folder 1-Diagnose (SMART, benchmark, badblocks).
EOF

cat > $G/10-ai-assistants.txt <<'EOF'
AI ASSISTANTS (folder 11-AI-Assistants)  -  desktop and terminal versions
==========================================================================
All of them need INTERNET and YOUR OWN account (nothing comes logged in). The live system is disposable: the login is gone when you power off
(use persistence or log in again). No API key ships in the image. These tools belong to their vendors and follow the vendors' terms.

OPENCODE (open source, any model/provider)
  Desktop : "OpenCode" app (beta)                                        command: opencode-desktop
  Terminal: opencode      -> type  opencode (providers:  opencode auth login)     opencode --help
CLAUDE (Anthropic)
  Desktop : "Claude Desktop" (official beta for Ubuntu/Debian)           command: claude-desktop
  Terminal: Claude Code   -> type  claude   (the first use opens the login)       claude --help
CHATGPT (OpenAI)
  Desktop : "ChatGPT" app (official preview; includes Codex)             command: chatgpt
  Terminal: Codex CLI     -> type  codex    (login:  codex login)        codex --help
GROK (xAI / SpaceXAI)
  Terminal: Grok Build    -> type  grok     (login:  grok login)         grok --help
  Desktop : there is no official Grok desktop app for Linux; the shortcut opens grok.com in Firefox (web version).
If one of them is missing, this image was built without it: install it from the vendor.

PRECAUTIONS ON THE BENCH
 * A terminal AI RUNS commands and EDITS files. Never point it at the failing disk or at a customer's disk, and do not use an
   "automatic / no confirmation" mode. Work on a COPY (clone) and read every command before approving it.
 * Whatever you type or open goes to the AI service (internet). Do not send confidential customer data without authorization.
 * On a machine without a decent video card the graphical apps may open slowly and print GPU warnings in the terminal (normal).
 * If a graphical app does not open: open a terminal and run its command to see the message (old video card:
   use the "safe graphics (nomodeset)" boot entry, or use the terminal version).
EOF
chmod 644 $G/10-ai-assistants.txt
# Electron apps: in the live system the AppArmor service is inactive and Ubuntu 24.04 blocks user namespaces without a loaded
# profile, so the Chromium sandbox aborts ("credentials.cc:131 Permission denied"). Allow only that.
mkdir -p /etc/sysctl.d
cat > /etc/sysctl.d/99-hddlive-electron.conf <<'EOF'
# HDDLive: Electron apps need user namespaces; the live system does not load the AppArmor profiles that would allow them
kernel.apparmor_restrict_unprivileged_userns = 0
EOF
# Without this gnome-keyring opens "Choose password for new keyring" the first time (the live user has no password). The wrappers apply to
# the shortcut, the menu and the terminal (/usr/local/bin comes before /usr/bin in PATH). Only for the apps that are installed.
for w in "claude-desktop:/usr/bin/claude-desktop" "chatgpt:/usr/bin/chatgpt"; do
  n=${w%%:*}; t=${w#*:}
  [ -x "$t" ] || { rm -f "/usr/local/bin/$n"; echo "$n: not installed (optional)"; continue; }
  printf '#!/bin/sh\n# HDDLive: Electron app without the GNOME keyring (the live user has no password)\nexec %s --password-store=basic "$@"\n' "$t" > /usr/local/bin/$n
  chmod 755 /usr/local/bin/$n
done
# OpenCode desktop 2.x: NATIVE program (no longer Electron) in /usr/bin/opencode; the "opencode" in /usr/local/bin is the terminal version.
if [ -x /usr/bin/opencode ]; then
  printf '#!/bin/sh\nexec /usr/bin/opencode "$@"\n' > /usr/local/bin/opencode-desktop; chmod 755 /usr/local/bin/opencode-desktop
else echo "OpenCode desktop: not installed (optional)"; fi

cat > $G/11-power-supply.txt <<'EOF'
HOW TO TEST A POWER SUPPLY (PSU)
=================================
No program really measures a power supply. What software does is create LOAD and look for INDIRECT SIGNS of trouble:
 - voltages that drop under load (the ATX limit is +-5% on +12V, +5V and +3.3V);
 - reboots, power-offs or freezes only when the PC is under heavy load (CPU + video + disk at the same time);
 - memory, PCIe, disk or USB errors that show up only under load (kernel log and rasdaemon).

STEP BY STEP
 1. Open psensor (or xsensors) next to it: it shows the voltages live. The voltages read by the motherboard are not always labeled
    +12V/+5V/+3.3V; the hddlive-psu-stress report recognizes the ones close to those values.
 2. Run:  sudo hddlive-psu-stress -t 10      (CPU + memory + video). The report and the sheet (CSV) go to the folder shown at the end.
 3. If the PC powers off or reboots during the test: write the log to a USB stick so you do not lose it:
        sudo hddlive-psu-stress -t 30 -o /media/xubuntu/USBSTICK/psu
    The last lines of the sheet show each voltage and the temperature at the moment of the power-off.
 4. To isolate the cause repeat with  --no-gpu  (no video)  and  --no-ram  (no memory). For more load include a real disk:  -d /media/xubuntu/DISK
 5. For MORE load (internet): hddlive-get run mprime  (Prime95, CPU and memory)  or  hddlive-get run occt  (includes a PSU test). For the video card: hddlive-get run furmark.
 6. A CLEAN RESULT DOES NOT PROVE the supply is good. A supply may fail only with a higher load, over time or when it gets hot.

TO BE SURE (hardware)
 * An ATX power supply tester (cheap) shows +12V, +5V, +3.3V, -12V, +5VSB and PG with no load.
 * Multimeter on the connectors, with the PC on and under load: +12V between 11.4 and 12.6 V; +5V between 4.75 and 5.25 V; +3.3V between 3.14 and 3.46 V.
 * Swapping in a known-good supply and seeing whether the symptom goes away is the most conclusive test.
 * Bulging capacitors, a burnt smell, a stopped fan and protections tripping (it turns on and off by itself) also point to the supply.
EOF
chmod 644 $G/11-power-supply.txt

cat > /usr/local/bin/hddlive-selftest <<'EOF'
#!/bin/bash
# HDDLive self-test: checks that the tools are installed and that the GUIs open (needs a graphical session).
ok=0; bad=0
chk() { if ( export LC_ALL=C.UTF-8; eval "$2" ) >/dev/null 2>&1; then printf '  [ OK ] %s\n' "$1"; ok=$((ok+1)); else printf '  [FAIL] %s\n' "$1"; bad=$((bad+1)); fi; }
gui() { # gui <name> <command...> : opens it, waits 10s, checks the process is still alive, closes ONLY that program
  local n="$1"; shift
  local tgt="$1"; [ "$tgt" = sudo ] && tgt="$2"; tgt=$(basename "$tgt")
  [ -n "$tgt" ] || { printf '  [FAIL] GUI %s: empty command\n' "$n"; bad=$((bad+1)); return; }   # NEVER pkill -f with an empty pattern (kills the whole session)
  ( "$@" >/tmp/selftest-$n.log 2>&1 & echo $! >/tmp/selftest-$n.pid ); sleep 10
  # (kill -0 fails with EPERM on root processes started by sudo: use /proc)
  if [ -d "/proc/$(cat /tmp/selftest-$n.pid)" ]; then printf '  [ OK ] GUI %s opened\n' "$n"; ok=$((ok+1)); else printf '  [FAIL] GUI %s closed (log: /tmp/selftest-%s.log)\n' "$n" "$n"; bad=$((bad+1)); fi
  sudo -n pkill -x -- "$tgt" 2>/dev/null; pkill -x -- "$tgt" 2>/dev/null
  [ "$tgt" = gparted ] && sudo -n pkill -x gpartedbin 2>/dev/null
  [ "$tgt" = ufs-explorer-pro ] && sudo -n pkill -x ufs-explorer-pro-tls 2>/dev/null
  sleep 1
}
hddlive-version | head -2
chk "HDDLive version and changelog (hddlive-version)" "hddlive-version --check"
echo "== Kernel and driver"; uname -r
chk "oscdriver loadable (modprobe)" "sudo modprobe oscdriver && lsmod | grep -q oscdriver"
echo "== Versions"
for c in "opensuperclone --version" "oscviewer --version" "ddrescue --version" "smartctl --version" "testdisk --version" "hdparm -V" "nvme version" "doublecmd --help"; do
  b=${c%% *}; chk "$b" "command -v $b"; done
smartctl --version 2>/dev/null | head -1; ddrescue --version | head -1; opensuperclone --version 2>&1 | head -1
echo "== Installed programs"
for b in dmde dmde-beta hdsentinel photorec fidentify gparted guymager gsmartcontrol ddrescueview wxHexEditor clonezilla partclone.ext4 fsarchiver foremost scalpel sdparm sg_inq mdadm vgs cryptsetup dislocker mmls ewfinfo nwipe f3read rclone mkfs.exfat mkfs.nilfs2 nvme ntfsclone bulk_extractor qphotorec binwalk guestfish multipath testdisk-wip; do chk "$b" "command -v $b || ls /usr/local/R-Studio/bin/rstudio /usr/sbin/$b /sbin/$b"; done
[ -d /usr/local/R-Studio ] && chk "R-Studio" "test -x /usr/local/R-Studio/bin/R-Studio"
[ -d /usr/local/R-Linux ] && chk "R-Linux" "test -x /usr/local/R-Linux/bin/R-Linux"
[ -x /opt/autopsy/bin/autopsy ] && { chk "Autopsy 4.23.1 installed" "test -f /usr/lib/libtsk_jni.so"; chk "Java 17 (Autopsy JRE)" "java -version 2>&1 | grep -q 17"; }
[ -x /opt/ufs-explorer-pro/ufs-explorer-pro ] && chk "UFS Explorer installed" "true"
[ -x /usr/local/bin/hddsuperclone ] && { chk "HDDSuperClone legacy 2.3.3" "hddsuperclone --version 2>&1 | grep -q 2.3.3"; chk "HDDSCViewer legacy" "command -v hddscviewer"; }
[ -x /opt/ufs-explorer-pro/ufs-explorer-pro ] && chk "Sentinel License Manager active (UFS)" "systemctl is-active hasplmd"
chk "trusted launchers (no Untrusted warning)" "gio info -a metadata::xfce-exe-checksum ~/Desktop/02-DMDE.desktop | grep -q checksum"
chk "shortcuts: icon, program and root (hddlive-check-shortcuts)" "hddlive-check-shortcuts"
chk "hdparm 9.65" "hdparm -V 2>&1 | grep -q 9.65"
chk "mdadm 4.6" "mdadm --version 2>&1 | grep -q 4.6"
chk "nvme-cli 3.3" "nvme version 2>&1 | grep -q 'version 3.3'"
chk "Sleuth Kit 4.15" "mmls -V 2>&1 | grep -q 4.15"
chk "ddrescue 1.30" "ddrescue --version 2>&1 | grep -q 1.30"
chk "smartmontools 7.5" "smartctl --version 2>&1 | grep -q 'smartctl 7.5'"
chk "btrfs-progs 7.x" "btrfs --version 2>&1 | grep -q 'v7'"
chk "xfsprogs 7.x" "xfs_repair -V 2>&1 | grep -q 'version 7'"
chk "e2fsprogs 1.47.4" "e2fsck -V 2>&1 | grep -q 1.47.4"
chk "partclone 0.3.56" "partclone.extfs --version 2>&1 | grep -q 0.3.56"
chk "fsarchiver 0.8.9" "fsarchiver --version 2>&1 | grep -q 0.8.9"
chk "cryptsetup 2.8" "cryptsetup --version 2>&1 | grep -q 'cryptsetup 2.8'"
chk "ntfsclone 2026" "ntfsclone --version 2>&1 | grep -q 2026"
chk "bulk_extractor 2.2" "bulk_extractor -V 2>&1 | grep -q 2.2"
chk "GSmartControl 2.0 (/usr/local)" "test -x /usr/local/sbin/gsmartcontrol"
chk "ZFS (module and tools)" "command -v zpool && modinfo zfs"
chk "Firefox (Mozilla deb)" "command -v firefox && ! snap list firefox"
chk "DMDE without a license (Free Edition)" "! sudo grep -q '^lickey=.' /opt/dmde/dmde.ini && ! sudo grep -q '^lickey=.' /opt/dmde-beta/dmde.ini && ! sudo test -e /opt/dmde/license.key"
chk "English-only image (no Portuguese language packs or guides)" "! dpkg -l 'language-pack-pt*' 2>/dev/null | grep -q '^ii' && test -f /usr/share/hddlive/cheatsheets/1-clone-first.txt && test $(ls /usr/share/hddlive/cheatsheets | wc -l) -eq 11"
chk "anti-automount udev rule" "test -f /etc/udev/rules.d/99-disable-udisk-automount.rules"
chk "hddlive-screentest installed" "test -x /usr/local/bin/hddlive-screentest && python3 -c 'import tkinter'"
chk "hddlive-install v2 (partition mode)" "hddlive-install --help | grep -q 'PARTITION mode'"
chk "more: wimtools/hashdeep/dvdisaster/btop/kdiskmark/myrescue" "command -v wimlib-imagex && command -v hashdeep && command -v dvdisaster && command -v btop && command -v kdiskmark && command -v myrescue"
chk "Double Commander 1.2.13" "test -x /opt/doublecmd/doublecmd && grep -q 1.2.13 /opt/doublecmd/.hddlive-version"
chk "OpenSuperClone 2.6.0 final" "dpkg-query -W -f='\${Version}' opensuperclone | grep -q '^2.6.0-'"
chk "xrdp installed and OFF by default" "command -v xrdp && test -x /usr/local/bin/hddlive-rdp && ! systemctl is-enabled xrdp 2>/dev/null | grep -q enabled"
chk "graphical installer (hddlive-installer --check)" "hddlive-installer --check"
chk "updater of the installed HDDLive (hddlive-update)" "hddlive-update --help | grep -q -- --restore"
chk "os-prober and GParted (coexistence with Windows)" "command -v os-prober && command -v gparted"
chk "peripheral test tools" "command -v evtest edid-decode v4l2-ctl s-tui >/dev/null"
chk "diagnostics: ddcutil/psensor/flashrom/qpxtool/usbview/uhubctl/ipmitool" "command -v ddcutil && command -v psensor && command -v flashrom && command -v qpxtool && command -v usbview && command -v uhubctl && command -v ipmitool"
chk "diagnostics: vkmark/clpeak/vainfo/lsdvd/cdrskin/tlp-stat/fprintd-list/lsinput" "command -v vkmark && command -v clpeak && command -v vainfo && command -v lsdvd && command -v cdrskin && command -v tlp-stat && command -v fprintd-list && command -v lsinput"
chk "fwts (Firmware Test Suite)" "command -v fwts"
chk "hddlive-kbtest/mousetest/usbtest/psu-stress installed" "python3 -c 'import tkinter' && test -x /usr/local/bin/hddlive-kbtest && test -x /usr/local/bin/hddlive-mousetest && test -x /usr/local/bin/hddlive-usbtest && hddlive-psu-stress --help"
chk "test assistant (hddlive-tests)" "hddlive-tests --list | grep -q keyboard && command -v whiptail && command -v less"
chk "Electron/Chromium sandbox allowed" "grep -q 'restrict_unprivileged_userns = 0' /etc/sysctl.d/99-hddlive-electron.conf && [ \"\$(sysctl -n kernel.apparmor_restrict_unprivileged_userns 2>/dev/null || echo 0)\" = 0 ]"
chk "extras: hivexsh/reglookup/clamscan/clamtk/iozone/blktrace/kvm-ok/bchunk/7z" "command -v hivexsh && command -v reglookup && command -v clamscan && command -v clamtk && command -v iozone && command -v blktrace && command -v kvm-ok && command -v bchunk && command -v 7z"
chk "test VM: ovmf + hddlive-vmboot + qemu" "test -r /usr/share/OVMF/OVMF_CODE_4M.fd && hddlive-vmboot --help >/dev/null && command -v qemu-system-x86_64"
chk "sedutil-cli, apfs-fuse and boot-repair" "command -v sedutil-cli && command -v apfs-fuse && command -v boot-repair"
chk "hddlive-get (mprime/occt/furmark on demand)" "hddlive-get --list | grep -q furmark"
chk "ClamAV with no services enabled" "! systemctl is-enabled clamav-freshclam 2>/dev/null | grep -q enabled"
chk "TLP off (does not touch USB/SATA)" "! systemctl is-enabled tlp 2>/dev/null | grep -q enabled && grep -q TLP_ENABLE=0 /etc/tlp.d/00-hddlive.conf"
for a in claude codex opencode grok; do command -v $a >/dev/null && chk "terminal AI: $a" "$a --version"; done
[ -x /usr/bin/opencode ] && chk "desktop AI: OpenCode installed" "ls /usr/share/applications | grep -qi opencode"
if [ -n "$DISPLAY" ]; then
  echo "== GUIs (opens each one for 10s)"
  gui dmde sudo /usr/local/bin/dmde
  gui doublecmd /opt/doublecmd/doublecmd
  gui gsmartcontrol sudo gsmartcontrol
  gui gparted sudo gparted
  gui guymager sudo guymager
  gui ddrescueview /opt/ddrescueview/ddrescueview
  gui wxHexEditor sudo wxHexEditor
  gui hardinfo hardinfo
  [ -d /usr/local/R-Linux ] && { gui rlinux sudo /usr/local/R-Linux/bin/rlinux; sudo -n pkill -x R-Linux 2>/dev/null; }
  [ -d /usr/local/R-Studio ] && { gui rstudio sudo /usr/local/R-Studio/bin/rstudio; sudo -n pkill -x R-Studio 2>/dev/null; }
  [ -x /opt/ufs-explorer-pro/ufs-explorer-pro ] && gui ufs-explorer sudo /opt/ufs-explorer-pro/ufs-explorer-pro
  gui qphotorec sudo qphotorec
  [ -x /opt/autopsy/bin/autopsy ] && { gui autopsy /opt/autopsy/bin/autopsy --nosplash; pkill -f /opt/autopsy 2>/dev/null; }
  gui oscviewer oscviewer
  gui opensuperclone sudo opensuperclone
else echo "== (no DISPLAY: GUIs not tested)"; fi
echo; echo "Result: $ok OK, $bad failed"
EOF
chmod 755 /usr/local/bin/hddlive-selftest
echo "extras OK"
