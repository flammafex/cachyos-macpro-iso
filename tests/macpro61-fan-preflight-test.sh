#!/bin/bash
set -euo pipefail

script="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/packages/macpro61-support/files/usr/lib/macpro61-support/macpro61-fan-preflight"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT

new_fixture() {
    local root=$1 dir=$1/class/hwmon/hwmon0
    mkdir -p "$root/module/applesmc" "$dir"
    printf 'applesmc\n' > "$dir/name"
    for attr in temp1_input fan1_min pwm1_enable; do printf '1\n' > "$dir/$attr"; done
}

legacy_fixture() {
    local root=$1 dir=$1/class/hwmon/hwmon0
    mkdir -p "$root/module/applesmc" "$dir/device"
    # 7.2.6 can advertise applesmc at hwmonN/name while its controls are legacy.
    printf 'applesmc\n' > "$dir/name"
    printf 'applesmc\n' > "$dir/device/name"
    for attr in temp1_input fan1_min fan1_manual; do printf '1\n' > "$dir/device/$attr"; done
}

run_ok() {
    local root=$1 expected=$2 output
    output=$(MACPRO61_SYSFS_ROOT="$root" bash "$script")
    [[ $output == *"selected $expected applesmc layout"* ]] || {
        printf 'unexpected preflight output: %s\n' "$output" >&2
        exit 1
    }
}

run_fail() {
    local root=$1
    if MACPRO61_SYSFS_ROOT="$root" bash "$script" >/dev/null 2>&1; then
        printf 'fixture unexpectedly passed: %s\n' "$root" >&2
        exit 1
    fi
}

root=$tmp/new
new_fixture "$root"
run_ok "$root" new

root=$tmp/legacy
legacy_fixture "$root"
run_ok "$root" legacy

root=$tmp/duplicate
new_fixture "$root"
second="$root/class/hwmon/hwmon1"
mkdir -p "$second"
printf 'applesmc\n' > "$second/name"
run_fail "$root"

root=$tmp/partial-fan2
new_fixture "$root"
printf '1\n' > "$root/class/hwmon/hwmon0/fan2_min"
run_fail "$root"

root=$tmp/missing-temp
new_fixture "$root"
rm "$root/class/hwmon/hwmon0/temp1_input"
run_fail "$root"

printf '%s\n' 'macpro61 fan preflight fixture tests passed'
