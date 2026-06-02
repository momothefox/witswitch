#!/bin/sh
# Production-grade functional test — run ON DEVICE:
#   ssh root@device 'sh -s' < scripts/production-test.sh
# Covers every ubus feature individually, combined stack, and init.d persistence.
set -u

PASS=0
FAIL=0
SKIP=0
BR=br-lan
TEST_VLAN=2100
TEST_VLAN2=2101
MGMT_TEST=2102

ok()  { PASS=$((PASS+1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1"; }
skip(){ SKIP=$((SKIP+1)); echo "  SKIP: $1"; }

check() {
	desc="$1"; shift
	if "$@"; then ok "$desc"; else bad "$desc"; fi
}

ubus_ok() {
	method="$1"; json="${2:-{}}"
	out=$(ubus call managed-switch "$method" "$json" 2>&1) || { echo "    $out"; return 1; }
	echo "$out" | grep -q '"error"' && { echo "    $out"; return 1; }
	return 0
}

port_admin_up() {
	ip link show dev "$1" 2>/dev/null | sed -n 's/.*<\([^>]*\)>.*/\1/p' | grep -qE '(^|,)UP($|,)'
}

tc_has() {
	dev="$1"; pref="$2"
	tc filter show dev "$dev" ingress 2>/dev/null | grep -q "pref $pref "
}

cleanup_all() {
	echo ">> Cleanup (restore safe defaults)"
	ubus call managed-switch vlan_del "{\"bridge\":\"$BR\",\"vid\":$TEST_VLAN}" >/dev/null 2>&1 || true
	ubus call managed-switch vlan_del "{\"bridge\":\"$BR\",\"vid\":$TEST_VLAN2}" >/dev/null 2>&1 || true
	ubus call managed-switch vlan_del "{\"bridge\":\"$BR\",\"vid\":$MGMT_TEST}" >/dev/null 2>&1 || true
	ubus call managed-switch mirror_del '{"source":"lan1"}' >/dev/null 2>&1 || true
	ubus call managed-switch mirror_del '{"source":"lan2"}' >/dev/null 2>&1 || true
	ubus call managed-switch qos_del '{"port":"lan1"}' >/dev/null 2>&1 || true
	ubus call managed-switch qos_del '{"port":"lan2"}' >/dev/null 2>&1 || true
	ubus call managed-switch isolation_set "{\"bridge\":\"$BR\",\"port\":\"lan2\",\"isolated\":false}" >/dev/null 2>&1 || true
	ubus call managed-switch isolation_set "{\"bridge\":\"$BR\",\"port\":\"lan3\",\"isolated\":false}" >/dev/null 2>&1 || true
	ubus call managed-switch dhcp_guard_set "{\"bridge\":\"$BR\",\"enabled\":false,\"trusted_ports\":\"\"}" >/dev/null 2>&1 || true
	ubus call managed-switch multicast_set "{\"bridge\":\"$BR\",\"snooping\":false,\"querier\":false}" >/dev/null 2>&1 || true
	ubus call managed-switch storm_set '{"port":"lan3","enabled":false,"rate_kbps":512}' >/dev/null 2>&1 || true
	ubus call managed-switch lldp_set '{"enabled":false,"tx_interval":30}' >/dev/null 2>&1 || true
	ubus call managed-switch stp_set "{\"bridge\":\"$BR\",\"enabled\":false,\"priority\":32768,\"forward_delay\":1500,\"hello_time\":200,\"max_age\":2000}" >/dev/null 2>&1 || true
	ubus call managed-switch port_label_set '{"port":"lan1","label":""}' >/dev/null 2>&1 || true
	ubus call managed-switch port_admin_set '{"port":"lan4","admin_up":true}' >/dev/null 2>&1 || true
	ubus call managed-switch set_config "{\"bridge\":\"$BR\"}" >/dev/null 2>&1 || true
	uci -q delete managed-switch.settings.mgmt_vlan 2>/dev/null || true
	uci commit managed-switch 2>/dev/null || true
	ubus call managed-switch apply >/dev/null 2>&1 || true
}

trap cleanup_all EXIT

echo "========== witswitch PRODUCTION TEST =========="
echo "Target: $(ubus call managed-switch get_config 2>/dev/null | jsonfilter -e @.target 2>/dev/null || echo unknown)"
echo "Family: $(ubus call managed-switch get_config 2>/dev/null | jsonfilter -e @.switch_family 2>/dev/null || echo unknown)"
echo ""

echo ">> 1. Package & LuCI assets"
check "managed-switch rpcd" test -x /usr/libexec/rpcd/managed-switch
check "platform.sh" test -f /usr/share/witswitch/platform.sh
check "security.sh" test -f /usr/share/witswitch/security.sh
check "lldp.sh" test -f /usr/share/witswitch/lldp.sh
check "init.d managed-switch" test -x /etc/init.d/managed-switch
check "LuCI menu" test -f /usr/share/luci/menu.d/luci-app-managed-switch.json
check "LuCI view JS" test -f /www/luci-static/resources/view/network/managed_switch.js
check "JS how-to sections" grep -q ms-section-help /www/luci-static/resources/view/network/managed_switch.js
check "lldpd installed" opkg list-installed lldpd
if opkg info luci-app-managed-switch 2>/dev/null | grep Depends | grep -q lldpd; then
	ok "IPK Depends lldpd"
elif opkg list-installed lldpd 2>/dev/null | grep -q .; then
	ok "lldpd present (deploy path)"
else
	bad "lldpd missing"
fi

echo ">> 2. Read-only ubus (LuCI load chain)"
for m in get_config port_status port_list bridges_list mirror_list qos_list stp_status \
	security_caps lldp_status lldp_neighbors; do
	check "list: $m" ubus_ok "$m"
done
check "vlan_list" ubus_ok vlan_list "{\"bridge\":\"$BR\"}"
check "isolation_list" ubus_ok isolation_list "{\"bridge\":\"$BR\"}"
check "dhcp_guard_get" ubus_ok dhcp_guard_get "{\"bridge\":\"$BR\"}"
check "multicast_get" ubus_ok multicast_get "{\"bridge\":\"$BR\"}"
check "storm_list" ubus_ok storm_list

echo ">> 3. Settings"
check "set_config mgmt_vlan" ubus_ok set_config "{\"bridge\":\"$BR\",\"mgmt_vlan\":$MGMT_TEST}"
check "mgmt_vlan readback" sh -c \
	"ubus call managed-switch get_config | jsonfilter -e @.mgmt_vlan | grep -qx $MGMT_TEST"
check "clear mgmt_vlan" sh -c 'uci -q delete managed-switch.settings.mgmt_vlan 2>/dev/null; uci commit managed-switch; ubus call managed-switch get_config | jsonfilter -e @.mgmt_vlan | grep -q "^$"'

echo ">> 4. Port labels"
check "port_label_set" ubus_ok port_label_set '{"port":"lan1","label":"prod-test"}'
check "port_label readback" sh -c \
	'ubus call managed-switch port_status | jsonfilter -e @.ports.lan1.label | grep -q prod-test'
check "port_label clear" ubus_ok port_label_set '{"port":"lan1","label":""}'

echo ">> 5. Port admin"
check "admin down lan4" ubus_ok port_admin_set '{"port":"lan4","admin_up":false}'
check "admin down kernel" sh -c \
	'! ip link show dev lan4 | sed -n "s/.*<\([^>]*\)>.*/\1/p" | grep -qE "(^|,)UP($|,)"'
check "admin up lan4" ubus_ok port_admin_set '{"port":"lan4","admin_up":true}'
check "admin up kernel" sh -c \
	'ip link show dev lan4 | sed -n "s/.*<\([^>]*\)>.*/\1/p" | grep -qE "(^|,)UP($|,)"'

echo ">> 6. VLAN (individual)"
check "vlan_set access+trunk" ubus_ok vlan_set \
	"{\"bridge\":\"$BR\",\"vid\":$TEST_VLAN,\"tagged_ports\":\"lan2\",\"access_ports\":\"lan1\"}"
check "vlan_list has vid" sh -c \
	"ubus call managed-switch vlan_list '{\"bridge\":\"$BR\"}' | jsonfilter -e '@.vlans.*.vid' | grep -qx $TEST_VLAN"
check "vlan_set second" ubus_ok vlan_set \
	"{\"bridge\":\"$BR\",\"vid\":$TEST_VLAN2,\"tagged_ports\":\"lan3 wan\",\"access_ports\":\"\"}"
check "vlan_del first" ubus_ok vlan_del "{\"bridge\":\"$BR\",\"vid\":$TEST_VLAN}"

echo ">> 7. Port isolation"
check "isolation on lan2" ubus_ok isolation_set "{\"bridge\":\"$BR\",\"port\":\"lan2\",\"isolated\":true}"
check "isolation list" sh -c \
	"ubus call managed-switch isolation_list '{\"bridge\":\"$BR\"}' | jsonfilter -e '@.ports.lan2.isolated' | grep -q true"
check "isolation off lan2" ubus_ok isolation_set "{\"bridge\":\"$BR\",\"port\":\"lan2\",\"isolated\":false}"

echo ">> 8. Port mirroring (each direction)"
check "mirror both" ubus_ok mirror_set '{"source":"lan1","dest":"lan4","direction":"both"}'
check "mirror tc both" tc_has lan1 49151
check "mirror ingress" ubus_ok mirror_set '{"source":"lan2","dest":"lan3","direction":"ingress"}'
check "mirror tc ingress" tc_has lan2 49151
check "mirror egress" ubus_ok mirror_set '{"source":"lan2","dest":"lan3","direction":"egress"}'
check "mirror del lan1" ubus_ok mirror_del '{"source":"lan1"}'
check "mirror del lan2" ubus_ok mirror_del '{"source":"lan2"}'

echo ">> 9. QoS (ingress / egress / both)"
check "qos both" ubus_ok qos_set '{"port":"lan1","rate_ingress":1000,"rate_egress":2000,"burst":32}'
check "qos tc both" tc_has lan1 49152
check "qos ingress only" ubus_ok qos_set '{"port":"lan2","rate_ingress":500,"rate_egress":0,"burst":16}'
check "qos tc ingress" tc_has lan2 49152
check "qos del lan1" ubus_ok qos_del '{"port":"lan1"}'
check "qos del lan2" ubus_ok qos_del '{"port":"lan2"}'

echo ">> 10. STP"
check "stp enable" ubus_ok stp_set \
	"{\"bridge\":\"$BR\",\"enabled\":true,\"priority\":4096,\"forward_delay\":1500,\"hello_time\":200,\"max_age\":2000}"
check "stp sysfs on" sh -c '[ "$(cat /sys/class/net/br-lan/bridge/stp_state 2>/dev/null)" = "1" ]'
check "stp disable" ubus_ok stp_set \
	"{\"bridge\":\"$BR\",\"enabled\":false,\"priority\":32768,\"forward_delay\":1500,\"hello_time\":200,\"max_age\":2000}"

echo ">> 11. L2 security (individual)"
check "dhcp_guard on" ubus_ok dhcp_guard_set "{\"bridge\":\"$BR\",\"enabled\":true,\"trusted_ports\":\"wan\"}"
if nft list table bridge witswitch 2>/dev/null | grep -q 'udp sport 67'; then
	ok "dhcp_guard nft rules"
elif ebtables-legacy -L FORWARD 2>/dev/null | grep -q 67; then
	ok "dhcp_guard ebtables rules"
else
	bad "dhcp_guard rules present"
fi
check "dhcp_guard_get" sh -c \
	"ubus call managed-switch dhcp_guard_get '{\"bridge\":\"$BR\"}' | jsonfilter -e @.enabled | grep -q true"
check "multicast snooping" ubus_ok multicast_set "{\"bridge\":\"$BR\",\"snooping\":true,\"querier\":false}"
check "multicast sysfs" sh -c '[ "$(cat /sys/class/net/br-lan/bridge/multicast_snooping 2>/dev/null)" = "1" ]'
check "storm enable" ubus_ok storm_set '{"port":"lan3","enabled":true,"rate_kbps":256}'
check "storm tc" tc_has lan3 49153
check "storm disable" ubus_ok storm_set '{"port":"lan3","enabled":false,"rate_kbps":512}'

echo ">> 12. LLDP"
check "lldp enable" ubus_ok lldp_set '{"enabled":true,"tx_interval":15}'
check "lldp running" sh -c 'ubus call managed-switch lldp_status | jsonfilter -e @.running | grep -q true'
check "lldp_neighbors" ubus_ok lldp_neighbors
check "lldp interval" ubus_ok lldp_set '{"enabled":true,"tx_interval":30}'
check "lldp disable" ubus_ok lldp_set '{"enabled":false,"tx_interval":30}'

echo ">> 13. Combined stack (all features together)"
check "combo vlan" ubus_ok vlan_set \
	"{\"bridge\":\"$BR\",\"vid\":$TEST_VLAN,\"tagged_ports\":\"lan2 wan\",\"access_ports\":\"lan1\"}"
check "combo isolation" ubus_ok isolation_set "{\"bridge\":\"$BR\",\"port\":\"lan3\",\"isolated\":true}"
check "combo mirror" ubus_ok mirror_set '{"source":"lan1","dest":"lan4","direction":"both"}'
check "combo qos" ubus_ok qos_set '{"port":"lan2","rate_ingress":800,"rate_egress":1200,"burst":32}'
check "combo dhcp" ubus_ok dhcp_guard_set "{\"bridge\":\"$BR\",\"enabled\":true,\"trusted_ports\":\"wan\"}"
check "combo multicast" ubus_ok multicast_set "{\"bridge\":\"$BR\",\"snooping\":true,\"querier\":false}"
check "combo storm" ubus_ok storm_set '{"port":"lan3","enabled":true,"rate_kbps":512}'
check "combo lldp" ubus_ok lldp_set '{"enabled":true,"tx_interval":30}'
check "combo stp" ubus_ok stp_set \
	"{\"bridge\":\"$BR\",\"enabled\":true,\"priority\":8192,\"forward_delay\":1500,\"hello_time\":200,\"max_age\":2000}"
check "combo label" ubus_ok port_label_set '{"port":"lan1","label":"combo-uplink"}'
check "combo apply" ubus_ok apply
sleep 3
check "combo mirror tc" tc_has lan1 49151
check "combo qos tc" tc_has lan2 49152
check "combo storm tc" tc_has lan3 49153
_i=0
while [ "$_i" -lt 10 ]; do
	ubus call managed-switch lldp_status 2>/dev/null | jsonfilter -e @.running | grep -q true && break
	_i=$((_i + 1))
	sleep 1
done
check "combo lldp run" sh -c 'ubus call managed-switch lldp_status | jsonfilter -e @.running | grep -q true'
check "combo stp on" sh -c '[ "$(cat /sys/class/net/br-lan/bridge/stp_state 2>/dev/null)" = "1" ]'

echo ">> 14. Persistence (/etc/init.d/managed-switch restart)"
/etc/init.d/managed-switch restart
sleep 2
check "persist mirror" tc_has lan1 49151
check "persist qos" tc_has lan2 49152
check "persist storm" tc_has lan3 49153
check "persist lldp" sh -c 'ubus call managed-switch lldp_status | jsonfilter -e @.running | grep -q true'
check "persist label" sh -c \
	'ubus call managed-switch port_status | jsonfilter -e @.ports.lan1.label | grep -q combo-uplink'
check "persist vlan" sh -c \
	"ubus call managed-switch vlan_list '{\"bridge\":\"$BR\"}' | jsonfilter -e '@.vlans.*.vid' | grep -qx $TEST_VLAN"

if [ "${REBOOT_TEST:-0}" = "1" ]; then
	echo ">> 15. Reboot persistence (REBOOT_TEST=1)"
	reboot
fi

echo ""
echo "========== $PASS passed, $FAIL failed, $SKIP skipped =========="
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
