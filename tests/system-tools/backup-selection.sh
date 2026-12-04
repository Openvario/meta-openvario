#!/bin/bash
# SPDX-License-Identifier: MIT
# Test the argument parser and rsync filters without backing up the host.
set -e

repo=$(cd "$(dirname "$0")/../.." && pwd)
workspace=$(mktemp -d /tmp/ov-backup-test.XXXXXX)
trap 'rm -rf -- "$workspace"' EXIT
DATA_PATH=$workspace/source/home/root/data
mkdir -p "$DATA_PATH"
printf 'settings\n' > "$workspace/source/home/root/settings"
for name in OpenVario selected skipped 'literal*name' literalXname 'with space' '[bracket]' 'back\slash' 'back\*mix'; do
    mkdir -p "$DATA_PATH/$name/nested"
    printf 'data\n' > "$DATA_PATH/$name/nested/file"
done
ln -s "$workspace/source" "$DATA_PATH/outside"

parse() {
    # shellcheck source=/dev/null
    source <(sed -n '/^TRANSFER_OPTION=/,/^# Path where the USB stick/p' \
        "$repo/recipes-apps/ovmenu-ng-skripts/files/transfer-system.sh" | \
        sed '/^DATA_PATH=/d') "$@"
}
copy() {
    destination=$(mktemp -d "$workspace/backup.XXXXXX")
    rsync -ar --safe-links "${DATA_FILTERS[@]}" "$workspace/source/" "$destination/"
    test -f "$destination/home/root/settings"
}

parse backup OpenSoar
copy
# System settings and calibration are always part of the backup.
test -f "$destination/home/root/data/OpenVario/nested/file"
test ! -e "$destination/home/root/data/selected"
test ! -e "$destination/home/root/data/skipped"

parse backup --data selected --data 'literal*name' --data 'with space' --data '[bracket]' \
    --data 'back\slash' --data 'back\*mix'
copy
for name in selected 'literal*name' 'with space' '[bracket]' 'back\slash' 'back\*mix'; do
    test -f "$destination/home/root/data/$name/nested/file"
done
test ! -e "$destination/home/root/data/skipped"
test ! -e "$destination/home/root/data/literalXname"

for name in '' . .. ../outside missing outside; do
    if (parse backup --data "$name") > "$workspace/error" 2>&1; then
        echo "Accepted invalid data folder: $name" >&2
        exit 1
    fi
done
if (parse backup --unknown) > "$workspace/error" 2>&1; then exit 1; fi
printf '%s\n' 'Backup folder selection, literal names and invalid paths passed with temporary rsync copies.'
