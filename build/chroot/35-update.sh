#!/bin/bash
# Runs INSIDE the chroot: updates the apt packages (dist-upgrade), keeps the Mozilla Firefox .deb (never the snap),
# and handles the new kernel: headers, oscdriver DKMS driver, removal of the old kernel.
set -uo pipefail
export DEBIAN_FRONTEND=noninteractive
APT=(apt-get -y -o Dpkg::Options::=--force-confold -o Dpkg::Options::=--force-confdef)
# dkms uses `uname -r`: during the installation /usr/bin/uname returns the requested kernel
shim_on() { [ -e /usr/bin/uname.real ] || mv /usr/bin/uname /usr/bin/uname.real
  printf '#!/bin/sh\nif [ "$1" = "-r" ]; then echo %s; else exec /usr/bin/uname.real "$@"; fi\n' "$1" > /usr/bin/uname; chmod 755 /usr/bin/uname; }
shim_off() { if [ -e /usr/bin/uname.real ]; then mv -f /usr/bin/uname.real /usr/bin/uname; fi; }
trap shim_off EXIT
OLDK=$(ls /lib/modules | sort -V | tail -1); echo "current image kernel: $OLDK"
echo "firefox before: $(dpkg-query -W -f='${Version}' firefox 2>/dev/null)"

# put the Mozilla repository back (the final cleanup removes it); pin 1001 blocks the Ubuntu "firefox" snap
apt-get -y install curl ca-certificates gnupg >/dev/null 2>&1
install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://packages.mozilla.org/apt/repo-signing-key.gpg -o /etc/apt/keyrings/packages.mozilla.org.asc
echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" > /etc/apt/sources.list.d/mozilla.list
printf 'Package: *\nPin: origin packages.mozilla.org\nPin-Priority: 1001\n' > /etc/apt/preferences.d/mozilla
for t in 1 2 3 4 5 6; do apt-get update && break; echo "apt-get update failed (attempt $t)"; sleep 30; done

# safeguard: the firefox candidate MUST come from Mozilla and snapd must not get in
CAND=$(apt-cache policy firefox | sed -n 's/^ *Candidate: //p')
echo "candidato firefox: $CAND"
case "$CAND" in *snap*) echo "ABORTING: candidato do firefox e o do Ubuntu (snap)"; exit 1 ;; esac
if apt-get -s dist-upgrade | grep -q '^Inst snapd'; then echo "ABORTING: dist-upgrade traria o snapd"; exit 1; fi
echo "packages to upgrade: $(apt-get -s dist-upgrade | grep -c '^Inst')"

"${APT[@]}" dist-upgrade || { echo "FAILED: dist-upgrade"; exit 1; }
NEWK=$(ls /lib/modules | sort -V | tail -1); echo "kernel after: $NEWK"
if [ "$NEWK" != "$OLDK" ]; then
  "${APT[@]}" install "linux-headers-$NEWK" || { echo "FAILED: headers of $NEWK"; exit 1; }
  shim_on "$NEWK"
  OSCV=$(ls -d /usr/src/oscdriver-* | sort -V | tail -1 | sed 's/.*oscdriver-//')
  if ! dkms status | grep -q "oscdriver, $OSCV, $NEWK.*installed"; then
    dkms add -m oscdriver -v "$OSCV" 2>/dev/null || true
    dkms install -m oscdriver -v "$OSCV" -k "$NEWK" || { echo "FAILED: dkms oscdriver for $NEWK"; exit 1; }
  fi
  shim_off
  for k in $(ls /lib/modules | grep -v "^$NEWK$" || true); do
    echo "removendo kernel antigo $k"
    OLDPK=$(dpkg-query -W -f='${Package}\n' | grep -E "^linux-(image|modules|modules-extra|headers|hwe-[0-9.]+-headers|main-modules-zfs)-${k%-generic}(-generic)?$" || true)
    [ -n "$OLDPK" ] && { "${APT[@]}" purge $OLDPK || echo "WARNING: failed to remove $k"; }
  done
  rm -rf $(ls -d /lib/modules/* | grep -v "/$NEWK$" || true)
fi
dkms status
modinfo -k "$NEWK" oscdriver | head -4 || { echo "FAILED: modinfo oscdriver"; exit 1; }
dkms status | grep -q "oscdriver.*$NEWK.*installed" || { echo "FAILED: oscdriver not installed for $NEWK"; exit 1; }

# same final state as before: Mozilla repository not left in the sources (the pin stays)
rm -f /etc/apt/sources.list.d/mozilla.list
echo "firefox after: $(dpkg-query -W -f='${Version}' firefox 2>/dev/null)"
firefox --version 2>&1 | head -1
"${APT[@]}" autoremove --purge >/dev/null 2>&1 || true
apt-get clean
echo "update OK: kernel $NEWK"
