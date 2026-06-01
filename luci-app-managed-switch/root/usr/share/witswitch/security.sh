#!/bin/sh
# Software L2 security helpers (driver-agnostic): DHCP guard, IGMP snooping, storm control.

WITSWITCH_NFT_TABLE=witswitch
MS_TC_STORM_PREF=49153
EBTABLES_DHCP_CHAIN=WITSWITCH-DHCP-GUARD

security_has_nft_bridge() {
	command -v nft >/dev/null 2>&1 || return 1
	nft add table bridge "${WITSWITCH_NFT_TABLE}_probe" 2>/dev/null || return 1
	nft delete table bridge "${WITSWITCH_NFT_TABLE}_probe" 2>/dev/null
	return 0
}

security_has_ebtables() {
	command -v ebtables >/dev/null 2>&1 || command -v ebtables-legacy >/dev/null 2>&1
}

security_ebtables_cmd() {
	if command -v ebtables >/dev/null 2>&1; then
		echo ebtables
	elif command -v ebtables-legacy >/dev/null 2>&1; then
		echo ebtables-legacy
	elif command -v ebtables-nft >/dev/null 2>&1; then
		echo ebtables-nft
	fi
}

security_has_igmp_sysfs() {
	[ -f "/sys/class/net/${1:-br-lan}/bridge/multicast_snooping" ]
}

security_has_storm_flower() {
	if [ -d /sys/module/cls_flower ] || grep -q cls_flower /proc/modules 2>/dev/null; then
		return 0
	fi
	tc filter add dev lo ingress protocol all pref 65534 \
		flower dst_mac ff:ff:ff:ff:ff:ff action drop 2>/dev/null || return 1
	tc filter del dev lo ingress pref 65534 2>/dev/null
}

security_dhcp_backend() {
	if security_has_nft_bridge; then
		echo nft
	elif security_has_ebtables; then
		echo ebtables
	else
		echo none
	fi
}

security_caps() {
	local bridge="${1:-br-lan}"
	local dhcp_backend storm

	dhcp_backend=$(security_dhcp_backend)

	if security_has_storm_flower; then
		storm=flower
	else
		storm=none
	fi

	echo "dhcp_guard=${dhcp_backend}"
	echo "igmp_snooping=$(security_has_igmp_sysfs "$bridge" && echo yes || echo no)"
	echo "storm_control=${storm}"
}

security_port_in_list() {
	local port="$1"
	local list="$2"
	local item

	for item in $list; do
		[ "$item" = "$port" ] && return 0
	done
	return 1
}

dhcp_guard_clear() {
	nft delete table bridge "$WITSWITCH_NFT_TABLE" 2>/dev/null

	if security_has_ebtables; then
		local ebt
		ebt=$(security_ebtables_cmd)
		"$ebt" -D FORWARD -j "$EBTABLES_DHCP_CHAIN" 2>/dev/null
		"$ebt" -F "$EBTABLES_DHCP_CHAIN" 2>/dev/null
		"$ebt" -X "$EBTABLES_DHCP_CHAIN" 2>/dev/null
	fi
}

dhcp_guard_apply() {
	local bridge="$1" enabled="$2" trusted="$3"
	local backend port

	dhcp_guard_clear
	[ "$enabled" = "1" ] || return 0

	backend=$(security_dhcp_backend)
	[ "$backend" != "none" ] || return 1

	if [ "$backend" = "nft" ]; then
		nft add table bridge "$WITSWITCH_NFT_TABLE" 2>/dev/null || return 1
		nft add chain bridge "$WITSWITCH_NFT_TABLE" forward \
			'{ type filter hook forward priority -500; policy accept; }' 2>/dev/null || return 1

		for port in $(get_ports); do
			security_port_in_list "$port" "$trusted" && continue
			nft add rule bridge "$WITSWITCH_NFT_TABLE" forward \
				iifname "$port" meta l4proto udp udp sport 67 counter drop 2>/dev/null
			nft add rule bridge "$WITSWITCH_NFT_TABLE" forward \
				iifname "$port" meta l4proto udp udp sport 547 counter drop 2>/dev/null
		done
		return 0
	fi

	local ebt
	ebt=$(security_ebtables_cmd)
	"$ebt" -N "$EBTABLES_DHCP_CHAIN" 2>/dev/null
	"$ebt" -F "$EBTABLES_DHCP_CHAIN" 2>/dev/null
	"$ebt" -D FORWARD -j "$EBTABLES_DHCP_CHAIN" 2>/dev/null
	"$ebt" -A FORWARD -j "$EBTABLES_DHCP_CHAIN" 2>/dev/null

	for port in $(get_ports); do
		security_port_in_list "$port" "$trusted" && continue
		"$ebt" -A "$EBTABLES_DHCP_CHAIN" -i "$port" -p IPv4 --ip-proto udp --ip-sport 67 -j DROP 2>/dev/null
		"$ebt" -A "$EBTABLES_DHCP_CHAIN" -i "$port" -p IPv6 --ip6-proto udp --ip6-sport 547 -j DROP 2>/dev/null
	done
}

