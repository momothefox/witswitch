# Agent instructions

This repo builds **luci-app-wit-switch** (**Wit-Switch**) — a LuCI web UI for DSA-based OpenWrt devices (MediaTek, Qualcomm IPQ) by Wit Solutions.

## Start here

1. Read [`.cursor/DEV.md`](.cursor/DEV.md) for architecture, phases, and checklist.
2. Follow rules in [`.cursor/rules/`](.cursor/rules/) — they apply automatically in Cursor.

## Current state

## Current state

Phase 0–2 complete on IPQ806x + MT7621 (r19). **r20:** LLDP neighbors (Phase 3). See [`.cursor/DEV.md`](.cursor/DEV.md).

## Priority order

1. **Test r13** on IPQ806x (VLAN + mirror/QoS/STP UI)
2. **Phase 2 remainder** — port labels, isolation, ethtool link/stats
3. MT7621 hardware validation
4. Phase 3: LLDP done; **802.1X and SNMP skipped** (out of scope)

## Do not

- Persist VLANs with runtime `bridge vlan` only
- Add 802.1X or ASIC features without explicit request
- Create git commits unless asked
