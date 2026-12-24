#!/usr/bin/env bash
set -euo pipefail

# Configuration
WORK_DIR="${HOME}/kernel-build"
MOK_DIR="${HOME}/.mok"
MOK_PRIV="${MOK_DIR}/MOK.priv"
MOK_DER="${MOK_DIR}/MOK.der"
MOK_PEM="${MOK_DIR}/MOK.pem"
BUILD_ID=".custom"
JOBS="$(nproc)"

# 1. Generate MOK Keys & Verify UEFI Enrollment
mkdir -p "$MOK_DIR"
chmod 700 "$MOK_DIR"

if [[ ! -f "$MOK_PRIV" || ! -f "$MOK_DER" ]]; then
    echo "=== Generating new Machine Owner Key (MOK) ==="
    openssl req -new -x509 -newkey rsa:2048 \
        -keyout "$MOK_PRIV" -outform DER -out "$MOK_DER" \
        -nodes -days 36500 -subj "/CN=Local Kernel Build MOK/"
    chmod 600 "$MOK_PRIV"

    # Combine private key and public cert into PEM format for module signing
    openssl x509 -inform DER -in "$MOK_DER" -outform PEM > "$MOK_PEM"
    cat "$MOK_PRIV" >> "$MOK_PEM"
    chmod 600 "$MOK_PEM"
fi

# Check whether MOK.der is enrolled or already queued for enrollment
if sudo mokutil --sb-state 2>/dev/null | grep -qi "SecureBoot enabled"; then
    if sudo mokutil --test-key "$MOK_DER" &>/dev/null; then
        echo "MOK is not enrolled in UEFI yet. Queuing import (you will be prompted for a one-time password)..."
        sudo mokutil --import "$MOK_DER"
        echo "NOTE: Reboot and complete the blue MokManager prompt before booting your custom kernel!"
    elif sudo mokutil --list-new 2>/dev/null | grep -q "Local Kernel Build MOK"; then
        echo "WARNING: MOK is queued for import, but you have not rebooted to complete MokManager enrollment yet."
    else
        echo "Verified: MOK is already enrolled in UEFI."
    fi
else
    echo "Secure Boot is disabled; skipping MOK enrollment check (kernel will still be signed)."
fi

# 2. Resolve Target Kernel Version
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

# 3. Download & Extract Source
if [[ ! -f "$TARBALL" ]]; then
    echo "Downloading ${URL}..."
    curl -fLO "$URL"
fi

if [[ ! -d "$SRC_DIR" ]]; then
    echo "Extracting ${TARBALL}..."
    tar -xf "$TARBALL"
fi

cd "$SRC_DIR"

# 4. Configure Kernel & Module Signing
echo "Applying current kernel configuration..."
cp "/boot/config-$(uname -r)" .config

scripts/config --disable SYSTEM_TRUSTED_KEYS
scripts/config --disable SYSTEM_REVOCATION_KEYS
scripts/config --set-str CONFIG_MODULE_SIG_KEY "$MOK_PEM"
scripts/config --set-str LOCALVERSION "$BUILD_ID"

make olddefconfig

# Optional: Uncomment the next line to customize options interactively before compiling
# make menuconfig

# 5. Compile Directly into Native RPM Packages
echo "Compiling kernel RPMs..."
make -j"${JOBS}" binrpm-pkg

# 6. Install Generated RPMs via DNF
echo "Installing generated kernel RPMs..."
RPM_OUT="${WORK_DIR}/rpmbuild/RPMS/$(uname -m)"
sudo dnf install -y "${RPM_OUT}/kernel-${VERSION}"*"$(uname -m).rpm"

# 7. Sign Installed vmlinuz Image for Secure Boot
FULL_VER="${VERSION}${BUILD_ID}"
VMLINUZ="/boot/vmlinuz-${FULL_VER}"

if [[ -f "$VMLINUZ" ]]; then
    echo "Signing ${VMLINUZ} with MOK..."
    sudo sbsign --key "$MOK_PRIV" --cert "$MOK_PEM" --output "$VMLINUZ" "$VMLINUZ"
    echo "Verifying signature:"
    sudo sbverify --list "$VMLINUZ"
else
    echo "Warning: Could not locate ${VMLINUZ} to sign." >&2
fi

echo "=== Build, installation, and Secure Boot signing complete ==="
