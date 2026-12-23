#!/bin/sh

set -e

PROJECT=nbfc-plasma
FAMILY=fedora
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
    *fedora*) ;;
    *) die "not a fedora-family system; use --no-os-check" ;;
  esac
fi

BUILD_DIR="${TMPDIR:-/tmp}/${PROJECT}.${FAMILY}.build"
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR"

SRC="$BUILD_DIR/src"



dnf install -y --setopt=install_weak_deps=False \
  git \
  cmake \
  ninja-build \
  gcc-c++ \
  qt6-qtbase-devel \
  qt6-qtdeclarative-devel \
  rpm-build

# Source tree: --source copies it into the build directory (the original is
# never modified); without --source the project is cloned from GitHub.
if [ -n "$SOURCE" ]; then
  [ -d "$SOURCE" ] || die "not a directory: $SOURCE"
  cp -a "$SOURCE" "$SRC"
else
  git clone "$REPO" "$SRC"
fi

# A stale host build tree (gitignored, created by out-of-tree cmake on the
# host) must not be reused: its CMakeCache.txt records absolute host paths.
rm -rf "$SRC/build"

VERSION=$(cd "$SRC" && ./get_version.sh)

SPEC="$BUILD_DIR/nbfc-plasma.spec"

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

RPM_TOPDIR="$BUILD_DIR/nbfc-plasma.rpm"

rm -rf "$RPM_TOPDIR"

mkdir -p "$RPM_TOPDIR"/BUILD "$RPM_TOPDIR"/BUILDROOT "$RPM_TOPDIR"/RPMS "$RPM_TOPDIR"/SOURCES "$RPM_TOPDIR"/SPECS "$RPM_TOPDIR"/SRPMS

rpmbuild \
  --define "_topdir $RPM_TOPDIR" \
  --define "_srcdir $SRC" \
  -bb "$SPEC"



mkdir -p "$PACKAGE_DIR"
rm -f "$PACKAGE_DIR"/nbfc-plasma-*.rpm

# Version-qualified glob: keeps a debuginfo subpackage (if any) out.
cp "$RPM_TOPDIR"/RPMS/*/nbfc-plasma-"$VERSION"-1.*.rpm "$PACKAGE_DIR/"

if [ -n "$INSTALL" ]; then
  dnf install -y --setopt=tsflags= "$PACKAGE_DIR"/nbfc-plasma-*.rpm
fi
if [ -n "$TEST" ]; then
  test -f /usr/share/plasma/plasmoids/org.nbfc.plasma/metadata.json
fi
