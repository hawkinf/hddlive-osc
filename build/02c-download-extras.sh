#!/bin/bash
# Step 2c: downloads to dl/extras-new/more the extras that do NOT exist in apt and are built into the image:
#   sedutil-cli  (Opal/SED self-encrypting disks)   ChubbyAnt/sedutil fork, release with Linux binaries (DTA publishes no releases)
#   apfs-fuse    (mount macOS APFS)                 GitHub sgan81/apfs-fuse source (with the lzfse submodule), built in 27-newer.sh
# The extras that need internet WHEN USED (mprime, OCCT, FurMark) do NOT go into the ISO: see assets/hddlive-get.
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/00-common.sh"
A="$DL/extras-new/more"; mkdir -p "$A"; cd "$A"
FAIL=0

# ---- sedutil-cli ----
SU=https://github.com/ChubbyAnt/sedutil/releases/download/1.15.1-44/linux-binaries-1.15.1-44-ge29fbb1.zip
if [ ! -s sedutil-linux-binaries-1.15.1-44.zip ]; then
  log "downloading sedutil"
  curl -fL --retry 3 -o sedutil.part "$SU" && mv sedutil.part sedutil-linux-binaries-1.15.1-44.zip || { log "FAILED: sedutil"; rm -f sedutil.part; FAIL=1; }
fi
[ -s sedutil-linux-binaries-1.15.1-44.zip ] && unzip -l sedutil-linux-binaries-1.15.1-44.zip | grep -q sedutil-cli || { log "sedutil: zip without sedutil-cli"; FAIL=1; }

# ---- dvdisaster with a window (the Ubuntu 24.04 package is terminal-only) ----
DV=dvdisaster-v0.79.10-pl6-x86_64.AppImage; DVS=752f3be3bec14aaa721a314a3ac0b05f79690bb8a8fdcfcd9d934fe82e27c1f2
if [ ! -s "$DV" ]; then
  log "downloading $DV"
  curl -fL --retry 3 -o dv.part "https://github.com/speed47/dvdisaster/releases/download/v0.79.10-pl6/$DV" && mv dv.part "$DV" || { log "FAILED: dvdisaster"; rm -f dv.part; }
fi
[ "$(sha256sum "$DV" 2>/dev/null | cut -d' ' -f1)" = "$DVS" ] || { log "dvdisaster: wrong checksum or missing file"; rm -f "$DV"; FAIL=1; }

# ---- apfs-fuse (recursive clone; keeps the commit in the file name) ----
if ! ls apfs-fuse-*.tar.gz >/dev/null 2>&1; then
  log "clonando apfs-fuse"
  rm -rf /tmp/apfs-fuse-src
  if git clone --quiet --depth 1 --recursive https://github.com/sgan81/apfs-fuse /tmp/apfs-fuse-src; then
    C=$(git -C /tmp/apfs-fuse-src rev-parse --short HEAD)
    rm -rf /tmp/apfs-fuse-src/.git /tmp/apfs-fuse-src/3rdparty/lzfse/.git 2>/dev/null
    tar czf "apfs-fuse-$C.tar.gz" -C /tmp apfs-fuse-src && log "apfs-fuse $C ok"
  else log "FAILED: apfs-fuse"; FAIL=1; fi
  rm -rf /tmp/apfs-fuse-src
else log "already there: $(ls apfs-fuse-*.tar.gz)"; fi
ls -la "$A" | tee -a "$LOGS/build.log"
[ $FAIL -eq 0 ] && log "STEP 2c (extras outside apt) OK" || { log "STEP 2c finished WITH FAILURES"; exit 1; }
