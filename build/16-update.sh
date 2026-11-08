#!/bin/bash
# Passo 16: atualiza os pacotes do apt da imagem (35-update.sh) dentro do chroot; log em $LOGS/35-update.log.
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/00-common.sh"
cp "$BUILD_ROOT/build/chroot/35-update.sh" "$ROOTFS/root/35-update.sh"; chmod +x "$ROOTFS/root/35-update.sh"
log "rodando 35-update.sh no chroot (log: $LOGS/35-update.log)"
in_chroot bash /root/35-update.sh > "$LOGS/35-update.log" 2>&1
RC=$?
rm -f "$ROOTFS/root/35-update.sh"
tail -n 25 "$LOGS/35-update.log"
log "PASSO 16 (update apt) terminado rc=$RC"
exit $RC
