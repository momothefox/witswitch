# Changelog

## [1.0.3-r3] — 2026-12-15

### Fixed

- **Read-only LuCI ACL:** honor `L.hasViewPermission()` like stock LuCI pages — disable write controls for Support (and other read-only roles), reject write RPCs with **Permission denied**, surface rpcd `{error}` response bodies and ubus ACL failures in notifications.

## [1.0.2] — 2026-12-11

### Changed

- Source polish for upstream LuCI: drop dev-only comments, `ms-*` DOM ids renamed to `ws-*`, RPC helpers use `const`, package `README.md`, maintainer email.
- **Audit:** comment/whitespace-only edits in shell and Makefile; no functional code removed (verified via `git diff` on package tree).

## [1.0.1] — 2026-12-11

### Fixed

- **IPQ4019 / qca8k-ipq4019:** DSA user ports (`lan*`, `wan`) are discovered again when the kernel exposes `qca8k-ipq4019` driver names and no per-port `dsa/` sysfs (OpenWrt 24.10 / Linux 6.6). Empty port list in LuCI on ipq40xx is resolved.