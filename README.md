# nbfc-plasma

A Plasma 6 plasmoid for controlling nbfc-linux fan speeds — the counterpart to
nbfc-xfce4-tray: one slider plus an auto checkbox per fan. Communication goes
over the nbfc daemon's Unix socket.

## Installation

| Operating System        | Download                       | Command                                                                            |
|-------------------------|--------------------------------|------------------------------------------------------------------------------------
| Arch Linux              | [0.2.0](https://github.com/nbfc-linux/nbfc-plasma/releases/download/0.2.0/arch-linux-nbfc-plasma-git-0.2.0-1-x86_64.pkg.tar.zst)       | `sudo pacman -U ./arch-linux-nbfc-plasma-git-0.2.0-1-x86_64.pkg.tar.zst`                                             |
| Debian Trixie           | [0.2.0](https://github.com/nbfc-linux/nbfc-plasma/releases/download/0.2.0/debian-trixie-nbfc-plasma_0.2.0_amd64.deb)   | `sudo apt install ./debian-trixie-nbfc-plasma_0.2.0_amd64.deb`                                       |
| Debian Bookworm         | [0.2.0](https://github.com/nbfc-linux/nbfc-plasma/releases/download/0.2.0/debian-bookworm-nbfc-plasma_0.2.0_amd64.deb) | `sudo apt install ./debian-bookworm-nbfc-plasma_0.2.0_amd64.deb`                                     |
| Ubuntu Resolute         | [0.2.0](https://github.com/nbfc-linux/nbfc-plasma/releases/download/0.2.0/ubuntu-resolute-nbfc-plasma_0.2.0_amd64.deb) | `sudo apt install ./ubuntu-resolute-nbfc-plasma_0.2.0_amd64.deb`                                     |
| Ubuntu Noble            | [0.2.0](https://github.com/nbfc-linux/nbfc-plasma/releases/download/0.2.0/ubuntu-noble-nbfc-plasma_0.2.0_amd64.deb)    | `sudo apt install ./ubuntu-noble-nbfc-plasma_0.2.0_amd64.deb`                                        |
| Ubuntu Jammy            | [0.2.0](https://github.com/nbfc-linux/nbfc-plasma/releases/download/0.2.0/ubuntu-jammy-nbfc-plasma_0.2.0_amd64.deb)    | `sudo apt install ./ubuntu-jammy-nbfc-plasma_0.2.0_amd64.deb`                                        |
| Linux Mint 22 (Wilma)   | [0.2.0](https://github.com/nbfc-linux/nbfc-plasma/releases/download/0.2.0/linux-mint-22-nbfc-plasma_0.2.0_amd64.deb)   | `sudo apt install ./linux-mint-22-nbfc-plasma_0.2.0_amd64.deb`                                       |
| Linux Mint 21 (Vanessa) | [0.2.0](https://github.com/nbfc-linux/nbfc-plasma/releases/download/0.2.0/linux-mint-21-nbfc-plasma_0.2.0_amd64.deb)   | `sudo apt install ./linux-mint-21-nbfc-plasma_0.2.0_amd64.deb`                                       |
| Fedora 45               | [0.2.0](https://github.com/nbfc-linux/nbfc-plasma/releases/download/0.2.0/fedora-45-nbfc-plasma-0.2.0-1.x86_64.rpm)       | `sudo dnf install ./fedora-45-nbfc-plasma-0.2.0-1.x86_64.rpm`                                           |
| Fedora 44               | [0.2.0](https://github.com/nbfc-linux/nbfc-plasma/releases/download/0.2.0/fedora-44-nbfc-plasma-0.2.0-1.x86_64.rpm)       | `sudo dnf install ./fedora-44-nbfc-plasma-0.2.0-1.x86_64.rpm`                                           |
| Fedora 43               | [0.2.0](https://github.com/nbfc-linux/nbfc-plasma/releases/download/0.2.0/fedora-43-nbfc-plasma-0.2.0-1.x86_64.rpm)       | `sudo dnf install ./fedora-43-nbfc-plasma-0.2.0-1.x86_64.rpm`                                           |
| OpenSuse (Tumbleweed)   | [0.2.0](https://github.com/nbfc-linux/nbfc-plasma/releases/download/0.2.0/opensuse-nbfc-plasma-0.2.0-1.x86_64.rpm)        | `sudo zypper install ./opensuse-nbfc-plasma-0.2.0-1.x86_64.rpm`                                         |
| Void Linux              | [0.2.0](https://github.com/nbfc-linux/nbfc-plasma/releases/download/0.2.0/void-nbfc-plasma-0.2.0_1.x86_64.xbps)            | `sudo xbps-rindex -a ./void-nbfc-plasma-0.2.0_1.x86_64.xbps && sudo xbps-install -y -R . void-nbfc-plasma-0.2.0_1.x86_64.xbps` |
| Alpine Linux            | [0.2.0](https://github.com/nbfc-linux/nbfc-plasma/releases/download/0.2.0/alpine-nbfc-plasma-0.2.0-r0.apk)          | `sudo apk add --allow-untrusted ./alpine-nbfc-plasma-0.2.0-r0.apk`                                |

Arch Linux users can also install the plasmoid from the Arch User Repository:

```sh
yay -S nbfc-plasma
```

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



