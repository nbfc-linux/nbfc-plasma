#!/bin/bash
# openSUSE family. Builds the package and installs it again so the declared
# runtime dependencies are pulled in and tested.

DEST_DIR=/tmp/nbfc-plasma.build

set -e

cd "$(dirname "$0")/.."

grep -i suse /etc/os-release || {
  echo "Not on Open Suse";
  exit 1
}

zypper -n --gpg-auto-import-keys install --no-recommends \
  cmake \
  ninja \
  gcc-c++ \
  qt6-base-devel \
  qt6-declarative-devel \
  ruby \
  rpm-build

GEM_BIN="$(ruby -r rubygems -e 'print Gem.user_dir')/bin"

export PATH="$GEM_BIN:$PATH"

type fpm || {
  gem install --user-install fpm
  # openSUSE rubygems names gem executables with a ruby version suffix.
  ln -sf "$GEM_BIN"/fpm.* "$GEM_BIN/fpm"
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
  --depends "libQt6Core6" \
  --depends "libQt6Qml6" \
  --depends "libQt6QuickControls2-6" \
  --prefix / \
  -C "$DEST_DIR" \
  usr

zypper --no-gpg-checks -n install ./nbfc-plasma-*.rpm