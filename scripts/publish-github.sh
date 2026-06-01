#!/bin/sh
# Create private GitHub repo and push (requires: gh auth login).
set -eu

GH=${GH:-gh}
REPO=${1:-witswitch}
OWNER=${2:-momothefox}

if ! "$GH" auth status >/dev/null 2>&1; then
	echo "Run: gh auth login" >&2
	exit 1
fi

"$GH" repo create "$OWNER/$REPO" --private --source=. --remote=origin --push
echo "Done: https://github.com/$OWNER/$REPO"
