#!/usr/bin/env bash
# ===========================================================================
# Functional smoke test for the Threadfin TOS package.
#
# Usage:  bash test/smoke.sh [http://127.0.0.1:8066]
#
# Threadfin is an HDHomeRun emulator + IPTV proxy.  A container can answer a
# port and still be useless (empty web bundle, broken SSDP/device XML, missing
# lineup API).  This probes the three surfaces a player actually uses:
#
#   1. the HDHomeRun discovery document  (/)              -> friendlyName
#   2. the device description            (/device.xml)    -> modelName
#   3. the tuner API                     (/lineup_status.json, /lineup.json)
#   4. the web configuration UI          (/web/, /web/index.html + settings JS)
#
# Exit code 0 only when every check passes.  Any non-zero exit fails the gate.
# The test is read-only: it never creates a provider, channel or recording.
# ===========================================================================
set -u

BASE="${1:-http://127.0.0.1:8066}"
BASE="${BASE%/}"
TMP="$(mktemp -d)"
FAIL=0

say() { printf '  [smoke] %s\n' "$*"; }
ok()  { printf '  [ OK ] %s\n' "$*"; }
bad() { printf '  [FAIL] %s\n' "$*"; FAIL=1; }
cleanup() { rm -rf "$TMP"; }
trap cleanup EXIT

# fetch <path> <outfile> <expected-status-regex>
fetch() {
  local path="$1" out="$2" want="$3" code
  code="$(curl -sS -m 10 -o "$out" -w '%{http_code}' "${BASE}${path}" 2>/dev/null || true)"
  if printf '%s' "$code" | grep -Eq "$want"; then
    ok "GET ${path} -> ${code}"
    return 0
  fi
  bad "GET ${path} -> ${code:-no response} (expected ${want})"
  return 1
}

say "base URL: ${BASE}"

# 1) SSDP / HDHomeRun discovery document served at the root.
if fetch "/" "$TMP/root.xml" '^200$'; then
  grep -q '<friendlyName>Threadfin</friendlyName>' "$TMP/root.xml" \
    && ok "root document identifies itself as Threadfin" \
    || bad "root document has no <friendlyName>Threadfin</friendlyName>"
  grep -q 'urn:schemas-upnp-org:device-1-0' "$TMP/root.xml" \
    && ok "root document is a UPnP device description" \
    || bad "root document is not a UPnP device description"
fi

# 2) The HDHomeRun device description used by Plex/Emby/Jellyfin.
if fetch "/device.xml" "$TMP/device.xml" '^200$'; then
  grep -q '<modelName>' "$TMP/device.xml" \
    && ok "device.xml exposes an HDHomeRun model" \
    || bad "device.xml has no <modelName>"
fi

# 3) Tuner API: status must be JSON; lineup must be JSON (null/[] is valid
#    before the user configures a provider, an error page is not).
if fetch "/lineup_status.json" "$TMP/status.json" '^200$'; then
  python3 - "$TMP/status.json" <<'PY' && ok "lineup_status.json is valid JSON" || bad "lineup_status.json is not valid JSON"
import json, sys
json.load(open(sys.argv[1], encoding="utf-8"))
PY
  grep -q '"ScanPossible"' "$TMP/status.json" \
    && ok "lineup_status.json contains the tuner status fields" \
    || bad "lineup_status.json is missing ScanPossible"
fi
if fetch "/lineup.json" "$TMP/lineup.json" '^200$'; then
  python3 - "$TMP/lineup.json" <<'PY' && ok "lineup.json is valid JSON" || bad "lineup.json is not valid JSON"
import json, sys
json.load(open(sys.argv[1], encoding="utf-8"))
PY
fi

# 4) Web configuration UI: the first-run wizard / settings page and its JS.
if fetch "/web/" "$TMP/web.html" '^200$'; then
  grep -q '<title>Threadfin</title>' "$TMP/web.html" \
    && ok "web UI page title is Threadfin" \
    || bad "web UI page title is not Threadfin"
  grep -q 'settings_ts.js' "$TMP/web.html" \
    && ok "web UI loads the settings/configuration script" \
    || bad "web UI does not load settings_ts.js (empty or wrong bundle)"
fi
fetch "/web/index.html" "$TMP/index.html" '^200$' >/dev/null \
  && ok "web configuration entry page answers" \
  || bad "web configuration entry page failed"

if [ "$FAIL" -eq 0 ]; then
  say "all checks passed"
else
  say "one or more checks failed"
fi
exit "$FAIL"
