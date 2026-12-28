# ckb-next-looney (Debian / Ubuntu `.deb` Packaging)

Local `.deb` packaging for [LoONeYChIKuN's `ckb-next` fork](https://github.com/looneychikun/ckb-next) (`master` branch, including [PR #1](https://github.com/looneychikun/ckb-next/pull/1)), which fixes Bragi suspend/resume URB loss and daemon shutdown/reboot hangs.

Supports Debian 12/13, Ubuntu 24.04+ (Qt6 + Wayland), and Ubuntu 22.04 (automatic Qt5 fallback), plus derivatives such as Pop!_OS and Linux Mint.

## Build Options

- Qt6 GUI on Debian 12+ / Ubuntu 24.04+ (`WITH_GUI=1`, `PREFER_QT6=1`, `USE_WAYLAND=1`)
- Automatic Qt5 fallback on older releases without `libquazip1-qt6-dev`
- XCB idle & active-window detection (`USE_XCB=1`)
- DBus status-notifier tray menu (`USE_DBUS_MENU=1`)
- Built-in updater disabled (`DISABLE_UPDATER=1`)
- Explicit systemd unit generation (`FORCE_INIT_SYSTEM=systemd`)

## Quick Install (Debian / Ubuntu)

```bash
git clone https://github.com/looneychikun/ckb-next.git
cd ckb-next/packaging/deb
./install.sh
```

If stock `ckb-next` is already installed, `apt` will automatically replace it with `ckb-next-looney` (which provides, conflicts with, and replaces `ckb-next`).

## Options & Updating Later

```bash
cd ckb-next/packaging/deb
./install.sh --pull
```

To build the `.deb` file without installing it:

```bash
./install.sh --build-only
```

To skip installing build dependencies via `apt-get` (if already installed):

```bash
./install.sh --no-deps
```

## Preventing Distro Repo Overwrites

Because this package is named `ckb-next-looney` (providing/replacing `ckb-next`), normal `apt upgrade` runs will not overwrite it with the stock Debian/Ubuntu `ckb-next` package.
