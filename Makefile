# SPDX-License-Identifier: GPL-2.0-or-later
#
# luci-app-managed-switch — Managed switch UI for DSA-based OpenWrt devices
# Build targets: MediaTek (ramips/mt7621, mediatek/*) and Qualcomm IPQ (ipq40xx, ipq806x, qualcommax)
#

include $(TOPDIR)/rules.mk

PKG_NAME:=luci-app-managed-switch
PKG_VERSION:=1.0.0
PKG_RELEASE:=2
PKG_MAINTAINER:=witswitch contributors
PKG_LICENSE:=GPL-2.0-or-later

LUCI_TITLE:=Managed Switch (DSA)
LUCI_DESCRIPTION:=Switch-admin web interface for DSA switches on MediaTek and \
	Qualcomm IPQ platforms. VLAN management, port status, mirroring, STP, \
	and software QoS. Requires kernel DSA (not swconfig).

# Only offer the package on OpenWrt targets that ship DSA switch drivers for MT/IPQ.
WITSWITCH_TARGET_DEPENDS:=@(TARGET_mediatek||TARGET_ramips||TARGET_ipq40xx||TARGET_ipq806x||TARGET_qualcommax)

LUCI_DEPENDS:=+luci-base +rpcd +rpcd-mod-uci \
	+kmod-bridge +kmod-sched +kmod-sched-act-mirred \
	+ip-bridge +tc +ethtool \
	$(WITSWITCH_TARGET_DEPENDS)

LUCI_PKGARCH:=all

# Support building as a standalone feed or from within the LuCI tree.
ifneq ($(wildcard $(TOPDIR)/feeds/luci/luci.mk),)
  include $(TOPDIR)/feeds/luci/luci.mk
else ifneq ($(wildcard $(CURDIR)/../../luci.mk),)
  include ../../luci.mk
else
  $(error luci.mk not found — run: ./scripts/feeds update luci)
endif

# call BuildPackage - OpenWrt buildroot recipe
$(eval $(call BuildPackage,$(PKG_NAME)))
