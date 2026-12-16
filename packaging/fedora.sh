#!/bin/bash
# Fedora family. Builds the package and installs it again so the declared
# runtime dependencies are pulled in and tested.

DEST_DIR=/tmp/nbfc-plasma.build

set -e

cd "$(dirname "$0")/.."

cat /etc/fedora-release || {
  echo "Not on fedora";
  exit 1
}

dnf install -y \
  cmake \
  ninja-build \
  gcc-c++ \
  qt6-qtbase-devel \
  qt6-qtdeclarative-devel \
  ruby \
  rubygems \
  rpm-build

export PATH="$(ruby -r rubygems -e 'print Gem.user_dir')/bin:$PATH"

type fpm || {
  gem install --user-install fpm
}

rm -rf build

rm -f nbfc-plasma-*.rpm

VERSION=$(./get_version.sh)

cmake -B build -G Ninja -DCMAKE_INSTALL_PREFIX=/usr

cmake --build build

rm -rf "$DEST_DIR"

DESTDIR="$DEST_DIR" cmake --install build

fpm -s dir -t rpm \
  -n nbfc-plasma \
  -v "$VERSION" \
  --license "GPL-3.0-only" \
  --maintainer "Benjamin Abendroth (braph93@gmx.de)" \
  --description "KDE Plasma 6 widget for NBFC-Linux" \
  --url "https://github.com/nbfc-linux/nbfc-plasma" \
  --depends "qt6-qtbase" \
  --depends "qt6-qtdeclarative" \
  --prefix / \
  -C "$DEST_DIR" \
  usr

dnf install -y ./nbfc-plasma-*.rpm