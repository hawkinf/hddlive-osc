#!/bin/bash
# (24.04) Boot menus: the 24.04 ISO uses GRUB for both BIOS (eltorito.img) and UEFI -> only grub.cfg and loopback.cfg.
# Based on the old HDDLive menu ("disable ataX" entry) + extras useful for disk recovery.
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/00-common.sh"
I="$ISO_SRC"
CMD="boot=casper"     # explicit: the initrd regenerated in the chroot does not assume casper on its own

# direct entries that disable one ATA/SATA port (a failing disk that hangs the boot)
ata_entries() {
  local n
  for n in 1 2 3 4; do cat <<EOF
menuentry "HDDLive $HDDLIVE_VERSION - disable ATA$n" {
	set gfxpayload=keep
	linux	/casper/vmlinuz  $CMD $1 quiet splash --- libata.force=$n:disable
	initrd	/casper/initrd
}
EOF
  done
  cat <<EOF
menuentry "HDDLive $HDDLIVE_VERSION - disable SEVERAL ATA ports (choose)..." {
	configfile /boot/grub/$ATACFG
}
EOF
}
# submenu: ENTER marks/unmarks each port; the menu is redrawn from the exported variables
ata_menu() {  # $1 = iso-scan (loopback)   $2 = grub.cfg | loopback.cfg
  local n
  printf 'set menu_color_normal=white/black\nset menu_color_highlight=black/light-gray\nset ataoff=""\nset atatxt=""\n'
  echo 'if [ -n "$atapos" ]; then set default="$atapos"; fi'
  for n in 1 2 3 4 5 6 7 8; do cat <<EOF
if [ "\$ata$n" = "1" ]; then
	set st$n="[X] ATA$n - disabled"
	if [ -n "\$ataoff" ]; then set ataoff="\$ataoff,"; fi
	set ataoff="\${ataoff}$n:disable"
	set atatxt="\$atatxt ATA$n"
else
	set st$n="[ ] ATA$n - active"
fi
EOF
  done
  echo 'if [ -z "$atatxt" ]; then set atatxt="none"; fi'
  for n in 1 2 3 4 5 6 7 8; do cat <<EOF
menuentry "\$st$n" {
	if [ "\$ata$n" = "1" ]; then set ata$n=0; else set ata$n=1; fi
	set atapos=$((n-1))
	export ata$n
	export atapos
	configfile /boot/grub/$ATACFG
}
EOF
  done
  for n in "" toram; do cat <<EOF
menuentry "$([ -z "$n" ] && echo '>>> START with these ports disabled: $atatxt' || echo '    START and load into RAM, with the marked ports disabled')" {
	set gfxpayload=keep
	if [ -n "\$ataoff" ]; then
		linux	/casper/vmlinuz  $CMD $1 quiet splash $n --- libata.force=\$ataoff
	else
		linux	/casper/vmlinuz  $CMD $1 quiet splash $n ---
	fi
	initrd	/casper/initrd
}
EOF
  done
  cat <<EOF
menuentry "another port: press e, change the X (e.g. 9 = ata9) and press F10" {
	set gfxpayload=keep
	linux	/casper/vmlinuz  $CMD $1 quiet splash --- libata.force=X:disable
	initrd	/casper/initrd
}
menuentry "<<< Back to the main menu" {
	configfile /boot/grub/$2
}
EOF
}

entries() {  # $1 = extra parameters (loopback needs iso-scan)
  local LB="$1"
  cat <<EOF
menuentry "HDDLive $HDDLIVE_VERSION - Try without installing" {
	set gfxpayload=keep
	linux	/casper/vmlinuz  $CMD $LB quiet splash ---
	initrd	/casper/initrd
}
menuentry "HDDLive $HDDLIVE_VERSION - persistent (needs a partition labeled casper-rw)" {
	set gfxpayload=keep
	linux	/casper/vmlinuz  $CMD $LB persistent quiet splash ---
	initrd	/casper/initrd
}
$(ata_entries "$LB")
menuentry "HDDLive $HDDLIVE_VERSION - load into RAM (can remove the USB/DVD)" {
	set gfxpayload=keep
	linux	/casper/vmlinuz  $CMD $LB quiet splash toram ---
	initrd	/casper/initrd
}
menuentry "HDDLive $HDDLIVE_VERSION - safe graphics (nomodeset)" {
	set gfxpayload=keep
	linux	/casper/vmlinuz  $CMD $LB quiet splash nomodeset ---
	initrd	/casper/initrd
}
menuentry "Check disc for defects" {
	set gfxpayload=keep
	linux	/casper/vmlinuz  $CMD $LB integrity-check quiet splash ---
	initrd	/casper/initrd
}
EOF
}
ATACFG=ata.cfg
{
cat <<'EOF'
set timeout=10

loadfont unicode

set menu_color_normal=white/black
set menu_color_highlight=black/light-gray

EOF
entries ""
cat <<'EOF'
grub_platform
if [ "$grub_platform" = "efi" ]; then
menuentry 'Boot from next volume' {
	exit 1
}
menuentry 'UEFI Firmware Settings' {
	fwsetup
}
else
menuentry 'Test memory' {
	linux16 /boot/memtest86+x64.bin
}
fi
EOF
} > "$I/boot/grub/grub.cfg"

ata_menu "" grub.cfg > "$I/boot/grub/ata.cfg"

ATACFG=ata-loop.cfg
{
echo "set timeout=10"
echo "export iso_path"
entries 'iso-scan/filename=${iso_path}'
} > "$I/boot/grub/loopback.cfg"
ata_menu 'iso-scan/filename=${iso_path}' loopback.cfg > "$I/boot/grub/ata-loop.cfg"

echo "Xubuntu 24.04.5 LTS \"Noble Numbat\" - HDDLive $HDDLIVE_VERSION $HDDLIVE_EDITION (OpenSuperClone) amd64 ($(date +%Y%m%d))" > "$I/.disk/info"
log "boot menus OK (GRUB)"
