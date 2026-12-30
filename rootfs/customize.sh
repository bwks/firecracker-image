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

chroot "${ROOTFS}" systemctl set-default multi-user.target
chroot "${ROOTFS}" systemctl mask \
    systemd-binfmt.service \
    e2scrub_reap.service \
    e2scrub_all.timer \
    modprobe@drm.service \
    modprobe@configfs.service \
    modprobe@efi_pstore.service \
    apt-daily.timer \
    apt-daily-upgrade.timer

rm -f "${ROOTFS}"/etc/ssh/ssh_host_* "${ROOTFS}/etc/resolv.conf"
ln -sf /run/systemd/resolve/stub-resolv.conf "${ROOTFS}/etc/resolv.conf"
truncate -s 0 "${ROOTFS}/etc/machine-id"
rm -rf "${ROOTFS}/var/cache/apt/archives/"*.deb \
    "${ROOTFS}/var/lib/apt/lists/"* \
    "${ROOTFS}/var/log/"*.log

# Pre-warm ldconfig and journal catalog caches and mark /etc and /var updated so
# ConditionNeedsUpdate= units do not rebuild them on every microVM first boot.
chroot "${ROOTFS}" ldconfig
chroot "${ROOTFS}" journalctl --update-catalog || true
touch "${ROOTFS}/etc/.updated" "${ROOTFS}/var/.updated"
