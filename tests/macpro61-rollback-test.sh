#!/bin/bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=/dev/null
source "$repo_root/packages/macpro61-support/files/usr/lib/macpro61-support/macpro61-bootctl"

fixture=$(mktemp -d)
trap 'rm -rf -- "$fixture"' EXIT
package_cache_dir() { printf '%s\n' "$fixture/cache"; }
rollback_directory() { printf '%s\n' "$fixture/rollback"; }
pacman() {
    if [[ $1 == -Q && $2 == linux-macpro61 ]]; then
        printf 'linux-macpro61 1-2\n'
    elif [[ $1 == -Qp && $2 == --info && $3 == -- ]]; then
        local filename=${4##*/} version=${4##*/} arch name=linux-macpro61
        version=${version#linux-macpro61-}
        arch=${filename%.pkg.tar.*}
        arch=${arch##*-}
        version=${version%-"$arch".pkg.tar.*}
        [[ $filename != *unreadable* && $filename != *.sig ]] || return 1
        [[ $filename != *unrelated* ]] || { name=unrelated; arch=x86_64; }
        printf 'Name : %s\nVersion : %s\nArchitecture : %s\n' "$name" "$version" "$arch"
    else
        return 1
    fi
}
reset_fixture() {
    rm -rf -- "$fixture/cache" "$fixture/rollback"
    mkdir -p -- "$fixture/cache" "$fixture/rollback"
}
archive() {
    printf '%s\n' "$2" > "$1/$2"
}
unrelated_archive() {
    archive "$1" linux-macpro61-1-2-unrelated.pkg.tar.zst
}
checksum() {
    (cd -- "$fixture/rollback" && sha256sum -- "$1" > "$1.sha256")
}
run_preserve() {
    preserve_rollback
}
expect_failure() {
    local label=$1 expected=$2 output
    if output=$(run_preserve 2>&1); then
        printf 'unexpected success: %s\n' "$label" >&2
        exit 1
    fi
    [[ $output == *"$expected"* ]] || {
        printf 'unexpected error for %s: %s\n' "$label" "$output" >&2
        exit 1
    }
}

current=linux-macpro61-1-2-x86_64.pkg.tar.zst
older=linux-macpro61-0-1-x86_64.pkg.tar.zst
other=linux-macpro61-1-2-aarch64.pkg.tar.zst
reset_fixture
archive "$fixture/rollback" "$current"
checksum "$current"
archive "$fixture/rollback" "$older"
checksum "$older"
archive "$fixture/rollback" "$other"
unrelated_archive "$fixture/rollback"
archive "$fixture/rollback" linux-macpro61-1-2-x86_64.pkg.tar.zst.sig
archive "$fixture/rollback" linux-macpro61-headers-1-2-x86_64.pkg.tar.zst
archive "$fixture/rollback" linux-macpro61-1-2-unreadable.pkg.tar.zst
run_preserve
[[ -f $fixture/rollback/$older && -f $fixture/rollback/$current ]] || exit 1

reset_fixture
archive "$fixture/rollback" "$older"
checksum "$older"
expect_failure 'older only' 'no validated'

reset_fixture
unrelated_archive "$fixture/rollback"
archive "$fixture/rollback" linux-macpro61-headers-1-2-x86_64.pkg.tar.zst
archive "$fixture/rollback" linux-macpro61-1-2-x86_64.pkg.tar.zst.sig
archive "$fixture/rollback" linux-macpro61-1-2-unreadable.pkg.tar.zst
expect_failure 'wrong-name, header, and unreadable only' 'no validated'

reset_fixture
archive "$fixture/rollback" "$current"
checksum "$current"
archive "$fixture/rollback" linux-macpro61-1-2-x86_64.pkg.tar.xz
checksum linux-macpro61-1-2-x86_64.pkg.tar.xz
expect_failure 'two matching seeds' 'ambiguous'

reset_fixture
archive "$fixture/rollback" "$current"
expect_failure 'missing checksum' 'checksum is missing'
checksum "$current"
printf 'corrupted\n' > "$fixture/rollback/$current"
expect_failure 'corrupt checksum' 'checksum failed'

reset_fixture
archive "$fixture/cache" "$current"
archive "$fixture/rollback" "$current"
archive "$fixture/rollback" linux-macpro61-1-2-x86_64.pkg.tar.xz
run_preserve
cmp -- "$fixture/cache/$current" "$fixture/rollback/$current"
[[ -s $fixture/rollback/$current.sha256 ]] || exit 1

reset_fixture
archive "$fixture/cache" "$current"
archive "$fixture/cache" linux-macpro61-1-2-x86_64.pkg.tar.xz
archive "$fixture/rollback" "$current"
checksum "$current"
expect_failure 'two matching cache archives' 'multiple linux-macpro61-1-2 archives'

printf 'macpro61 rollback tests passed\n'
