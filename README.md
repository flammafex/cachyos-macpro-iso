# CachyOS Mac Pro 6,1 ISO

Custom [CachyOS](https://cachyos.org) ISO for the **Mac Pro 6,1 (Late 2013)** — the infamous "Trash Can" Mac — with Mac-focused kernel, GPU firmware, fan control, and macOS Monterey KVM tooling.

**Tested local ISO (19 October 2026; 976 packages, before the updates below):** includes `linux-macpro61` **7.3-1**. A Mac Pro 6,1 (dual D700) booted the live USB and reported `7.3.0-macpro61` from `uname -r`. In this live session, `amdgpu` provided accelerated `radeonsi` OpenGL; one BCM57762 `tg3` Ethernet port (`enp11s0`) connected and passed ping (5/5), while the second port had no carrier. NVMe was detected and advertised TRIM. This image is 2,895,529,984 bytes, down from 3,262,326,784 bytes (366,796,800 bytes, about 11.2% smaller): it excludes the transitive `linux-cachyos` kernel pulled by `virtualbox-guest-utils`, other VM guest package roots, and NVIDIA/Marvell firmware, while retaining Firefox, KDE, Calamares, accessibility/rescue packages, and relevant firmware. That tested image lacked Vulkan RADV and had `macfanctld` fail because its preflight/daemon used legacy `applesmc` interfaces; kernel 7.3 standardized on hwmon. The current profile includes `vulkan-radeon`; local-repo has `macfanctld` **0.6-5** and `macpro61-support` **1-11**, whose sources are ported to 7.3 hwmon and remove the unsafe no-op 60% fan write. On an installed Mac Pro 6,1 with the same kernel and updated fan packages, the service is active and `pwm1_enable=2` (AUTO), with `fan1_min=fan1_input=1327 RPM`. A new ISO is being rebuilt; its boot, Vulkan, fan behavior, and installer have **not** yet been verified. These are local build/test results, **not a published GitHub release**.

## Current candidate and installed-system evidence

The local repository contains matching `linux-macpro61` kernel and headers
**7.3-2** packages. This candidate includes the CS4208 codec-SSID matching
patch that fixes inverted headphone detection on the Mac Pro 6,1. These
packages are newer than the tested 7.3-1 ISO described above.

On 7 November 2026, the installed dual-D700 system running 7.3-2 cold-booted
with the login manager starting at 11 seconds and the desktop session at
21 seconds, before the old 60-second timer fired. The timer is now disabled;
the boot command line no longer forces `multi-user.target`. Headphone jack
state was `on` with no runtime codec hints. Both GPUs provided accelerated
OpenGL, and `vulkaninfo --summary` enumerated both RADV devices. This is
enumeration/smoke-test evidence, not a Vulkan workload or endurance test.
Fan control was active with applesmc in AUTO mode.

These are **installed-system** observations, not validation of a newly built
live ISO or Calamares installation. D300/D500, USB SuperSpeed, the second
Ethernet port, and installer behavior remain outside this test record.
No independently bootable recovery path has been validated; that risk is
accepted for the current test effort, not resolved by a saved package archive.

### Known boot warnings

- `apple_gmux` reports an oversized maximum-brightness value. Kernel 7.3
  warns and clamps it before registering the backlight device. This is a
  recovered condition; its underlying cause remains unresolved, and no
  evidence links it to the earlier graphical-startup failure.
- Proprietary Broadcom `wl` emits an unpatched-return-thunk warning and a
  security-mitigation incompatibility warning. Its package disables objtool
  processing of the combined proprietary object. Matching headers and a
  successful DKMS build do not remove this limitation. The adapter links on
  the installed system, but mitigation coverage must not be assumed. Prefer
  supported network hardware or Ethernet when this assurance matters; do
  not disable kernel mitigations to hide the warning.

Neither warning has been fixed or suppressed. This remains a testing
candidate, not a broad stable-hardware certification.

### Candidate package preparation

`macpro61-support` **1-12** filters saved kernel archives by the installed
package name, version, and architecture before checking for ambiguity.
Older archives are retained and no longer prevent selection of a unique
matching archive. A selected saved archive still needs a valid checksum;
missing or duplicate matching packages still stop the upgrade. This does
not create a bootable fallback or guarantee that the currently installed
kernel archive is available: make that archive available in pacman's cache
or seed it explicitly before the next kernel upgrade.

On 7 November, support 1-12 was built locally and the five-package local
repository database/manifest regenerated with kernel/headers 7.3-2,
macfanctld 0.6-5, and Calamares 3.4.2-13.1. This stages packages for a build;
it neither installs the new support package on the host nor updates an
existing ISO. Preserve existing images outside `out/desktop/` before running
`./scripts/build-iso.sh -c` from an interactive terminal with sudo available.
The candidate was rebuilt successfully on 7 November; live boot testing and
installer validation remain outstanding.

### 7 November candidate artifact

- File: `out/desktop/cachyos-macpro-2026.11.07-x86_64.iso`
- Size: 2,944,995,328 bytes.
- SHA-256: `83c604b108977ea14fb027f04c9239ce1d3189fbba9f260b0c9a4627ef38855e`
- Checksum verification passed. The generated package list reports kernel
  and headers 7.3-2, support 1-12, fan daemon 0.6-5, and
  `vulkan-radeon` 3:26.2.6-1. That Mesa package is newer than the installed
  system's tested 26.2.4; live graphics validation is still required.
- Static inspection confirmed the embedded Mac Pro kernel/initramfs boot
  entry and package database versions. All three embedded support helpers
  matched the source payloads byte-for-byte. The legacy audio override is
  still present; see Audio support below. These checks do not validate its
  runtime effect.
- The image is unsigned and has not been published. Sign it with the
  intended release key before treating it as an authenticated release.
- A successful build/checksum does not establish live boot or installer
  correctness. No new hardware test result is claimed here.

## What You Get

- **CachyOS KDE Plasma** desktop with 17+ DE options via installer
- **Custom `linux-macpro61` kernel** with:
  - AMD FirePro D300/D500/D700 GPU firmware embedded (amdgpu SI support)
  - All critical drivers built-in (=y) — no initramfs needed for basic boot
  - BORE CPU scheduler + BBR3 congestion control
  - ACPI GPE16 storm fix (Thunderbolt log spam eliminated)
  - NVMe + TRIM support out of the box
  - KVM built-in for macOS Monterey virtualization
- **Fan control** — `applesmc` + `macfanctld` for thermal management
- **Cold boot protection** — `reboot` aliased to `poweroff`, `reboot.target` masked
- **SSH enabled** in live environment for headless setup
- **Post-install script** that fixes the kernel, boot entries, and hardware config

## Quick Start

### Download the ISO

Published images, when available, are on [GitHub Releases](https://github.com/flammafex/cachyos-macpro-iso/releases). Check the release version and checksum; the local Linux 7.3 image described above is not published by this README.

### Flash to USB

```bash
# For split release files only: replace the date with the release you downloaded.
cat cachyos-macpro-YYYY.MM.DD-x86_64.iso.part* > cachyos-macpro-YYYY.MM.DD-x86_64.iso

# Verify against that release's published checksum before flashing.
sha256sum cachyos-macpro-YYYY.MM.DD-x86_64.iso

# Replace /dev/sdX with the whole USB device, never your internal disk.
sudo dd if=cachyos-macpro-YYYY.MM.DD-x86_64.iso of=/dev/sdX bs=4M status=progress && sync

# Or use balenaEtcher / Rufus (Windows)
```

### Boot your Mac Pro

1. **Power off** the Mac Pro (never reboot — GPU firmware only initializes on cold boot)
2. Press the power button and **immediately hold the Option key**
3. Select the USB drive
4. Choose **"CachyOS (Mac Pro 6,1)"** from the USB boot menu
5. Boot the live environment and check `uname -r` before deciding whether to run the installer

### ⚠️ After Install: Always Power Off

The Mac Pro 6,1 has an Apple EFI quirk: **the GPU only initializes on cold boot**. After installation:
```bash
sudo poweroff    # NOT reboot!
# Then press the power button
```

## Build the ISO Yourself

You need an Arch Linux or CachyOS machine (can be the Mac Pro itself).

### Step 1: Clone the repos

```bash
git clone https://github.com/flammafex/macfanctld.git
git clone https://github.com/flammafex/linux-mac.git
git clone https://github.com/flammafex/cachyos-macpro-iso.git
cd cachyos-macpro-iso
```

### Step 2: Build the kernel

This replaces the kernel and headers artifacts in `local-repo/`; save any prior kernel packages you need for rollback **outside** that directory first.

```bash
./scripts/build-kernel.sh /path/to/linux-mac
# Takes 30-90 min on a Mac Pro
```

### Step 3: Build the Mac Pro support packages

```bash
./scripts/build-macfanctld.sh
./scripts/build-support.sh
```

### Step 4: Build the Calamares installer package

```bash
./scripts/build-calamares.sh
```

### Step 5: Set up the local repo

```bash
./scripts/setup-local-repo.sh
```

### Step 6: Build the ISO

```bash
sudo pacman -S archiso mkinitcpio-archiso squashfs-tools grub --needed
sudo pacman-key --recv-keys 882DCFE48E2051D48E2562ABF3B607488DB35A47
sudo pacman-key --lsign-key 882DCFE48E2051D48E2562ABF3B607488DB35A47
./scripts/build-iso.sh -v
```

The builder uses `archiso/packages_desktop.x86_64`, the versioned packages in `local-repo/`, and writes to `out/desktop/`. Confirm the local repo contains matching `linux-macpro61` kernel and headers packages before building. An older published ISO does not necessarily include the 7.3 kernel.

## macOS Monterey KVM

The kernel has KVM built-in. See [docs/monterey-kvm.md](docs/monterey-kvm.md) for running macOS Monterey in a VM with ~2-5% CPU overhead.

**Current state:** Software-rendered QXL display — usable for CLI and light desktop work. GPU passthrough via PVG is on the roadmap in `linux-mac/docs/pvg-linux.md`.

## Hardware Support

The table distinguishes the previously tested 7.3-1 live ISO from the updated fan packages tested on an installed system. The ISO rebuild containing the updated profile/packages is not yet verified; this is not complete hardware or installer validation.

| Feature | Status | Notes |
|---------|--------|-------|
| Live boot / kernel | ✅ Observed | Mac Pro 6,1; `uname -r` reported `7.3.0-macpro61` |
| GPU / OpenGL | ✅ Observed | Dual D700; `amdgpu` accelerated `radeonsi` OpenGL reported |
| Ethernet | ⚠️ Partial | BCM57762 `tg3`, `enp11s0` connected; ping 5/5. Second port had no carrier |
| NVMe / TRIM | ✅ Observed | NVMe detected; TRIM advertised |
| Audio devices | ⚠️ Detected only | CS4208 and HDMI audio devices listed; playback not confirmed |
| Fan sensor / control, old ISO | ⚠️ Partial | `applesmc` sensor reported 791 RPM; `macfanctld` failed with legacy preflight/daemon interfaces after the kernel's 7.3 hwmon change |
| Fan control, installed system | ✅ Observed | With `macfanctld` 0.6-5 and `macpro61-support` 1-11: active; `pwm1_enable=2` (AUTO), `fan1_min=fan1_input=1327 RPM`. Updated ISO not yet tested |
| USB 3 controller | ⚠️ Partial | Controller present; tested storage was connected to a 480M port |
| Wi-Fi | ⚠️ Not tested | BCM4360 `bcma` bridge detected; Wi-Fi connection not confirmed |
| Vulkan | ❌ Failed on tested ISO | `vulkaninfo` found no driver. `vulkan-radeon` is in the current profile; updated ISO not yet tested |
| Journal warnings | ⚠️ Known | `apple_gmux` WARN and amdgpu `PLANE` alpha warnings observed |

## Audio support

The Mac Pro 6,1 uses a **Cirrus Logic CS4208** codec. Kernel package 7.3-2
fixes a quirk-selection regression: the Mac Pro's codec subsystem ID must
match before a MacBookAir entry with a shared controller subsystem ID.
The corrected selection restores inverted jack detection without runtime
sysfs hints on the tested installed system.

The support package still carries a legacy `macpro-audio.conf` override
(`model=macpro6 inv_jack_detect=1`). These are not validated stock module
options/model names for this kernel; do not treat that file as the proven
7.3-2 fix. Rebuilt-ISO audio and installer behavior still need testing.
Use a cold power cycle when switching kernels on this hardware.

## What's Changed from the Original

| Area | Change |
|------|--------|
| `modprobe.d/macpro-audio.conf` | **NEW** — Mac Pro 6,1 audio pin layout + jack detect fix |
| `modules-load.d/macpro-sound.conf` | **NEW** — Load Cirrus Logic CS4208 codec module |
| `local-repo/` | Build scripts to populate with kernel packages |
| `packages_desktop.x86_64` | Added `macfanctld` and `macpro61-support` |
| EFI boot entries | Live ISO boots through the Mac Pro kernel entry (`03-archiso-linux-macpro61.conf`) |
| `systemd/system/` | Added `sshd.service`, `macpro-fancontrol.service`, `applesmc_load.service` |
| `modules-load.d/` | Added `applesmc.conf` |
| `ufw/applications.d/` | Added SSH UFW rule |
| Post-install | `macpro-postinstall.sh` — swaps kernel, configures boot, fan control |
| Installer wrapper | `macpro-installer-launch.sh` — runs Calamares then applies fixes |
| Calamares storage/boot flow | Plain ext4 `/` plus FAT `/boot`; the support package maintains an OpenCore-readable boot entry |
| `profiledef.sh` | Added new scripts to file_permissions |
| Build scripts | `scripts/build-kernel.sh`, `build-macfanctld.sh`, `build-support.sh`, `build-calamares.sh`, `setup-local-repo.sh`, `build-iso.sh` |

## Testing Checklist

- [x] Previously tested 976-package Linux 7.3-1 ISO live-boots on Mac Pro 6,1 (`uname -r`: `7.3.0-macpro61`)
- [ ] ISO built with the updated fan packages boots and reports `7.3.0-macpro61` (not yet verified)
- [x] Dual D700 accelerated OpenGL reported by `radeonsi` (Vulkan not verified)
- [x] One BCM57762 Ethernet port (`enp11s0`) connected and ping succeeded 5/5 (second port had no carrier)
- [x] NVMe detected and TRIM advertised
- [x] Old tested ISO: `applesmc` sensor reported 791 RPM; `macfanctld` failed (legacy interface incompatible with kernel 7.3 hwmon)
- [x] Installed system with updated fan packages: service active, `pwm1_enable=2` AUTO, `fan1_min=fan1_input=1327 RPM` (revised ISO not yet tested)
- [x] CS4208 and HDMI audio devices listed (playback not verified)
- [ ] Rebuilt ISO fan control works with `macfanctld` 0.6-5 and `macpro61-support` 1-11
- [ ] Vulkan works in rebuilt ISO (`vulkaninfo` failed on the old ISO; `vulkan-radeon` is included in the current profile)
- [ ] USB 3 storage verified at SuperSpeed (tested storage was on a 480M port)
- [ ] Wi-Fi connection verified (BCM4360 `bcma` bridge listed only)
- [ ] SSH accessible from another machine
- [ ] `reboot` command warns and powers off instead
- [ ] Calamares installer runs successfully
- [ ] Installed system boots with `linux-macpro61` kernel
- [ ] Installed system has macfanctld, no-reboot alias, and a `/boot` ESP
- [ ] `pacman -Syu` can update from [macpro] repo
- [ ] Cold boot (poweroff + power on) restores GPU
- [ ] Audio playback works (internal speakers + headphone jack)
- [ ] `alsamixer` shows HDA Intel PCH with unmuted controls
- [ ] Warm reboot produces warning and powers off

## Credits

- **wolffcatskyy** — original kernel config, hardware audit, KVM docs, and ISO framework
- **eonicman** - fixed critical issues with wolffcatskyy's repo
- **CachyOS** — base ISO builder and optimized packages
- **linux-mac** — custom kernel for Mac Pro 6,1

## License

GPL-2.0 (same as the Linux kernel)
