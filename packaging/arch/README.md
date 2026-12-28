# ckb-next-looney-git (Arch / CachyOS PKGBUILD)

Local Arch / CachyOS packaging for [LoONeYChIKuN's `ckb-next` fork](https://github.com/looneychikun/ckb-next) (`master` branch, including [PR #1](https://github.com/looneychikun/ckb-next/pull/1)), which fixes Bragi suspend/resume URB loss and daemon shutdown/reboot hangs.

## Build Options

- Qt6 GUI (`WITH_GUI=1`, `PREFER_QT6=1`)
- Wayland idle detection (`USE_WAYLAND=1`)
- XCB idle & active-window detection (`USE_XCB=1`)
- DBus status-notifier tray menu (`USE_DBUS_MENU=1`)
- Built-in updater disabled (`DISABLE_UPDATER=1`)
- Explicit systemd unit generation (`FORCE_INIT_SYSTEM=systemd`)

## Quick Install (Arch / CachyOS)

```bash
git clone https://github.com/looneychikun/ckb-next.git
cd ckb-next/packaging/arch
./install.sh
```

When replacing stock `ckb-next` or `ckb-next-git`, confirm removing the conflicting package when `pacman` prompts.

## Updating Later

```bash
cd ckb-next/packaging/arch
./install.sh --pull
```

To force a rebuild even when the commit hash has not changed:

```bash
./install.sh --rebuild
```

## Preventing Repo/AUR Overwrites

Because this package is named `ckb-next-looney-git` (providing `ckb-next` and conflicting with `ckb-next` / `ckb-next-git`), `pacman`, `yay`, and `paru` will not try to overwrite it during normal system updates.

For extra safety, you can also add the following under `[options]` in `/etc/pacman.conf`:

```ini
IgnorePkg = ckb-next ckb-next-git
```
