#!/bin/bash
# Bump srcpkgs/sigillum/template to the latest upstream release, if newer.
# Prints "updated=<version>" or "updated=" for $GITHUB_OUTPUT.
set -euo pipefail

TEMPLATE=srcpkgs/sigillum/template
UPSTREAM=piuma/sigillum

auth=()
[ -n "${GITHUB_TOKEN:-}" ] && auth=(-H "Authorization: Bearer $GITHUB_TOKEN")

latest=$(curl -fsSL "${auth[@]}" "https://api.github.com/repos/$UPSTREAM/releases/latest" \
	| python3 -c 'import json,sys; print(json.load(sys.stdin)["tag_name"])')
latest=${latest#v}
current=$(sed -n 's/^version=//p' "$TEMPLATE")

if [ "$latest" = "$current" ] \
	|| [ "$(printf '%s\n%s\n' "$current" "$latest" | sort -V | tail -n1)" != "$latest" ]; then
	echo "sigillum $current is up to date (upstream: $latest)" >&2
	echo "updated="
	exit 0
fi

sum=$(curl -fsSL "https://github.com/$UPSTREAM/archive/refs/tags/v${latest}.tar.gz" | sha256sum | cut -d' ' -f1)
sed -i -e "s/^version=.*/version=${latest}/" \
	-e "s/^revision=.*/revision=1/" \
	-e "s/^checksum=.*/checksum=${sum}/" "$TEMPLATE"
echo "sigillum: $current -> $latest" >&2
echo "updated=$latest"
