KERNEL_MODULE_AUTOLOAD += "uio_pdrv_genirq"

# Writes /etc/modprobe.d/uio_pdrv_genirq.conf, so the bootarg isn't needed
KERNEL_MODULE_PROBECONF += "uio_pdrv_genirq"
module_conf_uio_pdrv_genirq = "options uio_pdrv_genirq of_id=generic-uio"

FILESEXTRAPATHS:prepend := "${THISDIR}/files:"
SRC_URI += "file://i2c.cfg"
