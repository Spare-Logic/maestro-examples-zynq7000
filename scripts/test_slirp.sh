#!/bin/sh
# Test the QEMU slirp link (make runqemu). Run `test_slirp.sh host` on the host, `test_slirp.sh guest` in the QEMU console.
# slirp fixed addresses: guest 10.0.2.15, gateway 10.0.2.2, DNS 10.0.2.3; runqemu forwards host :2222 -> guest :22.
PORT=${PORT:-2222}
fail=0
check() { # check "name" command...
	name=$1; shift
	if "$@" >/dev/null 2>&1; then echo "ok   $name"; else echo "FAIL $name"; fail=1; fi
}

case $1 in
host)
	# sshd greets with a banner as soon as the forward reaches the guest; a wrong guest IP closes it silently
	check "host :$PORT -> guest sshd banner" bash -c "read -t 5 -r b < /dev/tcp/127.0.0.1/$PORT && case \$b in SSH-*) ;; *) exit 1;; esac"
	;;
guest)
	check "guest has 10.0.2.15" sh -c "ip -4 addr | grep -q 'inet 10\.0\.2\.15/'"
	check "ping gateway 10.0.2.2" ping -c 1 -W 2 10.0.2.2
	check "sshd listening on :22" sh -c "netstat -ltn | grep -q ':22 '"
	;;
*) echo "usage: $0 host|guest" >&2; exit 2 ;;
esac
exit $fail
