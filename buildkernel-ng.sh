#!/usr/bin/env bash
set -euo pipefail

# Configuration
WORK_DIR="${HOME}/kernel-build"
BUILD_ID=".custom"
JOBS="$(nproc)"

# 1. Resolve Target Kernel Version
TARGET="${1:-stable}"
if [[ "$TARGET" == "stable" ]]; then
    echo "Fetching latest stable kernel version from kernel.org..."
    VERSION=$(curl -sL https://kernel.org | grep -Po '"version":\s*"\K[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n 1)
else
    VERSION="$TARGET"
fi

if [[ -z "${VERSION:-}" ]]; then
    echo "Error: Could not determine kernel version." >&2
    exit 1
fi

MAJOR_VER="${VERSION%%.*}"
TARBALL="linux-${VERSION}.tar.xz"
URL="https://kernel.org{MAJOR_VER}.x/${TARBALL}"
SRC_DIR="${WORK_DIR}/linux-${VERSION}"

echo "=== Preparing to build Linux ${VERSION} (${JOBS} threads) ==="
mkdir -p "$WORK_DIR"
cd "$WORK_DIR"

# 2. Download & Extract Source
if [[ ! -f "$TARBALL" ]]; then
    echo "Downloading ${URL}..."
    curl -fLO "$URL"
fi

if [[ ! -d "$SRC_DIR" ]]; then
    echo "Extracting ${TARBALL}..."
    tar -xf "$TARBALL"
fi

cd "$SRC_DIR"

# 3. Configure Using Running Kernel Config
echo "Applying current kernel configuration..."
cp "/boot/config-$(uname -r)" .config

# Strip Fedora's distro-specific signing keys so local builds don't fail
scripts/config --disable SYSTEM_TRUSTED_KEYS
scripts/config --disable SYSTEM_REVOCATION_KEYS
scripts/config --set-str LOCALVERSION "$BUILD_ID"

make olddefconfig

# Optional: Uncomment the next line to open menuconfig before building
# make menuconfig

# 4. Compile Directly into Native RPM Packages
echo "Compiling kernel RPMs..."
make -j"${JOBS}" binrpm-pkg

# 5. Install Generated RPMs via DNF
echo "Installing generated kernel RPMs..."
RPM_OUT="${WORK_DIR}/rpmbuild/RPMS/$(uname -m)"
sudo dnf install -y "${RPM_OUT}/kernel-${VERSION}"*"$(uname -m).rpm"

echo "=== Build and installation of Linux ${VERSION}${BUILD_ID} complete ==="
