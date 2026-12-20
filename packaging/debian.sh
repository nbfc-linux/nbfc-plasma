#!/bin/bash

set -e

cd "$(dirname "$0")"

# apt (tzdata) must not prompt for interactive configuration inside the container
export DEBIAN_FRONTEND=noninteractive

osr=/etc/os-release; [ -r "$osr" ] || osr=/usr/lib/os-release
[ -r "$osr" ] || { echo "Unsupported OS"; exit 1; }
. "$osr"
case " ${ID:-} ${ID_LIKE:-} " in
  *debian*|*ubuntu*) ;;  # Mint 21: ID_LIKE=ubuntu without debian
  *) echo "Not on debian"; exit 1 ;;
esac

apt update

apt install -y --no-install-recommends \
  ca-certificates \
  git \
  cmake \
  ninja-build \
  g++ \
  qt6-base-dev \
  qt6-declarative-dev

# With an argument, build that source tree instead of cloning from GitHub.
if [ $# -ge 1 ]; then
  [ -d "$1" ] || { echo "Not a directory: $1"; exit 1; }
  SRC="$1"
else
  SRC=/tmp/nbfc-plasma-src

  rm -rf "$SRC"

  git clone https://github.com/nbfc-linux/nbfc-plasma "$SRC"
fi

VERSION=$(cd "$SRC" && ./get_version.sh)
ARCH=$(dpkg --print-architecture)

rm -rf /tmp/nbfc-plasma.build /tmp/nbfc-plasma.deb-tree
# A stale host build tree (gitignored, created by out-of-tree cmake on the
# host) must not be reused: its CMakeCache.txt records absolute host paths.
rm -rf "$SRC/build"

cmake -B "$SRC/build" -S "$SRC" -G Ninja -DCMAKE_INSTALL_PREFIX=/usr

cmake --build "$SRC/build"

DESTDIR=/tmp/nbfc-plasma.build cmake --install "$SRC/build"

DEST_DIR=/tmp/nbfc-plasma.deb-tree

mkdir -p "$DEST_DIR/DEBIAN"

cp -a /tmp/nbfc-plasma.build/usr "$DEST_DIR/"

# fix: lintian E: unstripped-binary-or-object -- strip ELF binaries; strip refuses non-ELF files on its own.
find "$DEST_DIR" -type f -exec strip --strip-unneeded {} + 2>/dev/null || true

INSTALLED_SIZE=$(find "$DEST_DIR" -type f -not -path "$DEST_DIR/DEBIAN/*" -printf '%s\n' | awk '{s+=$1} END {printf "%d\n", s/1024}')

# fix: lintian E: extended-description-is-empty -- policy 3.4 requires an
# extended description (indented continuation lines after the synopsis).
# NOTE: the comment must stay OUTSIDE the control-file heredoc below; '#'
# lines inside it end up in DEBIAN/control and break dpkg-deb parsing.
cat > "$DEST_DIR/DEBIAN/control" <<'EOF'
Package: nbfc-plasma
Version: @VERSION@
Architecture: @ARCH@
Maintainer: Benjamin Abendroth <braph93@gmx.de>
Installed-Size: @INSTALLED_SIZE@
Depends: libc6, libstdc++6, libqt6core6, libqt6qml6, qml6-module-qtquick-controls
Section: kde
Priority: optional
Homepage: https://github.com/nbfc-linux/nbfc-plasma
Description: KDE Plasma 6 widget for NBFC-Linux
 A KDE Plasma 6 plasmoid that displays and controls the fans of the
 system via the nbfc-linux daemon. Each detected fan gets a slider
 plus an automatic-mode checkbox; every change is applied with a
 single 'nbfc set' invocation.
EOF

sed -i \
  -e "s|@VERSION@|$VERSION|g" \
  -e "s|@ARCH@|$ARCH|g" \
  -e "s|@INSTALLED_SIZE@|$INSTALLED_SIZE|g" \
  "$DEST_DIR/DEBIAN/control"

mkdir -p "$DEST_DIR/usr/share/doc/nbfc-plasma"
cat > "$DEST_DIR/usr/share/doc/nbfc-plasma/copyright" <<'EOF'
Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/
Upstream-Name: nbfc-plasma
Source: https://github.com/nbfc-linux/nbfc-plasma

Files: *
Copyright: 2026 Benjamin Abendroth
License: GPL-3+
EOF

BUILD_DATE=$(date +%F)
cat > "$DEST_DIR/usr/share/doc/nbfc-plasma/changelog" <<EOF
nbfc-plasma ($VERSION) stable; urgency=medium

  * Package built on $BUILD_DATE.

 -- Benjamin Abendroth <braph93@gmx.de>  $(date -R)
EOF
gzip -9 -n -f "$DEST_DIR/usr/share/doc/nbfc-plasma/changelog"

# md5sums sorted bytewise (LC_ALL=C) like fpm/Ruby.
(cd "$DEST_DIR" && find . -type f -not -path './DEBIAN/*' -printf '%P\n' | LC_ALL=C sort | while IFS= read -r f; do md5sum "$f"; done) > "$DEST_DIR/DEBIAN/md5sums"

OUT_DIR="/root/$(basename "$0" .sh)/packages"

rm -f "$OUT_DIR"/nbfc-plasma_*.deb

mkdir -p "$OUT_DIR"

PKG="$OUT_DIR/nbfc-plasma_${VERSION}_${ARCH}.deb"
dpkg-deb --build --root-owner-group -Zgzip "$DEST_DIR" "$PKG"

apt install -y "$PKG"

test -f /usr/share/plasma/plasmoids/org.nbfc.plasma/metadata.json
