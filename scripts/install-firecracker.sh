#!/usr/bin/env bash
set -euo pipefail

if [ "$(id -u)" -ne 0 ]; then
    echo "error: scripts/install-firecracker.sh must run as root" >&2
    exit 1
fi

ARCH="$(uname -m)"
RELEASE_URL="https://github.com/firecracker-microvm/firecracker/releases"
VERSION="${FIRECRACKER_VERSION:-$(basename "$(curl -fsSLI -o /dev/null -w '%{url_effective}' "${RELEASE_URL}/latest")")}"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "${TMP_DIR}"' EXIT

ARCHIVE="firecracker-${VERSION}-${ARCH}.tgz"
URL="${RELEASE_URL}/download/${VERSION}/${ARCHIVE}"

echo "Downloading Firecracker ${VERSION} (${ARCH})..."
curl -fsSL -o "${TMP_DIR}/${ARCHIVE}" "${URL}"
tar -xzf "${TMP_DIR}/${ARCHIVE}" -C "${TMP_DIR}"

RELEASE_DIR="${TMP_DIR}/release-${VERSION}-${ARCH}"
install -m 0755 "${RELEASE_DIR}/firecracker-${VERSION}-${ARCH}" /usr/local/bin/firecracker
install -m 0755 "${RELEASE_DIR}/jailer-${VERSION}-${ARCH}" /usr/local/bin/jailer

echo "Installed:"
/usr/local/bin/firecracker --version
/usr/local/bin/jailer --version
