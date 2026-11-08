#!/bin/bash
# Roda DENTRO do chroot: atualiza os pacotes do apt (dist-upgrade), mantem o Firefox .deb da Mozilla (nunca o snap),
# e trata o kernel novo: headers, driver DKMS oscdriver, remocao do kernel antigo.
set -uo pipefail
export DEBIAN_FRONTEND=noninteractive
APT=(apt-get -y -o Dpkg::Options::=--force-confold -o Dpkg::Options::=--force-confdef)
# o dkms usa `uname -r`: durante a instalacao /usr/bin/uname devolve o kernel pedido
shim_on() { [ -e /usr/bin/uname.real ] || mv /usr/bin/uname /usr/bin/uname.real
  printf '#!/bin/sh\nif [ "$1" = "-r" ]; then echo %s; else exec /usr/bin/uname.real "$@"; fi\n' "$1" > /usr/bin/uname; chmod 755 /usr/bin/uname; }
shim_off() { if [ -e /usr/bin/uname.real ]; then mv -f /usr/bin/uname.real /usr/bin/uname; fi; }
trap shim_off EXIT
OLDK=$(ls /lib/modules | sort -V | tail -1); echo "kernel atual da imagem: $OLDK"
echo "firefox antes: $(dpkg-query -W -f='${Version}' firefox 2>/dev/null)"

# repositorio da Mozilla de volta (a limpeza final o remove); o pin 1001 impede o "firefox" snap do Ubuntu
apt-get -y install curl ca-certificates gnupg >/dev/null 2>&1
install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://packages.mozilla.org/apt/repo-signing-key.gpg -o /etc/apt/keyrings/packages.mozilla.org.asc
echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" > /etc/apt/sources.list.d/mozilla.list
printf 'Package: *\nPin: origin packages.mozilla.org\nPin-Priority: 1001\n' > /etc/apt/preferences.d/mozilla
for t in 1 2 3 4 5 6; do apt-get update && break; echo "apt-get update falhou (tentativa $t)"; sleep 30; done

# salvaguarda: o candidato do firefox TEM que vir da Mozilla e o snapd nao pode entrar
CAND=$(apt-cache policy firefox | sed -n 's/^ *Candidate: //p')
echo "candidato firefox: $CAND"
case "$CAND" in *snap*) echo "ABORTANDO: candidato do firefox e o do Ubuntu (snap)"; exit 1 ;; esac
if apt-get -s dist-upgrade | grep -q '^Inst snapd'; then echo "ABORTANDO: dist-upgrade traria o snapd"; exit 1; fi
echo "pacotes a atualizar: $(apt-get -s dist-upgrade | grep -c '^Inst')"

"${APT[@]}" dist-upgrade || { echo "FALHA no dist-upgrade"; exit 1; }
NEWK=$(ls /lib/modules | sort -V | tail -1); echo "kernel depois: $NEWK"
if [ "$NEWK" != "$OLDK" ]; then
  "${APT[@]}" install "linux-headers-$NEWK" || { echo "FALHA: headers de $NEWK"; exit 1; }
  shim_on "$NEWK"
  OSCV=$(ls -d /usr/src/oscdriver-* | head -1 | sed 's/.*oscdriver-//')
  if ! dkms status | grep -q "oscdriver, $OSCV, $NEWK.*installed"; then
    dkms add -m oscdriver -v "$OSCV" 2>/dev/null || true
    dkms install -m oscdriver -v "$OSCV" -k "$NEWK" || { echo "FALHA: dkms oscdriver para $NEWK"; exit 1; }
  fi
  shim_off
  for k in $(ls /lib/modules | grep -v "^$NEWK$" || true); do
    echo "removendo kernel antigo $k"
    OLDPK=$(dpkg-query -W -f='${Package}\n' | grep -E "^linux-(image|modules|modules-extra|headers|hwe-[0-9.]+-headers|main-modules-zfs)-${k%-generic}(-generic)?$" || true)
    [ -n "$OLDPK" ] && { "${APT[@]}" purge $OLDPK || echo "AVISO: falha removendo $k"; }
  done
  rm -rf $(ls -d /lib/modules/* | grep -v "/$NEWK$" || true)
fi
dkms status
modinfo -k "$NEWK" oscdriver | head -4 || { echo "FALHA: modinfo oscdriver"; exit 1; }
dkms status | grep -q "oscdriver.*$NEWK.*installed" || { echo "FALHA: oscdriver nao instalado para $NEWK"; exit 1; }

# estado final igual ao anterior: sem o repositorio da Mozilla nas fontes (o pin permanece)
rm -f /etc/apt/sources.list.d/mozilla.list
echo "firefox depois: $(dpkg-query -W -f='${Version}' firefox 2>/dev/null)"
firefox --version 2>&1 | head -1
"${APT[@]}" autoremove --purge >/dev/null 2>&1 || true
apt-get clean
echo "update OK: kernel $NEWK"
