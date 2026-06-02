# Building for MediaTek and IPQ targets

`luci-app-managed-switch` is a **LuCI package** (`PKGARCH:=all`). It appears in `make menuconfig` only on DSA-capable MT and IPQ OpenWrt targets.

## Supported OpenWrt targets

| OpenWrt target | SoC / switch examples | DSA driver |
|----------------|----------------------|------------|
| `ramips` / `mt7621` | MT7621 routers | `mt7530` |
| `mediatek` / `filogic`, `mt7622`, … | MT7622, Filogic | `mt7530`, `mt7531` |
| `ipq40xx` | IPQ4018, IPQ4019 | `qca8k` |
| `ipq806x` | IPQ8064, IPQ8065 (R7800, etc.) | `qca8k` |
| `qualcommax` | IPQ807x, IPQ60xx | `qca8k` |

Not supported: legacy **swconfig** targets (e.g. old `ath79` without DSA).

## Prerequisites

1. OpenWrt source tree (23.05+ or 24.10+ recommended)
2. LuCI feed installed (`./scripts/feeds update luci`)
3. This repo linked as a custom feed

## Add feed

```bash
cd /path/to/openwrt
echo "src-link witswitch /path/to/witswitch" >> feeds.conf
./scripts/feeds update witswitch
./scripts/feeds install luci-app-managed-switch
```

## Build examples

### MediaTek — ramips / mt7621 (e.g. TP-Link Archer C6 v2)

```bash
make menuconfig
# Target System  → MediaTek Ralink MIPS
# Subtarget      → MT7621 based boards
# LuCI → Applications → luci-app-managed-switch

make package/luci-app-managed-switch/compile V=s
```

### MediaTek — mediatek / filogic

```bash
make menuconfig
# Target System  → MediaTek ARM
# Subtarget      → Filogic 8x0 / 6x0

make package/luci-app-managed-switch/compile V=s
```

### Qualcomm — ipq806x (e.g. Netgear R7800)

```bash
make menuconfig
# Target System  → Qualcomm Atheros IPQ806X

make package/luci-app-managed-switch/compile V=s
```

### Qualcomm — ipq40xx / qualcommax

Same flow — select the IPQ target, enable **luci-app-managed-switch** under LuCI → Applications, then compile.

## Output

IPK files land under:

```
bin/packages/<arch>/luci/luci-app-managed-switch_*.ipk
```

Install on device (dependencies install automatically):

```bash
opkg update
opkg install luci-app-managed-switch_*.ipk
/etc/init.d/rpcd restart
```

When building firmware, enable **LuCI → Applications → luci-app-managed-switch** in `menuconfig`; all runtime packages listed below are selected automatically via `LUCI_DEPENDS`.

## Runtime verification

```bash
ubus call managed-switch get_config
ubus call managed-switch port_status
```

Expected `get_config` fields on a supported device:

- `switch_family`: `mtk` or `qca`
- `target`: e.g. `ramips/mt7621` or `ipq806x/generic`
- `dsa_driver`: e.g. `mt7530` or `qca8k`
- `target_supported`: `true`

## Package dependencies

All runtime packages are declared in `LUCI_DEPENDS` (`luci-app-managed-switch/Makefile`). They are **auto-installed with opkg** and **auto-selected in menuconfig** when you enable this app.

| Package | Purpose |
|---------|---------|
| `luci-base` | LuCI framework |
| `rpcd` | ubus / rpcd plugin host |
| `ethtool` | Port link modes and statistics |
| `ip-bridge` | `bridge(8)` VLAN utilities |
| `tc-full` | Traffic control (`tc`) |
| `kmod-sched-core` | clsact, matchall, mirred, HTB qdiscs |
| `kmod-sched-act-police` | QoS and storm rate limiting |
| `kmod-sched-flower` | Broadcast storm MAC classifier |
| `kmod-nft-bridge` | nftables bridge table (DHCP guard) |
| `nftables-json` | `nft` userspace |
| `ebtables-legacy` | DHCP guard fallback (no nft bridge) |
| `lldpd` | LLDP neighbor discovery on switch ports |

Transitive deps (e.g. `kmod-nft-core` via `nftables-json`, `libmnl` via `tc-full`, `libevent2` via `lldpd`) are pulled in by opkg automatically.

Target support is documented in the package description; use `menuconfig` on MT/IPQ DSA boards (not legacy swconfig targets).
