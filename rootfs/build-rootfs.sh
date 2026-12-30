#!/usr/bin/env bash
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "error: rootfs/build-rootfs.sh must run as root" >&2
    exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

UBUNTU_SUITE="${UBUNTU_SUITE:-resolute}"
UBUNTU_MIRROR="${UBUNTU_MIRROR:-http://archive.ubuntu.com/ubuntu}"
ROOTFS_SIZE="${ROOTFS_SIZE:-2G}"
BUILD_DIR="${BUILD_DIR:-${ROOT_DIR}/build/rootfs}"
OUT_DIR="${OUT_DIR:-${ROOT_DIR}/out}"
STAGE_DIR="${BUILD_DIR}/${UBUNTU_SUITE}"

PACKAGES=(
    ca-certificates
    cloud-init
    curl
    dbus
    dnsutils
    e2fsprogs
    iproute2
    iputils-ping
    less
    libseccomp2
    locales
    netplan.io
    openssh-server
    sudo
    systemd-resolved
    systemd-sysv
    tzdata
    udev
    util-linux
    vim-tiny
)

mkdir -p "${BUILD_DIR}" "${OUT_DIR}"
rm -rf "${STAGE_DIR}"

INCLUDE_CSV="$(IFS=,; echo "${PACKAGES[*]}")"

echo "Bootstrapping Ubuntu ${UBUNTU_SUITE} minimal rootfs..."
mmdebstrap \
    --variant=minbase \
    --components="main,universe" \
    --include="${INCLUDE_CSV}" \
    --customize-hook="${SCRIPT_DIR}/customize.sh" \
    "${UBUNTU_SUITE}" \
    "${STAGE_DIR}" \
    "${UBUNTU_MIRROR}"

IMG_TMP="${OUT_DIR}/rootfs.ext4.tmp"
IMG_OUT="${OUT_DIR}/rootfs.ext4"
rm -f "${IMG_TMP}"

echo "Creating ext4 filesystem (${ROOTFS_SIZE}) at ${IMG_OUT}..."
truncate -s "${ROOTFS_SIZE}" "${IMG_TMP}"
mke2fs -t ext4 -d "${STAGE_DIR}" -L cloudimg-rootfs -F "${IMG_TMP}"
e2fsck -fy "${IMG_TMP}" || true
mv "${IMG_TMP}" "${IMG_OUT}"

if [ -n "${SUDO_UID:-}" ] && [ -n "${SUDO_GID:-}" ]; then
    chown "${SUDO_UID}:${SUDO_GID}" "${IMG_OUT}"
fi
(cd "${OUT_DIR}" && sha256sum rootfs.ext4 > rootfs.ext4.sha256)
if [ -n "${SUDO_UID:-}" ] && [ -n "${SUDO_GID:-}" ]; then
    chown "${SUDO_UID}:${SUDO_GID}" "${OUT_DIR}/rootfs.ext4.sha256"
fi

echo "Built ${IMG_OUT} ($(du -h "${IMG_OUT}" | awk '{print $1}') allocated, $(du -h --apparent-size "${IMG_OUT}" | awk '{print $1}') apparent)"
