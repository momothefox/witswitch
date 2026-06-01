#!/bin/sh
# Local validation run in CI before OpenWrt SDK builds.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cd "$ROOT"

echo "==> Shell syntax"
for f in \
	root/usr/libexec/rpcd/managed-switch \
	root/usr/share/witswitch/platform.sh \
	root/etc/init.d/managed-switch \
	root/etc/uci-defaults/99-managed-switch
do
	[ -f "$f" ] || { echo "missing $f"; exit 1; }
	sh -n "$f"
	echo "  OK $f"
done

echo "==> JSON syntax"
if command -v jq >/dev/null 2>&1; then
	JSON_CHECK='jq empty'
elif command -v python3 >/dev/null 2>&1; then
	JSON_CHECK='python3 -m json.tool'
else
	echo "  skip (install jq or python3 for JSON checks)"
	JSON_CHECK=''
fi

for f in \
	root/usr/share/rpcd/acl.d/luci-app-managed-switch.json \
	root/usr/share/luci/menu.d/luci-app-managed-switch.json
do
	if [ -n "$JSON_CHECK" ]; then
		$JSON_CHECK "$f" >/dev/null
		echo "  OK $f"
	fi
done

echo "==> Package layout"
test -f Makefile
test -f root/usr/libexec/rpcd/managed-switch
test -f htdocs/luci-static/resources/view/network/managed_switch.js
grep -q 'luci-app-managed-switch' Makefile
grep -q 'TARGET_mediatek' Makefile

echo "==> rpcd list schema"
if [ -f /usr/share/libubox/jshn.sh ] && command -v jq >/dev/null 2>&1; then
	root/usr/libexec/rpcd/managed-switch list | jq empty
	echo "  OK rpcd list"
else
	grep -q 'port_status' root/usr/libexec/rpcd/managed-switch
	echo "  OK rpcd list (static check, no jshn on host)"
fi

echo "All validation checks passed."
