# Hostname from MACHINE: "zybo_machine" -> "zybo" (the Makefile deploys to root@<board>.local).
# avahi won't announce a name with an underscore, so the default (MACHINE itself) doesn't work.
hostname = "${@d.getVar('MACHINE').replace('_machine', '').replace('_', '-')}"
