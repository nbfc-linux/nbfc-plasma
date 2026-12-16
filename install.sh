#!/bin/sh
set -e

# PREFIX: install prefix (default /usr).
# DESTDIR: stage for packaging; then no sudo is needed.
PREFIX="${PREFIX:-/usr}"

rm -rf build
cmake -B build -G Ninja -DCMAKE_INSTALL_PREFIX="$PREFIX"
cmake --build build

if [ -n "$DESTDIR" ]; then
  cmake --install build
else
  # sudo only if the prefix needs it.
  [ -w "$PREFIX" ] || [ -w "$(dirname "$PREFIX")" ] || SUDO=sudo
  $SUDO cmake --install build
fi
