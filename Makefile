KERNEL_VERSION ?= 6.18.71
UBUNTU_SUITE ?= resolute
ROOTFS_SIZE ?= 2G
OUT_DIR ?= $(CURDIR)/out

.PHONY: all kernel rootfs clean

all: kernel rootfs

kernel:
	KERNEL_VERSION=$(KERNEL_VERSION) OUT_DIR=$(OUT_DIR) bash kernel/build-kernel.sh

rootfs:
	UBUNTU_SUITE=$(UBUNTU_SUITE) ROOTFS_SIZE=$(ROOTFS_SIZE) OUT_DIR=$(OUT_DIR) sudo -E bash rootfs/build-rootfs.sh

clean:
	rm -rf "$(OUT_DIR)" build
