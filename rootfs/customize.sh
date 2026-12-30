#!/usr/bin/env bash
set -euo pipefail

ROOTFS="$1"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

cp -a "${SCRIPT_DIR}/overlay/." "${ROOTFS}/"
chroot "${ROOTFS}" locale-gen en_US.UTF-8

if chroot "${ROOTFS}" systemctl list-unit-files cloud-init-main.service >/dev/null 2>&1 \
    && [ -f "${ROOTFS}/usr/lib/systemd/system/cloud-init-main.service" ]; then
    chroot "${ROOTFS}" systemctl enable \
        systemd-networkd.service \
        systemd-resolved.service \
        ssh.service \
        serial-getty@ttyS0.service \
        cloud-init-local.service \
        cloud-init-main.service \
        cloud-config.service \
        cloud-final.service
else
    chroot "${ROOTFS}" systemctl enable \
        systemd-networkd.service \
        systemd-resolved.service \
        ssh.service \
        serial-getty@ttyS0.service \
        cloud-init-local.service \
        cloud-init.service \
        cloud-config.service \
        cloud-final.service
fi

rm -f "${ROOTFS}"/etc/ssh/ssh_host_* "${ROOTFS}/etc/resolv.conf"
ln -sf /run/systemd/resolve/stub-resolv.conf "${ROOTFS}/etc/resolv.conf"
truncate -s 0 "${ROOTFS}/etc/machine-id"
rm -rf "${ROOTFS}/var/cache/apt/archives/"*.deb \
    "${ROOTFS}/var/lib/apt/lists/"* \
    "${ROOTFS}/var/log/"*.log
