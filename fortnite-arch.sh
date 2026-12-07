#!/usr/bin/env bash
# fortnite-arch.sh — Minimal Arch Linux setup for Fortnite via Heroic + EAC v2.
#
# Only the [cachyos] repository is used, and only for the EAC packages. It is
# always appended after the Arch repositories, so Arch keeps priority for every
# package with the same name. The optimized -v3/-v4/-znver4 repositories are
# never added: they replace the whole Arch userland and are not needed for EAC.
#
# This script is intentionally generic: it uses the current user and $HOME,
# never a hard-coded machine name, disk layout, or personal path.
#
# License: MIT

set -Eeuo pipefail

readonly SCRIPT_NAME="$(basename "$0")"
readonly CACHYOS_KEY="F3B607488DB35A47"
readonly CACHYOS_MIRROR="https://mirror.cachyos.org/repo/x86_64/cachyos"
readonly HEROIC_PKG="heroic-games-launcher-bin"

say()  { printf '\n\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mWARN:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31mERROR:\033[0m %s\n' "$*" >&2; exit 1; }
need() { command -v "$1" >/dev/null 2>&1 || die "Missing required command: $1"; }

usage() {
  cat <<EOF
Usage: $SCRIPT_NAME [options]

Options:
  --run-eac            Prepare the system and run 'sudo eac-setup' interactively.
  --persist-eac        Put the existing "CachyOS EAC" firmware entry first in BootOrder.
  --remove-eac-entry   Remove the persisted "CachyOS EAC" firmware entry.
  -h, --help           Show this help.

Run as your normal user, not as root. The script uses sudo when needed.

What it installs:
  - only the [cachyos] repository, appended after the Arch repositories;
  - cachyos-keyring and cachyos-mirrorlist;
  - eac-setup and eac-status, extracted from the cachyos-settings package into
    /usr/local/bin without installing the package or its dependencies; the EAC
    kernel and tooling are installed by eac-setup itself;
  - Heroic Games Launcher from the AUR, only if it is not already installed.

Typical flow:
  1. ./$SCRIPT_NAME                  # minimal CachyOS repo + eac-setup + Heroic
  2. sudo eac-setup                  # after enabling TPM 2.0/IOMMU and Secure Boot Setup Mode
  3. sudo eac-setup boot             # one-time EAC boot
  4. ./$SCRIPT_NAME --persist-eac    # optional: make EAC the default boot entry
  5. ./$SCRIPT_NAME --remove-eac-entry  # optional: remove that firmware entry again
EOF
}

RUN_EAC=0
PERSIST_EAC=0
REMOVE_EAC=0
while (($#)); do
  case "$1" in
    --run-eac) RUN_EAC=1 ;;
    --persist-eac) PERSIST_EAC=1 ;;
    --remove-eac-entry) REMOVE_EAC=1 ;;
    -h|--help) usage; exit 0 ;;
    *) die "Unknown option: $1 (see --help)" ;;
  esac
  shift
done

if [[ $PERSIST_EAC -eq 1 && $REMOVE_EAC -eq 1 ]]; then
  die "Choose either --persist-eac or --remove-eac-entry, not both."
fi
if [[ $RUN_EAC -eq 1 && $REMOVE_EAC -eq 1 ]]; then
  die "Choose either --run-eac or --remove-eac-entry, not both."
fi

[[ $EUID -ne 0 ]] || die "Run as your normal user, not as root."
[[ -f /etc/arch-release ]] || die "This script is for Arch Linux or Arch-based distributions."
[[ -d /sys/firmware/efi ]] || die "UEFI mode is required."

say "Checking sudo"
sudo -v

# Install the CachyOS keyring and mirrorlist directly from the mirror. This does
# not use pacman.conf, so it is safe even if a broken CachyOS repo block exists.
ensure_cachyos_keyring() {
  if pacman -Qq cachyos-keyring cachyos-mirrorlist >/dev/null 2>&1; then
    return
  fi
  say "Installing the CachyOS keyring and mirrorlist"
  sudo pacman-key --recv-keys "$CACHYOS_KEY" --keyserver keyserver.ubuntu.com
  sudo pacman-key --lsign-key "$CACHYOS_KEY"
  sudo pacman -U --needed --noconfirm \
    "$CACHYOS_MIRROR/cachyos-keyring-20240331-1-any.pkg.tar.zst" \
    "$CACHYOS_MIRROR/cachyos-mirrorlist-27-1-any.pkg.tar.zst"
}

