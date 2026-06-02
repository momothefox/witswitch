#!/bin/sh
# Deploy luci-app-managed-switch tree to a running OpenWrt device (dev/prod smoke).
# Usage: scripts/deploy-package.sh root@192.168.1.45
set -eu

HOST="${1:?usage: $0 root@host}"
ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
PKG="$ROOT/luci-app-managed-switch"

SSH_OPTS="-o StrictHostKeyChecking=no"
if echo "$HOST" | grep -q '@192.168.1.36'; then
	SSH="sshpass -e ssh $SSH_OPTS"
	SCP="sshpass -e scp $SSH_OPTS"
	export SSHPASS="${SSHPASS:-}"
else
	SSH="ssh $SSH_OPTS"
	SCP="scp $SSH_OPTS"
fi

echo "==> Deploy package root to $HOST"
tar -C "$PKG/root" -cf - . | $SSH "$HOST" 'cd / && tar xf -'

echo "==> Deploy LuCI htdocs"
tar -C "$PKG/htdocs" -cf - . | $SSH "$HOST" 'mkdir -p /www && cd /www && tar xf -'

echo "==> Ensure init scripts"
$SSH "$HOST" 'chmod +x /usr/libexec/rpcd/managed-switch /etc/init.d/managed-switch \
	/usr/share/witswitch/*.sh 2>/dev/null; /etc/init.d/managed-switch enable 2>/dev/null; \
	/etc/init.d/rpcd restart; /etc/init.d/rpcd enabled 2>/dev/null || true'

echo "==> Install runtime dependencies (opkg)"
$SSH "$HOST" 'opkg update >/dev/null 2>&1; opkg install lldpd 2>/dev/null || true'

echo "==> Verify rpcd plugin"
$SSH "$HOST" 'ubus call managed-switch get_config | jsonfilter -e @.target'

echo "Deploy complete."
