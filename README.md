# Sherpa Firecracker MicroVM Images

Builds the host kernel (`vmlinux`) and minimal Ubuntu 26.04 LTS (`resolute`) guest rootfs (`rootfs.ext4`) for Sherpa's `micro_vm` node kind.

## Artifacts

| Target | Output | Sherpa model / kind |
|---|---|---|
| `make kernel` | `out/vmlinux` | `firecracker_kernel` (`micro_vm`) |
| `make rootfs` | `out/rootfs.ext4` | `ubuntu_linux` (`micro_vm`) |

## Using Prebuilt Releases

Download `vmlinux-<version>-x86_64` and `rootfs-ubuntu-26.04-x86_64.ext4.zst` from the [Releases](https://github.com/bwks/firecracker-image/releases) page, decompress the rootfs, and import both into Sherpa:

```bash
zstd -d rootfs-ubuntu-26.04-x86_64.ext4.zst -o /tmp/rootfs.ext4
cp vmlinux-6.18.71-x86_64 /tmp/vmlinux
chmod 644 /tmp/vmlinux /tmp/rootfs.ext4

sherpa server image import \
  --model firecracker_kernel --kind micro_vm \
  --version 6.18.71 --src /tmp/vmlinux

sherpa server image import \
  --model ubuntu_linux --kind micro_vm \
  --version 26.04 --src /tmp/rootfs.ext4

rm -f /tmp/vmlinux /tmp/rootfs.ext4
```

## Building Locally (Ubuntu 24.04 / 26.04)

Install prerequisites:

```bash
sudo apt-get update
sudo apt-get install -y \
  bc bison build-essential curl e2fsprogs flex kmod libelf-dev libssl-dev \
  mmdebstrap ubuntu-keyring xz-utils
```

Build both artifacts:

```bash
make all
```

Overrides:

```bash
make kernel KERNEL_VERSION=6.18.71
make rootfs UBUNTU_SUITE=resolute ROOTFS_SIZE=2G
```

Import the locally built images:

```bash
cp out/vmlinux /tmp/vmlinux
cp out/rootfs.ext4 /tmp/rootfs.ext4
chmod 644 /tmp/vmlinux /tmp/rootfs.ext4

sherpa server image import \
  --model firecracker_kernel --kind micro_vm \
  --version "$(cat out/kernel.version)" --src /tmp/vmlinux

sherpa server image import \
  --model ubuntu_linux --kind micro_vm \
  --version 26.04 --src /tmp/rootfs.ext4

rm -f /tmp/vmlinux /tmp/rootfs.ext4
```

## Installing Firecracker and Jailer

```bash
sudo bash scripts/install-firecracker.sh
```
