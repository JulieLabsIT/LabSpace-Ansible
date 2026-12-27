#!/bin/sh
set -eu

[ "$#" -eq 1 ] || exit 2

candidate=$(mktemp /etc/chrony/.labspace-validate.XXXXXX)

trap 'rm -f -- "$candidate"' EXIT
trap 'exit 1' HUP INT TERM

cat -- "$1" > "$candidate"

/usr/sbin/chronyd -p -f "$candidate" >/dev/null
