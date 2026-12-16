#!/bin/bash
# Arch Linux. Builds the package with makepkg and installs it again so the
# declared runtime dependencies are pulled in and tested.

set -e

cd "$(dirname "$0")/.."

grep -i "arch linux" /etc/os-release || {
  echo "Not on Arch Linux";
  exit 1
}

pacman -Sy

pacman -S --noconfirm --needed \
  cmake \
  ninja \
  gcc \
  base-devel \
  qt6-base \
  qt6-declarative

SRC_ROOT="$PWD"

BUILD_DIR=/tmp/nbfc-plasma-pkgbuild

SRC_COPY=/tmp/nbfc-plasma-src

rm -rf "$BUILD_DIR" "$SRC_COPY"

rm -f "$SRC_ROOT"/nbfc-plasma-*.pkg.tar.zst

mkdir -p "$BUILD_DIR"

chmod 777 "$BUILD_DIR"

# makepkg runs as nobody and cannot read /root
cp -r "$PWD" "$SRC_COPY"

chmod -R a+rX "$SRC_COPY"

cp "$SRC_ROOT/pkgbuilds/nbfc-plasma-git/PKGBUILD" "$BUILD_DIR/PKGBUILD"

cd "$BUILD_DIR"

runuser -u nobody -- makepkg --noconfirm --nodeps

PACKAGE=$(ls | grep pkg.tar.zst | grep -v debug | head -1)

cp "$PACKAGE" "$SRC_ROOT/"

pacman -U --noconfirm "$PWD/$PACKAGE"