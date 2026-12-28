# Linux Distribution Packaging (`ckb-next-looney`)

Local native packaging for [LoONeYChIKuN's `ckb-next` fork](https://github.com/looneychikun/ckb-next) (`master` branch, including [PR #1](https://github.com/looneychikun/ckb-next/pull/1) fixing Bragi suspend/resume URB loss and daemon shutdown/reboot hangs).

All packages use a distinct package name (`ckb-next-looney-git` on Arch, `ckb-next-looney` on Debian/RPM) that provides and replaces stock `ckb-next`, preventing distro updates from silently overwriting your patched build.

| Distribution | Format | Directory | Quick Command |
| :--- | :--- | :--- | :--- |
| Arch Linux / CachyOS / EndeavourOS / Manjaro | `PKGBUILD` | [`arch/`](./arch/) | `cd packaging/arch && ./install.sh` |
| Debian 12/13 / Ubuntu 22.04–24.04+ / Pop!_OS / Mint | `.deb` | [`deb/`](./deb/) | `cd packaging/deb && ./install.sh` |
| Fedora 41+ / Nobara / RHEL / Rocky / Alma / openSUSE | `.rpm` | [`rpm/`](./rpm/) | `cd packaging/rpm && ./install.sh` |

See each subdirectory's `README.md` for build options, update flags (`--pull`, `--build-only`, `--no-deps`, `--no-restart`), and distro-specific notes.
