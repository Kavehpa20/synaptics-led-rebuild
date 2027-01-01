#!/usr/bin/env bash
set -Eeuo pipefail

KERNEL="${1:?Kernel version required}"
HEADERS="/lib/modules/$KERNEL/build"

if [[ ! -d "$HEADERS" ]]; then
    echo "Kernel headers not found: $HEADERS"
    exit 1
fi

make -C "$HEADERS" \
    M="$PWD" \
    CC=x86_64-linux-gnu-gcc-13 \
    psmouse.ko -j2
