# witswitch — Development Guide

OpenWrt LuCI package (`luci-app-managed-switch`) that turns DSA-based MT/IPQ devices into managed L2 switches with a switch-admin UI.

## Target platforms

| Family | OpenWrt targets | DSA driver |
|--------|-----------------|------------|
| **MediaTek** | `ramips/mt7621`, `mediatek/*` | `mt7530`, `mt7531` |
| **Qualcomm IPQ** | `ipq40xx`, `ipq806x`, `qualcommax` | `qca8k` |

- **OpenWrt**: 23.05+ / 24.10+ (DSA + bridge-vlan required)
- **Package visibility**: Makefile restricts to `@(TARGET_mediatek||TARGET_ramips||TARGET_ipq40xx||TARGET_ipq806x||TARGET_qualcommax)`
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
luci-app-managed-switch/
├── Makefile
├── root/
│   ├── etc/config/managed-switch
│   ├── etc/init.d/managed-switch
│   ├── etc/uci-defaults/99-managed-switch
│   ├── usr/libexec/rpcd/managed-switch
│   ├── usr/share/rpcd/acl.d/luci-app-managed-switch.json
│   └── usr/share/luci/menu.d/luci-app-managed-switch.json
└── htdocs/luci-static/resources/view/network/managed_switch.js
```

Current repo root files are migrated into the standard layout under `root/`, `htdocs/`, and `root/usr/share/luci/menu.d/`.

## Known issues / next work

1. ~~`vlan_set`/`vlan_del` — runtime only~~ → fixed (UCI + network reload)
2. ~~`get_ports()` — too broad~~ → fixed (DSA sysfs detection)
3. ~~`mirror_list`/`qos_list` — broken JSON~~ → fixed
4. VLAN matrix editor UI not yet built (read-only table today)
5. RSTP deferred; kernel STP only

### Phase 0 — Foundation
- [x] `.cursor/` dev instructions
- [x] Restructure into OpenWrt feed layout
- [x] rpcd install + ubus registration
- [x] Default `/etc/config/managed-switch`
- [x] VLAN persistence via UCI `bridge-vlan`
- [x] Minimal LuCI view (port status + VLAN table)
- [ ] Package builds in OpenWrt SDK (verify on target tree)

### Phase 1 — MVP
- [x] DSA-aware port discovery (not generic netdev heuristic)
- [x] Port status dashboard (link, speed, duplex, counters)
- [ ] VLAN matrix UI (access/trunk) backed by UCI `bridge-vlan`
- [ ] Safe apply (warn on mgmt VLAN lockout)
- [x] LuCI menu: Network → Managed Switch

### Phase 2 — L2 features
- [ ] Port labels / descriptions
- [ ] Port isolation (bridge `isolated` where driver supports)
- [x] STP toggle + bridge timers (kernel STP)
- [x] Port mirroring (`tc` mirred, UCI persisted)
- [x] Per-port rate limits (`tc`, UCI persisted)
- [x] `init.d` to restore mirror/QoS/STP on boot

### Phase 3 — Advanced (defer)
- 802.1X via hostapd
- IGMP snooping, LLDP, SNMP
- Hardware mirror / ASIC QoS (driver-specific)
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

## Testing checklist

- [ ] Fresh install on MT7621 device
- [ ] Fresh install on IPQ806x device
- [ ] Create VLAN, reboot, verify persistence
- [ ] Trunk port carries tagged VLANs to upstream switch
- [ ] Mirror rule survives reboot
- [ ] STP blocks loop when two ports connected
- [ ] LuCI apply does not lock out management IP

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
