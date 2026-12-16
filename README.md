# nbfc-plasma

A Plasma 6 plasmoid for controlling nbfc-linux fan speeds — the counterpart to
nbfc-xfce4-tray: one slider plus an auto checkbox per fan. Communication goes
over the nbfc daemon's Unix socket.

## Installation

No GitHub release yet: the per-distro download links are generated into this
section by `tools/update_readme.py` once a release exists. Until then,
install from source (see below) or build distro packages with
`packaging/build.py`.

## Dependencies

- nbfc-linux (daemon; the `nbfc` client must be in PATH)
- Plasma 6, Qt 6 (qt6-base-dev, qt6-declarative-dev), cmake, ninja

## Building and Installing

Easy: `./install.sh` (system-wide into `/usr`, detailed below).

Release/packaging variants: `DESTDIR=$pkgdir ./install.sh` stages into
`$pkgdir` without sudo; `PREFIX=$HOME/.local ./install.sh` installs user-local
without sudo.

System-wide (recommended — the QML backend then lands in the import path Qt6
searches and works without further environment variables):

    cmake -B build -G Ninja -DCMAKE_INSTALL_PREFIX=/usr
    cmake --build build
    sudo cmake --install build

User-local (without sudo):

    cmake -B build -G Ninja -DCMAKE_INSTALL_PREFIX=$HOME/.local
    cmake --build build
    cmake --install build

With a user install prefix Qt6 does **not** automatically look in `~/.local` —
for that, `QML2_IMPORT_PATH=$HOME/.local/lib/$(dpkg-architecture -qDEB_HOST_MULTIARCH)/qt6/qml`
must be set (deliberately) in the Plasma session. After installation, right-click
the task bar in Plasma → "Add Widgets" → search for "NBFC".

## Packaging

`packaging/build.py` builds packages for 12 distributions via podman; each
family script installs the package it built inside the container as a
dependency test. The AUR release PKGBUILD is generated from
`pkgbuilds/nbfc-plasma/PKGBUILD.in` by `tools/update_pkgbuild.py`, and
`README.md` from `README.md.in` by `tools/update_readme.py`; both tools fill
in the values of the latest GitHub release (tag, tarball sha256, package
download links). Run `make` to regenerate both — this works once the
repository has a release. The PKGBUILD that `packaging/arch-linux.sh`
builds with lives in `pkgbuilds/nbfc-plasma-git/`.

## License

GPL-3.0-only (like nbfc-xfce4-tray).
