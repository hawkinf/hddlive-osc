#!/bin/bash
# Runs INSIDE the chroot: Desktop organized by category, udev rule, power/screen settings and README.
set -euo pipefail
D=/etc/skel/Desktop
rm -rf "$D"; mkdir -p "$D" /usr/share/hddlive

install -m 755 /root/assets/hddlive-root /root/assets/hddlive-cli /root/assets/hddlive-version /usr/local/bin/
install -m 644 -D /root/assets/CHANGELOG.txt /usr/share/hddlive/CHANGELOG.txt
CLI=/usr/share/hddlive/cli; ICO=/usr/share/hddlive/icons
rm -rf "$CLI" "$ICO"; mkdir -p "$CLI" "$ICO"
# xsensors closes silently when the PC has no recognized sensor: say so instead of looking broken
cat > /usr/local/bin/hddlive-sensors <<'EOS'
#!/bin/sh
sensors >/dev/null 2>&1 && exec xsensors
exec zenity --info --no-markup --width=460 --title="Sensors" --text="No temperature, voltage or fan sensor was recognized on this computer (normal in a virtual machine and on some boards).

To look for more sensors, in a terminal:  sudo sensors-detect"
EOS
chmod 755 /usr/local/bin/hddlive-sensors

# --- icons: index of the names that the theme in use (elementary-xfce-darker and the ones it inherits from) really has ---
declare -A HASICON
while IFS= read -r n; do n=${n##*/}; n=${n%.*}; [ -n "$n" ] && HASICON["$n"]=1; done < <(
  find /usr/share/icons/elementary-xfce* /usr/share/icons/Adwaita /usr/share/icons/gnome /usr/share/icons/hicolor -xtype f \( -name '*.png' -o -name '*.svg' -o -name '*.xpm' \) 2>/dev/null
  find /usr/share/pixmaps /usr/share/icons -maxdepth 1 -xtype f \( -name '*.png' -o -name '*.svg' -o -name '*.xpm' \) 2>/dev/null)