# Keep exactly one CachyOS repository, [cachyos], at the very end of
# pacman.conf. Any other CachyOS block (including the optimized -v3/-v4/-znver4
# repositories added by the upstream installer) is removed first.
#
# Appending it last is what makes this setup minimal: pacman searches
# repositories in order, and Arch always wins for packages with the same name,
# regardless of version. CachyOS is then only used for packages that do not
# exist in Arch, i.e. the EAC tooling.
configure_cachyos_repo() {
  local conf=/etc/pacman.conf backup tmp
  tmp="$(mktemp)"

  say "Configuring the CachyOS repository (EAC packages only)"
  awk '
    /^# CachyOS/ { next }
    /^\[cachyos/ { skip = 1; next }
    /^\[/        { skip = 0 }
    !skip        { print }
  ' "$conf" > "$tmp"
  {
    printf '\n# CachyOS: EAC packages only. Keep this block last so the Arch\n'
    printf '# repositories keep priority for packages with the same name.\n'
    printf '[cachyos]\n'
    printf 'Include = /etc/pacman.d/cachyos-mirrorlist\n'
  } >> "$tmp"

  if cmp -s "$tmp" "$conf"; then
    say "CachyOS repository already minimal"
    rm -f "$tmp"
    return
  fi

  backup="/etc/pacman.conf.bak-fortnite-arch-$(date +%Y%m%d-%H%M%S)"
  sudo cp -a "$conf" "$backup"
  sudo install -m644 "$tmp" "$conf"
  rm -f "$tmp"
  say "Backup written to $backup"
}

# eac-setup and eac-status are two standalone shell scripts shipped inside the
# cachyos-settings package. Installing that package would also pull
# zram-generator, ananicy-cpp, cachyos-ananicy-rules and inxi, none of which the
# EAC setup needs. Download the package and extract only the two scripts.
install_eac_scripts() {
  local pkg tmp
  say "Installing eac-setup and eac-status"
  sudo pacman -Sw --nodeps --noconfirm cachyos-settings >/dev/null
  pkg="$(ls -t /var/cache/pacman/pkg/cachyos-settings-*.pkg.tar.zst 2>/dev/null | head -n1 || true)"
  [[ -n "$pkg" ]] || die "Could not download the cachyos-settings package."
  tmp="$(mktemp -d)"
  bsdtar -xf "$pkg" -C "$tmp" usr/bin/eac-setup usr/bin/eac-status
  bash -n "$tmp/usr/bin/eac-setup"
  bash -n "$tmp/usr/bin/eac-status"
  sudo install -m755 "$tmp/usr/bin/eac-setup" /usr/local/bin/eac-setup
  sudo install -m755 "$tmp/usr/bin/eac-status" /usr/local/bin/eac-status
  rm -rf "$tmp"
}

ensure_cachyos_keyring
configure_cachyos_repo

find_eac_entry() {
  efibootmgr 2>/dev/null | sed -n 's/^Boot\([0-9A-Fa-f]\{4\}\)\* .*CachyOS EAC.*/\1/p' | head -n1
}

persist_eac_entry() {
  need efibootmgr
  local eac_num current rest new_order
  eac_num="$(find_eac_entry)"
  if [[ -z "$eac_num" ]]; then
    warn "No 'CachyOS EAC' firmware entry found. Run 'sudo eac-setup' first."
    return 1
  fi
  current="$(efibootmgr | sed -n 's/^BootOrder: //p')"
  rest="$(printf '%s' "$current" | tr ',' '\n' | grep -vx "$eac_num" | paste -sd, -)"
  if [[ -n "$rest" ]]; then
    new_order="$eac_num,$rest"
  else
    new_order="$eac_num"
  fi
  sudo efibootmgr -o "$new_order"
  say "Boot order updated: $new_order"
  say "The EAC entry persists across reboots. Select your normal entry in the firmware menu to return."
}

remove_eac_entry() {
  need efibootmgr
  local nums num removed=0
  nums="$(efibootmgr 2>/dev/null | sed -n 's/^Boot\([0-9A-Fa-f]\{4\}\)\* .*CachyOS EAC.*/\1/p')"
  if [[ -z "$nums" ]]; then
    warn "No 'CachyOS EAC' firmware entry found; nothing to remove."
    return 0
  fi
  for num in $nums; do
    sudo efibootmgr -b "$num" -B
    say "Removed firmware entry Boot$num."
    removed=1
  done
  if [[ $removed -eq 1 ]]; then
    say "Normal boot entries remain. The EAC kernel/packages are still installed."
    say "To remove them too: sudo pacman -Rns linux-cachyos-eac systemd-boot-cachyos-signed"
  fi
}

# Fast paths that only touch the firmware boot entry.
if [[ $REMOVE_EAC -eq 1 ]]; then
  sudo pacman -S --needed --noconfirm efibootmgr
  remove_eac_entry
  exit 0
fi
if [[ $PERSIST_EAC -eq 1 ]]; then
  sudo pacman -S --needed --noconfirm efibootmgr
  persist_eac_entry
  exit 0
fi

say "Checking AUR helper"
AUR=""
if command -v yay >/dev/null 2>&1; then
  AUR=yay
elif command -v paru >/dev/null 2>&1; then
  AUR=paru
else
  say "Installing yay-bin (AUR helper)"
  sudo pacman -S --needed --noconfirm base-devel git curl
  tmp="$(mktemp -d)"
  git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
  ( cd "$tmp/yay-bin" && makepkg -f --noconfirm )
  sudo pacman -U --needed --noconfirm "$tmp"/yay-bin/yay-bin-*.pkg.tar.zst
  rm -rf "$tmp"
  AUR=yay
fi

say "Updating system"
sudo pacman -Syu --noconfirm

install_eac_scripts

if command -v heroic >/dev/null 2>&1; then
  say "Heroic Games Launcher already installed; skipping AUR package"
else
  say "Installing Heroic Games Launcher"
  # The CachyOS repository also publishes a package with this name, so the
  # "aur/" prefix is required to get the AUR build instead of the CachyOS one.
  "$AUR" -S --needed --noconfirm "aur/$HEROIC_PKG"
fi

say "Checking firmware requirements"
tpm_ok=0
iommu_ok=0
[[ -e /sys/class/tpm/tpm0 ]] && tpm_ok=1
if [[ -d /sys/class/iommu ]] && [[ -n "$(ls -A /sys/class/iommu 2>/dev/null)" ]]; then
  iommu_ok=1
fi
if [[ $tpm_ok -eq 1 ]]; then
  say "TPM 2.0 device detected"
else
  warn "No TPM 2.0 device detected. Enable AMD fTPM or Intel PTT in firmware."
fi
if [[ $iommu_ok -eq 1 ]]; then
  say "IOMMU detected"
else
  warn "IOMMU not detected. Enable AMD-Vi or Intel VT-d in firmware."
fi
if command -v bootctl >/dev/null 2>&1; then
  say "Secure Boot status"
  bootctl status 2>/dev/null | grep -Ei 'Secure Boot|Setup Mode' || true
fi

if ! command -v eac-setup >/dev/null 2>&1; then
  die "eac-setup is not available in /usr/local/bin."
fi

cat <<'EOF'

Next steps:
1. Reboot to firmware and verify:
   - UEFI only, CSM disabled.
   - TPM 2.0 enabled (AMD fTPM / Intel PTT).
   - IOMMU enabled (AMD-Vi / VT-d).
   - Secure Boot in Setup Mode (or existing sbctl keys).
2. Run: sudo eac-setup
   - Enrolls the CachyOS EAC CA.
   - Installs linux-cachyos-eac and systemd-boot-cachyos-signed.
   - Signs GRUB/kernels with your own key.
   - Creates the persistent "CachyOS EAC" firmware entry.
3. Enable Secure Boot in firmware.
4. Boot EAC once:   sudo eac-setup boot
   or persistently: ./fortnite-arch.sh --persist-eac
5. Verify:          sudo eac-status
6. Open Heroic, sign in to Epic Games, install Fortnite, launch it.

Persistent entry:
- "CachyOS EAC" stays in NVRAM; only BootNext is one-time after eac-setup boot.
- --persist-eac puts it first in BootOrder.
- --remove-eac-entry deletes the firmware entry; normal boot remains.
- Do not boot linux-cachyos-eac directly from GRUB's kernel menu; EAC checks
  the boot chain. Use the CachyOS EAC firmware entry.

Warnings:
- Changing Secure Boot keys may require BitLocker/TPM-LUKS recovery keys.
- GRUB support in eac-setup is experimental.
- The EAC kernel cannot load DKMS modules (VirtualBox, etc.).
- Not affiliated with Epic Games. Use at your own risk.
EOF

if [[ $RUN_EAC -eq 1 ]]; then
  say "Running sudo eac-setup (interactive)"
  if [[ ! -t 0 ]]; then
    die "eac-setup is interactive; run this script from a terminal."
  fi
  sudo eac-setup
  say "Enable Secure Boot in firmware, then run: sudo eac-setup boot"
  if [[ $PERSIST_EAC -eq 1 ]]; then
    persist_eac_entry || true
  fi
fi
