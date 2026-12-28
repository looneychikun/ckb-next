#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/../.." && pwd)"
cd "${SCRIPT_DIR}"

DO_PULL=0
DO_DEPS=1
DO_INSTALL=1
DO_RESTART=1

usage() {
    cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Build and install ckb-next-looney (.deb) from LoONeYChIKuN's patched fork.

Options:
  --pull        Pull latest git changes before building
  --build-only  Build the .deb package without installing it
  --no-deps     Skip installing build dependencies via apt-get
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
        --build-only)
            DO_INSTALL=0
            shift
            ;;
        --no-deps)
            DO_DEPS=0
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
    echo "Error: Run ./install.sh as your regular user (not root). sudo will be invoked when needed." >&2
    exit 1
fi

if ! command -v apt-get >/dev/null 2>&1 || ! command -v dpkg >/dev/null 2>&1; then
    echo "Error: apt-get/dpkg not found. This script is for Debian/Ubuntu-based distributions." >&2
    exit 1
fi

if [[ "${DO_PULL}" -eq 1 ]] && git -C "${REPO_ROOT}" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "==> Pulling latest repository updates..."
    git -C "${REPO_ROOT}" pull --ff-only
fi

if [[ "${DO_DEPS}" -eq 1 ]]; then
    echo "==> Installing Debian/Ubuntu build dependencies..."
    sudo apt-get update

    COMMON_DEPS=(
        build-essential
        cmake
        ninja-build
        pkg-config
        debhelper
        dpkg-dev
        fakeroot
        file
        libudev-dev
        zlib1g-dev
        libpulse-dev
        libxcb1-dev
        libxcb-ewmh-dev
        libxcb-screensaver0-dev
    )

    if apt-cache show libquazip1-qt6-dev >/dev/null 2>&1; then
        echo "==> Detected Qt6 packages (Debian 12+/Ubuntu 24.04+)..."
        QT_DEPS=(
            qt6-base-dev
            qt6-base-private-dev
            qt6-tools-dev
            qt6-wayland
            qt6-wayland-dev
            libquazip1-qt6-dev
            wayland-protocols
        )
    else
        echo "==> Qt6 QuaZip not found in apt cache; falling back to Qt5 (e.g. Ubuntu 22.04)..."
        QT_DEPS=(
            qtbase5-dev
            qttools5-dev
            libqt5x11extras5-dev
            libdbusmenu-qt5-dev
            libquazip5-dev
        )
    fi

    sudo apt-get install -y "${COMMON_DEPS[@]}" "${QT_DEPS[@]}"
fi

if ! command -v dpkg-buildpackage >/dev/null 2>&1; then
    echo "Error: dpkg-buildpackage not found. Re-run without --no-deps or install dpkg-dev and debhelper." >&2
    exit 1
fi

# Determine Debian-compatible package version from git describe
PKGVER="0.6.5"
if git -C "${REPO_ROOT}" describe --long --tags --abbrev=8 >/dev/null 2>&1; then
    RAW_DESC="$(git -C "${REPO_ROOT}" describe --long --tags --abbrev=8)"
    # Convert v0.6.5-5-gde248190 -> 0.6.5+git5.gde248190
    PKGVER="$(printf '%s\n' "${RAW_DESC}" | sed 's/^v//;s/-\([0-9][0-9]*\)-g/+git\1.g/')"
elif [[ -r "${REPO_ROOT}/VERSION.cmake" ]]; then
    BASE_VER="$(sed -n 's/^set(ckb-next_VERSION "\([^"]*\)")/\1/p' "${REPO_ROOT}/VERSION.cmake")"
    SHORT_SHA="$(git -C "${REPO_ROOT}" rev-parse --short=8 HEAD 2>/dev/null || echo 'local')"
    PKGVER="${BASE_VER:-0.6.5}+git0.g${SHORT_SHA}"
fi

BUILD_BASE="${SCRIPT_DIR}/build"
SRC_STAGE="${BUILD_BASE}/ckb-next-looney-${PKGVER}"
rm -rf "${BUILD_BASE}"
mkdir -p "${SRC_STAGE}"

echo "==> Exporting source tree (version ${PKGVER}-1)..."
git -C "${REPO_ROOT}" archive HEAD | tar -x -C "${SRC_STAGE}"
sed -i \
    -e "s/^set(ckb-next_VERSION \"[^\"]*\")/set(ckb-next_VERSION \"${PKGVER}\")/" \
    -e 's/^set(ckb-next_VERSION_IS_RELEASE FALSE)/set(ckb-next_VERSION_IS_RELEASE TRUE)/' \
    "${SRC_STAGE}/VERSION.cmake"
cp -a "${SCRIPT_DIR}/debian" "${SRC_STAGE}/debian"

# Stamp current version into changelog
RFC_DATE="$(LC_ALL=C date -R)"
cat > "${SRC_STAGE}/debian/changelog" <<EOF
ckb-next-looney (${PKGVER}-1) unstable; urgency=medium

  * Local build of LoONeYChIKuN's patched ckb-next fork (${PKGVER}).

 -- LoONeYChIKuN <looneychikun@users.noreply.github.com>  ${RFC_DATE}
EOF

echo "==> Building ckb-next-looney_${PKGVER}-1 .deb package..."
(
    cd "${SRC_STAGE}"
    dpkg-buildpackage -us -uc -b
)

DEB_FILE="$(find "${BUILD_BASE}" -maxdepth 1 -type f -name "ckb-next-looney_${PKGVER}-1_*.deb" | head -n 1)"
if [[ -z "${DEB_FILE}" || ! -f "${DEB_FILE}" ]]; then
    echo "Error: Failed to locate generated .deb package in ${BUILD_BASE}" >&2
    exit 1
fi

OUT_DEB="${SCRIPT_DIR}/$(basename "${DEB_FILE}")"
cp -f "${DEB_FILE}" "${OUT_DEB}"
echo "==> Built package: ${OUT_DEB}"

if [[ "${DO_INSTALL}" -eq 0 ]]; then
    echo "==> --build-only specified; skipping installation."
    exit 0
fi

echo "==> Installing ${OUT_DEB}..."
sudo apt-get install -y --allow-downgrades "${OUT_DEB}"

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

# Remind if legacy v0.6.2 workarounds are still present
LEGACY_FOUND=0
if [[ -d /etc/systemd/system/ckb-next-daemon.service.d ]]; then
    LEGACY_FOUND=1
fi
if compgen -G "/usr/lib/systemd/system-sleep/*ckb*" >/dev/null 2>&1 || \
   compgen -G "/lib/systemd/system-sleep/*ckb*" >/dev/null 2>&1 || \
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

echo "==> Done! Installed package: $(dpkg-query -W -f='${Package} ${Version}\n' ckb-next-looney)"
