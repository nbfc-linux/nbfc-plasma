#!/bin/bash

set -e

osr=/etc/os-release; [ -r "$osr" ] || osr=/usr/lib/os-release
[ -r "$osr" ] || { echo "Unsupported OS"; exit 1; }
. "$osr"
case " ${ID:-} ${ID_LIKE:-} " in
  *arch*) ;;
  *) echo "Not on arch"; exit 1 ;;
esac

pacman -Sy

pacman -S --noconfirm --needed \
  git \
  cmake \
  ninja \
  gcc \
  base-devel \
  qt6-base \
  qt6-declarative

SRC=/tmp/nbfc-plasma-src

rm -rf "$SRC" /tmp/nbfc-plasma-pkgbuild

git clone https://github.com/nbfc-linux/nbfc-plasma "$SRC"

chmod -R a+rX "$SRC"

BUILD_DIR=/tmp/nbfc-plasma-pkgbuild

mkdir -p "$BUILD_DIR"

# makepkg refuses to run as root and runs as nobody here; nobody needs an
# accessible cwd and must not be locked out of a root-only directory like
# /root, so the build happens under /tmp with world-accessible permissions.
chmod 777 "$BUILD_DIR"

cp "$SRC/pkgbuilds/nbfc-plasma-git/PKGBUILD" "$BUILD_DIR/PKGBUILD"

cd "$BUILD_DIR"

runuser -u nobody -- makepkg -d

PKG=$(ls | grep pkg.tar.zst | grep -v debug)

OUT_DIR="/root/$(basename "$0" .sh)/packages"

rm -f "$OUT_DIR"/nbfc-plasma-*.pkg.tar.zst

mkdir -p "$OUT_DIR"

cp "$PKG" "$OUT_DIR/"

pacman -U --noconfirm "$OUT_DIR/$PKG"
