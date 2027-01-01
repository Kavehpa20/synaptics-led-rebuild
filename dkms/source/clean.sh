#!/usr/bin/env bash
set -Eeuo pipefail
KERNEL="${1:?Kernel version required}"
cd "$(dirname "${BASH_SOURCE[0]}")"
make -C "/lib/modules/$KERNEL/build" M="$PWD" clean
