# Copyright (C) 2014 Unknow User <unknow@user.org>
# Released under the MIT license (see COPYING.MIT for the terms)

PR = "r0"
RCONFLICTS:${PN} = "opensoar"

SRCREV = "${AUTOREV}"

SRC_URI = "git://github.com/OpenSoaring/OpenSoar.git;protocol=https;branch=work27 "

# Keep this version aligned with upstream work27's bundled Boost.
BOOST_VERSION = "1.92.0"
BOOST_SHA256HASH = "5c1d40cb8e19adbf740a4ec2da35b3e58f3f5804b1dce44deb53df72193cbc6c"

require opensoar.inc
