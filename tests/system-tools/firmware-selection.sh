#!/bin/bash
# SPDX-License-Identifier: MIT
# Exercise selection only; never run the firmware writer.
# shellcheck disable=SC2034,SC2329 # the sourced fw-upgrade functions use these
set -e

repo=$(cd "$(dirname "$0")/../.." && pwd)
workspace=$(mktemp -d /tmp/ov-firmware-test.XXXXXX)
trap 'rm -rf -- "$workspace"' EXIT

# shellcheck source=/dev/null
source <(sed -n '/^function error_stop()/,/^function detect_base()/p' \
    "$repo/recipes-apps/ovmenu-ng-skripts/files/fw-upgrade.sh" | sed '$d')
clear() { :; }
error_stop() { echo "$*" >&2; exit 1; }
dialog() { printf '1\n' >&2; }
DEBUG_STOP=No
VERBOSE=No
BASE_FW_VERSION=3.26.1
if bash <(sed '/^function error_stop()/,$d' \
    "$repo/recipes-apps/ovmenu-ng-skripts/files/fw-upgrade.sh") \
    "$workspace/missing.img.gz" > "$workspace/error" 2>&1; then
    echo 'Accepted a missing firmware image' >&2
    exit 1
fi
HOME=$workspace/home
USB_OPENVARIO=$workspace/usb/openvario
SELECTION=$workspace/selection
mkdir -p "$HOME" "$USB_OPENVARIO" "$workspace/data/images"
cd "$workspace"

# A selected image bypasses the menu but still gets its version/hardware parsed.
IMAGEFILE=$workspace/data/images/OV-3.26.1-CB2-CH57.img.gz
touch "$IMAGEFILE"
dialog() { echo 'Unexpected image picker' >&2; exit 1; }
if ! select_image > "$workspace/log"; then exit 1; fi
test "$TARGET_HW" = CH57
[[ "$TARGET_FW_VERSION" == 3.26.1* ]]
rm "$IMAGEFILE"

# Recovery looks only in data/images: a downloaded image is staged there and
# replaces a different file of that name; unsafe names are refused.
mkdir -p "$HOME/data/download" "$HOME/data/images"
IMAGEFILE=$HOME/data/download/OV-3.26.1-CB2-CH57.img.gz
IMAGE_NAME=${IMAGEFILE##*/}
printf 'selected\n' > "$IMAGEFILE"
printf 'other\n' > "$HOME/data/images/$IMAGE_NAME"
stage_for_recovery
test "$HOME/data/images/$IMAGE_NAME" -ef "$IMAGEFILE"
stage_for_recovery
IMAGE_NAME='OV-3.26.1;reboot.img.gz'
if (stage_for_recovery) > /dev/null 2>&1; then
    echo 'Accepted an unsafe image name' >&2
    exit 1
fi

# Recovery streams images from the stick itself, so they are not copied, but
# a different file of that name in data/images would win and is refused.
mkdir -p "$USB_OPENVARIO/images"
IMAGEFILE=$USB_OPENVARIO/images/OV-3.27.0-CB2-CH57.img.gz
IMAGE_NAME=${IMAGEFILE##*/}
touch "$IMAGEFILE"
stage_for_recovery
test ! -e "$HOME/data/images/$IMAGE_NAME"
printf 'other\n' > "$HOME/data/images/$IMAGE_NAME"
if (stage_for_recovery) > /dev/null 2>&1; then
    echo 'Let data/images shadow a stick image' >&2
    exit 1
fi
rm "$IMAGEFILE"

# A directory of the image's name in data/images would swallow the copy.
IMAGEFILE=$HOME/data/download/OV-3.27.1-CB2-CH57.img.gz
IMAGE_NAME=${IMAGEFILE##*/}
touch "$IMAGEFILE"
mkdir "$HOME/data/images/$IMAGE_NAME"
if (stage_for_recovery) > /dev/null 2>&1; then
    echo 'Staged the image into a directory' >&2
    exit 1
fi
rmdir "$HOME/data/images/$IMAGE_NAME"

# Without a hard link, a copy that fails halfway leaves the old image alone.
# BusyBox ln -f removes its target before it fails.
printf 'old\n' > "$HOME/data/images/$IMAGE_NAME"
if (
    ln() { rm -f "${@: -1}"; return 1; }
    cp() { printf 'partial\n' > "${@: -1}"; return 1; }
    stage_for_recovery
) > /dev/null 2>&1; then
    echo 'Accepted a failed copy' >&2
    exit 1
fi
test "$(cat "$HOME/data/images/$IMAGE_NAME")" = old
test ! -e "$HOME/data/images/$IMAGE_NAME.part"
rm -r "$HOME/data"

# Manual selection finds downloaded, staged and USB images.
dialog() { printf '1\n' >&2; }
for directory in data/download data/images "$HOME/download" "$HOME/images" \
    "$USB_OPENVARIO/images" "$USB_OPENVARIO/download"; do
    mkdir -p "$directory"
    candidate=$directory/OV-3.26.1-CB2-CH57.img.gz
    touch "$candidate"
    IMAGEFILE=
    if ! select_image > "$workspace/log" 2>&1; then exit 1; fi
    test "$IMAGEFILE" = "$candidate"
    rm "$candidate"
done

# Check the actual OpenSoar exit-code dispatcher, including quoted paths.
HOME=$workspace/launcher
mkdir -p "$HOME/data/images"
for count in 0 1 2; do
    if [ "$count" -gt 0 ]; then
        touch "$HOME/data/images/image $count.img.gz"
    fi
    (
        calls=0
        capture=$workspace/arguments
        start_app() {
            if [ "$calls" -eq 0 ]; then calls=1; return 205; fi
            exit 0
        }
        sync() { :; }
        /usr/bin/fw-upgrade.sh() { printf '%s\n' "$#" "$@" > "$capture"; }
        # shellcheck source=/dev/null
        source "$repo/recipes-apps/ovmenu-ng/files/ovmenu-ng-opensoar.sh"
    ) || test "$?" = 205
    if [ "$count" -eq 1 ]; then
        test "$(head -1 "$workspace/arguments")" = 1
        test "$(sed -n '2p' "$workspace/arguments")" = "$HOME/data/images/image 1.img.gz"
    else
        test "$(head -1 "$workspace/arguments")" = 0
    fi
done
printf '%s\n' 'Firmware selection, metadata and OpenSoar handoff passed without flashing.'
