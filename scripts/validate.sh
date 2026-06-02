#!/bin/sh
# Local validation run in CI before OpenWrt SDK builds.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cd "$ROOT"

echo "==> Shell syntax"
for f in \
	luci-app-wit-switch/root/usr/libexec/rpcd/wit-switch \
	luci-app-wit-switch/root/usr/share/witswitch/platform.sh \
	luci-app-wit-switch/root/usr/share/witswitch/security.sh \
	luci-app-wit-switch/root/usr/share/witswitch/lldp.sh \
	luci-app-wit-switch/root/etc/init.d/wit-switch \
	luci-app-wit-switch/root/etc/uci-defaults/99-wit-switch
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
	luci-app-wit-switch/root/usr/share/rpcd/acl.d/luci-app-wit-switch.json \
	luci-app-wit-switch/root/usr/share/luci/menu.d/luci-app-wit-switch.json
do
	if [ -n "$JSON_CHECK" ]; then
		$JSON_CHECK "$f" >/dev/null
		echo "  OK $f"
	fi
done

echo "==> Package layout"
test -f luci-app-wit-switch/Makefile
test -f luci-app-wit-switch/root/usr/libexec/rpcd/wit-switch
test -f luci-app-wit-switch/htdocs/luci-static/resources/view/network/wit_switch.js
test -f luci-app-wit-switch/po/ar/wit-switch.po
grep -q 'msgid "Wit-Switch"' luci-app-wit-switch/po/ar/wit-switch.po
grep -q 'luci-app-wit-switch' luci-app-wit-switch/Makefile
grep -q '+nftables-json' luci-app-wit-switch/Makefile
grep -q '+ebtables-legacy' luci-app-wit-switch/Makefile
grep -q '+kmod-sched-flower' luci-app-wit-switch/Makefile
grep -q '+lldpd' luci-app-wit-switch/Makefile
sh -n scripts/sdk-build.sh
sh -n scripts/sdk-entrypoint.sh
sh -n scripts/production-test.sh
sh -n scripts/deploy-package.sh
sh -n scripts/run-production.sh
sh -n scripts/ui-verify.sh

echo "==> rpcd list schema"
if [ -f /usr/share/libubox/jshn.sh ] && command -v jq >/dev/null 2>&1; then
	luci-app-wit-switch/root/usr/libexec/rpcd/wit-switch list | jq empty
	echo "  OK rpcd list"
else
	grep -q 'port_status' luci-app-wit-switch/root/usr/libexec/rpcd/wit-switch
	echo "  OK rpcd list (static check, no jshn on host)"
fi

echo "All validation checks passed."
