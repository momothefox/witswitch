#!/bin/sh
# Platform helpers for MediaTek and Qualcomm IPQ DSA targets.

# OpenWrt target tuple, e.g. ramips/mt7621 or ipq806x/generic
witswitch_openwrt_target() {
	local board subtarget

	if [ -r /etc/openwrt_release ]; then
		. /etc/openwrt_release
		[ -n "$DISTRIB_TARGET" ] && echo "$DISTRIB_TARGET" && return 0
	fi

	if [ -r /tmp/sysinfo/board_name ]; then
		board=$(cat /tmp/sysinfo/board_name 2>/dev/null)
		[ -n "$board" ] && echo "$board" && return 0
	fi

	echo "unknown"
}

# Switch silicon family: mtk | qca | unknown
witswitch_switch_family() {
	local target

	target=$(witswitch_openwrt_target)
	case "$target" in
		mediatek/*|ramips/*) echo "mtk" ;;
		ipq40xx/*|ipq806x/*|qualcommax/*) echo "qca" ;;
		*) witswitch_switch_family_probe ;;
	esac
}

witswitch_switch_family_probe() {
	local driver

	driver=$(witswitch_dsa_driver)
	case "$driver" in
		mt7530|mt7530-mdio|mt7531*) echo "mtk" ;;
		qca8k*) echo "qca" ;;
		*) echo "unknown" ;;
	esac
}

# DSA driver module name when detectable
witswitch_dsa_driver() {
	local port driver link

	for port in /sys/class/net/*/; do
		port=$(basename "$port")
		case "$port" in
			lo|br-*|wlan*|sit*|ip6*|teql*|ifb*|gre*|tunl*) continue ;;
		esac
		[ -e "/sys/class/net/$port/dsa/master" ] || continue
		link=$(readlink "/sys/class/net/$port/device/driver" 2>/dev/null) || continue
		driver=$(basename "$link")
		[ -n "$driver" ] && echo "$driver" && return 0
	done

	for driver in /sys/bus/platform/drivers/mt7530* /sys/bus/platform/drivers/qca8k*; do
		[ -d "$driver" ] || continue
		basename "$driver"
		return 0
	done

	echo "unknown"
}

# Return 0 when running on a supported MT/IPQ OpenWrt target
witswitch_target_supported() {
	local target family

	target=$(witswitch_openwrt_target)
	case "$target" in
		mediatek/*|ramips/*|ipq40xx/*|ipq806x/*|qualcommax/*)
			return 0
			;;
	esac

	family=$(witswitch_switch_family_probe)
	[ "$family" = "mtk" ] || [ "$family" = "qca" ]
}

# Human-readable platform label for UI
witswitch_platform_label() {
	local family target driver

	family=$(witswitch_switch_family)
	target=$(witswitch_openwrt_target)
	driver=$(witswitch_dsa_driver)

	case "$family" in
		mtk) printf 'MediaTek DSA (%s, %s)' "$target" "$driver" ;;
		qca) printf 'Qualcomm IPQ DSA (%s, %s)' "$target" "$driver" ;;
		*) printf 'Unknown DSA (%s, %s)' "$target" "$driver" ;;
	esac
}
