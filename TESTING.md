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

## Fake NBFC

If no "real" nbfc is installed (or the machine has no supported hardware),
use the fake client/server stack from the
[nbfc-lib](https://github.com/nbfc-linux/nbfc-lib) repository (`fake/`).
Its Makefile installs it into PATH under the real names:

    git clone https://github.com/nbfc-linux/nbfc-lib.git
    make -C nbfc-lib install-fake   # installs `nbfc` + `nbfc_service`; honors PREFIX/DESTDIR

Afterwards `nbfc start`, `nbfc status` and `nbfc set ...` work without
hardware or root, and this frontend finds them exactly like the real
package. Usage and deliberate deviations: docstring of `fake/nbfc.py`.
