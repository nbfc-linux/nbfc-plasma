#!/bin/sh

set -e

PROJECT=nbfc-plasma
FAMILY=debian
REPO=https://github.com/nbfc-linux/nbfc-plasma

die() {
  echo "$0: $1" >&2
  exit 1
}

usage() {
  cat <<EOF
Usage: $0 [OPTION]...

Builds the $PROJECT package for the $FAMILY family.

Options:
  --source <DIR>       Build the source tree in <DIR> instead of cloning
                       $REPO. The tree is copied into the build directory;
                       the original is never modified.
  --package-dir <DIR>  Copy the built package to <DIR>
                       (default: current working directory).
  --no-os-check        Build even when the OS is not of the $FAMILY family.
  --install            Install the built package after building.
  --test               Test the installed package (requires --install).
  --help               Show this help and exit.
EOF
}

SOURCE=
PACKAGE_DIR=$(pwd)
OS_CHECK=yes
INSTALL=
TEST=

while [ $# -gt 0 ]; do
  case "$1" in
    --help)
      usage
      exit 0
      ;;
    --source=*)
      SOURCE=${1#--source=}
      ;;
    --source)
      [ $# -ge 2 ] || die "--source needs a value"
      SOURCE=$2
      shift
      ;;
    --package-dir=*)
      PACKAGE_DIR=${1#--package-dir=}
      ;;
    --package-dir)
      [ $# -ge 2 ] || die "--package-dir needs a value"
      PACKAGE_DIR=$2
      shift
      ;;
    --no-os-check)
      OS_CHECK=no
      ;;
    --install)
      INSTALL=yes
      ;;
    --test)
      TEST=yes
      ;;
    *)
      die "unknown option: $1 (see --help)"
      ;;
  esac
  shift
done

if [ -n "$TEST" ] && [ -z "$INSTALL" ]; then
  die "--test requires --install"
fi

if [ "$(id -u)" -ne 0 ]; then
  die "must run as root"
fi

if [ "$OS_CHECK" = yes ]; then
  osr=/etc/os-release
  [ -r "$osr" ] || osr=/usr/lib/os-release
  [ -r "$osr" ] || die "cannot read os-release; use --no-os-check"
  . "$osr"
  case " ${ID:-} ${ID_LIKE:-} " in
    *debian*|*ubuntu*) ;;  # Mint 21: ID_LIKE=ubuntu without debian
    *) die "not a debian-family system; use --no-os-check" ;;
  esac
fi

BUILD_DIR="${TMPDIR:-/tmp}/${PROJECT}.${FAMILY}.build"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

SRC="$BUILD_DIR/src"


# apt (tzdata) must not prompt for interactive configuration inside the container
export DEBIAN_FRONTEND=noninteractive


apt update

apt install -y --no-install-recommends \
  ca-certificates \
  git \
  cmake \
  ninja-build \
  g++ \
  qt6-base-dev \
  qt6-declarative-dev

# Source tree: --source copies it into the build directory (the original is
# never modified); without --source the project is cloned from GitHub.
if [ -n "$SOURCE" ]; then
  [ -d "$SOURCE" ] || die "not a directory: $SOURCE"
  cp -a "$SOURCE" "$SRC"
else
  git clone "$REPO" "$SRC"
fi

VERSION=$(cd "$SRC" && ./get_version.sh)
ARCH=$(dpkg --print-architecture)

rm -rf /tmp/nbfc-plasma.build /tmp/nbfc-plasma.deb-tree
# A stale host build tree (gitignored, created by out-of-tree cmake on the
# host) must not be reused: its CMakeCache.txt records absolute host paths.
rm -rf "$SRC/build"

cmake -B "$SRC/build" -S "$SRC" -G Ninja -DCMAKE_INSTALL_PREFIX=/usr

cmake --build "$SRC/build"

DESTDIR="$BUILD_DIR/plasma-install" cmake --install "$SRC/build"

DEST_DIR="$BUILD_DIR/nbfc-plasma.deb-tree"

mkdir -p "$DEST_DIR/DEBIAN"

cp -a "$BUILD_DIR/plasma-install/usr" "$DEST_DIR/"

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



mkdir -p "$PACKAGE_DIR"
rm -f "$PACKAGE_DIR"/nbfc-plasma_*.deb

PKG="$PACKAGE_DIR/nbfc-plasma_${VERSION}_${ARCH}.deb"
dpkg-deb --build --root-owner-group -Zgzip "$DEST_DIR" "$PKG"

if [ -n "$INSTALL" ]; then
  apt install -y "$PKG"
fi

if [ -n "$TEST" ]; then
  test -f /usr/share/plasma/plasmoids/org.nbfc.plasma/metadata.json
fi
