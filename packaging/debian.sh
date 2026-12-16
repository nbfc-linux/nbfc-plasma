#!/bin/bash
# Debian/Ubuntu/Mint family. Builds the package and installs it again so the
# declared runtime dependencies are pulled in and tested.

DEST_DIR=/tmp/nbfc-plasma.build

set -e

cd "$(dirname "$0")/.."

command -v apt-get >/dev/null || {
  echo "Not on debian family";
  exit 1
}

apt update

apt install -y \
  cmake \
  ninja-build \
  g++ \
  qt6-base-dev \
  qt6-declarative-dev \
  ruby \
  binutils

export PATH="$(ruby -r rubygems -e 'print Gem.user_dir')/bin:$PATH"

type fpm || {
  gem install --user-install fpm
}

rm -rf build

rm -f nbfc-plasma_*.deb

VERSION=$(./get_version.sh)

cmake -B build -G Ninja -DCMAKE_INSTALL_PREFIX=/usr

cmake --build build

rm -rf "$DEST_DIR"

DESTDIR="$DEST_DIR" cmake --install build

fpm -s dir -t deb \
  -n nbfc-plasma \
  -v "$VERSION" \
  --license "GPL-3.0-only" \
  --maintainer "Benjamin Abendroth (braph93@gmx.de)" \
  --description "KDE Plasma 6 widget for NBFC-Linux" \
  --url "https://github.com/nbfc-linux/nbfc-plasma" \
  --depends "libqt6core6" \
  --depends "libqt6qml6" \
  --depends "qml6-module-qtquick-controls" \
  --prefix / \
  -C "$DEST_DIR" \
  usr

apt install -y ./nbfc-plasma_*.deb