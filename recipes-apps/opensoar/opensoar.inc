DESCRIPTION = "OpenSoar glide computer"
HOMEPAGE = "www.opensoar.de"
LICENSE = "GPL-2.0-only"
LIC_FILES_CHKSUM = "file://COPYING;md5=393a5ca445f6965873eca0259a17f833"
SECTION = "base/app"

DEPENDS = "	\
		curl \
		pkgconfig-native \
		libxslt-native \
		librsvg-native \
		imagemagick-native \
		libinput \
		libxkbcommon \
		lua \
		udev \
		ttf-dejavu \
		jpeg \
		freetype \
		libpng \
		tiff \
		libgeotiff \
		libnetcdf \
		netcdf-cxx4 \
		glm \
		virtual/egl \
		virtual/mesa \
		virtual/libgles2 \
		alsa-lib \
		libsodium \
		sqlite3 \
		c-ares \
		fmt \
		dbus \
		wpa-supplicant \
		zxing-cpp \
"

RDEPENDS:${PN} = "\
        ttf-dejavu-sans-condensed \
        variod \
        xkeyboard-config \
"

S = "${WORKDIR}/git"

LC_LOCALE_PATH = "${datadir}/locale"

# Keep .mo locale files in the main package instead of splitting into opensoar-locale-* sub-packages
PACKAGE_NO_LOCALE = "1"
PACKAGES:remove = "${PN}-locale"

BOOST_URL = "https://archives.boost.io/release/${BOOST_VERSION}/source/${BOOST_FILE}"
BOOST_HASH = "${BOOST_SHA256HASH}"
BOOST_FILE = "boost_${@'${BOOST_VERSION}'.replace('.','_')}.tar.bz2"
FILESEXTRAPATHS:prepend := "${THISDIR}/../xcsoar/files:"
SRC_URI += " \
	file://0001-zxing-use-system-library-on-linux.patch \
	file://0002-cubie2-use-toolchain-sysroot.patch \
	${BOOST_URL};sha256sum=${BOOST_HASH};unpack=0 \
"

inherit pkgconfig
addtask do_package_write_ipk after do_package

EXTRA_OEMAKE = " \
	HOSTCC='${BUILD_CC}' \
	HOSTCXX='${BUILD_CXX}' \
	AR='${AR}' \
	RANLIB='${RANLIB}' \
	CXX='${CXX}' \
	CC='${CC}' \
	AS='${AS}' \
	LD='${LD}' \
	STRIP='${STRIP}' \
	CCACHE='' \
	\
	TARGET=CUBIE2 \
	DEBUG=n DEBUG_GLIBCXX=n \
	ENABLE_MESA_KMS=y GLES2=y \
	GEOTIFF=y \
"

do_configure() {
	install -d ${B}/output/download
	cp ${WORKDIR}/${BOOST_FILE} ${B}/output/download/
	oe_runmake boost
}

do_compile() {
	export PATH=$PATH:/usr/bin
	ln -sf convert.im7 ${STAGING_DIR_NATIVE}/usr/bin/convert
	export FONTCONFIG_PATH=/etc/fonts
	oe_runmake
	# oe_runmake output/OPENVARIO/bin/OpenVarioBaseMenu
	# oe_runmake output/UNIX/bin/OpenVarioBaseMenu
}

do_install() {
	oe_runmake install-bin install-mo DESTDIR=${D}
	# install -m755 ${S}/output/OPENVARIO/bin/OpenVarioBaseMenu ${D}${bindir}
	# install -m755 ${S}/output/UNIX/bin/OpenVarioBaseMenu ${D}${bindir}

	# Has to be removed, because this is in xcsoar-package. Otherwise causes QA error.
	rm -f ${D}${bindir}/vali-xcs
}

FILES:${PN} = " \
	${bindir}/OpenSoar \
	${LC_LOCALE_PATH}/*/LC_MESSAGES/opensoar.mo \
"

# ${bindir}/OpenVarioBaseMenu 
# this is in xcsoar-package:	${bindir}/vali-xcs 
