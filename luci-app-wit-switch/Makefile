# SPDX-License-Identifier: GPL-2.0-or-later
#
# luci-app-wit-switch — Wit-Switch UI for DSA-based OpenWrt devices (Wit Solutions)
# Build targets: MediaTek (ramips/mt7621, mediatek/*) and Qualcomm IPQ (ipq40xx, ipq806x, qualcommax)
#

include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-wit-switch
PKG_VERSION:=1.0.0
PKG_RELEASE:=26
PKG_MAINTAINER:=Wit Solutions <https://github.com/momothefox/witswitch>
PKG_LICENSE:=GPL-2.0-or-later

LUCI_TITLE:=Wit-Switch (DSA)
LUCI_DESCRIPTION:=Wit-Switch — switch-admin web interface for DSA switches on MediaTek \
	(ramips/mt7621, mediatek) and Qualcomm IPQ (ipq40xx, ipq806x, qualcommax) \
	platforms. VLAN management, port status, mirroring, STP, software QoS, \
	DHCP guard, IGMP snooping, broadcast storm control, and LLDP neighbors. \
	Requires kernel DSA (not swconfig).

# All runtime dependencies — auto-selected in menuconfig and installed by opkg.
#  luci-base, rpcd          LuCI + ubus backend
#  ethtool                  link modes / port stats
#  ip-bridge                bridge(8) VLAN tools
#  tc-full                  tc (mirror, QoS, storm); pulls kmod-sched-core
#  kmod-sched-core          clsact, matchall, mirred, HTB (explicit for menuconfig)
#  kmod-sched-act-police    QoS / storm rate limits
#  kmod-sched-flower        broadcast storm classifier
#  kmod-nft-bridge          DHCP guard (nftables bridge family)
#  nftables-json            nft userspace (required with kmod-nft-bridge)
#  ebtables-legacy          DHCP guard fallback when nft bridge is unavailable
#  lldpd                    LLDP neighbor discovery on switch ports
LUCI_DEPENDS:= \
	+luci-base \
	+rpcd \
	+ethtool \
	+ip-bridge \
	+tc-full \
	+kmod-sched-core \
	+kmod-sched-act-police \
	+kmod-sched-flower \
	+kmod-nft-bridge \
	+nftables-json \
	+ebtables-legacy \
	+lldpd

LUCI_PKGARCH:=all

# Support building as a standalone feed or from within the LuCI tree.
ifneq ($(wildcard $(TOPDIR)/feeds/luci/luci.mk),)
  include $(TOPDIR)/feeds/luci/luci.mk
else ifneq ($(wildcard $(CURDIR)/../../luci.mk),)
  include ../../luci.mk
else
  $(error luci.mk not found — run: ./scripts/feeds update luci)
endif

# call BuildPackage — luci.mk registers the package; comment required for feeds scan.mk
