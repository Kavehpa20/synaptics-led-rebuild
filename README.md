# Synaptics LED Touchpad Driver

Custom Synaptics touchpad driver for HP Pavilion dv6
running Linux Mint XFCE.

## Features

- Double-tap the upper-left corner to toggle the touchpad.
- Disable pointer movement, left/right clicks and scrolling.
- Hardware orange LED indicator.
- Enabled/Disabled desktop notifications.
- Custom notification icons.
- Automatic notification startup in XFCE.
- Prebuilt drivers with SHA256 integrity verification.
- No DKMS required.
- No kernel or Mesa upgrade required.

## Supported environment

- Linux Mint based on Ubuntu 24.04 Noble
- XFCE / Xorg
- Architecture: amd64
- Kernel: 6.14.0-37-generic
- SynPS/2 Synaptics TouchPad
- Secure Boot disabled or legacy BIOS

## Installation

    sudo apt install git
    git clone https://github.com/Kavehpa20/synaptics-led-rebuild.git
    cd synaptics-led-rebuild
    ./install.sh
    sudo reboot

## Uninstallation

    ./uninstall.sh
    sudo reboot

This removes the custom Xorg driver and restores the
original kernel module. The default libinput driver
must remain installed.

## Build from source

    ./build-from-source.sh

The source installer requires the exact Ubuntu kernel
source version 6.14.0-37.37~24.04.1.

## Repository contents

- install.sh: automated installation using prebuilt drivers
- uninstall.sh: restore default drivers
- build-from-source.sh: source-based build and installation
- binaries/: prebuilt drivers and SHA256 checksums
- kernel/: kernel LED support patch
- src/: Xorg Synaptics driver source
- debian/patches/: custom driver patches
- debian/local/touchpad-osd/: notifications and icons

## Testing

Verified on HP Pavilion dv6 with kernel 6.14.0-37-generic:

- Installation from a clean local Git clone
- Successful reboot
- Double-tap toggle
- Pointer, button and scroll disabling
- Hardware LED
- Enabled/Disabled notifications

A completely fresh OS installation has not yet been tested.
The source-build and uninstall scripts have not been
independently tested end-to-end.

## Limitations

The prebuilt kernel module is specific to the supported
kernel version. A different kernel requires rebuilding
the module.

The module is unsigned and may taint the Linux kernel.
Do not disable security updates permanently.

## Credits

- X.Org Synaptics driver contributors
- Ubuntu and Debian package maintainers
- https://github.com/vantu5z/synaptics-led
- Custom integration by Kavehpa20

Original licenses and copyright notices apply.

## Optional DKMS support (experimental)

First install the standard driver using:

    ./install.sh

Then, optionally enable DKMS:

    ./install-dkms.sh
    sudo reboot

Check DKMS status:

    dkms status

Features:

- Automatic module build for supported kernel updates.
- Bundled modified kernel driver source.
- Independent from the standard installer.
- Build attempts are enabled for all kernel versions.

Validation:

- Standalone module compilation verified on 6.14.0-37-generic.
- Kernel vermagic verified.
- Full DKMS installation and automatic rebuild not yet tested.

Limitations:

- Compatibility with untested kernel versions is not guaranteed.
- Newer kernel families may require source adaptation.
- GCC 13 and matching kernel headers are required.
- The standard uninstall script does not remove DKMS registration.

Kernel source baseline:
Ubuntu linux-hwe-6.14, version 6.14.0-37.37~24.04.1.

