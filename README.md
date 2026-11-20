# void-sigillum

Unofficial [Void Linux](https://voidlinux.org) binary repository for
[Sigillum](https://github.com/piuma/sigillum), the GTK app for PAdES/CAdES/XAdES
digital signing.

Packages are built from the upstream release tarballs by GitHub Actions and
published, signed, on GitHub Pages. A daily job checks for a new upstream
release, bumps the template and rebuilds the repository.

Architectures: `x86_64`, `x86_64-musl`, `aarch64`, `aarch64-musl`.

## Install

```sh
echo 'repository=https://akamizi.github.io/void-sigillum/current' \
  | sudo tee /etc/xbps.d/20-sigillum.conf
sudo xbps-install -S sigillum
```

On the first sync xbps shows the key fingerprint and asks you to import it.
It must match the one published below.

Signing key fingerprint:

```
9e:02:1b:6e:63:82:2e:f3:2d:b6:30:c0:cf:49:68:42
```

## Contents

| Package | Notes |
|---|---|
| `sigillum` | the application |
| `python3-endesive` | signing library, not packaged in Void |

All other dependencies (`python3-pykcs11`, `fonttools`, `hatchling`, …) come
from the official Void repositories.

## Maintenance

- `srcpkgs/` holds standard `xbps-src` templates, overlaid on a fresh
  shallow clone of `void-linux/void-packages` at build time.
- `ci/check-update.sh` bumps `sigillum` to the latest upstream release.
- `ci/build.sh` builds every architecture inside a `void-glibc-full`
  container (cross-building the non-native ones), then indexes and signs
  the repository with the `XBPS_PRIVKEY` secret.
- Run the workflow by hand from the Actions tab, or push a template change.

To build locally:

```sh
docker run --rm --privileged -v "$PWD:/work" -e ARCHS=x86_64 \
  ghcr.io/void-linux/void-glibc-full sh /work/ci/entry.sh
# repository in ./public/current
```