# tile <TEXT> <color> : draws an icon (box with the name) for a program that has none; prints its path
tile() {
  local t="${1:0:11}" c="$2" f fs; f="$ICO/$(echo "$1" | tr -c 'A-Za-z0-9\n' '-').svg"
  fs=$(( 170 / ${#t} )); [ $fs -gt 48 ] && fs=48
  if [ "$c" = term ]; then
    printf '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><rect x="6" y="12" width="116" height="104" rx="10" fill="#1d2228" stroke="#6b7683" stroke-width="3"/><path d="M22 34l18 14-18 14" fill="none" stroke="#5fd38d" stroke-width="8"/><path d="M50 64h26" stroke="#5fd38d" stroke-width="8"/><text x="64" y="102" font-family="Noto Sans,sans-serif" font-weight="bold" font-size="%s" text-anchor="middle" fill="#fff">%s</text></svg>\n' "$(( fs > 30 ? 30 : fs ))" "$t" > "$f"
  else
    printf '<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128"><rect x="6" y="6" width="116" height="116" rx="20" fill="%s" stroke="#fff" stroke-opacity=".5" stroke-width="3"/><text x="64" y="%s" font-family="Noto Sans,sans-serif" font-weight="bold" font-size="%s" text-anchor="middle" fill="#fff">%s</text></svg>\n' "$c" "$(( 64 + fs * 36 / 100 ))" "$fs" "$t" > "$f"
  fi
  echo "$f"
}
# icon <request> <file> : "tile:TEXT:COLOR", absolute path or theme name. What does not exist becomes a box with the name (never without an icon)
icon() {
  local i="$1" t
  case "$i" in
    tile:*) i=${i#tile:}; tile "${i%%:*}" "${i#*:}"; return;;
    /*) [ -s "$i" ] && { echo "$i"; return; };;
    *) t=${i%.png}; [ -n "${HASICON[$t]:-}" ] && { echo "$t"; return; };;
  esac
  echo "!!! WARNING: missing icon: $1 (using a box with the name in $2)" >&2
  tile "${2#*-}" '#4a5a6a'
}

# mk <folder relative to $D ('.' = root)> <file> <Name> <Comment> <Exec> <Icon> <Terminal true|false>
# Graphical program that needs root: "hddlive-root PROGRAM" (asks for the password in a window). "sudo" only with Terminal=true.
mkcheck() { local c="$1" w; c="${c#sudo }"; c="${c#hddlive-root }"; w="${c%% *}"; case "$w" in bash|less|x-terminal-emulator|sh) return 0;; thunar) [ -d "${c#* }" ];; /*) [ -x "$w" ];; *) command -v "$w" >/dev/null 2>&1;; esac; }
mk() {
  local dir="$D/$1"
  mkcheck "$5" || { echo "(shortcut skipped, program not found: $5)"; return 0; }
  case "$5:$7" in "sudo "*:false) echo "!!! ERROR: $2 uses sudo without a terminal; use hddlive-root" >&2; exit 1;; esac
  mkdir -p "$dir"
  cat > "$dir/$2.desktop" <<EOT
[Desktop Entry]
Version=1.0
Type=Application
Name=$3
Comment=$4
Exec=${5//%/%%}
Icon=$(icon "$6" "$2")
Terminal=$7
Categories=Utility;
EOT
  chmod 755 "$dir/$2.desktop"
}
G=/usr/share/hddlive/cheatsheets
guide() { mk "$1" "$2" "$3" "Quick guide (read-only text)" "less $G/$4" text-x-generic true; }

DC=/opt/doublecmd/doublecmd.png
# cli <folder> <file> <Name> <icon> <line1> [line2 ...] : opens a terminal that SHOWS how to use the tool and leaves the prompt ready.
# The text goes to a file and is only displayed. (It used to be "bash -c 'echo ...'": whatever came after a ; or > was EXECUTED.)
cli() { local p="$1" f="$2" n="$3" i="$4" id; shift 4
  id=$(echo "$p-$f" | tr '/' '-' | tr -c 'A-Za-z0-9.\n-' '-')
  { echo "=== $n ==="; echo; printf '%s\n' "$@"; } > "$CLI/$id.txt"
  case "$i" in utilities-terminal|computer) i="tile:${f#*-}:term";; esac
  mk "$p" "$f" "$n" "Terminal tool (shows examples and opens the prompt)" "hddlive-cli $id" "$i" true; }

# ================= ROOT: the most used items =================
mk . 01-OpenSuperClone "OpenSuperClone" "Advanced cloning of failing drives (root)" "sudo opensuperclone" "tile:OSC:#1f5fa8" true
mk . 02-DMDE "DMDE" "Data recovery / disk editor" "sudo dmde" "tile:DMDE:#2e7d32" true
mk . 03-R-Studio "R-Studio" "R-Studio data recovery" "hddlive-root /usr/local/R-Studio/bin/rstudio" rtt-rstudio false
mk . 04-UFS-Explorer "UFS Explorer" "SysDev data recovery (own license)" "hddlive-root /opt/ufs-explorer-pro/ufs-explorer-pro" ufs-explorer-pro false
mk . 05-DoubleCommander "Double Commander" "Two-panel file manager" "/opt/doublecmd/doublecmd" $DC false
mk . 07-HDDSuperClone "HDDSuperClone (legacy)" "Original HDDSuperClone 2.3.3 (fallback)" "sudo hddsuperclone" "tile:HDDSC:#37474f" true
mk . 08-Terminal "Terminal" "Terminal" "x-terminal-emulator" org.xfce.terminal false
mk . 90-SelfTest "HDDLive Self-Test" "Checks the tools, the driver and opens every GUI" "bash -c 'hddlive-selftest; echo; read -p \"Press ENTER to close\"'" utilities-system-monitor true
mk . 91-DisableScreensaver "Disable Screensaver" "Turns off screen protection and DPMS" "bash -c 'xset -dpms; xset s off; pkill xscreensaver 2>/dev/null; xfce4-screensaver-command --exit 2>/dev/null; echo Screensaver OFF. To turn it back on type: xset +dpms s on; exec bash'" preferences-desktop-screensaver true
guide . 92-Command-Guide "Guide: ALL terminal commands" 6-cli-tools.txt
mk . 93-Install-to-disk "Install HDDLive to disk" "Graphical wizard: erase a disk or use just one partition (coexists with Windows)" "hddlive-root hddlive-installer" system-software-install false
mk . 94-Whats-new "Version and what's new" "HDDLive version, main program versions and what changed" "hddlive-version --view" "tile:Version:#1f5fa8" true
mk . 95-Update-installed "Update the installed HDDLive" "Updates an HDDLive that is already on a disk to this version (keeps users, files and licenses)" "bash -c 'hddlive-update; echo; read -p \"ENTER to close\"'" system-software-update true

# ================= 1 Diagnosticar =================
P=1-Diagnose
mk $P 1-GSmartControl "GSmartControl" "Disk SMART (graphical)" "hddlive-root gsmartcontrol" gsmartcontrol false
mk $P 2-HDSentinel "Hard Disk Sentinel" "Health and temperature (terminal)" "bash -c 'sudo hdsentinel; echo; read -p \"Press ENTER to close\"'" "tile:HDSentinel:#b3261e" true
mk $P 3-GNOME-Disks "Disks (GNOME Disks)" "SMART, benchmark, partitions, images" "gnome-disks" org.gnome.DiskUtility false
mk $P 4-HardInfo "HardInfo" "Hardware information and benchmark" "hddlive-root hardinfo" hardinfo false
mk $P 5-CPU-X "CPU-X" "CPU, motherboard, RAM" "cpu-x" io.github.thetumultuousunicornofdarkness.cpu-x false
mk $P 6-lshw "Hardware (lshw-gtk)" "Lists all hardware" "hddlive-root lshw-gtk" lshw-gtk false
mk $P 7-List-disks "List disks" "lsblk + SMART scan + NVMe (terminal)" "bash -c 'lsblk -o NAME,SIZE,MODEL,SERIAL,TRAN,FSTYPE; echo; sudo smartctl --scan; echo; sudo nvme list; echo; read -p \"Press ENTER to close\"'" utilities-terminal true
cli $P 8-smartctl "SMART in the terminal (smartctl)" utilities-terminal "smartctl - SMART of any disk" "  sudo smartctl -a /dev/sdX" "  sudo smartctl -t short /dev/sdX   short test" "  sudo smartctl -t long /dev/sdX    long test" "  sudo smartctl --scan"
cli $P 9-hdparm "hdparm / sg3 / nvme (terminal)" utilities-terminal "hdparm - ATA: info and speed" "  sudo hdparm -I /dev/sdX   identify" "  sudo hdparm -tT /dev/sdX  speed" "sg3_utils: sudo sg_inq /dev/sdX ; sudo sg_readcap /dev/sdX ; sudo sg_logs /dev/sdX" "NVMe: sudo nvme smart-log /dev/nvme0"
cli $P 91-memtester "Test RAM (memtester)" computer "memtester - tests RAM from user mode" "  sudo memtester 2048 1    tests 2048 MB once" "For a full test use at boot: Test memory - BIOS only"
mk $P 92-TaskManager "Task Manager" "CPU, memory, processes" "xfce4-taskmanager" org.xfce.taskmanager false
mk $P 93-KDiskMark "KDiskMark (disk benchmark)" "Disk read and write speed (fio)" "kdiskmark" kdiskmark false
mk $P 94-btop "btop (resource monitor)" "Live CPU, memory, disk and network (terminal)" "btop" btop true
cli $P 95-iozone-blktrace "Disk performance (iozone / blktrace)" utilities-terminal "  sudo iozone -a -s 256m -r 4k -f /mnt/x/test   file benchmark, on a MOUNTED disk" "  sudo blktrace -d /dev/sdX -w 10 -o trace   records 10 s of I/O trace" "  blkparse trace   reads the recorded trace"

# ================= 2 Clonar primeiro =================
P=2-Clone-First
mk $P 1-OpenSuperClone "OpenSuperClone" "Advanced cloning (root)" "sudo opensuperclone" "tile:OSC:#1f5fa8" true
mk $P 2-OpenSuperTool "OpenSuperTool" "Tool mode (CLI)" "sudo opensuperclone --tool" "tile:OSC Tool:#1f5fa8" true
mk $P 3-OSCViewer "OSCViewer" "View OpenSuperClone log/domain" "oscviewer" "tile:OSC View:#1f5fa8" false
mk $P 4-ddrescueview "ddrescueview" "View a ddrescue mapfile" "ddrescueview" /opt/ddrescueview/resources/linux/icons/hicolor/128x128/apps/ddrescueview.png false
mk $P 5-Guymager "Guymager" "Forensic imaging (E01/dd/AFF)" "hddlive-root guymager" guymager_128 false
mk $P 6-Clonezilla "Clonezilla" "Image/clone HEALTHY disks (terminal)" "sudo clonezilla" "tile:Clonezilla:#6a3fa0" true
cli $P 7-ddrescue "ddrescue (terminal)" utilities-terminal "ddrescue - clones a failing disk, with a map" "  sudo ddrescue -f -n /dev/sdX img.img map.log       pass 1" "  sudo ddrescue -f -d -r3 /dev/sdX img.img map.log   retries" "  ddrescuelog -t map.log   statistics" "CAREFUL: source first, destination second"
cli $P 8-partclone "Partclone / FSArchiver (terminal)" utilities-terminal "partclone - copies only the used blocks" "  sudo partclone.ntfs -c -s /dev/sdX1 -o img.pcl" "  sudo partclone.extfs -r -s img.pcl -o /dev/sdY1   restore" "fsarchiver: sudo fsarchiver savefs img.fsa /dev/sdX1"
cli $P 9-ewf "EWF/E01 and dc3dd (terminal)" utilities-terminal "sudo ewfacquire /dev/sdX   creates an E01 image" "ewfverify img.E01 ; sudo ewfmount img.E01 /mnt/ewf" "sudo dc3dd if=/dev/sdX of=img.dd hash=sha256 log=log.txt   forensic image"
guide $P 91-Guide-clone-first "Guide: clone first" 1-clone-first.txt
mk $P 92-HDDSuperClone-legacy "HDDSuperClone 2.3.3 (legacy)" "ORIGINAL program of the old HDDLive (fallback to OpenSuperClone)" "sudo hddsuperclone" "tile:HDDSC:#37474f" true
mk $P 93-HDDSuperTool-legacy "HDDSuperTool (legacy)" "Tool mode of the original HDDSuperClone" "sudo hddsuperclone --tool" "tile:HDDSTool:#37474f" true
mk $P 94-HDDSCViewer-legacy "HDDSCViewer (legacy)" "Log viewer of the original HDDSuperClone" "hddscviewer" "tile:HDDSCView:#37474f" false

# ================= 3 Recover files =================
P=3-Recover-Files
mk $P 1-DMDE "DMDE 4.4.4" "Logical recovery, partitions, RAID, editor" "sudo dmde" "tile:DMDE:#2e7d32" true
mk $P 2-DMDE-Beta "DMDE 4.5.0 Beta" "DMDE test version (GTK3)" "sudo dmde-beta" "tile:DMDE b:#2e7d32" true
mk $P 3-R-Studio "R-Studio" "Professional multi-filesystem recovery" "hddlive-root /usr/local/R-Studio/bin/rstudio" rtt-rstudio false
mk $P 4-R-Linux "R-Linux" "ext2/3/4 recovery (free)" "hddlive-root /usr/local/R-Linux/bin/rlinux" "tile:R-Linux:#c25e00" false
mk $P 5-UFS-Explorer "UFS Explorer Professional" "SysDev data recovery (own license required)" "hddlive-root /opt/ufs-explorer-pro/ufs-explorer-pro" ufs-explorer-pro false
mk $P 6-QPhotoRec "QPhotoRec 7.2" "PhotoRec with a graphical interface" "hddlive-root qphotorec" "tile:QPhotoRec:#c25e00" false
mk $P 7-TestDisk "TestDisk 7.2" "Recover partitions (terminal)" "sudo testdisk" "tile:TestDisk:#c25e00" true
mk $P 8-PhotoRec "PhotoRec 7.2" "Recover files by signature (terminal)" "sudo photorec" "tile:PhotoRec:#c25e00" true
mk $P 9-TestDisk-WIP "TestDisk 7.3-WIP" "Development version (terminal)" "sudo testdisk-wip" "tile:TD 7.3:#c25e00" true
mk $P 91-PhotoRec-WIP "PhotoRec 7.3-WIP" "Development version (terminal)" "sudo photorec-wip" "tile:PR 7.3:#c25e00" true
mk $P 92-DoubleCommander "Double Commander" "Copy recovered files" "/opt/doublecmd/doublecmd" $DC false
mk $P 921-DoubleCommander-root "Double Commander (administrator)" "For files only root can read: recovered by DMDE/R-Studio/PhotoRec, disks mounted with sudo" "hddlive-root /opt/doublecmd/doublecmd" $DC false
cli $P 93-foremost "Foremost / Scalpel (terminal)" utilities-terminal "signature carving" "  sudo foremost -i img.img -o out/" "  sudo scalpel img.img -o out/" "recoverjpeg: recoverjpeg img.img   photos ; recovermov img.img   videos"
cli $P 94-bulk "bulk_extractor (terminal)" utilities-terminal "extracts e-mails, URLs, cards, phone numbers from the whole image" "  bulk_extractor -o out/ img.img"
cli $P 95-undelete "Undelete NTFS/ext (terminal)" utilities-terminal "ntfsundelete: sudo ntfsundelete /dev/sdX1   lists deleted files" "extundelete: sudo extundelete /dev/sdX1 --restore-all" "ext4magic / scrounge-ntfs / fatcat are also installed"
guide $P 96-Guide-recovery "Guide: recover files" 7-recover-files.txt
mk $P 97-dvdisaster "dvdisaster (recover CD/DVD)" "Reads damaged optical media and recovers as much as possible" "dvdisaster" dvdisaster false
cli $P 98-myrescue "myrescue (failing disk)" utilities-terminal "  sudo myrescue /dev/sdX image.img map   copies the good areas first" "For bad disks prefer OpenSuperClone or ddrescue"

# ================= 4 RAID / NAS / criptografia =================
P=4-RAID-NAS-Encryption
guide $P 1-Guide-RAID-LVM-LUKS "Guide: RAID, LVM, LUKS, BitLocker" 2-raid-lvm-crypto.txt
mk $P 2-GNOME-Disks "Disks (GNOME Disks)" "View volumes, LUKS, LVM" "gnome-disks" org.gnome.DiskUtility false
mk $P 3-Terminal-root "Terminal (root)" "Root terminal for mdadm/lvm/cryptsetup" "bash -c 'sudo -i'" org.xfce.terminal true
cli $P 4-mdadm "Software RAID (mdadm)" utilities-terminal "mdadm - does NOT assemble by itself in this image" "  sudo mdadm --examine /dev/sdX1                member superblock" "  sudo mdadm --assemble --scan --readonly       assemble read-only" "  cat /proc/mdstat"
cli $P 5-lvm "LVM" utilities-terminal "  sudo pvs ; sudo vgs ; sudo lvs" "  sudo vgchange -ay            activate volumes" "  sudo kpartx -av img.img      partitions of an image"
cli $P 6-cryptsetup "LUKS / BitLocker (cryptsetup, dislocker)" utilities-terminal "LUKS: sudo cryptsetup luksOpen /dev/sdX1 name   ; header backup: sudo cryptsetup luksHeaderBackup" "BitLocker: sudo dislocker -V /dev/sdX1 -u -- /mnt/bl   ; then mount -o ro,loop /mnt/bl/dislocker-file /mnt/x"
cli $P 7-zfs "ZFS (read-only)" utilities-terminal "  sudo zpool import                         lists pools" "  sudo zpool import -o readonly=on -R /mnt/z NAME" "automatic import is OFF in this image"
cli $P 8-filevault "macOS FileVault2 (libfvde)" utilities-terminal "  sudo fvdeinfo /dev/sdX2   volume information" "  sudo fvdemount -p PASSWORD /dev/sdX2 /mnt/fv   read-only mount  needs the password or recovery key"
cli $P 9-vmfs "VMware VMFS (vmfs6-tools / vmfs-tools)" utilities-terminal "  sudo vmfs6-fuse /dev/sdX1 /mnt/vmfs   VMFS6 read-only" "  sudo vmfs-fuse /dev/sdX1 /mnt/vmfs   VMFS5"
cli $P 91-sedutil "Opal/SED self-encrypting disks (sedutil-cli)" utilities-terminal "  sudo sedutil-cli --scan   lists the disks and whether they support Opal" "  sudo sedutil-cli --query /dev/nvme0   lock state" "CAREFUL: revert/setup commands WIPE the disk. Read the documentation first."
cli $P 92-apfs "macOS APFS (apfs-fuse)" utilities-terminal "  sudo mkdir -p /mnt/apfs   and then   sudo apfs-fuse /dev/sdX2 /mnt/apfs   read-only mount" "  sudo apfs-dump /dev/sdX2   shows the volume structure" "Encrypted volume: sudo apfs-fuse -r PASSWORD /dev/sdX2 /mnt/apfs"

# ================= 5 Analisar imagens =================
P=5-Analyze-Images
mk $P 0-Autopsy "Autopsy 4.23.1" "Graphical forensic platform (Sleuth Kit 4.15; slow to open the 1st time)" "/opt/autopsy/bin/autopsy --nosplash" "tile:Autopsy:#6a3fa0" true
mk $P 1-wxHexEditor "wxHexEditor" "Hex editor for disks/images" "hddlive-root wxHexEditor" wxHexEditor false
mk $P 2-GHex "GHex" "Simple hex editor" "ghex" org.gnome.GHex false
mk $P 3-Guymager "Guymager" "Forensic imaging" "hddlive-root guymager" guymager_128 false
mk $P 4-DoubleCommander "Double Commander" "Browse files" "/opt/doublecmd/doublecmd" $DC false
cli $P 5-sleuthkit "Sleuth Kit (terminal)" utilities-terminal "mmls img                    partitions" "fsstat -o OFFSET img         file system data" "fls -r -o OFFSET img         lists files, including deleted" "icat -o OFFSET img INODE > file   extracts" "tsk_recover -o OFFSET img out/   recovers deleted files"
cli $P 6-exiftool "exiftool / binwalk / yara (terminal)" utilities-terminal "exiftool photo.jpg ; exiftool -r -ext jpg -DateTimeOriginal folder/" "binwalk file   ;   yara rules.yar file"
cli $P 8-hashdeep "hashdeep (hash audit)" utilities-terminal "  hashdeep -r -c sha256 folder/   hashes of everything" "  hashdeep -r -a -k list.txt folder/   verify against a list"
cli $P 91-windows-registry "Offline Windows registry (hivex / reglookup)" utilities-terminal "  hivexsh /mnt/win/Windows/System32/config/SOFTWARE   interactive registry shell" "  hivexregedit --export FILE PATH   exports a key" "  reglookup -p /Microsoft/Windows FILE   reads without changing" "Mount Windows read-only first: sudo mount -o ro /dev/sdX2 /mnt/win"
mk $P 92-clamtk "Antivirus (ClamTk)" "Scans folders and mounted disks. Update the virus database first (needs internet)" "clamtk" clamtk false
mk $P 93-freshclam "Update the antivirus database (internet)" "Downloads the ClamAV virus database (~300 MB)" "bash -c 'sudo freshclam; echo; read -p \"Press ENTER to close\"'" system-software-update true
cli $P 94-clamscan "Antivirus in the terminal (clamscan)" security-high "  sudo freshclam   updates the virus database, needs internet" "  clamscan -r -i /mnt/win   scans and shows only infected files" "  clamscan -r --move=/tmp/quarantine /mnt/win   isolates what it finds"
guide $P 7-Guide-analysis "Guide: Sleuth Kit, EWF, carving" 3-analyze-images.txt

# ================= 6 Repair safely =================
P=6-Repair-Safely
guide $P 1-Guide-repair "Guide: repair safely" 4-repair-safely.txt
mk $P 2-GParted "GParted" "Partition editor (writes to the disk!)" "hddlive-root gparted" gparted false
mk $P 3-TestDisk "TestDisk" "Repair the partition table" "sudo testdisk" "tile:TestDisk:#c25e00" true
cli $P 4-safe-fsck "Safe fsck (diagnose only)" utilities-terminal "ON A COPY ONLY. First diagnose without writing:" "  sudo e2fsck -n /dev/sdX1 ; sudo ntfsfix -n /dev/sdX1 ; sudo xfs_repair -n /dev/sdX1" "  sudo btrfs check --readonly /dev/sdX1 ; sudo fsck.exfat -n /dev/sdX1"
cli $P 5-gdisk "gdisk / sgdisk (GPT)" utilities-terminal "  sudo gdisk -l /dev/sdX            lists GPT" "  sudo gdisk /dev/sdX   ; r  ; recovery/transformation   WRITES only with w"
mk $P 6-boot-repair "Boot-Repair" "Repairs GRUB and the Linux/Windows boot (needs internet; WRITES to the disk)" "hddlive-root boot-repair" /usr/share/boot-sav/x-boot-repair.png false
cli $P 7-vmboot "Test the disk/clone in a VM (hddlive-vmboot)" computer "  sudo hddlive-vmboot /dev/sdX   starts the disk in a UEFI VM WITHOUT writing anything (snapshot)" "  sudo hddlive-vmboot /dev/sdX --bios   legacy BIOS mode" "  sudo hddlive-vmboot image.img --tmp /mnt/x   image; temporary file kept out of RAM" "A blue screen or a driver prompt in the VM does not prove a defect: the VM uses different hardware"

# ================= 7 Scripts e modulos originais do HDDSuperClone =================
P=7-Scripts-and-Legacy
mk $P 1-HDDSuperClone-legacy "HDDSuperClone 2.3.3 (legacy)" "ORIGINAL program of the old HDDLive (fallback to OpenSuperClone)" "sudo hddsuperclone" "tile:HDDSC:#37474f" true
mk $P 2-HDDSuperTool-legacy "HDDSuperTool (legacy)" "Tool mode of the original HDDSuperClone" "sudo hddsuperclone --tool" "tile:HDDSTool:#37474f" true
mk $P 3-HDDSCViewer-legacy "HDDSCViewer (legacy)" "Log viewer of the original HDDSuperClone" "hddscviewer" "tile:HDDSCView:#37474f" false
mk $P 4-Scripts-OSC "OpenSuperClone scripts (.osc)" "Folder /usr/bin/oscscripts: ATA, Seagate F3, WD royl, menus (DESTRUCTIVE: read the guide)" "thunar /usr/bin/oscscripts" folder false
mk $P 5-Scripts-legacy "Old HDDSuperClone scripts (hddscripts)" "Folder /usr/local/bin/hddscripts (47 shell scripts)" "thunar /usr/local/bin/hddscripts" folder false
mk $P 6-My-OSC-scripts "My OSC scripts (myscripts)" "Put your own .osc scripts here" "thunar /usr/bin/oscscripts/myscripts" folder false
guide $P 7-Guide-scripts "Guide: OpenSuperClone and HDDSuperClone scripts" 5-scripts.txt

# ================= 8 Rede e internet =================
P=8-Network-Internet
mk $P 1-Firefox "Firefox" "Web browser" "firefox" firefox false
mk $P 2-Connections "Network connections" "Edit Wi-Fi/cable/VPN" "nm-connection-editor" preferences-system-network false
cli $P 3-rclone "rclone (cloud)" utilities-terminal "rclone config                         sets up Google Drive, OneDrive, S3, SFTP..." "rclone copy /source remote:folder -P     uploads" "rclone ls remote:"
cli $P 4-sshfs "Mount a server (sshfs / SMB / NFS)" utilities-terminal "  mkdir -p /mnt/srv ; sshfs user@host:/folder /mnt/srv" "  sudo mount -t cifs //host/share /mnt/srv -o username=USER" "  sudo mount -t nfs host:/folder /mnt/srv"
cli $P 5-ssh "Turn SSH on (remote access)" utilities-terminal "SSH is OFF by default. To turn it on:" "  sudo passwd xubuntu ; sudo systemctl start ssh" "Screen VNC: x11vnc -display :0 -passwd PASSWORD"
mk $P 6-Sound "Volume (pavucontrol)" "Audio control" "pavucontrol" multimedia-volume-control false
mk $P 7-RDP "Remote desktop RDP (xrdp)" "Turns RDP on, creates the rdp user and shows the address (port 3389)" "bash -c 'hddlive-rdp; echo; read -p \"Press ENTER to close\"'" network-wired true

# ================= 9 Utilitarios =================
P=9-Utilities
mk $P 1-Baobab "Disk usage (Baobab)" "What is using the space" "baobab" org.gnome.baobab false
mk $P 2-Mousepad "Mousepad" "Text editor" "mousepad" org.xfce.mousepad false
mk $P 3-Ristretto "Ristretto" "Image viewer" "ristretto" org.xfce.ristretto false
mk $P 4-Xfburn "Xfburn" "Burn CD/DVD" "xfburn" stock_xfburn false
mk $P 5-ScreenRecorder "Screen recorder" "Record the service session" "simplescreenrecorder" simplescreenrecorder false
mk $P 6-Gromit "Gromit-MPX" "Draw on the screen" "gromit-mpx" net.christianbeier.Gromit-MPX false
mk $P 7-ScreenRuler "Screen ruler" "Measure in pixels" "screenruler" screenruler false
mk $P 8-nwipe "nwipe - WIPE DISK (DESTRUCTIVE)" "Wipes the disk: data will NOT come back" "sudo nwipe" "tile:nwipe:#b3261e" true
cli $P 9-f3 "f3 - fake flash drive/card?" utilities-terminal "  sudo f3probe --destructive /dev/sdX   WIPES the device" "  f3write /mnt/x ; f3read /mnt/x   non-destructive"
cli $P 92-wim "WIM / FAT / bmaptool (wimtools, fatresize, bmap-tools)" utilities-terminal "  wimlib-imagex info file.wim   Windows images" "  wimlib-imagex apply file.wim 1 /mnt/dest   extract" "  sudo fatresize -s 8G /dev/sdX1   resize FAT" "  sudo bmaptool copy image.img /dev/sdX   fast image write"
cli $P 93-bchunk "BIN/CUE to ISO (bchunk)" media-optical "  bchunk disc.bin disc.cue out   creates out01.iso and the audio tracks"
guide $P 91-Guide-install "Guide: install to disk / keep on USB" 8-install-to-disk.txt

# ================= 10 Test computers and peripherals (by category) =================
R=10-Hardware-Tests
mk $R 0-Test-Assistant "TEST ASSISTANT (pick from the list)" "You pick the tests; for each one it shows how to test, what to expect and the signs of failure; writes a report" "xfce4-terminal --geometry=110x34 --title=Test-Assistant -x hddlive-tests" "tile:TESTS:#2e7d32" false
mk $R 1-Inventory "Peripheral inventory" "USB, input, video, audio, camera, battery, network" "bash -c 'hddlive-periph-info | less; echo; read -p \"Press ENTER to close\"'" computer true
guide $R 2-Guide-tests "Guide: testing computers and peripherals" 9-test-peripherals.txt

P=$R/1-Screen-and-Monitor
mk $P 1-Screen-test "Screen test (colors)" "Full screen: colors, gradient, grid and checkerboard (no internet needed)" "hddlive-screentest" video-display false
mk $P 2-ARandR "Set up monitors (ARandR)" "Resolution, position and rotation of the monitors" "arandr" video-display false
mk $P 3-EDID "Monitor information (EDID)" "Manufacturer, model and supported modes" "bash -c 'hddlive-edid | less; echo; read -p \"Press ENTER to close\"'" video-display true
mk $P 4-Online-monitor-test "Online monitor test (Lagom)" "Needs internet: dead pixels, gamma, sharpness" "firefox https://www.lagom.nl/lcd-test/" firefox false
cli $P 5-brightness "Screen brightness (brightnessctl)" video-display "brightnessctl set 50%   sets the brightness" "brightnessctl info   shows the current brightness"
cli $P 6-xrandr "Resolution and video outputs (xrandr)" video-display "xrandr --query   outputs and supported modes" "xrandr --output HDMI-1 --mode 1920x1080   example" "xrandr --output eDP-1 --brightness 0.8   example"
cli $P 91-ddcutil "Monitor over the cable (ddcutil, DDC/CI)" video-display "sudo modprobe i2c-dev   loads I2C access" "sudo ddcutil detect   lists the monitors that support DDC/CI" "sudo ddcutil capabilities   monitor features" "sudo ddcutil getvcp 10   reads the monitor brightness" "sudo ddcutil setvcp 10 50   sets the monitor brightness to 50"

P=$R/2-Video-Card
mk $P 1-glmark2 "3D performance (glmark2)" "OpenGL benchmark of the video card" "bash -c 'glmark2; echo; read -p \"Press ENTER to close\"'" "tile:glmark2:#2e7d32" true
mk $P 2-glmark2-stress "GPU stress (glmark2 non-stop)" "Runs until you close the window: watch the temperature" "glmark2 --run-forever" "tile:GPU 100%:#b3261e" true
mk $P 3-glxgears "glxgears (basic OpenGL)" "Shows frames per second" "glxgears" "tile:glxgears:#2e7d32" true
mk $P 4-vkcube "vkcube (Vulkan)" "Vulkan cube: checks the Vulkan driver" "vkcube" "tile:vkcube:#2e7d32" false
cli $P 5-opengl-vulkan "OpenGL / Vulkan / OpenCL (information)" utilities-terminal "glxinfo -B   OpenGL information" "vulkaninfo --summary   Vulkan information" "clinfo   OpenCL"
cli $P 6-video-driver "Video card driver and bus" utilities-terminal "lspci -nnk   model and driver in use, look for the VGA line" "sudo lspci -vv   look for LnkSta: PCIe slot speed"
mk $P 7-nvtop "GPU monitor (nvtop)" "NVIDIA/AMD/Intel GPU usage (terminal)" "nvtop" nvtop true
mk $P 8-radeontop "AMD GPU monitor (radeontop)" "AMD Radeon card usage (terminal)" "sudo radeontop" "tile:radeontop:#b3261e" true
mk $P 9-intel-gpu-top "Intel GPU monitor (intel_gpu_top)" "Intel integrated GPU usage (terminal)" "sudo intel_gpu_top" "tile:Intel GPU:#1f5fa8" true
mk $P 91-vkmark "Vulkan benchmark (vkmark)" "Vulkan scenes: score and frames per second" "bash -c 'vkmark; echo; read -p \"Press ENTER to close\"'" "tile:vkmark:#2e7d32" true
cli $P 92-clpeak "OpenCL compute (clpeak)" utilities-terminal "clpeak   measures GFLOPS, memory bandwidth and latency of the GPU in OpenCL" "CAREFUL: heats up the video card"
cli $P 93-video-decoding "Video decoding (vainfo / vdpauinfo)" utilities-terminal "vainfo   VA-API: Intel and AMD GPUs" "vdpauinfo   VDPAU: NVIDIA GPUs"
mk $P 94-furmark "FurMark 2 (downloaded on demand, internet)" "Video card stress. Gets VERY hot. Shows the vendor notice and asks for YES" "bash -c 'hddlive-get run furmark; echo; read -p \"Press ENTER to close\"'" "tile:FurMark:#b3261e" true

P=$R/3-Motherboard-and-BIOS
mk $P 1-Board-info "Motherboard, BIOS and hardware errors" "Manufacturer, model, BIOS, slots, PCIe, sensors and kernel errors" "bash -c 'sudo hddlive-board-info | less; echo; read -p \"Press ENTER to close\"'" computer true
mk $P 2-CPU-X "CPU-X" "CPU, motherboard, memory and GPU (graphical)" "cpu-x" io.github.thetumultuousunicornofdarkness.cpu-x false
mk $P 3-HardInfo "HardInfo" "Hardware information and benchmark" "hddlive-root hardinfo" hardinfo false
mk $P 4-lshw "Hardware (lshw-gtk)" "Lists all hardware" "hddlive-root lshw-gtk" lshw-gtk false
cli $P 5-dmidecode "BIOS and motherboard (dmidecode)" utilities-terminal "sudo dmidecode -t bios   BIOS version and date" "sudo dmidecode -t baseboard   motherboard manufacturer, model and serial" "sudo dmidecode -t system   machine model and serial"
cli $P 6-sensors "Temperatures and fans (sensors)" utilities-terminal "sensors   temperatures, voltages and fans" "sudo sensors-detect   looks for more sensors, only if needed"
cli $P 7-pci "PCI / PCIe bus" utilities-terminal "lspci -tv   device tree" "lspci -nnk   with the driver of each one" "sudo lspci -vv   look for LnkSta: slot speeds"
mk $P 8-kernel-errors "Hardware errors in the kernel (dmesg)" "Disk, PCIe, USB, memory and ACPI errors and warnings" "bash -c 'sudo dmesg -T -l err,warn | less; echo; read -p \"Press ENTER to close\"'" utilities-terminal true
cli $P 9-hwinfo "Hardware inventory (hwinfo)" computer "hwinfo --short   summary of all hardware" "hwinfo --block --short   disks and drives"
cli $P 91-fwts "BIOS/ACPI/UEFI firmware test (fwts)" computer "sudo fwts --show-tests   lists the tests" "sudo fwts -b   runs the BIOS and ACPI tests in batch" "The result is written to results.log in the current folder"
mk $P 92-psensor "Live sensors (psensor)" "Temperatures, voltages and fans in a window" "psensor" psensor false
mk $P 93-xsensors "Sensors (xsensors)" "Temperatures, voltages and fans, simple window" "hddlive-sensors" xsensors false
cli $P 94-rasdaemon "Hardware errors (rasdaemon / EDAC)" computer "sudo systemctl start rasdaemon   turns error logging on" "sudo ras-mc-ctl --summary   summary of memory, CPU and PCIe errors" "sudo ras-mc-ctl --errors   lists the errors" "sudo edac-util -v   ECC memory errors"
cli $P 95-flashrom "BIOS chip (flashrom, identify only)" computer "sudo flashrom -p internal   IDENTIFIES the BIOS chip, writes nothing" "CAREFUL: writing with -w can brick the motherboard. Use it only if you know what you are doing"
cli $P 96-acpi-uefi-tpm "ACPI / UEFI / TPM / server (BMC)" utilities-terminal "sudo acpidump -o acpi.dat   ACPI tables of the board" "efivar -l   UEFI variables" "sudo tpm2_getcap properties-fixed   TPM data" "sudo ipmitool sdr   sensors of a server with BMC" "lstopo-no-graphics   CPU, cache and PCI topology"
cli $P 97-msr-power "CPU registers and power draw (msr / powerstat)" utilities-terminal "sudo modprobe msr   loads register access" "sudo rdmsr -a 0x1a2   CPU temperature limit, example" "sudo powerstat -d 0 1 60   estimated power draw over 60 s"

P=$R/4-Processor-CPU
mk $P 1-s-tui "CPU stress + temperature (s-tui)" "Load and live monitor" "sudo s-tui" "tile:s-tui:#37474f" true
cli $P 2-sysbench-cpu "CPU benchmark (sysbench)" utilities-terminal "sysbench cpu run   CPU with 1 thread" "sysbench cpu --threads=4 run   with 4 threads"
cli $P 3-stress-ng "CPU stress (stress-ng)" utilities-terminal "stress-ng --cpu 0 --timeout 60s --metrics-brief   uses every core for 60 s" "CAREFUL: the computer heats up, watch the temperature"
cli $P 4-cpuid "Processor details (cpuid / lscpu)" utilities-terminal "lscpu   CPU summary" "cpuid   full details"
mk $P 5-CPU-X "CPU-X" "CPU, cache, motherboard and memory (graphical)" "cpu-x" io.github.thetumultuousunicornofdarkness.cpu-x false
cli $P 91-kvm-ok "CPU virtualization (kvm-ok)" utilities-terminal "  kvm-ok   tells whether the CPU and BIOS support virtualization (VT-x / AMD-V)" "  lscpu   look for Virtualization"

P=$R/5-Memory-RAM
cli $P 1-stressapptest "RAM stress (stressapptest)" utilities-terminal "stressapptest -s 120 -M 1024   120 s with 1 GB" "For a full test use Test memory at boot  BIOS only"
cli $P 2-memtester "Test RAM (memtester)" computer "sudo memtester 1024 1   tests 1024 MB once" "For a full test use at boot: Test memory - BIOS only"
cli $P 3-memory-spd "Memory modules (SPD)" utilities-terminal "sudo modprobe eeprom   if needed" "sudo decode-dimms   memory module data"
cli $P 4-sysbench-memory "Memory benchmark (sysbench)" utilities-terminal "sysbench memory run   memory speed"
cli $P 5-memory-slots "Memory slots and modules (dmidecode)" computer "sudo dmidecode -t memory   slots, size, speed and manufacturer" "free -h   free and used memory"

P=$R/6-Keyboard-Mouse-Touch
mk $P 1-xev "Keyboard and mouse test (xev)" "Shows every key and button pressed" "xev" input-keyboard true
cli $P 2-evtest "Low-level input (evtest)" input-keyboard "sudo evtest   pick the keyboard, mouse or touch device and use it" "Ctrl+C to quit"
cli $P 3-libinput "Input events (libinput)" input-mouse "sudo libinput debug-events   touch, gestures, keys, mouse" "Ctrl+C to quit"
mk $P 4-Gamepad "Gamepad / joystick (jstest-gtk)" "Tests buttons and axes" "jstest-gtk" jstest-gtk false
mk $P 5-Calibrate-touch "Calibrate the touch screen" "xinput_calibrator" "bash -c 'xinput_calibrator; echo; read -p \"Press ENTER to close\"'" xinput_calibrator true
cli $P 6-xinput "List of input devices (xinput)" input-keyboard "xinput list   keyboards, mice and touchpads detected"
mk $P 91-keyboard-test "Keyboard test (key by key)" "On-screen keyboard: green = tested, yellow = pressed; shows ghosting" "hddlive-kbtest" input-keyboard false
mk $P 92-mouse-test "Mouse test (buttons, wheel, polling)" "Buttons, wheel, trail, rate in Hz and false double-click" "hddlive-mousetest" input-mouse false
cli $P 93-lsinput "Input devices in /dev/input (lsinput)" input-keyboard "sudo lsinput   lists every input device"
cli $P 94-fingerprint-reader "Fingerprint reader (fprintd)" input-tablet "fprintd-list xubuntu   lists readers and fingerprints, replace xubuntu with the user" "fprintd-verify   tests reading an enrolled fingerprint" "fprintd-enroll   enrolls a fingerprint to test the reader"

P=$R/7-Audio-and-Camera
cli $P 1-speakers "Speaker test" audio-speakers "speaker-test -c2 -t wav -l1   says left and right" "Ctrl+C to quit"
mk $P 2-Microphone "Microphone test (record and play)" "Records 5 s and plays it back" "bash -c 'hddlive-mic-test; echo; read -p \"Press ENTER to close\"'" audio-input-microphone true
mk $P 3-Volume "Volume and audio devices" "Inputs, outputs and volume" "pavucontrol" multimedia-volume-control false
mk $P 4-Cheese "Webcam (Cheese)" "Tests the camera and microphone" "cheese" org.gnome.Cheese false
mk $P 5-guvcview "Advanced webcam (guvcview)" "Camera resolutions and controls" "guvcview" /usr/share/pixmaps/guvcview/guvcview.png false
cli $P 6-v4l2 "Detected cameras (v4l2-ctl)" camera-web "v4l2-ctl --list-devices   cameras and ports" "v4l2-ctl -d /dev/video0 --list-formats-ext   supported resolutions"
cli $P 7-audio-info "Sound cards (aplay / arecord)" audio-speakers "aplay -l   audio outputs" "arecord -l   audio inputs"
mk $P 91-qv4l2 "Webcam - every control (qv4l2)" "V4L2 controls, formats and live picture" "qv4l2" qv4l2 false

P=$R/8-Battery-and-Power
mk $P 1-Battery "Battery and temperatures (acpi)" "Charge, state and temperatures" "bash -c 'acpi -V; echo; read -p \"Press ENTER to close\"'" battery true
mk $P 2-PowerTOP "Power consumption (PowerTOP)" "Battery health and consumption" "sudo powertop" "tile:PowerTOP:#2e7d32" true
mk $P 3-upower "Battery details (upower)" "Design vs current capacity, cycles and wear" "bash -c 'upower -d | less; echo; read -p \"Press ENTER to close\"'" battery true
cli $P 4-brightness "Screen brightness (brightnessctl)" video-display "brightnessctl set 50%   sets the brightness" "brightnessctl info   shows the current brightness"
cli $P 91-tlp-stat "Battery health and cycles (tlp-stat)" battery "sudo tlp-stat -b   design and current capacity, cycles and wear" "TLP stays OFF in this live system: it is only used to read the battery"

P=$R/9-Network-Ports-and-Readers
mk $P 1-wavemon "Wi-Fi signal (wavemon)" "Strength and channels" "sudo wavemon" "tile:wavemon:#1f5fa8" true
cli $P 2-speedtest "Internet speed (speedtest-cli)" network-wired "speedtest-cli   measures download and upload" "needs internet"
cli $P 3-network-info "Network cards (ip / ethtool / iw)" network-wired "ip -br link   cards and state" "sudo ethtool eth0   cable speed, replace eth0 with the name" "iw dev   Wi-Fi cards"
cli $P 4-bluetooth "Bluetooth and rfkill" network-wireless "rfkill list   Wi-Fi and Bluetooth on or blocked" "bluetoothctl show   Bluetooth adapter"
cli $P 6-serial "Serial port (picocom / minicom)" utilities-terminal "sudo picocom -b 115200 /dev/ttyUSB0   example" "sudo minicom -s   setup" "Ctrl+A then Ctrl+X quits picocom"
mk $P 7-CuteCom "Graphical serial terminal (CuteCom)" "Serial port" "hddlive-root cutecom" cutecom false
cli $P 8-card-thunderbolt "Smart card reader and Thunderbolt" computer "pcsc_scan   smart card reader" "boltctl   Thunderbolt devices"
cli $P 91-bluetooth-extra "Detailed Bluetooth (bluez-tools)" network-wireless "bt-adapter -i   Bluetooth adapter data" "bt-device -l   paired devices" "sudo hcidump -X   live HCI traffic"
cli $P 92-network-traffic "Live network traffic (nload / iftop)" network-wired "nload   in and out per card" "sudo iftop   per connection"
# USB and CD/DVD have their own folders (11 and 12 below)

# ---- 10: power supply and stress ----
P=$R/10-Power-Supply-and-Stress
mk $P 1-stress-10min "Power supply stress - 10 minutes" "CPU + memory + GPU at full load, with a report of voltages and errors" "bash -c 'clear; echo POWER SUPPLY STRESS: 10 minutes at full load. The PC heats up and may power off if the supply is weak.; echo Save your work. Ctrl+C cancels.; echo; read -p \"Press ENTER to start \"; sudo hddlive-psu-stress -t 10; echo; read -p \"Press ENTER to close\"'" "tile:PSU:#b3261e" true
cli $P 2-stress-options "Power supply stress - options (USB stick, disk, GPU)" utilities-terminal "sudo hddlive-psu-stress -t 30   30 minutes" "sudo hddlive-psu-stress -t 30 -o /media/xubuntu/USBSTICK/psu   writes the log to the USB stick, survives if the PC powers off" "sudo hddlive-psu-stress -t 20 -d /media/xubuntu/DISK   includes writes and reads on a REAL disk" "sudo hddlive-psu-stress -t 10 --no-gpu   no video load, to isolate the cause" "sudo hddlive-psu-stress -t 10 --no-ram   no memory stress"
mk $P 3-psensor "Live voltages and temperatures (psensor)" "Leave it open during the stress: +12V, +5V, +3.3V when the board exposes them" "psensor" psensor false
mk $P 4-xsensors "Sensors (xsensors)" "Temperatures, voltages and fans, simple window" "hddlive-sensors" xsensors false
mk $P 5-s-tui "CPU: load and frequency (s-tui)" "CPU stress with frequency, temperature and power graphs" "sudo s-tui" "tile:s-tui:#37474f" true
cli $P 6-stress-ng "Manual stress (stress-ng)" utilities-terminal "stress-ng --cpu 0 --vm 2 --vm-bytes 25% --timeout 300s --metrics-brief   CPU and memory for 5 min" "stress-ng --hdd 1 --temp-path /media/xubuntu/DISK --timeout 300s   disk, point it to a REAL disk" "CAREFUL: the computer heats up"
mk $P 7-live-sensors "Live sensors (every 2 s)" "Terminal: voltages, temperatures and fans" "watch -n 2 sensors" utilities-terminal true
cli $P 8-hardware-errors "Hardware errors after the stress" computer "sudo dmesg -T -l err,warn   kernel errors and warnings" "sudo ras-mc-ctl --errors   errors recorded by rasdaemon" "sudo journalctl -k -p err   kernel errors of this session"
mk $P 91-mprime "Prime95 / mprime (downloaded on demand, internet)" "Heavy CPU and memory stress. Shows the vendor notice and asks for YES before downloading" "bash -c 'hddlive-get run mprime; echo; read -p \"Press ENTER to close\"'" "tile:Prime95:#b3261e" true
mk $P 92-occt "OCCT (downloaded on demand, internet)" "CPU, memory, 3D and power supply test, with a window (~190 MB). Shows the vendor notice and asks for YES" "bash -c 'hddlive-get run occt; echo; read -p \"Press ENTER to close\"'" "tile:OCCT:#b3261e" true
guide $P 9-Guide-psu "Guide: how to test a power supply" 11-power-supply.txt

# ---- 11: CD / DVD / midia optica ----
P=$R/11-CD-DVD-and-Media
mk $P 1-qpxtool "Media quality (QpxTool)" "C1/C2 and PI/PO error scan on supported writers" "hddlive-root qpxtool" qpxtool false
mk $P 2-dvdisaster "dvdisaster (damaged media)" "Reads and recovers scratched CDs/DVDs" "dvdisaster" dvdisaster false
mk $P 3-xfburn "Burn CD/DVD (Xfburn)" "CD, DVD and image burner" "xfburn" stock_xfburn false
cli $P 4-media-info "Media and writer information" media-optical "dvd+rw-mediainfo /dev/sr0   type, state and capacity of the media" "cdrdao disk-info --device /dev/sr0   CD information" "cdrskin -atip dev=/dev/sr0   CD recording data" "wodim -scanbus   finds writers"
cli $P 5-identify "Identify audio CDs and video DVDs" media-optical "cd-discid /dev/sr0   CD identifier" "cdparanoia -Q   tracks of an audio CD" "lsdvd /dev/sr0   DVD titles" "dvdbackup -I -i /dev/sr0   DVD information"
cli $P 6-devices "Detected optical drives" media-optical "cdrskin --devices   lists the drives" "lsblk -o NAME,SIZE,MODEL,TYPE   shows sr0"

# ---- 12: USB e portas ----
P=$R/12-USB-and-Ports
mk $P 1-usb-test "USB stick/disk/card test (read)" "Port speed, reads at the start, middle and end, SMART and errors. Changes nothing" "bash -c 'hddlive-usbtest; echo; read -p \"Press ENTER to close\"'" drive-removable-media true
mk $P 2-usbview "USB tree (usbview)" "Devices, speed and power draw of each port" "hddlive-root usbview" usbview false
cli $P 3-lsusb "USB ports (lsusb / dmesg)" computer "lsusb -t   USB tree and speed of each port" "sudo dmesg -T   kernel messages, check the end after plugging in a USB stick"
cli $P 4-uhubctl "USB port power (uhubctl)" computer "sudo uhubctl   lists hubs and ports with power control" "sudo uhubctl -l 1-1 -p 2 -a cycle   power-cycles port 2 of hub 1-1, example" "Works only on hubs that support per-port power control"
cli $P 5-usbtop "Live USB traffic (usbtop)" computer "sudo modprobe usbmon   loads the USB monitor" "sudo usbtop   traffic per device"
cli $P 6-fake-capacity "Fake USB stick? (f3 / usbtest)" drive-removable-media "hddlive-usbtest --fill /mount-point   checks the real capacity, without erasing" "sudo f3probe --destructive /dev/sdX   quick test, ERASES the device" "f3write /mnt/x and then f3read /mnt/x   without erasing"

# ================= 11 AI assistants (desktop and terminal versions; what is not installed is skipped) =================
P=11-AI-Assistants
mk $P 1-Claude-Desktop "Claude (desktop)" "Claude Desktop, official beta from Anthropic. Needs internet and your own account" "claude-desktop" claude-desktop false
! command -v claude >/dev/null || mk $P 2-Claude-Code "Claude Code (terminal)" "Terminal: log in on first use" "bash -c 'echo Claude Code - the first use asks you to log in; echo; claude; exec bash'" claude-desktop true
mk $P 3-ChatGPT-Desktop "ChatGPT (desktop)" "OpenAI ChatGPT app for Linux, preview. Includes Codex" "chatgpt" chatgpt false
! command -v codex >/dev/null || mk $P 4-Codex-CLI "Codex CLI (terminal)" "OpenAI Codex in the terminal. Login: codex login" "bash -c 'echo Codex CLI - to log in use: codex login; echo; codex; exec bash'" "tile:Codex:#37474f" true
mk $P 5-Grok-Web "Grok (web version, grok.com)" "There is no official Grok desktop app for Linux: opens grok.com in Firefox" "firefox https://grok.com" firefox false
! command -v grok >/dev/null || mk $P 6-Grok-Build "Grok Build (terminal)" "xAI Grok in the terminal. Login: grok login" "bash -c 'echo Grok Build - to log in use: grok login; echo; grok; exec bash'" "tile:Grok:#37474f" true
mk $P 7-OpenCode-Desktop "OpenCode (desktop)" "opencode desktop application, beta" "opencode-desktop" opencode false
! command -v opencode >/dev/null || mk $P 8-OpenCode-CLI "opencode (terminal)" "opencode in the terminal. Providers: opencode auth login" "bash -c 'echo opencode - to set up providers use: opencode auth login; echo; opencode; exec bash'" opencode true
guide $P 9-Guide-AI "Guide: AI assistants (precautions)" 10-ai-assistants.txt

# ================= Application menu: missing icons and programs that need root =================
# Copies in /usr/local/share/applications (they take priority over /usr/share and survive package updates).
MA=/usr/local/share/applications; mkdir -p "$MA"
menu() { # menu <file.desktop> <Icon or -> <Exec or -> [Terminal]
  local f="$MA/$1" i
  [ -f "$f" ] || { [ -f "/usr/share/applications/$1" ] || { echo "(menu: $1 not found)"; return 0; }; cp "/usr/share/applications/$1" "$f"; }
  if [ "$2" != - ]; then i=$(icon "$2" "x-${1%.desktop}"); sed -i '/^Icon=/d' "$f"; sed -i "0,/^\[Desktop Entry\]/s|^\[Desktop Entry\]|&\nIcon=$i|" "$f"; fi
  if [ "$3" != - ]; then mkcheck "$3" || { echo "!!! WARNING: menu $1: program not found: $3"; return 0; }; sed -i "s|^Exec=.*|Exec=$3|; /^TryExec=/d" "$f"; fi
  if [ -n "${4:-}" ]; then sed -i "s|^Terminal=.*|Terminal=$4|" "$f"; fi
}
menu opensuperclone.desktop "tile:OSC:#1f5fa8" -
menu opensupertool.desktop  "tile:OSC Tool:#1f5fa8" -
menu oscviewer.desktop      "tile:OSC View:#1f5fa8" -
menu minicom.desktop        "tile:minicom:term" "sudo minicom -s" true
menu lstopo.desktop         "tile:lstopo:#37474f" -
menu xsensors.desktop       xsensors hddlive-sensors
menu rtt-rlinux.desktop     "tile:R-Linux:#c25e00" "hddlive-root /usr/local/R-Linux/bin/rlinux"
menu rtt-rstudio.desktop    - "hddlive-root /usr/local/R-Studio/bin/rstudio"
menu sdl-ufs-explorer-professional-recovery.desktop - "hddlive-root /opt/ufs-explorer-pro/ufs-explorer-pro"
menu gsmartcontrol.desktop  - "hddlive-root gsmartcontrol"
menu gparted.desktop        - "hddlive-root gparted"
menu guymager.desktop       - "hddlive-root guymager"
menu lshw-gtk.desktop       - "hddlive-root lshw-gtk"
menu wxHexEditor.desktop    - "hddlive-root wxHexEditor"
menu boot-repair.desktop    - "hddlive-root boot-repair"
menu hardinfo.desktop       - "hddlive-root hardinfo"
menu usbview.desktop        - "hddlive-root usbview"
menu qpxtool.desktop        - "hddlive-root qpxtool"
menu cutecom.desktop        - "hddlive-root cutecom"
menu gtkterm.desktop        - "hddlive-root gtkterm"
update-desktop-database "$MA" 2>/dev/null || true

cat > "$D/README-HDDLive.txt" <<'EOF'
HDDLive (Xubuntu 24.04 + OpenSuperClone) - quick guide
=================================================================================
Desktop folders (bench flow): 1-Diagnose -> 2-Clone-First -> 3-Recover-Files -> 4-RAID-NAS-Encryption
 -> 5-Analyze-Images -> 6-Repair-Safely. Each folder has a text guide.
Also: 7-Scripts-and-Legacy, 8-Network-Internet, 9-Utilities, 10-Hardware-Tests (screen, video card, motherboard, CPU, RAM,
keyboard/mouse, audio/camera, battery, network/ports - each category in its own subfolder) and 11-AI-Assistants.
Guides are also in /usr/share/hddlive/cheatsheets/ . The "HDDLive Self-Test" shortcut checks the tools, the driver and the GUIs.
Version and changes: "Version and what's new" shortcut or the command  hddlive-version

BENCH RULE: first PRESERVE (clone), then touch anything. Never mount/repair the failing ORIGINAL disk.

HOW TO USE
 1. Identify the failing disk:  lsblk -o NAME,SIZE,MODEL,SERIAL   /   sudo smartctl -a /dev/sdX
 2. Clone:  OpenSuperClone (shortcut) -> source = failing disk, destination = image/good disk.
 3. Watch progress/log:  OSCViewer or ddrescueview.
 4. Recover files from the cloned image:  DMDE / R-Studio / R-Linux / UFS Explorer / TestDisk / PhotoRec.

SAFETY FOR FAILING DISKS (already configured in this image)
 - Automatic mounting of disks is OFF (udev rule 99-disable-udisk-automount). Mount only what you need (preferably -o ro).
 - Software RAID (mdadm) is NOT assembled by itself. Use:  sudo mdadm --assemble --scan --readonly
 - smartd (background SMART monitor), ZFS auto-import, multipath and automatic updates are disabled.
 - Boot menu: "disable ATA1" to "disable ATA4", or "disable SEVERAL ATA ports" to mark more than one, keeps Linux from touching the bad drive.
 - Boot menu: "load into RAM" lets you remove the USB stick/DVD after starting.

OPENSUPERCLONE
 - Virtual driver (oscdriver) via DKMS, already built for this image's kernel: sudo modprobe oscdriver
 - With Secure Boot ON the module does not load -> turn Secure Boot OFF in the BIOS to use the Virtual Disk.
 - Installed version: 2.6.0 (final, the newest). Previous version, as a fallback:
     sudo dpkg -i /usr/share/hddlive/osc-stable/opensuperclone_2.5.0-1_amd64.deb
 - The original HDDSuperClone 2.3.3 (legacy) is also installed: folders 2-Clone-First and 7-Scripts-and-Legacy.

COMMERCIAL PROGRAMS
 - DMDE: installed WITHOUT a license in this build (Free Edition). To use your license, put the license text in the
   "lickey=" field of /opt/dmde/dmde.ini (and /opt/dmde-beta/dmde.ini) or enter it in the program (Help > License).
   Run it as root (the shortcuts already do: sudo dmde).
 - DMDE is made by Dmitry Sidorov (dmde.com); its license (EULA) is in /opt/dmde/eula.txt. The Free Edition is for non-commercial use.
 - Hard Disk Sentinel (hdsentinel.com, free on Linux) is installed.
 - R-Studio (demo until you activate a license) and R-Linux are installed.
 - UFS Explorer Professional Recovery is installed in /opt/ufs-explorer-pro (trial: activate your license inside the program).
   The Sentinel License Manager service that it needs is installed and running.
 - These programs belong to their vendors and each one has its own license agreement. No paid license is included.
 - In live mode nothing is saved at the end of the session: activate/register licenses on every boot or keep the license files on a USB stick.

PASSWORD AND NETWORK
 - Live user: xubuntu (sudo without a password). SSH is installed but OFF:  sudo passwd xubuntu; sudo systemctl start ssh
 - Remote desktop RDP (xrdp) installed but OFF: run  hddlive-rdp  (creates the 'rdp' user, asks for a password and prints the address; port 3389). Turn off: hddlive-rdp off
EOF
cp "$D/README-HDDLive.txt" /usr/share/hddlive/README.txt

# --- desktop icon order: column by column, 6 rows (xfdesktop reads ~/.config/xfce4/desktop/icons.screen.latest.rc when there is no file for the resolution) ---
ORDER="@Home @Trash 1-Diagnose 2-Clone-First 3-Recover-Files 4-RAID-NAS-Encryption 5-Analyze-Images 6-Repair-Safely 7-Scripts-and-Legacy 8-Network-Internet 9-Utilities 10-Hardware-Tests 11-AI-Assistants 08-Terminal.desktop 01-OpenSuperClone.desktop 07-HDDSuperClone.desktop 04-UFS-Explorer.desktop 03-R-Studio.desktop 02-DMDE.desktop 05-DoubleCommander.desktop 91-DisableScreensaver.desktop 90-SelfTest.desktop 93-Install-to-disk.desktop 95-Update-installed.desktop README-HDDLive.txt 92-Command-Guide.desktop 94-Whats-new.desktop"
XDK=/etc/skel/.config/xfce4/desktop; mkdir -p "$XDK"
{ echo '[xfdesktop-version-4.10.3+-rcfile_format]'; echo '4.10.3+=true'; echo
  i=0
  for n in $ORDER; do
    case "$n" in @Home) k=/home/xubuntu;; @Trash) k=Trash;; *) [ -e "$D/$n" ] || { echo "(no icon: $n)"; continue; } >&2; k=/home/xubuntu/Desktop/$n;; esac
    echo "[$k]"; echo "row=$((i % 6))"; echo "col=$((i / 6))"; echo; i=$((i + 1))
  done; } > "$XDK/icons.screen.latest.rc"
grep -c '^\[/home\|^\[Trash' "$XDK/icons.screen.latest.rc" | sed 's/^/icons placed: /'

# On a system set to another language xdg-user-dirs would create a new, empty desktop folder and hide the shortcuts (in ~/Desktop): pin only this folder
mkdir -p /etc/skel/.config; echo 'XDG_DESKTOP_DIR="$HOME/Desktop"' > /etc/skel/.config/user-dirs.dirs

# --- udev rule that disables disk automounting (was never installed in the old ISO) ---
cat > /etc/udev/rules.d/99-disable-udisk-automount.rules <<'EOF'
# HDDLive: never auto-mount/open any disk (protects failing drives and evidence)
ENV{ID_FS_USAGE}=="filesystem|other|crypto", ENV{UDISKS_FILESYSTEM_SHARED}="1", ENV{UDISKS_AUTO}="0"
EOF

# --- power/screen: never suspend or blank the screen during long cloning jobs ---
X=/etc/skel/.config/xfce4/xfconf/xfce-perchannel-xml
mkdir -p "$X"
cat > "$X/xfce4-power-manager.xml" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>

<channel name="xfce4-power-manager" version="1.0">
  <property name="xfce4-power-manager" type="empty">
    <property name="lock-screen-suspend-hibernate" type="bool" value="false"/>
    <property name="logind-handle-lid-switch" type="bool" value="false"/>
    <property name="blank-on-ac" type="int" value="0"/>
    <property name="blank-on-battery" type="int" value="0"/>
    <property name="dpms-enabled" type="bool" value="false"/>
    <property name="dpms-on-ac-sleep" type="uint" value="0"/>
    <property name="dpms-on-ac-off" type="uint" value="0"/>
    <property name="dpms-on-battery-sleep" type="uint" value="0"/>
    <property name="dpms-on-battery-off" type="uint" value="0"/>
    <property name="show-panel-label" type="int" value="0"/>
    <property name="inactivity-on-ac" type="uint" value="14"/>
    <property name="inactivity-on-battery" type="uint" value="14"/>
    <property name="inactivity-sleep-mode-on-ac" type="int" value="1"/>
    <property name="inactivity-sleep-mode-on-battery" type="int" value="1"/>
  </property>
</channel>
EOF
printf 'mode:\t\toff\nlock:\t\tfalse\n' > /etc/skel/.xscreensaver
cat > "$X/xfce4-screensaver.xml" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>

<channel name="xfce4-screensaver" version="1.0">
  <property name="saver" type="empty">
    <property name="enabled" type="bool" value="false"/>
    <property name="mode" type="int" value="0"/>
  </property>
  <property name="lock" type="empty">
    <property name="enabled" type="bool" value="false"/>
  </property>
</channel>
EOF

# --- look and feel: same as the old ISO (Greybird + elementary-xfce-darker + Noto Sans 9 + O|HMC buttons). On 24.04 the default icon theme is elementary-xfce-dark -> pin darker.
XD=/etc/xdg/xdg-xubuntu/xfce4/xfconf/xfce-perchannel-xml
sed -i 's/value="elementary-xfce-dark"/value="elementary-xfce-darker"/' $XD/xsettings.xml
grep -E 'ThemeName|IconThemeName|CursorThemeName|FontName' $XD/xsettings.xml | sed 's/^ *//'
grep -q 'value="Greybird"' $XD/xsettings.xml && grep -q 'elementary-xfce-darker' $XD/xsettings.xml && grep -q 'Noto Sans 9' $XD/xsettings.xml && echo "visual OK (Greybird / elementary-xfce-darker / Noto Sans 9)"
grep -q 'value="O|HMC"' $XD/xfwm4.xml && echo "xfwm4 buttons OK (O|HMC)"

# --- Xfce 4.18 (Thunar/xfdesktop) only runs "trusted" .desktop files: besides +x it needs metadata::xfce-exe-checksum = the file's SHA-256.
# Without it "Untrusted application launcher" is shown. The live home is created from /etc/skel at every boot, so we mark the launchers at login (autostart).
cat > /usr/local/bin/hddlive-trust-launchers <<'EOF'
#!/bin/sh
# marks every Desktop launcher as trusted (see the comment in 20-config.sh)
for f in "$HOME"/Desktop/*.desktop "$HOME"/Desktop/*/*.desktop "$HOME"/Desktop/*/*/*.desktop; do
  [ -f "$f" ] || continue
  chmod +x "$f" 2>/dev/null
  gio set -t string "$f" metadata::xfce-exe-checksum "$(sha256sum "$f" | cut -d' ' -f1)" 2>/dev/null
done
EOF
chmod 755 /usr/local/bin/hddlive-trust-launchers
mkdir -p /etc/xdg/autostart
cat > /etc/xdg/autostart/hddlive-trust-launchers.desktop <<'EOF'
[Desktop Entry]
Type=Application
Name=HDDLive: trust the Desktop launchers
Exec=/usr/local/bin/hddlive-trust-launchers
OnlyShowIn=XFCE;
NoDisplay=true
X-GNOME-Autostart-enabled=true
EOF

# --- wallpaper (Hawk Data Recovery): replaces the Xubuntu default (system default + symlink) ---
WP=/usr/share/backgrounds/hddlive/wallpaper-hawk-data-recovery.png
if [ -s /root/assets/wallpaper-hawk-data-recovery.png ]; then
  install -d /usr/share/backgrounds/hddlive; install -m 644 /root/assets/wallpaper-hawk-data-recovery.png "$WP"
  sed -i "s#/usr/share/xfce4/backdrops/xubuntu-wallpaper.png#$WP#g" /etc/xdg/xdg-xubuntu/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml
  ln -sf "$WP" /usr/share/xfce4/backdrops/xubuntu-wallpaper.png
  # the image is already on a 4:3 (black) canvas: style 5 = zoom, no bars at any common aspect ratio
  sed -i 's#<property name="color-style" type="int" value="0"/><property name="rgba1" type="array">\(<value type="double" value="[0-9]*"/>\)\{4\}</property>##g; s#name="image-style" type="int" value="4"#name="image-style" type="int" value="5"#g' /etc/xdg/xdg-xubuntu/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml
  rm -f /usr/local/bin/hddlive-wallpaper-black /etc/xdg/autostart/hddlive-wallpaper-black.desktop
  grep -c "$WP" /etc/xdg/xdg-xubuntu/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml | sed 's/^/wallpaper: entries in xfce4-desktop.xml = /'
else echo "!!! WARNING: wallpaper missing in /root/assets"; fi

chown -R root:root /etc/skel
# checks EVERY shortcut (icon, program, sudo without a terminal, syntax); an error stops the build here
install -m 755 /root/assets/hddlive-check-shortcuts /usr/local/bin/hddlive-check-shortcuts
hddlive-check-shortcuts /etc/skel/Desktop
echo "config OK"; find "$D" -name '*.desktop' | wc -l; ls "$D"