bridge_multicast_path() {
	local bridge="$1" key="$2"
	echo "/sys/class/net/${bridge}/bridge/${key}"
}

multicast_read() {
	local bridge="$1" path
	local snooping=0 querier=0

	path=$(bridge_multicast_path "$bridge" multicast_snooping)
	[ -f "$path" ] && snooping=$(cat "$path" 2>/dev/null || echo 0)

	path=$(bridge_multicast_path "$bridge" multicast_querier)
	[ -f "$path" ] && querier=$(cat "$path" 2>/dev/null || echo 0)

	echo "$snooping $querier"
}

multicast_apply() {
	local bridge="$1" snooping="$2" querier="$3"
	local path

	path=$(bridge_multicast_path "$bridge" multicast_snooping)
	[ -f "$path" ] || return 1

	if [ "$snooping" = "1" ]; then
		echo 1 > "$path"
	else
		echo 0 > "$path"
	fi

	path=$(bridge_multicast_path "$bridge" multicast_querier)
	[ -f "$path" ] || return 0

	if [ "$querier" = "1" ]; then
		echo 1 > "$path"
	else
		echo 0 > "$path"
	fi
}

storm_clear_port() {
	local port="$1"
	tc filter del dev "$port" ingress pref "$MS_TC_STORM_PREF" 2>/dev/null
}

tc_ensure_clsact() {
	local dev="$1"
	tc qdisc show dev "$dev" 2>/dev/null | grep -q clsact && return 0
	tc qdisc add dev "$dev" clsact 2>/dev/null
}

storm_apply_port() {
	local port="$1" enabled="$2" rate_kbps="$3"

	storm_clear_port "$port"
	[ "$enabled" = "1" ] || return 0
	[ -n "$rate_kbps" ] && [ "$rate_kbps" -gt 0 ] 2>/dev/null || return 1
	[ -d "/sys/class/net/$port" ] || return 1

	if security_has_storm_flower; then
		tc_ensure_clsact "$port"
		tc filter add dev "$port" ingress protocol all pref "$MS_TC_STORM_PREF" \
			flower dst_mac ff:ff:ff:ff:ff:ff \
			action police rate "${rate_kbps}kbit" burst 32k drop 2>/dev/null && return 0
	fi

	return 1
}

storm_apply_all() {
	local section port enabled rate
	for section in $(uci -X show managed-switch 2>/dev/null | sed -n 's/^managed-switch\.\([^.=]*\)=storm$/\1/p'); do
		port=$(uci -q get managed-switch.$section.port 2>/dev/null)
		enabled=$(uci -q get managed-switch.$section.enabled 2>/dev/null)
		rate=$(uci -q get managed-switch.$section.rate_kbps 2>/dev/null)
		[ -n "$port" ] || continue
		storm_apply_port "$port" "${enabled:-0}" "${rate:-512}"
	done
}

storm_clear_all() {
	local port
	for port in $(get_ports); do
		storm_clear_port "$port"
	done
}

apply_dhcp_guard() {
	local section bridge enabled trusted_list port
	for section in $(uci -X show managed-switch 2>/dev/null | sed -n 's/^managed-switch\.\([^.=]*\)=dhcp_guard$/\1/p'); do
		bridge=$(uci -q get managed-switch.$section.bridge 2>/dev/null)
		enabled=$(uci -q get managed-switch.$section.enabled 2>/dev/null)
		[ -n "$bridge" ] || continue

		trusted_list=""
		for port in $(uci -q show managed-switch.$section 2>/dev/null | sed -n "s/^managed-switch\.${section}\.trusted_port='\\(.*\\)'$/\\1/p"); do
			trusted_list="$trusted_list $port"
		done

		dhcp_guard_apply "$bridge" "${enabled:-0}" "$trusted_list"
		return 0
	done
	dhcp_guard_clear
}

apply_multicast() {
	local section bridge snooping querier
	for section in $(uci -X show managed-switch 2>/dev/null | sed -n 's/^managed-switch\.\([^.=]*\)=multicast$/\1/p'); do
		bridge=$(uci -q get managed-switch.$section.bridge 2>/dev/null)
		snooping=$(uci -q get managed-switch.$section.snooping 2>/dev/null)
		querier=$(uci -q get managed-switch.$section.querier 2>/dev/null)
		[ -n "$bridge" ] || continue
		multicast_apply "$bridge" "${snooping:-0}" "${querier:-0}"
	done
}

apply_security() {
	apply_dhcp_guard
	apply_multicast
	storm_apply_all
}
