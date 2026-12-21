# Testing

## Distributions

Test on every distribution nbfc-linux ships packages for:

- Arch Linux
- Debian Bookworm
- Debian Trixie
- Ubuntu Jammy
- Ubuntu Noble
- Ubuntu Resolute
- Linux Mint 21
- Linux Mint 22
- Fedora 43
- Fedora 44
- Fedora 45
- openSUSE Tumbleweed
- Void Linux
- Alpine Linux

Build each with `packaging/build.py --os <distro> --local ...`; each family
script installs the package it built inside the container as a dependency
test.

## Functional tests

- Fan control: add the plasmoid to a panel, verify one slider plus an auto
  checkbox per fan; dragging a slider or toggling auto issues exactly one
  `nbfc set` command per user action; a stopped daemon surfaces an error in
  the widget instead of failing silently.
- Session types: Plasma 6 runs on both X11 and Wayland — test the plasmoid
  in both session types where practical (X11: `startplasma-x11` under
  Xvfb; Wayland: a real or nested compositor session). The widget talks
  only to the nbfc daemon's Unix socket, so both sessions must behave
  identically.

## Fake daemon

The fake daemon `fake_nbfc_server.py` lives in the
[nbfc-lib](https://github.com/nbfc-linux/nbfc-lib) repository:

    python3 fake_nbfc_server.py --fan=cpu --fan=gpu
