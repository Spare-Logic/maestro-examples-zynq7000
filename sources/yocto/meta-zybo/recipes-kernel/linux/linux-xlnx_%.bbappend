FILESEXTRAPATHS:prepend := "${THISDIR}/files:"

# AXI IIC and the MCP9808 on Pmod JB
SRC_URI:append:zybo_machine = " file://i2c.cfg"
