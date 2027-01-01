#!/usr/bin/env bash
set -Eeuo pipefail

KERNEL="6.14.0-37-generic"
PACKAGE="xserver-xorg-input-synaptics"
MODULE="/lib/modules/$KERNEL/updates/psmouse.ko"

if [[ "$(uname -r)" != "$KERNEL" ]]; then
    echo "Unsupported kernel."
    exit 1
fi

sudo -v

echo "[1/4] Checking original kernel module"

ORIGINAL="$(find "/lib/modules/$KERNEL/kernel/drivers/input/mouse" \
    -name 'psmouse.ko*' -print -quit)"

[[ -f "$ORIGINAL" ]]

echo "[2/4] Removing custom Xorg driver and notifications"

sudo apt-mark unhold "$PACKAGE"
sudo apt-get purge -y "$PACKAGE"

echo "[3/4] Restoring original kernel module"

sudo rm -f "$MODULE"
sudo depmod -a "$KERNEL"
sudo update-initramfs -u -k "$KERNEL"

echo "[4/4] Verifying original module"

modinfo -n psmouse

echo "Uninstallation completed."
echo "Reboot using: sudo reboot"
