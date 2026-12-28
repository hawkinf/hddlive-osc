#!/bin/bash
# Runs INSIDE the chroot: replaces, in an existing image, what was only installed when it was created from scratch (10-install.sh):
# OpenSuperClone (built from source, with the DKMS driver) and R-Studio (vendor .deb).
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
X=/root/extras
v() { dpkg-query -W -f='${Version}' "$1" 2>/dev/null || echo "(absent)"; }
echo "before: opensuperclone $(v opensuperclone) | rstudio $(v rstudio)"
bash /root/15-osc-build.sh
NEW=$(dpkg-deb -f "$X/RStudio5_x64.deb" Version)
if [ "$(v rstudio)" != "$NEW" ]; then apt-get -y -o Dpkg::Options::=--force-confold install "$X/RStudio5_x64.deb"; fi
K=$(ls /lib/modules | sort -V | tail -1)
dkms status | grep -q "oscdriver.*$K.*installed" || { echo "FAILED: oscdriver not installed for $K"; exit 1; }
echo "after: opensuperclone $(v opensuperclone) | rstudio $(v rstudio)"
