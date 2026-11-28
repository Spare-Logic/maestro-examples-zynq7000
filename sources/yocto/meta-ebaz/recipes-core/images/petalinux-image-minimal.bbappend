# QEMU (make runqemu): the EBAZ4205 has 256 MB. QEMU sizes the emulated RAM from
# the device tree, so runqemu's default "-m 1024" (passed on as mem=1024M) makes
# the kernel hang before the console comes up.
QB_MEM:ebaz_machine = "-m 256"
