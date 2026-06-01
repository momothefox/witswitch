# Agent instructions

This repo builds **luci-app-managed-switch** — a LuCI web UI for DSA-based OpenWrt devices (MediaTek, Qualcomm IPQ).

## Start here

1. Read [`.cursor/DEV.md`](.cursor/DEV.md) for architecture, phases, and checklist.
2. Follow rules in [`.cursor/rules/`](.cursor/rules/) — they apply automatically in Cursor.

## Current state

## Current state

Phase 0 + Phase 1 MVP done (CI, VLAN matrix, safe apply). **Product goal:** one app controls all DSA switch L2 options — Phase 2 LuCI tabs next (mirror/QoS/STP already in rpcd). See [BUILD.md](BUILD.md) and capability table in [`.cursor/DEV.md`](.cursor/DEV.md).

## Priority order

1. **Test r8** on IPQ806x (VLAN add/delete/reboot)
2. **Phase 2 LuCI tabs** — Mirror, QoS, STP, port labels (complete in-app switch control)
3. Port isolation + ethtool link/stats where supported
4. MT7621 hardware validation
5. Phase 3 only on request (802.1X, IGMP, LLDP, ASIC features)

## Do not

- Persist VLANs with runtime `bridge vlan` only
- Add 802.1X or ASIC features without explicit request
- Create git commits unless asked
