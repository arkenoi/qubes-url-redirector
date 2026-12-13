#!/bin/sh
# build-deb.sh STAGING_DIR OUTPUT.deb
# STAGING_DIR contains the files to install and the DEBIAN directory.
# dpkg-deb is used when available, otherwise the archive is assembled with ar
# and tar (e.g. on a Fedora based qube).
set -e

root=$1
out=$2
[ -d "$root/DEBIAN" ] && [ -n "$out" ] || { echo "usage: $0 STAGING_DIR OUTPUT.deb" >&2; exit 2; }

if command -v dpkg-deb >/dev/null 2>&1; then
    exec dpkg-deb --root-owner-group --build "$root" "$out"
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

size=$(du -sk --exclude=DEBIAN "$root" | cut -f1)
grep -q '^Installed-Size:' "$root/DEBIAN/control" || printf 'Installed-Size: %s\n' "$size" >> "$root/DEBIAN/control"
(cd "$root" && find . -path ./DEBIAN -prune -o -type f -printf '%P\0' | sort -z | xargs -0 md5sum) > "$root/DEBIAN/md5sums"
chmod 644 "$root/DEBIAN/control" "$root/DEBIAN/md5sums"

tarflags="--owner=0 --group=0 --numeric-owner --sort=name"
# shellcheck disable=SC2086
tar $tarflags -C "$root/DEBIAN" -cJf "$work/control.tar.xz" .
# shellcheck disable=SC2086
tar $tarflags -C "$root" --exclude=./DEBIAN -cJf "$work/data.tar.xz" .
printf '2.0\n' > "$work/debian-binary"

rm -f "$out"
ar rc "$out" "$work/debian-binary" "$work/control.tar.xz" "$work/data.tar.xz"
