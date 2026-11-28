SUMMARY = "A small image just capable of allowing a device to boot."

require ov-revision.inc

IMAGE_FEATURES += "splash ssh-server-dropbear package-management"
DEPENDS += " \
    linux-firmware \
    "

# Include common WIFI firmware packages into the image. All linux-firmware
# packages take almost 500MB of space uncompressed, so we don't want to ship
# all of them with the image. Ship image with most used firmware instead and
# allow to download others with package manager
COMMON_WIFI_FIRMWARE_PACKAGES = " \
    linux-firmware-ralink \
    linux-firmware-rtl8168 \
    linux-firmware-rtl8188 \
    linux-firmware-rtl8192 \
    linux-firmware-rtl8712 \
    linux-firmware-rtl8723 \
    linux-firmware-rtl8821 \
"

# Only en_US; it backs LANG (see set_default_locale).
LOCALE_PACKAGES = " \
    locale-base-en-us \
"

IMAGE_INSTALL = " \
    packagegroup-base \
    distro-feed-configs \
    nano \
    openssh-sftp-server \
    tslib \
    tslib-uinput \
    tslib-conf \
    tslib-calibrate \
    touch-udev-rules \
    ts-uinput-service \
    openvario-wifi-link \
    ${COMMON_WIFI_FIRMWARE_PACKAGES} \
    ${LOCALE_PACKAGES} \
	e2fsprogs-mke2fs \
"

IMAGE_INSTALL:append:cubieboard2 = " \
    fix-cpu-freq \
"

IMAGE_INSTALL:append:rpi = " \
    udev-rules-rpi \
"

#                    packagegroup-base packagegroup-core-ssh-openssh 

#${CORE_IMAGE_EXTRA_INSTALL} 

IMAGE_LINGUAS = " "

LICENSE = "MIT"

inherit core-image extrausers

#IMAGE_ROOTFS_SIZE ?= "8192"
IMAGE_ROOTFS_EXTRA_SPACE:append = "${@bb.utils.contains("DISTRO_FEATURES", "systemd", " + 4096", "" ,d)}"

# Add root to audio group to allow root to use pulseaudio server
EXTRA_USERS_PARAMS = "\
    usermod -a -G audio root; \
"

# These systemd units are going to be masked, because they are a no-op
# and just waste boot time.
MASK_SYSTEMD_UNITS = " \
	dev-hugepages.mount \
	dev-mqueue.mount \
	sys-fs-fuse-connections.mount \
	sys-kernel-config.mount \
	sys-kernel-debug.mount \
	sys-kernel-tracing.mount \
	modprobe@.service \
	systemd-sysctl.service \
"

mask_systemd_units() {
	for i in ${MASK_SYSTEMD_UNITS}; do
		ln -s /dev/null ${IMAGE_ROOTFS}${sysconfdir}/systemd/system/$i
	done
}

ROOTFS_POSTPROCESS_COMMAND += "mask_systemd_units;"

# gettext ignores LANGUAGE under the C locale; XCSoar needs LANG to translate.
set_default_locale() {
	echo "LANG=en_US.UTF-8" > ${IMAGE_ROOTFS}${sysconfdir}/locale.conf
}

ROOTFS_POSTPROCESS_COMMAND += "set_default_locale;"

delete_uimage() {
	# delete the redundant kernel image from the root partition; another
	# copy is on the /boot partition, and that one is used by
	# u-boot
	rm -f ${IMAGE_ROOTFS}/boot/*Image*
}

ROOTFS_POSTINSTALL_COMMAND += "delete_uimage;"
