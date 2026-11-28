SUMMARY = "Grow the root partition and filesystem to fill the SD card on first boot"
LICENSE = "MIT"
LIC_FILES_CHKSUM = "file://${COMMON_LICENSE_DIR}/MIT;md5=0835ade698e0bcf8506ecda2f7b4f302"

SRC_URI = "file://resize-rootfs"
S = "${WORKDIR}"

inherit update-rc.d allarch

# After checkroot.sh (S05) has remounted / read-write
INITSCRIPT_NAME = "resize-rootfs"
INITSCRIPT_PARAMS = "start 07 S ."

do_install() {
    install -Dm 0755 ${WORKDIR}/resize-rootfs ${D}${sysconfdir}/init.d/resize-rootfs
}

RDEPENDS:${PN} = "e2fsprogs-resize2fs util-linux-sfdisk util-linux-partx util-linux-mountpoint"
