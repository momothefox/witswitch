# Wit-Switch — full capabilities

**Package:** `luci-app-wit-switch`  
**Version:** 1.0.0-r24  
**License:** GPL-2.0-or-later  
**LuCI menu:** Network → Wit-Switch

OpenWrt LuCI application for layer-2 administration of built-in Ethernet switch ports on **DSA** (Distributed Switch Architecture) routers. Targets MediaTek and Qualcomm IPQ platforms — not legacy `swconfig` switches.

---

## Summary

| Category | Capabilities |
|----------|----------------|
| Port management | Live status, labels, admin up/down, link mode display |
| VLANs | 802.1Q matrix (access/trunk), bridge VLAN filtering |
| Monitoring | Port mirroring (SPAN), LLDP neighbor table |
| Traffic control | Per-port software rate limits (ingress/egress) |
| Segmentation | Port isolation, STP |
| L2 security | Rogue DHCP block, IGMP snooping, broadcast storm control |
| Persistence | UCI + boot restore via `wit-switch` init |

---

## Supported platforms

| Vendor | OpenWrt targets | Typical SoC / switch | DSA driver |
|--------|-------------------|----------------------|------------|
| **MediaTek** | `ramips/mt7621` | MT7621 + MT7530 | `mt7530`, `mt7530-mdio` |
| **MediaTek** | `mediatek/*` | MT7622, MT7623, Filogic, … | `mt7530`, `mt7531` |
| **Qualcomm IPQ** | `ipq40xx` | IPQ4018, IPQ4019 | `qca8k` |
| **Qualcomm IPQ** | `ipq806x` | IPQ8064, IPQ8065 | `qca8k` |
| **Qualcomm IPQ** | `qualcommax` | IPQ807x, IPQ60xx, … | `qca8k` |

**Requirements**

- OpenWrt **23.05+** or **24.10+** (bridge-vlan support)
- Kernel **DSA** — not `swconfig`
- Linux bridge device (typically `br-lan`) with switch member ports (`lan1`, `lan2`, …)

**Validated in lab (runtime):** IPQ806x (`qca8k`), MT7621 (`mt7530-mdio`).

---

## LuCI sections and features

### Platform

- Detected OpenWrt target and switch family (MediaTek / Qualcomm)
- DSA driver name (e.g. `qca8k`, `mt7530-mdio`)
- Warning if target may not be a supported MT/IPQ DSA platform

### Settings

- **Bridge** — managed bridge device (read-only, default `br-lan`)
- **Management VLAN** — optional VLAN ID used for **lockout warnings only** when saving VLAN changes; does **not** move the router IP or LuCI session
- **VLAN filtering** — shows whether 802.1Q filtering is enabled on the bridge (enabled automatically when VLANs are saved)

### Port Status

- Live table per DSA port, **auto-refresh every 5 seconds**
- **Port** — kernel interface name (`lan1`, …)
- **Label** — custom display name (from Port Labels)
- **Admin** — administrative up/down state
- **Link** — carrier up/down
- **Speed / Duplex** — negotiated link parameters
- **RX / TX** — packet counters

### Port Labels

- Optional friendly names per port (e.g. “Office”, “AP uplink”)
- Display only — does not rename interfaces or change VLAN/bridge config
- Stored in `/etc/config/wit-switch`

### Port Control

- **Administrative up/down** per port via `ip link set`
- **Supported link modes** from `ethtool` (read-only)
- Persists admin-down state in UCI; restored on boot
- Confirmation when disabling `wan`

### VLAN Matrix

- Full **802.1Q VLAN** editor using OpenWrt `bridge-vlan` (`/etc/config/network`)
- **Access** — untagged port for a VLAN (client/PVID port)
- **Trunk** — tagged member for a VLAN (uplink to another switch)
- Add/remove VLAN columns (IDs 1–4094)
- **Save & Apply** writes UCI and reloads network
- Validation and confirmation dialogs:
  - Enabling VLAN filtering
  - Removing management VLAN
  - VLANs without access ports
  - Trunk-only ports
  - Lockout warnings

### Port Mirroring

- Software **SPAN** (Switch Port Analyzer) via Linux `tc` `mirred`
- **Source port** — traffic copied from this port
- **Destination port** — monitor port (e.g. for Wireshark)
- **Direction** — both, ingress only, or egress only
- One mirror rule per source port
- Persisted in UCI; restored on boot

### Rate Limits (QoS)

- Software **per-port rate limiting** via `tc` (HTB + police)
- **Ingress** and **egress** limits in **kbit/s** (0 = disabled for that direction)
- Configurable **burst** (kB, default 32)
- Best-effort software shaping — not hardware QoS queues
- Persisted in UCI; restored on boot

### Port Isolation

- Mark bridge member ports **isolated** — no L2 forwarding to other bridge ports
- Hairpin on the same port may still work (driver-dependent)
- Useful for guest/hotel/AP port separation
- Persisted in UCI; restored on boot

### L2 Security

Software layer-2 features (driver-agnostic). Runtime capability line shows what is available on the device.

#### DHCP Guard (rogue server block)

- Drops **DHCP** (UDP 67) and **DHCPv6** (UDP 547) server replies forwarded from **untrusted** ports
- Router’s own DHCP service on the bridge is **not** blocked
- **Trusted** ports — allow a legitimate DHCP server on that physical port
- Backend: **nftables bridge** (preferred) or **ebtables-legacy** fallback

