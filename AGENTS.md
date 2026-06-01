# Agent instructions

This repo builds **luci-app-managed-switch** — a LuCI web UI for DSA-based OpenWrt devices (MediaTek, Qualcomm IPQ).

## Start here

1. Read [`.cursor/DEV.md`](.cursor/DEV.md) for architecture, phases, and checklist.
2. Follow rules in [`.cursor/rules/`](.cursor/rules/) — they apply automatically in Cursor.

## Current state

Phase 0 foundation is in place. Package is gated to MT/IPQ OpenWrt targets (ramips, mediatek, ipq40xx, ipq806x, qualcommax). See [BUILD.md](BUILD.md).

## Priority order

1. VLAN matrix editor + safe-apply warnings (Phase 1 remainder)
2. Port labels and isolation UI
3. Polish mirror/QoS/STP tabs in LuCI

## Do not

- Persist VLANs with runtime `bridge vlan` only
- Add 802.1X or ASIC features without explicit request
- Create git commits unless asked
