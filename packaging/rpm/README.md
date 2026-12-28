# ckb-next-looney (Fedora / RHEL / openSUSE `.rpm` Packaging)

Local `.rpm` packaging for [LoONeYChIKuN's `ckb-next` fork](https://github.com/looneychikun/ckb-next) (`master` branch, including [PR #1](https://github.com/looneychikun/ckb-next/pull/1)), which fixes Bragi suspend/resume URB loss and daemon shutdown/reboot hangs.

Supports Fedora 41+ / Rawhide, Nobara, openSUSE Tumbleweed/Leap (Qt6 + Wayland), and RHEL/Rocky/AlmaLinux 8 & 9 (automatic Qt5 fallback when `rhel < 10`, with EPEL + CRB/PowerTools enabled).

## Build Options

- Qt6 GUI on Fedora / openSUSE / RHEL 10+ (`WITH_GUI=1`, `PREFER_QT6=1`, `USE_WAYLAND=1`)
- Automatic Qt5 fallback on RHEL / Rocky / AlmaLinux 8 & 9
- XCB idle & active-window detection (`USE_XCB=1`)
- DBus status-notifier tray menu (`USE_DBUS_MENU=1`)
- Built-in updater disabled (`DISABLE_UPDATER=1`)
- Explicit systemd unit generation (`FORCE_INIT_SYSTEM=systemd`)

## Quick Install (Fedora / RHEL / openSUSE)

```bash
git clone https://github.com/looneychikun/ckb-next.git
cd ckb-next/packaging/rpm
./install.sh
```

If stock `ckb-next` is already installed, `dnf install --allowerasing` will cleanly replace it with `ckb-next-looney` (which provides and conflicts with `ckb-next`).

> **Note (RHEL / Rocky / AlmaLinux 8 & 9):** Ensure EPEL and PowerTools (EL8) or CRB (EL9) repositories are enabled before running `./install.sh` so `quazip-qt5-devel` and `dbusmenu-qt5-devel` can be resolved.

## Options & Updating Later

```bash
cd ckb-next/packaging/rpm
./install.sh --pull
```

To build the `.rpm` file without installing it:

```bash
./install.sh --build-only
```

To skip installing build dependencies (if already installed):

```bash
./install.sh --no-deps
```

## Preventing Distro Repo Overwrites

Because this package is named `ckb-next-looney` (providing/conflicting with `ckb-next`), normal `dnf upgrade` / `zypper dup` runs will not overwrite it with the stock `ckb-next` package.

For extra safety on Fedora/RHEL, you can also add `exclude=ckb-next` under `[main]` in `/etc/dnf/dnf.conf`.
