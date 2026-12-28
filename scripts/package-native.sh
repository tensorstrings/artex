#!/usr/bin/env bash
# Build a relocatable native toolchain. Never package stale checkout artifacts.
set -euo pipefail
if [[ $# != 1 || -z "${1:-}" || "$1" == -* ]]; then
  echo "usage: scripts/package-native.sh NEW_DIRECTORY" >&2
  exit 2
fi
root="$(cd "$(dirname "$0")/.." && pwd -P)"
source "$root/scripts/native-host.sh"
parent="$(cd "$(dirname "$1")" && pwd -P)"
dest="$parent/$(basename "$1")"
if [[ -e "$dest" || -L "$dest" || "$dest" == *[!a-zA-Z0-9_./+-]* ]]; then
  echo "package-native: use a new directory without spaces or shell metacharacters" >&2
  exit 2
fi
tmp="$(mktemp -d "$parent/.ax-build.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT
unset AX_RT_LIB AX_GC_LIB AX_RT_CACHE AX_INTERP_LIB AX_INTERP_SRC AX_STD_DIR AX_GC AX_MEMORY AX_RT_SRC AX_GC_SRC
mkdir -p "$tmp/scripts" "$tmp/compiler/seed" "$tmp/compiler/selfhost" "$tmp/compiler/restricted" "$tmp/lib"
cp "$root"/scripts/{native-host,rebuild-native,build-restricted}.sh "$tmp/scripts/"
cp "$root"/compiler/seed/*.ll.gz "$tmp/compiler/seed/"
cp "$root"/compiler/selfhost/{*.ax,artex.pkg} "$tmp/compiler/selfhost/"
cp "$root"/compiler/restricted/*.ax "$tmp/compiler/restricted/"
cp -R "$root/lib/std" "$tmp/lib/"
"$tmp/scripts/rebuild-native.sh"

pkg="$tmp/package"
lib="$pkg/libexec/artex"
out="$tmp/compiler/target/native"
mkdir -p "$pkg/bin" "$lib" "$pkg/lib/std"
cp "$root/scripts/ax" "$pkg/bin/"
cp "$tmp/scripts/native-host.sh" "$lib/"
printf '%s\n' "$AX_HOST" > "$lib/host"
"$root/scripts/ax" --version | sed 's/^ax //' > "$lib/version"
cp "$out"/{axc,interp.o,ax-restricted,rt.o,gc.o,rt.inl} "$lib/"
if [[ "$AX_HOST" == linux-x86_64 ]]; then cp "$out"/own{,gc,interp}.exe "$lib/"; fi
cp "$tmp/compiler/selfhost"/{rt,gc}.ax "$lib/"
cp "$root"/lib/std/*.ax "$pkg/lib/std/"
cp "$root"/LICENSE-{APACHE,MIT} "$pkg/"

# Test after relocation, with neither a checkout nor a writable object cache
# under the installation prefix. Restore permissions even on a failed test.
mv "$pkg" "$tmp/relocated"
pkg="$tmp/relocated"
trap 'chmod -R u+w "$pkg"; rm -rf "$tmp"' EXIT
chmod -R a-w "$pkg"
"$root/scripts/native-smoke.sh" "$pkg/bin/ax"
chmod -R u+w "$pkg"
trap 'rm -rf "$tmp"' EXIT
mkdir "$dest"
mv "$pkg"/* "$dest/"
echo "Packaged $AX_HOST toolchain: $dest/bin/ax"
