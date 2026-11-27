FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

# IP101GA Ethernet PHY driver
SRC_URI:append:ebaz_machine = " file://ethernet.cfg"
