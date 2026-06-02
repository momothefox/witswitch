# witswitch — Development Guide

OpenWrt LuCI package (`luci-app-managed-switch`) that turns DSA-based MT/IPQ devices into managed L2 switches with a switch-admin UI.

LuCI shows **how-to** steps under each section; full feature reference for developers: [APP-REFERENCE.md](APP-REFERENCE.md).

## Product principle: one app for all switch control

**All switch-related L2 options for DSA ports must be configurable from this app** (Network → Managed Switch). Users should not need stock LuCI **Network → Devices**, shell `bridge`/`tc`/`ethtool`, or board-specific tools for day-to-day switch admin.

| Area | Backend (ubus) | LuCI UI | Notes |
|------|----------------|---------|-------|
| Port discovery / status | ✅ | ✅ | link, speed, duplex, counters |
| VLAN matrix (access/trunk) | ✅ | ✅ | UCI `bridge-vlan` |
| VLAN filtering enable/disable | ✅ | ✅ | auto with last VLAN add/remove |
| Management VLAN (warn only) | ✅ | ✅ | does not move router IP |
| Port labels | partial (UCI) | ✅ | Port Labels section |
| Port admin up/down | ✅ | ✅ | ip link + UCI persist |
| Port isolation | ✅ | ✅ | bridge `isolated` per port |
| STP / bridge timers | ✅ | ✅ | STP section |
| Port mirroring (SPAN) | ✅ | ✅ | Mirroring section |
| Per-port rate limits | ✅ | ✅ | QoS section |
| ethtool link modes | ✅ | ✅ | shown in Port Control |
| DHCP guard (rogue server block) | ✅ | ✅ | nft/ebtables on bridge |
| IGMP snooping | ✅ | ✅ | bridge `multicast_snooping` |
| Broadcast storm control | ✅ | ✅ | tc flower per port |
| LLDP neighbors | ✅ | ✅ | lldpd on DSA ports |
| Storm control (multicast/unicast) | ❌ | ❌ | driver-dependent — Phase 3 |
| 802.1X / SNMP | ❌ skipped | ❌ skipped | out of scope |
| LACP / hardware QoS | ❌ | ❌ | Phase 3 / ASIC |

When adding a feature: **rpcd method + UCI persistence + init.d restore + LuCI section** — not backend-only, not LuCI-only.

**Out of app scope (v1):** WiFi, WAN routing, firewall, DHCP — those stay in stock LuCI. **In scope:** anything that configures the built-in Ethernet switch/DSA user ports (`lan*`, `wan`, …).

## Target platforms

| Family | OpenWrt targets | DSA driver |
|--------|-----------------|------------|
| **MediaTek** | `ramips/mt7621`, `mediatek/*` | `mt7530`, `mt7531` |
| **Qualcomm IPQ** | `ipq40xx`, `ipq806x`, `qualcommax` | `qca8k` |

- **OpenWrt**: 23.05+ / 24.10+ (DSA + bridge-vlan required)
- **Package visibility**: Intended for MT/IPQ DSA targets (see package description); runtime deps documented in BUILD.md
- **Out of scope (v1)**: legacy `swconfig` targets, 802.1X, ASIC QoS, LACP

See [BUILD.md](../BUILD.md) for per-target `make menuconfig` examples.

## Architecture

```
LuCI UI (switch-centric)
    ↓ ubus
rpcd plugin: /usr/libexec/rpcd/managed-switch
    ↓
/etc/config/network     ← VLANs, bridges (source of truth)
/etc/config/managed-switch ← mirrors, QoS, STP prefs, port labels
    ↓
netifd reload + init.d restore hooks
    ↓
Linux bridge + DSA drivers (mt7530, qca8k)
```

**Critical rule**: VLAN changes MUST persist via UCI `config bridge-vlan` in `network`, then `network reload`. Never rely on runtime-only `bridge vlan` commands.

## Package layout (target)

```
witswitch/                          # feed root (src-link target)
├── luci-app-managed-switch/        # OpenWrt package directory
│   ├── Makefile
│   ├── root/
│   ├── htdocs/
│   └── ...
├── .github/workflows/
├── scripts/
└── README.md
```

Package sources live under `luci-app-managed-switch/` (`Makefile`, `root/`, `htdocs/`).

## Known issues / next work

1. ~~`vlan_set`/`vlan_del` — runtime only~~ → fixed (UCI + network reload)
2. ~~`get_ports()` — too broad~~ → fixed (DSA sysfs + qca8k mdio detection)
3. ~~`mirror_list`/`qos_list` — broken JSON~~ → fixed
4. ~~VLAN matrix editor UI~~ → Phase 1 (access/trunk matrix + save)
5. RSTP deferred; kernel STP only

