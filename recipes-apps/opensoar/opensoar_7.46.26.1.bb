# Copyright (C) 2014 Unknow User <unknow@user.org>
# Released under the MIT license (see COPYING.MIT for the terms)

PR = "r0"
RCONFLICTS:${PN} = "opensoar-testing"

require openvario.inc

SRC_URI = "git://github.com/OpenSoaring/OpenSoar.git;protocol=https;branch=work26;nobranch=1 "
# Pin the release commit also used by OpenSoaring/OpenVario work-ov26.
# Upstream tag: v7.46.26.1; nobranch keeps the pin valid after branch rebases.
# Release announcement: OpenSoar-News.md at the revision below.
# https://github.com/OpenSoaring/OpenSoar/commit/41342dbabfa89a22b04af3a9ba4c8d9dbe9d52f5
SRCREV = "41342dbabfa89a22b04af3a9ba4c8d9dbe9d52f5"

# This release's bundled Boost version.
BOOST_VERSION = "1.92.0"
BOOST_SHA256HASH = "5c1d40cb8e19adbf740a4ec2da35b3e58f3f5804b1dce44deb53df72193cbc6c"

require opensoar.inc
