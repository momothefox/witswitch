# witswitch

OpenWrt LuCI package **luci-app-wit-switch** (**Wit-Switch**) — switch-admin web UI for DSA-based MediaTek and Qualcomm IPQ devices by Wit Solutions.

## Features

- Port status (link, speed, duplex, counters) for DSA ports
- VLAN table from UCI `bridge-vlan` (persistent via `/etc/config/network`)
- Port mirroring, STP, and software QoS (UCI + `init.d` restore)
- Platform detection for MT7530 / qca8k / qca8k-ipq4019 DSA targets

## Supported OpenWrt targets

| Family | Targets |
|--------|---------|
| MediaTek | `ramips/mt7621`, `mediatek/*` |
| Qualcomm IPQ | `ipq40xx`, `ipq806x`, `qualcommax` |

Requires OpenWrt **23.05+** or **24.10+** with kernel DSA (not legacy swconfig).

## Install

Add as a feed and build into your firmware, or install the `.ipk` from [GitHub Releases](https://github.com/momothefox/witswitch/releases) (or [Actions artifacts](https://github.com/momothefox/witswitch/actions) on `main`):

```bash
echo "src-link witswitch https://github.com/momothefox/witswitch.git" >> feeds.conf
./scripts/feeds update witswitch
./scripts/feeds install luci-app-wit-switch
make package/luci-app-wit-switch/compile V=s
```

See [BUILD.md](BUILD.md) for per-target `menuconfig` examples.

## CI

GitHub Actions builds on every push/PR to `main`:

| Job | Purpose |
|-----|---------|
| **Validate** | Shell syntax, JSON, package layout (`scripts/validate.sh`) |
| **Build IPK** | OpenWrt SDK cross-build for 4 MT/IPQ architectures |

See [.github/workflows/build.yml](.github/workflows/build.yml).

## Publish to GitHub

```bash
gh auth login --web --git-protocol ssh --skip-ssh-key
./scripts/publish-github.sh
```

Or create a private repo named `witswitch` at [github.com/new](https://github.com/new?name=witswitch&private=true), then:

```bash
git remote add origin git@github.com:YOUR_USER/witswitch.git
git push -u origin main
```

## Development

- [USER-GUIDE.md](USER-GUIDE.md) — what the app does (for end users)
- [USER-GUIDE.ar.md](USER-GUIDE.ar.md) — دليل المستخدم (عربي)
- [CAPABILITIES.md](CAPABILITIES.md) — full technical feature list
- [BUILD.md](BUILD.md) — build instructions
- [.cursor/DEV.md](.cursor/DEV.md) — architecture and phase checklist
- [AGENTS.md](AGENTS.md) — agent entry point

```bash
sh scripts/validate.sh
```

## License

GPL-2.0-or-later
