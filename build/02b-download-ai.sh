#!/bin/bash
# Step 2b: downloads the AI assistants (DESKTOP and TERMINAL versions) to dl/extras-new/ai, verifying the checksum
# that each vendor publishes. By default only the OPEN SOURCE ones (Codex CLI, opencode). The proprietary ones (Claude, ChatGPT, Grok Build)
# are downloaded only with WITH_PROPRIETARY_AI=yes: an ISO that contains them is for your own use, do not redistribute it. Official sources:
#   Claude Code (terminal)   https://downloads.claude.ai/claude-code-releases   (manifest.json with sha256)
#   Claude Desktop (beta)    https://downloads.claude.ai/claude-desktop/apt/stable  (apt index with sha256)
#   ChatGPT desktop (preview) https://persistent.oaistatic.com/codex-app-prod/linux/deb (apt index with sha256)
#   Codex CLI (OpenAI)       https://github.com/openai/codex/releases        (sha256 digest from the API)
#   opencode CLI + desktop   https://github.com/anomalyco/opencode/releases  (sha256 digest from the API)
#   Grok Build (terminal)    https://x.ai/cli/install.sh                     (official installer, verifies itself)
# There is no official Grok desktop app for Linux: the shortcut opens grok.com.
source "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/00-common.sh"
A="$DL/extras-new/ai"; mkdir -p "$A"; cd "$A"
UA="Mozilla/5.0 Chrome/120"
FAIL=0; PROP="${WITH_PROPRIETARY_AI:-no}"

dl() {  # dl <url> <file> [sha256]
  local url="$1" f="$2" want="${3:-}"
  if [ -s "$f" ]; then
    if [ -z "$want" ] || [ "$(sha256sum "$f" | cut -d' ' -f1)" = "$want" ]; then log "already there: $f"; return 0; fi
    log "different checksum, downloading again: $f"; rm -f "$f"
  fi
  log "downloading $f"
  curl -fL --retry 3 -A "$UA" -o "$f.part" "$url" || { log "FAILED: $url"; rm -f "$f.part"; FAIL=1; return 1; }
  if [ -n "$want" ]; then
    local got; got=$(sha256sum "$f.part" | cut -d' ' -f1)
    [ "$got" = "$want" ] || { log "WRONG CHECKSUM in $f (expected $want, got $got)"; rm -f "$f.part"; FAIL=1; return 1; }
    log "checksum OK: $f"
  fi
  mv "$f.part" "$f"
}
ghasset() {  # ghasset <repo> <asset> -> prints "tag sha256" of the latest release
  curl -fsSL "https://api.github.com/repos/$1/releases/latest" | python3 -c "
import sys, json
d = json.load(sys.stdin)
for a in d['assets']:
    if a['name'] == sys.argv[1]:
        print(d['tag_name'], (a.get('digest') or '').replace('sha256:', ''))
        break" "$2"
}
aptpkg() {  # aptpkg <repo-base> <package>  -> prints "relative-file sha256" (newest version in the index)
  curl -fsSL "$1/dists/stable/main/binary-amd64/Packages" | python3 -c "
import sys, re
best = None
for blk in sys.stdin.read().split('\n\n'):
    f = dict(re.findall(r'^([A-Za-z0-9-]+): (.*)$', blk, re.M))
    if f.get('Package') == sys.argv[1]:
        best = f
print(best['Filename'], best['SHA256'])" "$2"
}

if [ "$PROP" = yes ]; then
# ---------------- Claude Code (terminal) ----------------
CB=https://downloads.claude.ai/claude-code-releases
CV=$(curl -fsSL "$CB/stable") && [ -n "$CV" ] || { log "Claude Code: no version"; FAIL=1; }
if [ -n "${CV:-}" ]; then
  CSUM=$(curl -fsSL "$CB/$CV/manifest.json" | python3 -c "import sys,json; print(json.load(sys.stdin)['platforms']['linux-x64']['checksum'])")
  dl "$CB/$CV/linux-x64/claude" "claude-code-$CV-linux-x64" "$CSUM"
fi

# ---------------- Claude Desktop (official Ubuntu/Debian beta) ----------------
CDB=https://downloads.claude.ai/claude-desktop/apt/stable
read -r CDF CDS < <(aptpkg "$CDB" claude-desktop) && dl "$CDB/$CDF" "$(basename "$CDF")" "$CDS" || { log "Claude Desktop: failed"; FAIL=1; }

# ---------------- ChatGPT desktop (official preview) ----------------
OB=https://persistent.oaistatic.com/codex-app-prod/linux/deb
read -r OF OS < <(aptpkg "$OB" chatgpt) && dl "$OB/$OF" "$(basename "$OF")" "$OS" || { log "ChatGPT desktop: failed"; FAIL=1; }
fi

# ---------------- Codex CLI (OpenAI) ----------------
read -r XT XS < <(ghasset openai/codex codex-x86_64-unknown-linux-musl.tar.gz) && dl "https://github.com/openai/codex/releases/download/$XT/codex-x86_64-unknown-linux-musl.tar.gz" "codex-$XT-x86_64-unknown-linux-musl.tar.gz" "$XS" || { log "Codex: failed"; FAIL=1; }

# ---------------- opencode (terminal + desktop) ----------------
# "baseline" CLI: also runs on old CPUs without AVX2 (common in bench PCs)
read -r PT PS < <(ghasset anomalyco/opencode opencode-linux-x64-baseline.tar.gz) && dl "https://github.com/anomalyco/opencode/releases/download/$PT/opencode-linux-x64-baseline.tar.gz" "opencode-$PT-linux-x64-baseline.tar.gz" "$PS" || { log "opencode CLI: failed"; FAIL=1; }
read -r PT2 PS2 < <(ghasset anomalyco/opencode opencode-desktop-linux-amd64.deb) && dl "https://github.com/anomalyco/opencode/releases/download/$PT2/opencode-desktop-linux-amd64.deb" "opencode-desktop-$PT2-linux-amd64.deb" "$PS2" || { log "opencode desktop: failed"; FAIL=1; }

if [ "$PROP" = yes ]; then
# ---------------- Grok Build (terminal): official installer in a temporary HOME; only the binary is copied ----------------
T=$(mktemp -d)
( export HOME=$T GROK_BIN_DIR=$T/bin; curl -fsSL -A "$UA" https://x.ai/cli/install.sh | bash ) > "$LOGS/grok-install.log" 2>&1 || true
GV=$("$T/bin/grok" --version 2>/dev/null | awk '{print $2; exit}') || true
if [ -x "$T/.grok/downloads/grok-linux-x86_64" ] && [ -n "$GV" ]; then
  if [ -s "grok-$GV-linux-x86_64" ]; then log "already there: grok $GV (the newest)"
  else cp "$T/.grok/downloads/grok-linux-x86_64" "grok-$GV-linux-x86_64"; log "Grok Build $GV copied"; fi
elif ls grok-*-linux-x86_64 >/dev/null 2>&1; then log "Grok Build: could not query the new version; keeping $(ls grok-*-linux-x86_64 | sort -V | tail -1)"
else log "Grok Build: failed (see $LOGS/grok-install.log)"; FAIL=1; fi
rm -rf "$T"
fi

ls -la "$A" | tee -a "$LOGS/build.log"
[ $FAIL -eq 0 ] && log "STEP 2b (AI download) OK" || { log "STEP 2b finished WITH FAILURES"; exit 1; }
