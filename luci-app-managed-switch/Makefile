# SPDX-License-Identifier: GPL-2.0-or-later
#
# luci-app-managed-switch — Managed switch UI for DSA-based OpenWrt devices
# Build targets: MediaTek (ramips/mt7621, mediatek/*) and Qualcomm IPQ (ipq40xx, ipq806x, qualcommax)
#

include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-managed-switch
PKG_VERSION:=1.0.0
PKG_RELEASE:=18
PKG_MAINTAINER:=witswitch contributors
PKG_LICENSE:=GPL-2.0-or-later

LUCI_TITLE:=Managed Switch (DSA)
LUCI_DESCRIPTION:=Switch-admin web interface for DSA switches on MediaTek \
	(ramips/mt7621, mediatek) and Qualcomm IPQ (ipq40xx, ipq806x, qualcommax) \
	platforms. VLAN management, port status, mirroring, STP, software QoS, \
	DHCP guard, IGMP snooping, and broadcast storm control. \
	Requires kernel DSA (not swconfig). Runtime: ip-bridge, tc, kmod-sched-core.

# Minimal build deps for SDK/CI; see BUILD.md for full runtime requirements on device.
LUCI_DEPENDS:=+luci-base +rpcd +ethtool +ip-bridge +tc-full \
	+kmod-sched-core +kmod-sched-act-police +kmod-sched-flower \
	+kmod-nft-bridge +nftables-json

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
