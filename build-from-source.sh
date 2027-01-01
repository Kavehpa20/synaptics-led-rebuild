#!/usr/bin/env bash
set -Eeuo pipefail

trap 'echo "ERROR: Installation failed at line $LINENO" >&2' ERR

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KERNEL="$(uname -r)"
SUPPORTED_KERNEL="6.14.0-37-generic"
SOURCE_VERSION="6.14.0-37.37~24.04.1"
PACKAGE="xserver-xorg-input-synaptics"

if [[ $EUID -eq 0 ]]; then
    echo "Run ./install.sh as a normal user, without sudo."
    exit 1
fi

if [[ "$KERNEL" != "$SUPPORTED_KERNEL" ]]; then
    echo "Unsupported kernel: $KERNEL"
    echo "Required kernel: $SUPPORTED_KERNEL"
    exit 1
fi

if [[ "$(dpkg --print-architecture)" != "amd64" ]]; then
    echo "Unsupported architecture."
    exit 1
fi

source /etc/os-release

if [[ "${UBUNTU_CODENAME:-}" != "noble" ]]; then
    echo "Ubuntu Noble-based Linux Mint is required."
    exit 1
fi

sudo -v

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

echo "[1/7] Installing dependencies"

sudo apt-get update

sudo apt-get install -y \
    build-essential gcc-13 \
    "linux-headers-$KERNEL" \
    dpkg-dev fakeroot debhelper \
    dh-autoreconf quilt \
    libx11-dev libxext-dev libxi-dev \
    libevdev-dev x11proto-dev \
    xserver-xorg-dev pkg-config \
    xutils-dev libxtst-dev \
    autoconf automake libtool \
    flex bison bc libelf-dev libssl-dev \
    rsync patch xinput libnotify-bin

echo "[2/7] Downloading exact kernel source"

mkdir -p "$WORK/kernel"

cat > "$WORK/ubuntu-source.list" <<'SRC'
deb-src http://archive.ubuntu.com/ubuntu noble main restricted universe multiverse
deb-src http://archive.ubuntu.com/ubuntu noble-updates main restricted universe multiverse
deb-src http://security.ubuntu.com/ubuntu noble-security main restricted universe multiverse
SRC

APT_OPTIONS=(
    -o "Dir::Etc::sourcelist=$WORK/ubuntu-source.list"
    -o "Dir::Etc::sourceparts=-"
    -o "APT::Get::List-Cleanup=0"
)

chmod 755 "$WORK"

sudo apt-get "${APT_OPTIONS[@]}" update

cd "$WORK/kernel"

apt-get "${APT_OPTIONS[@]}" source \
    "linux-hwe-6.14=$SOURCE_VERSION"

KERNEL_SRC="$WORK/kernel/linux-hwe-6.14-6.14.0"

echo "[3/7] Applying kernel LED patch"

cd "$KERNEL_SRC"

patch --batch --forward -p1 \
    < "$REPO/kernel/psmouse-led-6.14.patch"

echo "[4/7] Building psmouse module"

cd "$KERNEL_SRC/drivers/input/mouse"

make -C "/lib/modules/$KERNEL/build" \
    M="$PWD" \
    CC=x86_64-linux-gnu-gcc-13 \
    modules -j2

MODULE="$PWD/psmouse.ko"

[[ -f "$MODULE" ]]

ORIGINAL="$(find "/lib/modules/$KERNEL/kernel/drivers/input/mouse" \
    -name 'psmouse.ko*' -print -quit)"

[[ -n "$ORIGINAL" ]]

if [[ "$(modinfo -F vermagic "$MODULE")" != \
      "$(modinfo -F vermagic "$ORIGINAL")" ]]; then
    echo "Kernel module compatibility check failed."
    exit 1
fi

echo "[5/7] Building custom Xorg driver"

mkdir -p "$WORK/xorg"

cd "$REPO"
git archive HEAD | tar -x -C "$WORK/xorg"

cd "$WORK/xorg"

dpkg-buildpackage -us -uc -b

DEB="$(find "$WORK" -maxdepth 1 \
    -name 'xserver-xorg-input-synaptics_*_amd64.deb' \
    -print -quit)"

[[ -f "$DEB" ]]

echo "[6/7] Installing drivers and notifications"

sudo dpkg -i "$DEB"
sudo apt-mark hold "$PACKAGE"

sudo install -D -m 644 "$MODULE" \
    "/lib/modules/$KERNEL/updates/psmouse.ko"

sudo depmod -a "$KERNEL"
sudo update-initramfs -u -k "$KERNEL"

echo "[7/7] Verifying installation"

test -x /usr/bin/touchpad-notifier
test -x /usr/bin/touchpad-osd

test -f /etc/xdg/autostart/touchpad-notifier.desktop

test -f /usr/share/touchpad-osd/touchpad-enable-icon.svg
test -f /usr/share/touchpad-osd/touchpad-disable-icon.svg

modinfo -n psmouse

echo "========================================"
echo "Installation completed successfully."
echo "Double-tap, LED and notifications installed."
echo "Reboot using: sudo reboot"
echo "========================================"