### Phase 0 — Foundation
- [x] `.cursor/` dev instructions
- [x] Restructure into OpenWrt feed layout
- [x] rpcd install + ubus registration
- [x] Default `/etc/config/managed-switch`
- [x] VLAN persistence via UCI `bridge-vlan`
- [x] Minimal LuCI view (port status + VLAN table)
- [x] Package builds in OpenWrt SDK (CI matrix, 4 targets)

### Phase 1 — MVP
- [x] DSA-aware port discovery (not generic netdev heuristic)
- [x] Port status dashboard (link, speed, duplex, counters)
- [x] VLAN matrix UI (access/trunk) backed by UCI `bridge-vlan`
- [x] Safe apply (warn on mgmt VLAN lockout / filtering enable)
- [x] LuCI menu: Network → Managed Switch
- [x] Verified on IPQ806x (VLAN add/delete via UI, r12 JS fixes)

### Phase 2 — L2 features

Goal: **complete switch control in-app** for software-managed features.

- [x] **Mirroring section** — SPAN source/dest/direction (`mirror_set` / `mirror_del`)
- [x] **QoS section** — ingress/egress rate limits (`qos_set` / `qos_del`)
- [x] **STP section** — enable, priority, timers (`stp_set` / `stp_status`)
- [x] **Port labels** — UCI-backed custom labels per port
- [x] DSA clsact tc fix — mirror/QoS use `ingress`/`clsact` filters (not legacy `ingress` qdisc)
- [x] Port isolation (bridge `isolated` per port, UCI persisted)
- [x] STP toggle + bridge timers (kernel STP) — rpcd only
- [x] Port mirroring (`tc` mirred, UCI persisted) — rpcd only
- [x] Per-port rate limits (`tc`, UCI persisted) — rpcd only
- [x] `init.d` to restore mirror/QoS/STP on boot

### Phase 3 — Advanced
- [x] **LLDP neighbors** — lldpd on DSA ports, neighbor table in LuCI (`+lldpd` in `LUCI_DEPENDS`)
- ~~802.1X via hostapd~~ — **skipped** (out of scope)
- ~~SNMP~~ — **skipped** (out of scope)
- Hardware mirror / ASIC QoS (driver-specific)
- Multi-device smoke tests (MT7621, filogic, IPQ40xx)
- swconfig fallback for older boards

## UCI examples

### Bridge + VLAN (network)
```
config device 'switch'
    option name 'br-switch'
    option type 'bridge'
    list ports 'lan1'
    list ports 'lan2'
    list ports 'lan3'
    option vlan_filtering '1'

config bridge-vlan 'vlan10'
    option device 'br-switch'
    option vlan '10'
    list ports 'lan1:u*'
    list ports 'lan2:t'
    list ports 'lan3:t'
```

### Extended config (managed-switch)
```
config globals 'settings'
    option bridge 'br-switch'
    option mgmt_vlan '10'

config mirror 'mirror_lan1'
    option source 'lan1'
    option dest 'lan4'
    option direction 'both'
```

## Device validation strategy

- **Primary dev device:** IPQ806x (`192.168.1.45`) — all Phase 1–2 features validated here first
- **Later:** MT7621 / filogic / IPQ40xx smoke tests before calling multi-platform support done

## Testing checklist

- [x] Fresh install on IPQ806x device (r17 verified, full ubus matrix)
- [x] Create VLAN, reboot, verify persistence (VLAN add/del OK; reboot: label, DHCP guard, IGMP, storm, STP)
- [ ] Trunk port carries tagged VLANs to upstream switch
- [x] Mirror rule survives apply cycle (tc ingress 49151)
- [ ] STP blocks loop when two ports connected (needs physical loop cable)
- [ ] LuCI apply does not lock out management IP
- [x] Fresh install on MT7621 device (r18 full device-test.sh pass)

## Build (OpenWrt SDK)

```bash
# Add this repo as a custom feed, then:
echo "src-link witswitch /path/to/witswitch" >> feeds.conf
./scripts/feeds update witswitch
./scripts/feeds install luci-app-managed-switch
make package/luci-app-managed-switch/compile V=s
```

## References

- [OpenWrt DSA Mini-Tutorial](https://openwrt.org/docs/guide-user/network/dsa/dsa-mini-tutorial)
- [Kernel DSA userspace config](https://docs.kernel.org/networking/dsa/configuration.html)
- [LuCI bridge-vlan support (PR #4307)](https://github.com/openwrt/luci/pull/4307)
