#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd -- "${SCRIPT_DIR}/../.." && pwd)"
SPEC_FILE="${SCRIPT_DIR}/ckb-next-looney.spec"
cd "${SCRIPT_DIR}"

DO_PULL=0
DO_DEPS=1
DO_INSTALL=1
DO_RESTART=1

usage() {
    cat <<'EOF'
Usage: ./install.sh [OPTIONS]

Build and install ckb-next-looney (.rpm) from LoONeYChIKuN's patched fork.

Options:
  --pull        Pull latest git changes before building
  --build-only  Build the .rpm package without installing it
  --no-deps     Skip installing build dependencies via dnf/yum/zypper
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

PKG_MGR=""
if command -v dnf >/dev/null 2>&1; then
    PKG_MGR="dnf"
elif command -v yum >/dev/null 2>&1; then
    PKG_MGR="yum"
elif command -v zypper >/dev/null 2>&1; then
    PKG_MGR="zypper"
else
    echo "Error: Neither dnf, yum, nor zypper found. This script is for RPM-based distributions." >&2
    exit 1
fi

if [[ "${DO_PULL}" -eq 1 ]] && git -C "${REPO_ROOT}" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "==> Pulling latest repository updates..."
    git -C "${REPO_ROOT}" pull --ff-only
fi

if [[ "${DO_DEPS}" -eq 1 ]]; then
    echo "==> Installing RPM build dependencies via ${PKG_MGR}..."
    case "${PKG_MGR}" in
        dnf)
            sudo dnf install -y rpm-build 'dnf-command(builddep)'
            sudo dnf builddep -y "${SPEC_FILE}"
            ;;
        yum)
            sudo yum install -y rpm-build yum-utils
            sudo yum-builddep -y "${SPEC_FILE}"
            ;;
        zypper)
            sudo zypper --non-interactive install \
                rpm-build cmake gcc gcc-c++ ninja pkg-config \
                libpulse-devel libudev-devel libxcb-devel xcb-util-wm-devel zlib-devel \
                systemd-rpm-macros qt6-base-devel qt6-tools-devel qt6-wayland-devel \
                quazip-qt6-devel wayland-devel wayland-protocols-devel
            ;;
    esac
fi

if ! command -v rpmbuild >/dev/null 2>&1; then
    echo "Error: rpmbuild not found. Re-run without --no-deps or install rpm-build." >&2
    exit 1
fi

# Determine RPM-compatible version from git describe (no hyphens allowed in Version)
PKGVER="0.6.5"
if git -C "${REPO_ROOT}" describe --long --tags --abbrev=8 >/dev/null 2>&1; then
    RAW_DESC="$(git -C "${REPO_ROOT}" describe --long --tags --abbrev=8)"
    # Convert v0.6.5-5-gde248190 -> 0.6.5.r5.gde248190
    PKGVER="$(printf '%s\n' "${RAW_DESC}" | sed 's/^v//;s/\([^-]*-g\)/r\1/;s/-/./g')"
elif [[ -r "${REPO_ROOT}/VERSION.cmake" ]]; then
    BASE_VER="$(sed -n 's/^set(ckb-next_VERSION "\([^"]*\)")/\1/p' "${REPO_ROOT}/VERSION.cmake")"
    SHORT_SHA="$(git -C "${REPO_ROOT}" rev-parse --short=8 HEAD 2>/dev/null || echo 'local')"
    PKGVER="${BASE_VER:-0.6.5}.r0.g${SHORT_SHA}"
fi

TOPDIR="${SCRIPT_DIR}/rpmbuild"
rm -rf "${TOPDIR}"
mkdir -p "${TOPDIR}"/{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS}

TARBALL="${TOPDIR}/SOURCES/ckb-next-${PKGVER}.tar.gz"
echo "==> Exporting source tarball (${PKGVER})..."
git -C "${REPO_ROOT}" archive --format=tar.gz --prefix="ckb-next-${PKGVER}/" HEAD > "${TARBALL}"
cp "${SPEC_FILE}" "${TOPDIR}/SPECS/ckb-next-looney.spec"

echo "==> Building ckb-next-looney-${PKGVER} .rpm package..."
rpmbuild -bb \
    --define "_topdir ${TOPDIR}" \
    --define "pkgver ${PKGVER}" \
    "${TOPDIR}/SPECS/ckb-next-looney.spec"

RPM_FILE="$(find "${TOPDIR}/RPMS" -type f -name "ckb-next-looney-${PKGVER}-*.rpm" | head -n 1)"
if [[ -z "${RPM_FILE}" || ! -f "${RPM_FILE}" ]]; then
    echo "Error: Failed to locate generated .rpm package in ${TOPDIR}/RPMS" >&2
    exit 1
fi

OUT_RPM="${SCRIPT_DIR}/$(basename "${RPM_FILE}")"
cp -f "${RPM_FILE}" "${OUT_RPM}"
echo "==> Built package: ${OUT_RPM}"

if [[ "${DO_INSTALL}" -eq 0 ]]; then
    echo "==> --build-only specified; skipping installation."
    exit 0
fi

echo "==> Installing ${OUT_RPM}..."
case "${PKG_MGR}" in
    dnf)
        sudo dnf install -y --allowerasing "${OUT_RPM}"
        ;;
    yum)
        sudo yum install -y "${OUT_RPM}"
        ;;
    zypper)
        sudo zypper --non-interactive install --allow-unsigned-rpm --force-resolution "${OUT_RPM}"
        ;;
esac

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

echo "==> Done! Installed package: $(rpm -q ckb-next-looney)"
