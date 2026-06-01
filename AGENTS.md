# Agent instructions

This repo builds **luci-app-managed-switch** — a LuCI web UI for DSA-based OpenWrt devices (MediaTek, Qualcomm IPQ).

## Start here

1. Read [`.cursor/DEV.md`](.cursor/DEV.md) for architecture, phases, and checklist.
2. Follow rules in [`.cursor/rules/`](.cursor/rules/) — they apply automatically in Cursor.

## Current state

Phase 0 foundation and Phase 1 MVP are in place (CI builds, VLAN matrix UI, safe-apply warnings). Verified on IPQ806x. See [BUILD.md](BUILD.md).

## Priority order

1. Phase 2: port labels, isolation UI, mirror/QoS/STP LuCI tabs
2. Testing checklist on IPQ806x (VLAN persist/reboot, trunk, lockout)
3. MT7621 hardware validation

## Do not

- Persist VLANs with runtime `bridge vlan` only
- Add 802.1X or ASIC features without explicit request
- Create git commits unless asked
