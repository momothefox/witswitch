# witswitch

OpenWrt LuCI package **luci-app-managed-switch** — a switch-admin web UI for DSA-based MediaTek and Qualcomm IPQ devices.

## Features

- Port status (link, speed, duplex, counters) for DSA ports
- VLAN table from UCI `bridge-vlan` (persistent via `/etc/config/network`)
- Port mirroring, STP, and software QoS (UCI + `init.d` restore)
- Platform detection for MT7530 / qca8k targets

## Supported OpenWrt targets

| Family | Targets |
|--------|---------|
| MediaTek | `ramips/mt7621`, `mediatek/*` |
| Qualcomm IPQ | `ipq40xx`, `ipq806x`, `qualcommax` |

Requires OpenWrt **23.05+** or **24.10+** with kernel DSA (not legacy swconfig).

## Install

Add as a feed and build into your firmware, or install the `.ipk` from [GitHub Actions artifacts](https://github.com/momothefox/witswitch/actions):

```bash
echo "src-link witswitch https://github.com/momothefox/witswitch.git" >> feeds.conf
./scripts/feeds update witswitch
./scripts/feeds install luci-app-managed-switch
make package/luci-app-managed-switch/compile V=s
```

See [BUILD.md](BUILD.md) for per-target `menuconfig` examples.

## CI

| Workflow | Purpose |
|----------|---------|
| **Validate** | Shell/JSON checks, package layout |
| **Build IPK** | Cross-builds `.ipk` for 4 MT/IPQ SDK architectures via [openwrt/gh-action-sdk](https://github.com/openwrt/gh-action-sdk) |

## Development

- [BUILD.md](BUILD.md) — build instructions
- [.cursor/DEV.md](.cursor/DEV.md) — architecture and phase checklist
- [AGENTS.md](AGENTS.md) — agent entry point

```bash
sh scripts/validate.sh
```

## License

GPL-2.0-or-later
