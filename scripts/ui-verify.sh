#!/bin/sh
# LuCI Managed Switch UI verification — read + write RPC smoke test.
# Usage: ssh root@device 'sh -s' < scripts/ui-verify.sh
set -u

PASS=0
FAIL=0
BR=br-lan
TEST_VLAN=3999

ok()  { PASS=$((PASS+1)); echo "  OK: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1"; }

rpc() {
	method="$1"
	json="${2:-{}}"
	out=$(ubus call managed-switch "$method" "$json" 2>&1) || { echo "$out"; return 1; }
	echo "$out" | grep -q '"error"' && { echo "$out"; return 1; }
	echo "$out"
	return 0
}

first_port() {
	rpc port_list | jsonfilter -e '@.ports[@].name' 2>/dev/null | head -1
}

echo "========== LuCI load() RPC chain =========="
echo "Target: $(rpc get_config | jsonfilter -e @.target 2>/dev/null || echo unknown)"
echo ""

for m in get_config port_status port_list bridges_list mirror_list qos_list stp_status; do
	rpc "$m" >/dev/null && ok "load: $m" || bad "load: $m"
done
rpc vlan_list "{\"bridge\":\"$BR\"}" >/dev/null && ok "load: vlan_list" || bad "load: vlan_list"
rpc isolation_list "{\"bridge\":\"$BR\"}" >/dev/null && ok "load: isolation_list" || bad "load: isolation_list"
rpc security_caps >/dev/null && ok "load: security_caps" || bad "load: security_caps"
rpc dhcp_guard_get "{\"bridge\":\"$BR\"}" >/dev/null && ok "load: dhcp_guard_get" || bad "load: dhcp_guard_get"
rpc multicast_get "{\"bridge\":\"$BR\"}" >/dev/null && ok "load: multicast_get" || bad "load: multicast_get"
rpc storm_list >/dev/null && ok "load: storm_list" || bad "load: storm_list"
rpc lldp_status >/dev/null && ok "load: lldp_status" || bad "load: lldp_status"
rpc lldp_neighbors >/dev/null && ok "load: lldp_neighbors" || bad "load: lldp_neighbors"

echo ""
echo ">> LuCI assets"
[ -f /www/luci-static/resources/view/network/managed_switch.js ] || bad "managed_switch.js missing"
for sec in renderPortTable renderPortLabelsSection renderPortControlSection \
	renderVlanMatrix renderMirrorSection renderQosSection renderIsolationSection \
	renderSecuritySection renderLldpSection renderStpSection; do
	grep -q "$sec" /www/luci-static/resources/view/network/managed_switch.js 2>/dev/null && \
		ok "JS: $sec" || bad "JS: $sec"
done
grep -q 'ms-section-help' /www/luci-static/resources/view/network/managed_switch.js 2>/dev/null && \
	ok "JS: section how-to" || bad "JS: section how-to"
[ -f /usr/share/luci/menu.d/luci-app-managed-switch.json ] && ok "LuCI menu" || bad "LuCI menu"

echo ""
echo ">> Package deps"
opkg list-installed luci-app-managed-switch 2>/dev/null | grep -q . && ok "package installed" || bad "package missing"
opkg list-installed lldpd 2>/dev/null | grep -q . && ok "lldpd installed" || bad "lldpd missing"
if opkg info luci-app-managed-switch 2>/dev/null | grep Depends | grep -q lldpd; then
	ok "IPK Depends: lldpd"
elif opkg list-installed lldpd 2>/dev/null | grep -q .; then
	ok "lldpd present (deploy path; install r24+ IPK for opkg meta)"
else
	bad "IPK Depends: lldpd"
fi

PORT=$(first_port)
[ -n "$PORT" ] || { bad "no switch port found"; PORT=lan1; }

echo ""
echo ">> UI write RPCs (port=$PORT)"
# Port label round-trip
rpc port_label_set "{\"port\":\"$PORT\",\"label\":\"ui-test\"}" >/dev/null && ok "port_label_set" || bad "port_label_set"
rpc port_label_set "{\"port\":\"$PORT\",\"label\":\"\"}" >/dev/null && ok "port_label_clear" || bad "port_label_clear"

# LLDP toggle round-trip
ENABLED=$(rpc lldp_status | jsonfilter -e @.enabled 2>/dev/null || echo 0)
if [ "$ENABLED" = "1" ]; then
	rpc lldp_set '{"enabled":0}' >/dev/null && ok "lldp_set disable" || bad "lldp_set disable"
	rpc lldp_set '{"enabled":1}' >/dev/null && ok "lldp_set enable" || bad "lldp_set enable"
else
	rpc lldp_set '{"enabled":1}' >/dev/null && ok "lldp_set enable" || bad "lldp_set enable"
	rpc lldp_set '{"enabled":0}' >/dev/null && ok "lldp_set disable" || bad "lldp_set disable"
fi

# VLAN add/delete (UI Add VLAN / Remove)
rpc vlan_set "{\"bridge\":\"$BR\",\"vid\":$TEST_VLAN,\"access_ports\":\"$PORT\",\"tagged_ports\":\"\"}" >/dev/null && \
	ok "vlan_set add" || bad "vlan_set add"
rpc vlan_list "{\"bridge\":\"$BR\"}" | jsonfilter -e "@.vlans.*.vid" 2>/dev/null | grep -qx "$TEST_VLAN" && \
	ok "vlan_list has test vid" || bad "vlan_list missing test vid"
rpc vlan_del "{\"bridge\":\"$BR\",\"vid\":$TEST_VLAN}" >/dev/null && ok "vlan_del" || bad "vlan_del"

# STP read (toggle avoided — can disrupt bridge)
rpc stp_status >/dev/null && ok "stp_status (read-only)" || bad "stp_status"

echo ""
echo "========== $PASS passed, $FAIL failed =========="
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
