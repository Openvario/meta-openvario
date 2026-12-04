#!/bin/bash
# SPDX-License-Identifier: MIT
# Run with: bash tests/system-tools/variod-profile-migration.sh
set -eu

repo=$(cd "$(dirname "$0")/../.." && pwd)
workspace=$(mktemp -d /tmp/ov-variod-migration-test.XXXXXX)
trap 'rm -rf -- "$workspace"' EXIT
export OV_PATHS="$repo/recipes-apps/ov-data-storage/files/paths.sh"
export DATA_DIR="$workspace/data"
migrate() { sh "${MIGRATION:-$repo/recipes-apps/ovmenu-ng/files/variod-profile-migration}"; }
profile() { mkdir -p "${1%/*}"; printf '%s\n' "${@:2}" > "$1"; }
o=$DATA_DIR/OpenSoarData x=$DATA_DIR/XCSoarData

profile "$x/profiles/openvario.prf" 'PortType="tcp_listener"' 'PortTCPPort="4352"'
profile "$o/root.prf" 'PortType="tcp_listener"' 'PortTCPPort="4352"' 'AudioVario2="0"'
printf 'PortType="tcp_listener"\r\nPortTCPPort="4352"\r\n' > "$o/crlf.prf"
# Port 2 already gets sensord's data (an empty port means 4353).
profile "$o/taken.prf" 'PortType="tcp_listener"' 'PortTCPPort="4352"' 'Port2Type="tcp_listener"' 'Port2TCPPort=""'
# Disabled ports neither move nor block.
profile "$o/off.prf" 'PortType="tcp_listener"' 'PortTCPPort="4352"' 'Port2Type="tcp_listener"' 'Port2Enabled="0"' \
    'Port3Type="tcp_listener"' 'Port3TCPPort="4352"' 'Port3Enabled="0"'
profile "$o/serial.prf" 'PortType="serial"' 'PortTCPPort="4352"' 'AudioVario2="0"'
cp "$o/serial.prf" "$workspace/serial.expected"

migrate > /dev/null
for p in "$x/profiles/openvario.prf" "$o/root.prf" "$o/crlf.prf" "$o/off.prf"; do
    grep -q '^PortTCPPort="4353"' "$p"
    test "$(grep -c '^AudioVario2="1"' "$p")" = 1
done
grep -qx 'Port3TCPPort="4352"' "$o/off.prf"
grep -qx 'PortTCPPort="4352"' "$o/taken.prf"
grep -qx 'AudioVario2="1"' "$o/taken.prf"
cmp "$o/serial.prf" "$workspace/serial.expected"
test -z "$(find "$DATA_DIR" -name '*.new' -print)"

# One-shot, and a rerun without the stamp changes nothing.
stamp=$DATA_DIR/OpenVario/system/variod-profiles-migrated
cp -R "$o" "$workspace/expected"
rm "$stamp"
test -z "$(migrate)"
diff -r "$o" "$workspace/expected"
test -f "$stamp"

# A profile that cannot be rewritten is skipped; the others still move.
if [ "$(id -u)" != 0 ]; then
    rm -r "$DATA_DIR"
    profile "$o/profiles/locked.prf" 'PortType="tcp_listener"' 'PortTCPPort="4352"'
    profile "$x/open.prf" 'PortType="tcp_listener"' 'PortTCPPort="4352"'
    chmod 555 "$o/profiles"
    migrate > /dev/null 2>&1
    chmod 755 "$o/profiles"
    grep -qx 'PortTCPPort="4352"' "$o/profiles/locked.prf"
    grep -qx 'PortTCPPort="4353"' "$x/open.prf"
fi
printf '%s\n' 'variod profile migration: active 4352 listeners moved to 4353 once, others untouched.'
