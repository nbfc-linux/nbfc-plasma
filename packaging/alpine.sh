#!/bin/sh

set -e

cd "$(dirname "$0")"

osr=/etc/os-release; [ -r "$osr" ] || osr=/usr/lib/os-release
[ -r "$osr" ] || { echo "Unsupported OS"; exit 1; }
. "$osr"
case " ${ID:-} ${ID_LIKE:-} " in
  *alpine*) ;;
  *) echo "Not on alpine"; exit 1 ;;
esac

# Plasma 6 plasmoid (Qt6 QML). qt6-qtbase-dev provides the Qt6 Core CMake
# package and qmake6 (the CMakeLists queries it for the QML import dir);
# qt6-qtdeclarative-dev provides the Qt6 Qml CMake package. samurai provides
# the ninja backend cmake's Ninja generator needs (Alpine's ninja-build
# package keeps its binary outside PATH, in /usr/lib/ninja-build/bin/).
DEPENDS="qt6-qtbase qt6-qtdeclarative hicolor-icon-theme"
MAKEDEPS="cmake samurai pkgconf qt6-qtbase-dev qt6-qtdeclarative-dev"
apk add abuild build-base git $MAKEDEPS $DEPENDS

# With an argument, build that source tree instead of cloning from GitHub.
if [ $# -ge 1 ]; then
  [ -d "$1" ] || { echo "Not a directory: $1"; exit 1; }
  SRC="$1"
else
  rm -rf nbfc-plasma
  git clone https://github.com/nbfc-linux/nbfc-plasma
  SRC=nbfc-plasma
fi

# busybox sed's BRE only captures correctly when the capture group is
# followed by .* in the pattern. The project() line of CMakeLists.txt
# carries the version.
VERSION=$(sed -n 's/.*project([^)]*VERSION \([0-9][0-9.]*\).*/\1/p' "$SRC/CMakeLists.txt" | head -1)

# abuild builds in place: APKBUILD, source tarball and the generated src/pkg
# trees all live in the working directory. Stage the source tree as a tarball
# named like an upstream release, so the APKBUILD's source/sha512sums
# machinery works unchanged.
rm -rf apkbuild
mkdir -p "apkbuild/work/nbfc-plasma-$VERSION"
cp -a "$SRC/." "apkbuild/work/nbfc-plasma-$VERSION/"
# Drop leftover out-of-tree build directories from the source tree: a stale
# CMakeCache.txt or meson-private from a host build points at host paths and
# makes the configure step inside the build chroot fail.
find "apkbuild/work/nbfc-plasma-$VERSION" -type d -name build -exec rm -rf {} \; 2>/dev/null
tar -C apkbuild/work -czf "apkbuild/nbfc-plasma-$VERSION.tar.gz" "nbfc-plasma-$VERSION"
SHA512=$(sha512sum "apkbuild/nbfc-plasma-$VERSION.tar.gz" | cut -d' ' -f1)
cd apkbuild

# The APKBUILD, written inplace: version, arch, deps and checksum are
# substituted below, everything else is fixed.
cat > APKBUILD <<'EOF'
pkgname=nbfc-plasma
pkgver=@VERSION@
pkgrel=0
pkgdesc="Plasma 6 widget for nbfc-linux fan control"
maintainer="Benjamin Abendroth <braph93@gmx.de>"
url="https://github.com/nbfc-linux/nbfc-plasma"
arch="@ARCH@"
license="GPL-3.0-or-later"
depends="@DEPENDS@"
makedepends="@MAKEDEPS@"
options="!check"
source="$pkgname-$pkgver.tar.gz"
sha512sums="@SHA512@  $pkgname-$pkgver.tar.gz"

prepare() {
  cd "$builddir"
  # Nothing to generate: CMake handles everything.
  true
}

build() {
  cd "$builddir"
  # CMake's defaults with prefix=/usr are FHS correct: bindir=bin,
  # libdir=lib, sysconfdir=/etc (absolute).
  cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
  cmake --build build
}

package() {
  cd "$builddir"
  DESTDIR="$pkgdir" cmake --install build
}
EOF
sed -i -e "s|@VERSION@|$VERSION|g" -e "s|@ARCH@|$(uname -m)|g" \
  -e "s|@DEPENDS@|$DEPENDS|g" -e "s|@MAKEDEPS@|$MAKEDEPS|g" \
  -e "s|@SHA512@|$SHA512|g" APKBUILD

# abuild refuses to run as root without -F; the build happens inside a
# throwaway podman container, so that is fine here. The generated signing key
# must be trusted system-wide, or abuild's own repository index step fails
# with "UNTRUSTED signature".
abuild-keygen -a -n
cp /root/.config/abuild/*.rsa.pub /etc/apk/keys/
abuild -F

# Move the built package where build.py picks it up. abuild writes it under
# REPODEST (/root/.local/share/abuild/<repo>/<arch>/ by default).
mkdir -p /root/alpine/packages
rm -f /root/alpine/packages/*.apk
find /root/.local/share/abuild -name "nbfc-plasma-$VERSION-r0.apk" -exec cp -a {} /root/alpine/packages/ \;

# Prove the package is installable: apk installs a local .apk file with
# --allow-untrusted (the signing key is not in the target's trust store).
apk add --allow-untrusted /root/alpine/packages/nbfc-plasma-*.apk
# The plasmoid is QML, there is no binary to run: check that the KPackage
# metadata and the QML module landed in the right places.
[ -f /usr/share/plasma/plasmoids/org.nbfc.plasma/metadata.json ] || { echo "plasmoid metadata missing"; exit 1; }
[ -n "$(find /usr/lib/qt6/qml/org/nbfc/plasma -name '*.so' -type f 2>/dev/null)" ] || { echo "QML module missing"; exit 1; }
echo "nbfc-plasma: installed OK"