#!/usr/bin/env bash
set -Eeuo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
NAME="psmouse-synaptics-led"
VERSION="1.0"
KERNEL="$(uname -r)"
DEST="/usr/src/$NAME-$VERSION"

if [[ "$KERNEL" != 6.14.* ]]; then
    echo "Unsupported kernel: $KERNEL"
    exit 1
fi

if [[ -d /sys/firmware/efi ]]; then
    if ! command -v mokutil >/dev/null ||
       ! mokutil --sb-state | grep -qi 'SecureBoot disabled'; then
        echo "Secure Boot compatibility check failed."
        exit 1
    fi
fi

sudo apt-get install -y \
    dkms build-essential gcc-13 \
    "linux-headers-$KERNEL"

if [[ -e "$DEST" ]]; then
    echo "DKMS source already exists: $DEST"
    exit 1
fi

sudo mkdir -p "$DEST"
sudo cp -a "$REPO/dkms/source/." "$DEST/"

sudo dkms add -m "$NAME" -v "$VERSION"
sudo dkms build -m "$NAME" -v "$VERSION" -k "$KERNEL"

echo "DKMS build completed."

sudo dkms install -m "$NAME" -v "$VERSION" -k "$KERNEL" --force

OLD="/lib/modules/$KERNEL/updates/psmouse.ko"

if [[ -f "$OLD" ]]; then
    sudo mv "$OLD" "$OLD.manual-backup"
fi

sudo depmod -a "$KERNEL"
sudo update-initramfs -u -k "$KERNEL"

sudo dkms status

MODULE_PATH="$(modinfo -k "$KERNEL" -n psmouse)"

case "$MODULE_PATH" in
    */updates/dkms/psmouse.ko*)
        echo "Verified: $MODULE_PATH"
        ;;
    *)
        echo "ERROR: DKMS module is not selected."
        exit 1
        ;;
esac

echo "DKMS module installed."
echo "Reboot required."
