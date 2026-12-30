#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"

KERNEL_VERSION="${KERNEL_VERSION:-6.18.71}"
KERNEL_MAJOR="${KERNEL_VERSION%%.*}"
KERNEL_SERIES="$(echo "${KERNEL_VERSION}" | cut -d. -f1-2)"
BUILD_DIR="${BUILD_DIR:-${ROOT_DIR}/build/kernel}"
OUT_DIR="${OUT_DIR:-${ROOT_DIR}/out}"

TARBALL="linux-${KERNEL_VERSION}.tar.xz"
TARBALL_URL="https://cdn.kernel.org/pub/linux/kernel/v${KERNEL_MAJOR}.x/${TARBALL}"
SRC_DIR="${BUILD_DIR}/linux-${KERNEL_VERSION}"

mkdir -p "${BUILD_DIR}" "${OUT_DIR}"

if [ ! -f "${BUILD_DIR}/${TARBALL}" ]; then
    echo "Downloading ${TARBALL_URL}..."
    curl -fsSL -o "${BUILD_DIR}/${TARBALL}.tmp" "${TARBALL_URL}"
    mv "${BUILD_DIR}/${TARBALL}.tmp" "${BUILD_DIR}/${TARBALL}"
fi

if [ ! -d "${SRC_DIR}" ]; then
    echo "Extracting ${TARBALL}..."
    tar -xf "${BUILD_DIR}/${TARBALL}" -C "${BUILD_DIR}"
fi

BASE_CONFIG="${BUILD_DIR}/firecracker-base.config"
if [ ! -f "${BASE_CONFIG}" ]; then
    echo "Fetching Firecracker guest kernel base config..."
    FC_RAW="https://raw.githubusercontent.com/firecracker-microvm/firecracker/main/resources/guest_configs"
    if curl -fsSL -o "${BASE_CONFIG}.tmp" "${FC_RAW}/microvm-kernel-ci-x86_64-${KERNEL_SERIES}.config" 2>/dev/null; then
        mv "${BASE_CONFIG}.tmp" "${BASE_CONFIG}"
    elif curl -fsSL -o "${BASE_CONFIG}.tmp" "${FC_RAW}/microvm-kernel-ci-x86_64-6.1.config"; then
        mv "${BASE_CONFIG}.tmp" "${BASE_CONFIG}"
    else
        echo "Falling back to x86_64_defconfig..."
        rm -f "${BASE_CONFIG}.tmp"
        make -C "${SRC_DIR}" x86_64_defconfig
        cp "${SRC_DIR}/.config" "${BASE_CONFIG}"
    fi
fi

echo "Merging Sherpa microVM kernel fragment..."
cp "${BASE_CONFIG}" "${SRC_DIR}/.config"
(
    cd "${SRC_DIR}"
    ARCH=x86_64 ./scripts/kconfig/merge_config.sh -m .config "${SCRIPT_DIR}/sherpa-microvm.fragment"
    make ARCH=x86_64 olddefconfig
)

REQUIRED_SYMS=(
    CONFIG_PCI
    CONFIG_VIRTIO_PCI
    CONFIG_VIRTIO_BLK
    CONFIG_VIRTIO_NET
    CONFIG_EXT4_FS
    CONFIG_ISO9660_FS
    CONFIG_SERIAL_8250_CONSOLE
    CONFIG_DEVTMPFS_MOUNT
    CONFIG_CGROUPS
)
for sym in "${REQUIRED_SYMS[@]}"; do
    if ! grep -qx "${sym}=y" "${SRC_DIR}/.config"; then
        echo "error: required kernel symbol ${sym}=y not enabled in final .config" >&2
        exit 1
    fi
done

echo "Building vmlinux (${KERNEL_VERSION}) with $(nproc) jobs..."
make -C "${SRC_DIR}" ARCH=x86_64 -j"$(nproc)" vmlinux

cp "${SRC_DIR}/vmlinux" "${OUT_DIR}/vmlinux"
echo "${KERNEL_VERSION}" > "${OUT_DIR}/kernel.version"
(cd "${OUT_DIR}" && sha256sum vmlinux > vmlinux.sha256)

echo "Built ${OUT_DIR}/vmlinux ($(du -h "${OUT_DIR}/vmlinux" | awk '{print $1}'))"
