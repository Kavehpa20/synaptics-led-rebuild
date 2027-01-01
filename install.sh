#!/usr/bin/env bash
set -Eeuo pipefail

trap 'echo "Installation failed at line $LINENO" >&2' ERR

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KERNEL="6.14.0-37-generic"
PACKAGE="xserver-xorg-input-synaptics"
BIN="$REPO/binaries/$KERNEL"
DEB="$BIN/xserver-xorg-input-synaptics_1.9.2-1ubuntu3+led1_amd64.deb"
MODULE="$BIN/psmouse.ko"

echo "Synaptics LED Driver Installer"

if [[ "$(uname -r)" != "$KERNEL" ]]; then
    echo "Unsupported kernel: $(uname -r)"
    echo "Required kernel: $KERNEL"
    exit 1
fi

if [[ "$(dpkg --print-architecture)" != "amd64" ]]; then
    echo "Unsupported architecture."
    exit 1
fi

source /etc/os-release

if [[ "${UBUNTU_CODENAME:-}" != "noble" ]]; then
    echo "Unsupported operating system."
    exit 1
fi

echo "[1/6] Checking file integrity"

(
    cd "$BIN"
    sha256sum -c SHA256SUMS
)

echo "[2/6] Checking kernel compatibility"

ORIGINAL="$(find "/lib/modules/$KERNEL/kernel/drivers/input/mouse" \
    -name 'psmouse.ko*' -print -quit)"

[[ -f "$ORIGINAL" ]]

[[ "$(modinfo -F vermagic "$MODULE")" == \
   "$(modinfo -F vermagic "$ORIGINAL")" ]]

if [[ -d /sys/firmware/efi ]]; then
    if ! command -v mokutil >/dev/null; then
        echo "Cannot verify Secure Boot status."
        exit 1
    fi
    if ! mokutil --sb-state | grep -qi 'SecureBoot disabled'; then
        echo "Secure Boot must be disabled for this unsigned module."
        exit 1
    fi
fi

sudo -v

echo "[3/6] Installing Xorg driver and notifications"

sudo apt-get install -y --no-install-recommends "$DEB"

sudo apt-mark hold "$PACKAGE"

echo "[4/6] Installing hardware LED module"

TARGET="/lib/modules/$KERNEL/updates/psmouse.ko"

if [[ -f "$TARGET" ]] && ! cmp -s "$MODULE" "$TARGET"; then
    echo "A different custom psmouse module already exists."
    exit 1
fi

sudo install -D -m 644 "$MODULE" "$TARGET"

sudo depmod -a "$KERNEL"
sudo update-initramfs -u -k "$KERNEL"

echo "[5/6] Verifying notifications"

test -x /usr/bin/touchpad-notifier
test -x /usr/bin/touchpad-osd

test -f /etc/xdg/autostart/touchpad-notifier.desktop

test -f /usr/share/touchpad-osd/touchpad-enable-icon.svg
test -f /usr/share/touchpad-osd/touchpad-disable-icon.svg

echo "[6/6] Verifying installed drivers"

cmp "$MODULE" "$TARGET"

[[ "$(modinfo -n psmouse)" == "$TARGET" ]]

echo "========================================"
echo "Installation completed successfully."
echo "Double-tap: installed"
echo "Button disabling: installed"
echo "Hardware LED: installed"
echo "Desktop notifications: installed"
echo "Automatic startup: installed"
echo "Please reboot: sudo reboot"
echo "========================================"
