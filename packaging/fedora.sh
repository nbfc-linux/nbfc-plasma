#!/bin/bash

set -e

cd "$(dirname "$0")"

osr=/etc/os-release; [ -r "$osr" ] || osr=/usr/lib/os-release
[ -r "$osr" ] || { echo "Unsupported OS"; exit 1; }
. "$osr"
case " ${ID:-} ${ID_LIKE:-} " in
  *fedora*) ;;
  *) echo "Not on fedora"; exit 1 ;;
esac

dnf install -y --setopt=install_weak_deps=False \
  git \
  cmake \
  ninja-build \
  gcc-c++ \
  qt6-qtbase-devel \
  qt6-qtdeclarative-devel \
  rpm-build

# With an argument, build that source tree instead of cloning from GitHub.
if [ $# -ge 1 ]; then
  [ -d "$1" ] || { echo "Not a directory: $1"; exit 1; }
  SRC="$1"
else
  SRC=/tmp/nbfc-plasma-src

  rm -rf "$SRC"

  git clone https://github.com/nbfc-linux/nbfc-plasma "$SRC"
fi

# A stale host build tree (gitignored, created by out-of-tree cmake on the
# host) must not be reused: its CMakeCache.txt records absolute host paths.
rm -rf "$SRC/build"

VERSION=$(cd "$SRC" && ./get_version.sh)

SPEC=/tmp/nbfc-plasma.spec

cat > "$SPEC" <<'EOF'
Name: nbfc-plasma
Version: @VERSION@
Release: 1
Summary: KDE Plasma 6 widget for NBFC-Linux
License: GPL-3.0-or-later
URL: https://github.com/nbfc-linux/nbfc-plasma
Packager: Benjamin Abendroth <braph93@gmx.de>
AutoReqProv: yes
Requires: qt6-qtbase
Requires: qt6-qtdeclarative

%description
KDE Plasma 6 widget for NBFC-Linux

%build
cmake -B "%{_builddir}/build" -S "%{_srcdir}" -G Ninja \
  -DCMAKE_INSTALL_PREFIX="%{_prefix}"
cmake --build "%{_builddir}/build"

%install
DESTDIR="%{buildroot}" cmake --install "%{_builddir}/build"
# fix: rpmlint W: unstripped-binary-or-object -- strip ELF binaries; strip refuses non-ELF files on its own.
find %{buildroot} -type f -exec strip --strip-unneeded {} + 2>/dev/null || true


%files
%{_libdir}/qt6/qml/org/nbfc/plasma/libnbfcplasma.so
%{_libdir}/qt6/qml/org/nbfc/plasma/libnbfcplasmaplugin.so
%{_libdir}/qt6/qml/org/nbfc/plasma/qmldir
%{_libdir}/qt6/qml/org/nbfc/plasma/package/contents/ui/FanControl.qml
%{_datadir}/plasma/plasmoids/org.nbfc.plasma/metadata.json
%{_datadir}/plasma/plasmoids/org.nbfc.plasma/contents/images/nbfc.png
%{_datadir}/plasma/plasmoids/org.nbfc.plasma/contents/ui/main.qml
%{_datadir}/plasma/plasmoids/org.nbfc.plasma/contents/ui/FanControl.qml
%{_datadir}/icons/hicolor/256x256/apps/nbfc.png
EOF

sed -i \
  -e "s|@VERSION@|$VERSION|g" \
  "$SPEC"

cat >> "$SPEC" <<EOF
%changelog
* $(LC_ALL=C date '+%a %b %d %Y') Benjamin Abendroth <braph93@gmx.de> - $VERSION-1
- Update to $VERSION
EOF

RPM_TOPDIR=/tmp/nbfc-plasma.rpm

rm -rf "$RPM_TOPDIR"

mkdir -p "$RPM_TOPDIR"/{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS}

rpmbuild \
  --define "_topdir $RPM_TOPDIR" \
  --define "_srcdir $SRC" \
  -bb "$SPEC"

OUT_DIR="/root/$(basename "$0" .sh)/packages"

rm -f "$OUT_DIR"/nbfc-plasma-*.rpm

mkdir -p "$OUT_DIR"

# Version-qualified glob: keeps a debuginfo subpackage (if any) out.
cp "$RPM_TOPDIR"/RPMS/*/nbfc-plasma-"$VERSION"-1.*.rpm "$OUT_DIR/"

dnf install -y --setopt=tsflags= "$OUT_DIR"/nbfc-plasma-*.rpm

test -f /usr/share/plasma/plasmoids/org.nbfc.plasma/metadata.json
