#!/bin/bash
# Step 17: UPDATES EVERYTHING in an image that already exists and builds the new ISO. A single command (root, on the build host):
#   nohup bash /opt/hddlive-build/build/17-upgrade-all.sh > /opt/hddlive-build/logs/17-upgrade.out 2>&1 &
# Order: rootfs backup -> downloads -> apt/kernel/Firefox -> OpenSuperClone and R-Studio -> compiled tools and AI -> shortcuts -> ISO.
# Stops at the first error. The items of 27-newer.sh run isolated: any FAIL there also stops here, before the ISO is built.
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/00-common.sh"
set +e
B="$BUILD_ROOT/build"
step() { log "=== $1 ==="; shift; "$@"; local rc=$?; log "rc=$rc"; [ $rc -eq 0 ] || { log "ABORTING at: $*"; exit $rc; }; }
osc_rstudio() {
  mkdir -p "$ROOTFS/root/extras" && cp -a "$EXTRAS/." "$ROOTFS/root/extras/" && cp "$B/chroot/15-osc-build.sh" "$B/chroot/36-osc-rstudio.sh" "$ROOTFS/root/" || return 1
  in_chroot bash /root/36-osc-rstudio.sh > "$LOGS/36-osc-rstudio.log" 2>&1; local rc=$?
  tail -n 15 "$LOGS/36-osc-rstudio.log"; rm -rf "$ROOTFS/root/extras" "$ROOTFS/root/15-osc-build.sh" "$ROOTFS/root/36-osc-rstudio.sh"; return $rc; }
newer() {
  ONLY="rclone exfatprogs testdisk_7_3_wip ntfsprogs nvme_cli xfsprogs partclone cryptsetup dvdisaster ai_tools" bash "$B/08-newer.sh"
  ! grep -q '^FAIL' "$LOGS/newer/results.txt"; }
BK="$ROOTFS.bak-$(date +%Y%m%d)"
[ -d "$BK" ] || step "rootfs backup in $BK" cp -a --reflink=auto "$ROOTFS" "$BK"
step "02 downloads"            bash "$B/02-download.sh"
step "02b AI"                 bash "$B/02b-download-ai.sh"
step "02c extras"              bash "$B/02c-download-extras.sh"
step "16 apt/kernel/Firefox"   bash "$B/16-update.sh"
step "OpenSuperClone/R-Studio" osc_rstudio
step "08 compiled and AI"     newer
step "04 extras and shortcuts"     bash "$B/04-configure.sh"
[ -s "$OUT/$NEW_ISO_NAME" ] && mv "$OUT/$NEW_ISO_NAME" "$OUT/$NEW_ISO_NAME.prev-$(date +%Y%m%d-%H%M)"   # 05-pack would delete the previous ISO
step "05 ISO"                  bash "$B/05-pack.sh"
log "FULL UPDATE OK (QEMU test: 07-test.py; self-test: hddlive-selftest)"
