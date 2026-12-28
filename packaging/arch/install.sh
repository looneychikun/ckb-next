#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"

DO_PULL=0
DO_REBUILD=0
DO_RESTART=1

usage() {
    cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Build and install ckb-next-looney-git from LoONeYChIKuN's patched fork.

Options:
  --pull        Pull latest packaging changes before building
  --rebuild     Force rebuild and reinstall even if package version is unchanged
  --no-restart  Do not enable/restart ckb-next-daemon.service after installing
  -h, --help    Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --pull)
            DO_PULL=1
            shift
            ;;
        --rebuild)
            DO_REBUILD=1
            shift
            ;;
        --no-restart)
            DO_RESTART=0
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
done

if [[ "${EUID}" -eq 0 ]]; then
    echo "Error: Run ./install.sh as your regular user (not root). makepkg will invoke sudo when needed." >&2
    exit 1
fi

if ! command -v makepkg >/dev/null 2>&1; then
    echo "Error: makepkg not found. Install base-devel first: sudo pacman -S --needed base-devel" >&2
    exit 1
fi

if [[ "${DO_PULL}" -eq 1 ]] && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "==> Pulling latest PKGBUILD updates..."
    git pull --ff-only
fi

MAKEPKG_ARGS=(-s -i -C)
if [[ "${DO_REBUILD}" -eq 1 ]]; then
    MAKEPKG_ARGS+=(-f)
else
    MAKEPKG_ARGS+=(--needed)
fi

echo "==> Building and installing ckb-next-looney-git..."
makepkg "${MAKEPKG_ARGS[@]}"

if [[ "${DO_RESTART}" -eq 1 ]]; then
    echo "==> Reloading systemd units and udev rules..."
    sudo systemctl daemon-reload
    sudo udevadm control --reload-rules

    if systemctl is-active --quiet ckb-next-daemon.service; then
        echo "==> Restarting ckb-next-daemon.service..."
        sudo systemctl restart ckb-next-daemon.service
    else
        echo "==> Enabling and starting ckb-next-daemon.service..."
        sudo systemctl enable --now ckb-next-daemon.service
    fi

    sleep 1
    if systemctl is-active --quiet ckb-next-daemon.service; then
        echo "==> ckb-next-daemon.service is active."
    else
        echo "Warning: ckb-next-daemon.service is not active! Check: journalctl -u ckb-next-daemon.service -n 30" >&2
    fi
fi

# Belt-and-suspenders check for IgnorePkg
if [[ -r /etc/pacman.conf ]]; then
    if ! grep -Eq '^[[:space:]]*IgnorePkg[[:space:]]*=.*\bckb-next\b' /etc/pacman.conf; then
        cat <<'EOF'

Note: ckb-next-looney-git uses a custom package name, so pacman/yay/paru will not
overwrite it during normal system updates. For extra safety, you can optionally add:
  IgnorePkg = ckb-next ckb-next-git
under [options] in /etc/pacman.conf.
EOF
    fi
fi

# Remind if legacy v0.6.2 workarounds are still present
LEGACY_FOUND=0
if [[ -d /etc/systemd/system/ckb-next-daemon.service.d ]]; then
    LEGACY_FOUND=1
fi
if compgen -G "/usr/lib/systemd/system-sleep/*ckb*" >/dev/null 2>&1 || \
   compgen -G "/etc/systemd/system-sleep/*ckb*" >/dev/null 2>&1; then
    LEGACY_FOUND=1
fi
if [[ "${LEGACY_FOUND}" -eq 1 ]]; then
    cat <<'EOF'

Reminder: Legacy ckb-next systemd drop-ins or system-sleep hooks were detected.
Once you verify suspend/resume and shutdown work cleanly on this build, you can
remove those old v0.6.2 workarounds.
EOF
fi

echo "==> Done! Installed package: $(pacman -Q ckb-next-looney-git)"