#### IGMP Snooping

- Linux bridge **multicast snooping** — reduces flooded multicast
- Optional **IGMP querier** (enable only if no other querier on the LAN)

#### Broadcast Storm Control

- Per-port **broadcast** rate limit via `tc flower`
- Default **512 kbit/s** when enabled (configurable per port)
- Broadcast frames only — not general unicast/multicast storm (unless classified as broadcast)

### LLDP Neighbors

- **LLDP** neighbor discovery on **DSA switch ports only** (via `lldpd`)
- Enable/disable, **TX interval** (seconds)
- **Neighbor table** — remote name, port ID, chassis ID, protocol, age
- **Refresh neighbors** without changing config
- `lldpd` included as package dependency

### Spanning Tree (STP)

- Kernel **bridge STP** on the managed bridge
- Enable/disable STP
- **Priority**, **forward delay**, **hello time**, **max age** (values in **centiseconds**, e.g. 1500 = 15 s)
- **Root bridge ID** display after apply

---

## Out of scope (not in this app)

These remain in stock LuCI or are not implemented:

| Feature | Status |
|---------|--------|
| Wi‑Fi configuration | Stock LuCI |
| WAN / routing / firewall | Stock LuCI |
| DHCP server / DNS | Stock LuCI |
| **802.1X** port authentication | Not planned (v1) |
| **SNMP** switch management | Not planned (v1) |
| **LACP** link aggregation | Not supported |
| **Hardware / ASIC** mirroring, QoS, storm control | Software only |
| Legacy **swconfig** switches | Not supported |
| Multicast/unicast storm control (ASIC) | Not supported |
| Automatic router IP / management VLAN migration | Not supported |

---

## Architecture

```
LuCI (Network → Wit-Switch)
    ↓ ubus
rpcd plugin: /usr/libexec/rpcd/wit-switch
    ↓
/usr/share/witswitch/platform.sh   — DSA port detection, target info
/usr/share/witswitch/security.sh   — DHCP guard, IGMP, storm control
/usr/share/witswitch/lldp.sh       — LLDP apply and neighbor parsing
    ↓
UCI: /etc/config/wit-switch    — labels, mirror, QoS, isolation, security, LLDP, STP, admin
UCI: /etc/config/network           — bridge-vlan sections
    ↓
Linux: bridge, tc, nft/ebtables, lldpd, ethtool
```

**Boot restore:** `/etc/init.d/wit-switch` (START=99) calls `wit-switch apply` to restore mirror, QoS, isolation, port admin, STP, security, and LLDP after reboot.

---

## Runtime dependencies

Automatically installed with the package (`LUCI_DEPENDS`):

| Package | Purpose |
|---------|---------|
| `luci-base` | LuCI framework |
| `rpcd` | ubus / rpcd backend |
| `ethtool` | Link modes and statistics |
| `ip-bridge` | Bridge VLAN utilities |
| `tc-full` | Traffic control (`tc`) |
| `kmod-sched-core` | clsact, mirred, HTB |
| `kmod-sched-act-police` | Rate limiting / police |
| `kmod-sched-flower` | Broadcast storm classifier |
| `kmod-nft-bridge` | DHCP guard (nftables) |
| `nftables-json` | `nft` userspace |
| `ebtables-legacy` | DHCP guard fallback |
| `lldpd` | LLDP neighbor discovery |

---

## ubus API (wit-switch)

| Method | Description |
|--------|-------------|
| `get_config` | Bridge, target, platform, mgmt VLAN |
| `set_config` | Bridge, mgmt VLAN |
| `port_status` | Live port stats |
| `port_list` | Switch ports and labels |
| `port_label_set` | Set/clear port label |
| `port_admin_set` | Admin up/down |
| `bridges_list` | Bridge info (VLAN filtering, …) |
| `vlan_list` / `vlan_set` / `vlan_del` | VLAN matrix |
| `isolation_list` / `isolation_set` | Port isolation |
| `mirror_list` / `mirror_set` / `mirror_del` | Port mirroring |
| `qos_list` / `qos_set` / `qos_del` | Rate limits |
| `stp_status` / `stp_set` | Spanning tree |
| `security_caps` | Available L2 security backends |
| `dhcp_guard_get` / `dhcp_guard_set` | DHCP guard |
| `multicast_get` / `multicast_set` | IGMP snooping |
| `storm_list` / `storm_set` | Broadcast storm control |
| `lldp_status` / `lldp_neighbors` / `lldp_set` | LLDP |
| `apply` | Re-apply all persisted settings |

---

## Testing

Production validation script: `scripts/production-test.sh`

- Individual feature tests (each option alone)
- Combined stack (all features enabled together)
- Persistence after `/etc/init.d/wit-switch restart`
- LuCI asset and RPC checks: `scripts/ui-verify.sh`
- Full lab run (both devices): `scripts/run-production.sh`

**Last full pass:** IPQ806x + MT7621 — 93 production + 38 UI tests each (r24).

---

## Related documentation

| Document | Audience |
|----------|----------|
| [README.md](README.md) | Install and CI |
| [BUILD.md](BUILD.md) | Build from source / feed |
| [.cursor/APP-REFERENCE.md](.cursor/APP-REFERENCE.md) | Developer feature notes |
| [.cursor/DEV.md](.cursor/DEV.md) | Architecture and phase checklist |
