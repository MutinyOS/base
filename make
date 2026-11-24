#!/bin/sh
# copy the base tree into the rootfs

# refuse to guess. a stray run would write into the host
: "${MUTINY_ROOT:?set MUTINY_ROOT}"

here=$(cd "$(dirname "$0")" && pwd)
cd "$here" || exit 1

mkdir -p "$MUTINY_ROOT"
cp -a etc "$MUTINY_ROOT/"
cp -a bin "$MUTINY_ROOT/"

# git drops the mode, so set it again here
chmod 755 "$MUTINY_ROOT/etc/rc.init" "$MUTINY_ROOT/etc/rc.shutdown"
chmod 755 "$MUTINY_ROOT/bin/mutiny-install"
