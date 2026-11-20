#!/bin/bash
# Build the packages for every architecture and assemble a signed xbps
# repository in /work/public/current.
#
# Runs as root inside a privileged ghcr.io/void-linux/void-glibc-full
# container with this repository mounted on /work. Pure-Python packages, so
# the non-native architectures are cross-built from the x86_64 glibc host.
#
# Environment:
#   ARCHS          space-separated target architectures
#   XBPS_PRIVKEY   PEM private key used to sign repodata and packages
#                  (optional: without it the repository is left unsigned)
#   SIGNED_BY      signer name stored in the repodata
set -euo pipefail

ARCHS=${ARCHS:-"x86_64 x86_64-musl aarch64 aarch64-musl"}
SIGNED_BY=${SIGNED_BY:-"void-sigillum <https://github.com/akamizi/void-sigillum>"}
PKGS="python3-endesive sigillum"
OUT=/work/public/current

msg() { printf '\033[32m==> %s\033[0m\n' "$*"; }

msg "Preparing container"
mkdir -p /etc/xbps.d && cp /usr/share/xbps.d/*-repository-*.conf /etc/xbps.d/
xbps-install -y sudo git
useradd -G xbuilder -M builder

msg "Cloning void-packages"
git clone --depth 1 https://github.com/void-linux/void-packages.git /build
cp -r /work/srcpkgs/. /build/srcpkgs/
chown -R builder:builder /build
cd /build

cat >> etc/conf <<'EOF'
XBPS_CHROOT_CMD=uchroot
XBPS_ALLOW_RESTRICTED=yes
EOF

msg "Bootstrapping masterdir"
sudo -Eu builder ./xbps-src binary-bootstrap

for arch in $ARCHS; do
	msg "Building for $arch"
	if [ "$arch" = x86_64 ]; then
		sudo -Eu builder ./xbps-src pkg sigillum
	else
		sudo -Eu builder ./xbps-src -a "$arch" pkg sigillum
	fi
done

msg "Assembling repository"
rm -rf "$OUT" && mkdir -p "$OUT"
for pkg in $PKGS; do
	cp hostdir/binpkgs/"$pkg"-[0-9]*.xbps "$OUT"/
done
cd "$OUT"
for arch in $ARCHS; do
	XBPS_TARGET_ARCH=$arch xbps-rindex -a "$OUT"/*."$arch".xbps
done

if [ -n "${XBPS_PRIVKEY:-}" ]; then
	msg "Signing repository"
	key=$(mktemp)
	printf '%s\n' "$XBPS_PRIVKEY" > "$key"
	for arch in $ARCHS; do
		XBPS_TARGET_ARCH=$arch xbps-rindex --signedby "$SIGNED_BY" --privkey "$key" -s "$OUT"
	done
	xbps-rindex --privkey "$key" -S "$OUT"/*.xbps
	rm -f "$key"
else
	msg "XBPS_PRIVKEY not set: repository left unsigned"
fi

chown -R "$(stat -c %u:%g /work)" /work/public
ls -l "$OUT"
