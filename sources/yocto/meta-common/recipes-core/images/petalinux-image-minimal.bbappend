# Development image: root without password, no 'petalinux' user
IMAGE_FEATURES += "empty-root-password allow-empty-password allow-root-login serial-autologin-root"

EXTRA_USERS_PARAMS = "groupadd -r aie;"
EXTRA_USERS_SUDOERS = ""

# Add GPIO tools
IMAGE_INSTALL:append = " libgpiod libgpiod-tools libgpiod-dev"
IMAGE_INSTALL:append = " python3-core python3-gpiod"
# Add I2C tools
IMAGE_INSTALL:append = " i2c-tools i2c-tools-dev"
IMAGE_INSTALL:append = " python3-smbus python3-smbus2"
# Avahi/Zeroconf for mDNS and service discovery
IMAGE_INSTALL:append = " avahi-daemon avahi-utils python3-zeroconf"
# Add rsync
IMAGE_INSTALL:append = " rsync"
# Grow the root partition to fill the SD card on first boot
IMAGE_INSTALL:append = " resize-rootfs"
