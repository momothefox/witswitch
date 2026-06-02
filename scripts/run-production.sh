#!/bin/sh
# Deploy latest package and run full production + UI tests on both lab devices.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)
cd "$ROOT"

DEVICES="${DEVICES:-192.168.1.45 192.168.1.36}"
export SSHPASS="${SSHPASS:-}"

echo "==> Validate package locally"
sh scripts/validate.sh

FAIL=0
for ip in $DEVICES; do
	host="root@$ip"
	echo ""
	echo "########################################"
	echo "# Device $ip"
	echo "########################################"

	echo "==> Deploy"
	sh scripts/deploy-package.sh "$host" || { FAIL=1; continue; }

	echo "==> Production test"
	if [ "$ip" = "192.168.1.36" ]; then
		sshpass -e ssh -o StrictHostKeyChecking=no "$host" 'sh -s' < scripts/production-test.sh || FAIL=1
	else
		ssh -o BatchMode=yes -o StrictHostKeyChecking=no "$host" 'sh -s' < scripts/production-test.sh || FAIL=1
	fi

	echo "==> UI verify"
	if [ "$ip" = "192.168.1.36" ]; then
		sshpass -e ssh -o StrictHostKeyChecking=no "$host" 'sh -s' < scripts/ui-verify.sh || FAIL=1
	else
		ssh -o BatchMode=yes -o StrictHostKeyChecking=no "$host" 'sh -s' < scripts/ui-verify.sh || FAIL=1
	fi
done

echo ""
if [ "$FAIL" -eq 0 ]; then
	echo "All devices passed production + UI tests."
	exit 0
fi
echo "One or more devices failed."
exit 1
