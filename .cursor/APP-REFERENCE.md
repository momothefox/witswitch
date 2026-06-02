# Managed Switch — developer / feature reference

User-facing LuCI shows **how-to steps** under each section. This file keeps architecture and feature detail for development.

## Scope

- **In scope:** DSA switch ports on MediaTek (MT7530/MT7531) and Qualcomm IPQ (qca8k) via Linux bridge + bridge-vlan
- **Out of scope:** 802.1X, SNMP, LACP, ASIC QoS/mirror, swconfig, WiFi/WAN/firewall/DHCP (stock LuCI)

## Persistence

| Feature | UCI file | Restore |
|---------|----------|---------|
| VLANs | `/etc/config/network` (bridge-vlan) | `network reload` on save |
| Labels, mirror, QoS, isolation, security, LLDP, STP | `/etc/config/managed-switch` | `/etc/init.d/managed-switch` on boot |

## Feature notes

### Port Status
- Poll interval 5 s via `poll.add`
- Counters from kernel; Admin from `ip link`; Link/speed from sysfs/ethtool

### Port Labels
- Display only; stored in `managed-switch` UCI

### Port Control
- `ip link set` admin up/down; ethtool modes read-only

### VLAN Matrix
- Access (`u`) = untagged PVID; Trunk (`t`) = tagged
- Enables `vlan_filtering` on bridge when saving
- Validation: empty VLANs, mgmt VLAN removal, trunk-only ports

### Port Mirroring
- Software SPAN via `tc mirred`; one dest per source

### Rate Limits (QoS)
- `tc` HTB + police; kbit/s; burst default 32 kB

### Port Isolation
- Bridge hairpin/isolation — no L2 to other bridge members

### L2 Security
- **DHCP guard:** nft bridge or ebtables; drop UDP 67/547 from untrusted ports
- **IGMP snooping:** bridge `multicast_snooping` + optional querier
- **Storm control:** tc flower broadcast police; default 512 kbit/s

### LLDP
- `lldpd` on DSA ports only; neighbors via `lldpctl -f keyvalue`

### STP
- Kernel bridge STP; timers in centiseconds

## Supported targets

OpenWrt 23.05+ / 24.10+; `ramips/mt7621`, `mediatek/*`, `ipq40xx`, `ipq806x`, `qualcommax`.

See [DEV.md](DEV.md) for phase checklist and UCI examples.
