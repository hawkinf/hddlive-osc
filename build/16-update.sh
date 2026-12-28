#!/bin/bash
# Step 16: updates the apt packages of the image (35-update.sh) inside the chroot; log in $LOGS/35-update.log.
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/00-common.sh"
cp "$BUILD_ROOT/build/chroot/35-update.sh" "$ROOTFS/root/35-update.sh"; chmod +x "$ROOTFS/root/35-update.sh"
log "running 35-update.sh in the chroot (log: $LOGS/35-update.log)"
in_chroot bash /root/35-update.sh > "$LOGS/35-update.log" 2>&1
RC=$?
rm -f "$ROOTFS/root/35-update.sh"
tail -n 25 "$LOGS/35-update.log"
log "STEP 16 (apt update) finished rc=$RC"
exit $RC
