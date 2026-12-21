#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

SOURCE_DIR="${CALAMARES_SOURCE_DIR:-$PROJECT_DIR/../cachyos-calamares-next}"

UPSTREAM_REPO="https://github.com/CachyOS/CachyOS-PKGBUILDS.git"
UPSTREAM_COMMIT="8b4efe0e7d8191db4ef02d9fb864e86aad32e93e"
UPSTREAM_SUBDIR="cachyos-calamares"
CALAMARES_COMMIT="d3d8a9a3931b93c963463b3aa23fc0fd10ed81af"
BRANCH_SOURCE='source=(calamares::"git+${url}.git#branch=cachyos-dev")'
PINNED_SOURCE="${BRANCH_SOURCE/\#branch=cachyos-dev/#commit=$CALAMARES_COMMIT}"

fail() {
    printf 'ERROR: %s\n' "$*" >&2
    exit 1
}

valid_source() {
    local dir=$1
    [[ -f "$dir/PKGBUILD" ]] &&
    grep -qx 'pkgname=cachyos-calamares-next' "$dir/PKGBUILD" &&
    grep -qx 'pkgver=3.4.2' "$dir/PKGBUILD" &&
    grep -Fqx 'pkgrel=13.3' "$dir/PKGBUILD" &&
    grep -Fqx "$PINNED_SOURCE" "$dir/PKGBUILD" &&
    grep -Fqx '        -DWITH_CACHYOS_INSTALLER=ON \' "$dir/PKGBUILD" &&
    awk '
        /^depends=\($/ { array = "runtime" }
        /^makedepends=\($/ { array = "build" }
        /^\)/ { array = "" }
        /^[[:blank:]]+cachyos-installer-libs[[:blank:]]*$/ { found[array] = 1 }
        END { exit !(found["runtime"] && found["build"]) }
    ' "$dir/PKGBUILD" &&
    { [[ ! -e "$dir/.SRCINFO" && ! -L "$dir/.SRCINFO" ]] ||
      { grep -Eq '^[[:blank:]]+pkgrel = 13\.3$' "$dir/.SRCINFO" &&
        grep -Eq "^[[:blank:]]+source = calamares::git[+].+#commit=$CALAMARES_COMMIT$" "$dir/.SRCINFO" &&
        grep -Eq '^[[:blank:]]+depends = cachyos-installer-libs$' "$dir/.SRCINFO" &&
        grep -Eq '^[[:blank:]]+makedepends = cachyos-installer-libs$' "$dir/.SRCINFO"; }; }
}

command -v git >/dev/null 2>&1 ||
    fail "git is required"

if [[ -e "$SOURCE_DIR" || -L "$SOURCE_DIR" ]]; then
    if valid_source "$SOURCE_DIR"; then
        echo "Calamares source already reconstructed:"
        echo "  $SOURCE_DIR"
        exit 0
    fi

    fail "refusing to overwrite existing path: $SOURCE_DIR (use a new CALAMARES_SOURCE_DIR for 13.3)"
fi

tmp=$(mktemp -d "${TMPDIR:-/tmp}/cachyos-calamares-source.XXXXXX")
trap 'rm -rf -- "$tmp"' EXIT

echo ">>> Fetching CachyOS Calamares packaging source..."

git clone \
    --filter=blob:none \
    --no-checkout \
    "$UPSTREAM_REPO" \
    "$tmp/CachyOS-PKGBUILDS"

git -C "$tmp/CachyOS-PKGBUILDS" sparse-checkout init --cone
git -C "$tmp/CachyOS-PKGBUILDS" sparse-checkout set "$UPSTREAM_SUBDIR"
git -C "$tmp/CachyOS-PKGBUILDS" checkout "$UPSTREAM_COMMIT"

packaging_dir="$tmp/CachyOS-PKGBUILDS/$UPSTREAM_SUBDIR"

grep -qx 'pkgrel=13' "$packaging_dir/PKGBUILD" ||
    fail "unexpected upstream pkgrel"
grep -Fqx "$BRANCH_SOURCE" "$packaging_dir/PKGBUILD" ||
    fail "unexpected upstream Calamares source"

sed -i \
    -e 's/^pkgrel=13$/pkgrel=13.3/' \
    -e "s/^\(source=(calamares::\"git+\${url}\.git\)#branch=cachyos-dev\")$/\1#commit=$CALAMARES_COMMIT\")/" \
    -e '/^depends=($/a\  cachyos-installer-libs' \
    -e '/^makedepends=($/a\  cachyos-installer-libs' \
    -e '/^        -DWITH_QT6=ON \\$/a\        -DWITH_CACHYOS_INSTALLER=ON \\' \
    "$packaging_dir/PKGBUILD"

if [[ -f "$packaging_dir/.SRCINFO" ]]; then
    sed -i \
        -e 's/^\tpkgrel = 13$/\tpkgrel = 13.3/' \
        -e "s/^\([[:blank:]]\+source = calamares::git+.\+\)#branch=cachyos-dev$/\1#commit=$CALAMARES_COMMIT/" \
        -e '/^\tdepends = boost-libs$/i\	depends = cachyos-installer-libs' \
        -e '/^\tmakedepends = boost$/i\	makedepends = cachyos-installer-libs' \
        "$packaging_dir/.SRCINFO"
fi

valid_source "$packaging_dir" ||
    fail "failed to apply local release, source pin, installer dependencies, or CMake option"

mkdir -p -- "$(dirname "$SOURCE_DIR")"
mkdir -- "$SOURCE_DIR" || fail "refusing to overwrite existing path: $SOURCE_DIR"
cp -a -- "$packaging_dir"/. "$SOURCE_DIR"/

echo ">>> Reconstructed:"
echo "    $SOURCE_DIR"
echo
echo "Local modifications:"
echo "    pkgrel 13 -> 13.3"
echo "    cachyos-installer-libs required at build time and runtime"
echo "    WITH_CACHYOS_INSTALLER=ON"
echo "    Calamares source pinned to $CALAMARES_COMMIT"
echo
echo "Now run:"
echo "    ./scripts/build-calamares.sh"
