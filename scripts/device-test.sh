#!/bin/sh
# Run on an OpenWrt DSA device with luci-app-managed-switch installed.
# Usage: ssh root@device 'sh -s' < scripts/device-test.sh
set -u

PASS=0
FAIL=0
BR=br-lan

ok()  { PASS=$((PASS+1)); echo "  PASS: $1"; }
bad() { FAIL=$((FAIL+1)); echo "  FAIL: $1"; }

check() {
	desc="$1"; shift
	if "$@"; then ok "$desc"; else bad "$desc"; fi
}

ubus_ok() {
	method="$1"; json="${2:-{}}"
	out=$(ubus call managed-switch "$method" "$json" 2>&1) || return 1
	echo "$out" | grep -q '"error"' && return 1
	return 0
}

port_admin_up() {
	ip link show dev "$1" 2>/dev/null | sed -n 's/.*<\([^>]*\)>.*/\1/p' | grep -qE '(^|,)UP($|,)'
}

echo "========== witswitch device test =========="

echo ">> Discovery"
check "get_config" ubus_ok get_config
check "port_status" ubus_ok port_status
check "security_caps" ubus_ok security_caps

echo ">> Port label"
check "port_label_set" ubus_ok port_label_set '{"port":"lan1","label":"test"}'
check "port_label readback" sh -c \
	'ubus call managed-switch port_status | jsonfilter -e @.ports.lan1.label | grep -q test'
ubus call managed-switch port_label_set '{"port":"lan1","label":""}' >/dev/null

echo ">> Port admin"
check "admin down" ubus_ok port_admin_set '{"port":"lan4","admin_up":false}'
check "admin down kernel" sh -c \
	'! ip link show dev lan4 | sed -n "s/.*<\([^>]*\)>.*/\1/p" | grep -qE "(^|,)UP($|,)"'
check "admin up" ubus_ok port_admin_set '{"port":"lan4","admin_up":true}'
check "admin up kernel" sh -c \
	'ip link show dev lan4 | sed -n "s/.*<\([^>]*\)>.*/\1/p" | grep -qE "(^|,)UP($|,)"'

echo ">> VLAN"
check "vlan_set" ubus_ok vlan_set \
	'{"bridge":"br-lan","vid":10,"tagged_ports":"lan2","access_ports":"lan1"}'
check "vlan_list" sh -c \
	'ubus call managed-switch vlan_list "{\"bridge\":\"br-lan\"}" | grep -q "br-lan_10"'
check "vlan_del" ubus_ok vlan_del '{"bridge":"br-lan","vid":10}'

echo ">> Isolation"
check "isolation on" ubus_ok isolation_set \
	'{"bridge":"br-lan","port":"lan2","isolated":true}'
check "isolation off" ubus_ok isolation_set \
	'{"bridge":"br-lan","port":"lan2","isolated":false}'

echo ">> Mirror"
check "mirror_set" ubus_ok mirror_set '{"source":"lan1","dest":"lan3","direction":"both"}'
check "mirror tc" sh -c 'tc filter show dev lan1 ingress | grep -q 49151'
check "mirror_del" ubus_ok mirror_del '{"source":"lan1"}'

echo ">> QoS"
check "qos_set" ubus_ok qos_set \
	'{"port":"lan1","rate_ingress":1000,"rate_egress":2000,"burst":32}'
check "qos tc" sh -c 'tc filter show dev lan1 ingress | grep -q 49152'
check "qos_del" ubus_ok qos_del '{"port":"lan1"}'

echo ">> STP"
check "stp enable" ubus_ok stp_set \
	'{"bridge":"br-lan","enabled":true,"priority":4096,"forward_delay":1500,"hello_time":200,"max_age":2000}'
check "stp sysfs" sh -c '[ "$(cat /sys/class/net/br-lan/bridge/stp_state)" = "1" ]'
check "stp disable" ubus_ok stp_set \
	'{"bridge":"br-lan","enabled":false,"priority":32768,"forward_delay":1500,"hello_time":200,"max_age":2000}'

echo ">> L2 Security"
check "dhcp_guard" ubus_ok dhcp_guard_set \
	'{"bridge":"br-lan","enabled":true,"trusted_ports":"wan"}'
check "nft rules" sh -c 'nft list table bridge witswitch 2>/dev/null | grep -q "udp sport 67"'
check "multicast" ubus_ok multicast_set \
	'{"bridge":"br-lan","snooping":true,"querier":false}'
check "storm" ubus_ok storm_set '{"port":"lan3","enabled":true,"rate_kbps":512}'
check "storm tc" sh -c 'tc filter show dev lan3 ingress | grep -q 49153'
check "apply" ubus_ok apply

echo ">> LLDP"
check "lldp_status" ubus_ok lldp_status
check "lldp_set enable" ubus_ok lldp_set '{"enabled":true,"tx_interval":30}'
check "lldp running" sh -c 'ubus call managed-switch lldp_status | jsonfilter -e @.running | grep -q true'
check "lldp_neighbors" ubus_ok lldp_neighbors
check "lldp_set disable" ubus_ok lldp_set '{"enabled":false,"tx_interval":30}'

echo ""
echo "========== $PASS passed, $FAIL failed =========="
[ "$FAIL" -eq 0 ] && exit 0 || exit 1
