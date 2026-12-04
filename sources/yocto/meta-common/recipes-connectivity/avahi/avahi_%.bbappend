FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
SRC_URI += "file://ssh.service"

do_install:append() {
    install -Dm0644 ${WORKDIR}/ssh.service ${D}${sysconfdir}/avahi/services/ssh.service
}

FILES:avahi-daemon += "${sysconfdir}/avahi/services/ssh.service"
