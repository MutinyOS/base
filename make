#!/bin/sh
# copy the base tree into the rootfs
: "${MUTINY_ROOT:?set MUTINY_ROOT}"

here=$(cd "$(dirname "$0")" && pwd)
cd "$here" || exit 1

mkdir -p "$MUTINY_ROOT"
cp -R -p etc "$MUTINY_ROOT/"
cp -R -p bin "$MUTINY_ROOT/"
# git drops the mode
chmod 755 "$MUTINY_ROOT/etc/rc.init" "$MUTINY_ROOT/etc/rc.shutdown"
chmod 755 "$MUTINY_ROOT/etc/issue" "$MUTINY_ROOT/etc/mutiny-banner"
chmod 755 "$MUTINY_ROOT/bin/mutiny-install"
