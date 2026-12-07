<!-- PROJECT SHIELDS -->
[![Arch Linux][arch-shield]][arch-url]
[![CachyOS][cachyos-shield]][cachyos-url]
[![Heroic][heroic-shield]][heroic-url]
[![EAC v2][eac-shield]][eac-url]
[![MIT License][license-shield]][license-url]

<!-- PROJECT LOGO -->
<br />
<div align="center">
  <a href="#about-the-project">
    <img src="https://img.shields.io/badge/Arch_Linux-Fortnite-1793D1?style=for-the-badge&logo=arch-linux&logoColor=white" alt="Arch Linux Fortnite">
  </a>

  <h3 align="center">Fortnite on Arch Linux</h3>

  <p align="center">
    A generic Arch Linux + CachyOS + Easy Anti-Cheat v2 setup for Fortnite via Heroic Games Launcher.
    <br />
    <a href="#about-the-project"><strong>Explore the docs »</strong></a>
    <br />
    <br />
    <a href="../../issues">Report Bug</a>
    &middot;
    <a href="../../issues">Request Feature</a>
  </p>
</div>

<!-- TABLE OF CONTENTS -->
<details>
  <summary>Table of Contents</summary>
  <ol>
    <li>
      <a href="#about-the-project">About The Project</a>
      <ul>
        <li><a href="#built-with">Built With</a></li>
      </ul>
    </li>
    <li>
      <a href="#getting-started">Getting Started</a>
      <ul>
        <li><a href="#prerequisites">Prerequisites</a></li>
        <li><a href="#firmware-settings">Firmware Settings</a></li>
        <li><a href="#installation">Installation</a></li>
      </ul>
    </li>
    <li><a href="#usage">Usage</a></li>
    <li><a href="#persistent-eac-entry">Persistent EAC Entry</a></li>
    <li><a href="#removing-the-eac-entry">Removing the EAC Entry</a></li>
    <li><a href="#contributing">Contributing</a></li>
    <li><a href="#license">License</a></li>
    <li><a href="#contact">Contact</a></li>
    <li><a href="#acknowledgments">Acknowledgments</a></li>
  </ol>
</details>

<!-- ABOUT THE PROJECT -->
## About The Project

This repository provides a small, generic installer for running **Fortnite** on
**Arch Linux** (or an Arch-based distribution) through **Heroic Games Launcher**
and the **CachyOS Easy Anti-Cheat v2 kernel**.

The CachyOS footprint is deliberately minimal. Instead of adding the full
`[cachyos]` repository, the script builds a small local repository,
`[fortnite-eac]`, that contains only the EAC packages. CachyOS therefore never
replaces an Arch package and never shadows an AUR package name, and the
optimized `-v3`, `-v4` and `-znver4` repositories are never used.

It is intentionally environment-agnostic:

- It uses the current user and `$HOME`; no machine name, disk layout, or personal
  path is hard-coded.
- It does **not** install Epic Games Launcher or Google Chrome. Fortnite is
  installed through Heroic/Legendary.
- It supports the CachyOS EAC setup for **systemd-boot**, **Limine**, **rEFInd**
  and **GRUB** (GRUB is marked experimental by CachyOS).

The script prepares the system; the final firmware steps and the Heroic/Epic
login remain manual because they require physical access and account credentials.

### Built With

* [![Arch Linux][arch-shield]][arch-url]
* [![CachyOS][cachyos-shield]][cachyos-url]
* [![Heroic Games Launcher][heroic-shield]][heroic-url]
* [![Easy Anti-Cheat v2][eac-shield]][eac-url]
* [![sbctl][sbctl-shield]][sbctl-url]

<!-- GETTING STARTED -->
## Getting Started

### Prerequisites

- Arch Linux or an Arch-based distribution, installed in **UEFI** mode.
- A firmware with **TPM 2.0** (AMD fTPM or Intel PTT) and **IOMMU**
  (AMD-Vi or Intel VT-d).
- Secure Boot capable firmware.
- Internet access and a user with `sudo` rights.
- Enough free disk space for the EAC kernel, Heroic and Fortnite.

> The EAC kernel only loads modules signed at build time. DKMS modules
> (VirtualBox, out-of-tree drivers, etc.) will not load in the EAC entry.

### Firmware Settings

Before running `eac-setup`, reboot into the firmware and verify:

1. UEFI mode is active and CSM is disabled.
2. TPM 2.0 is enabled (AMD fTPM or Intel PTT).
3. IOMMU is enabled (AMD-Vi or Intel VT-d).
4. Secure Boot is in **Setup Mode** (or you already use your own `sbctl` keys).

> **Warning:** changing Secure Boot keys changes what the TPM measures.
> If BitLocker or a TPM-bound LUKS volume is in use, keep the recovery key
> available before continuing.

### Installation

1. Clone this repository and enter it:
   ```sh
   git clone <repository-url>
   cd fortnite-arch
   ```
2. Make the script executable:
   ```sh
   chmod +x fortnite-arch.sh
   ```
3. Run the preparation script:
   ```sh
   ./fortnite-arch.sh
   ```

The script:

- installs an AUR helper (`yay-bin`) if neither `yay` nor `paru` is present;
- creates a curated local repository, `[fortnite-eac]`, with only the EAC
  packages, and removes any broad `[cachyos]` or `-v3`/`-v4`/`-znver4` block
  left by the upstream installer;
- installs only the CachyOS keyring, so the curated packages' signatures can be
  verified; the CachyOS repository itself is never added to `pacman.conf`;
- downloads the `cachyos-settings` package into a temporary directory and
  extracts only `eac-setup` and `eac-status` into `/usr/local/bin`, without
  installing the package or its unrelated dependencies; the EAC kernel, signing
  key and boot tooling are installed by `eac-setup` itself;
- installs Heroic Games Launcher from the AUR if it is not already present;
- checks for TPM 2.0, IOMMU and the current Secure Boot state.

### Minimal CachyOS footprint

Only these packages come from CachyOS:

| Package | Why |
| --- | --- |
| `cachyos-keyring` | verifies the CachyOS package signatures |
| `linux-cachyos-eac` | EAC kernel, installed by `eac-setup` |
| `systemd-boot-cachyos-signed` | signed boot loader for the EAC entry |
| `cachyos-eac-grub-hook` | keeps the EAC kernel on the ESP (GRUB) |
| `cachyos-eac-signing-key` | CachyOS EAC CA for Secure Boot |

The curated repository lives in `/var/lib/fortnite-arch/repo` and is the only
CachyOS source in `pacman.conf`. `linux-cachyos-eac-headers` and the CachyOS
`pahole` are **not** needed: the EAC kernel refuses unsigned DKMS modules, and
the Arch kernels use the Arch headers. Install them later only if you set up
MOK/shim for DKMS modules on the EAC kernel.

`eac-setup` and `eac-status` are extracted from the `cachyos-settings` package,
so the package itself is never installed. Its dependencies (`zram-generator`,
`ananicy-cpp`, `cachyos-ananicy-rules`, `inxi`, `iw`, `wireless-regdb`) are
therefore not pulled in either.

### Keeping the curated repository current

The signed systemd-boot package is tied to the exact systemd version. Before a
system upgrade, refresh the curated repository so it carries the matching EAC
packages:

```sh
./fortnite-arch.sh --refresh-repo
sudo pacman -Syu
```

`--refresh-repo` only rebuilds the local repository; it does not install
anything.

Everything else comes from the Arch repositories. Do **not** add the
`cachyos-v3`, `cachyos-core-v3`, `cachyos-extra-v3`, `cachyos-v4` or
`cachyos-znver4` repositories: they rebuild the whole Arch userland and will
replace `pacman`, `glibc`, `mesa`, `python` and friends with CachyOS builds.

To check whether any Arch package was replaced by a CachyOS rebuild:

```sh
LC_ALL=C pacman -Qi | awk '/^Name/{n=$3} /^Packager/{if ($0 ~ /CachyOS/) print n}'
```

Packages listed there that also exist in Arch should be reinstalled from Arch,
for example with `sudo pacman -S <package>`.

<!-- USAGE -->
## Usage

After the preparation script finishes:

```sh
# Interactive Secure Boot/EAC setup. Run only after the firmware is in Setup Mode.
sudo eac-setup

# Enable Secure Boot in firmware, then boot the EAC entry once:
sudo eac-setup boot

# Verify the EAC environment:
sudo eac-status

# Launch Heroic, sign in to Epic Games, install Fortnite and launch it:
heroic
```

You can also let the script run `eac-setup` for you:

```sh
./fortnite-arch.sh --run-eac
```

> **GRUB users:** do not boot `linux-cachyos-eac` directly from GRUB's normal
> kernel menu. EAC verifies the boot chain. Use `sudo eac-setup boot` or the
> **CachyOS EAC** firmware entry.

<!-- PERSISTENT EAC -->
## Persistent EAC Entry

The **CachyOS EAC** firmware entry is persistent: `eac-setup` creates it in
NVRAM and it is **not deleted** after one boot.

What is one-time is `BootNext`:

- `sudo eac-setup boot` sets `BootNext` so the *next* boot enters EAC.
- After playing, a normal reboot returns to your default system.
- The **CachyOS EAC** entry remains available in the firmware boot menu.

To make EAC the default boot entry persistently, put it first in the firmware
boot order:

```sh
./fortnite-arch.sh --persist-eac
```

The script finds the existing **CachyOS EAC** firmware entry and moves it to the
front of `BootOrder`. Your normal boot entry remains available, so you can
switch back from the firmware boot menu.

> The GRUB menu may contain a **CachyOS EAC (EFI BootNext)** helper. That helper
> only sets `BootNext`; it does not make EAC the persistent default. Use the
> firmware entry or `--persist-eac` for that.

<!-- REMOVE EAC -->
## Removing the EAC Entry

To remove the persisted **CachyOS EAC** firmware entry:

```sh
./fortnite-arch.sh --remove-eac-entry
```

This deletes the entry from NVRAM and from `BootOrder`, so the next boot uses
your normal boot entry. The EAC kernel and the CachyOS-signed systemd-boot files
remain installed. To remove them as well:

```sh
sudo pacman -Rns linux-cachyos-eac systemd-boot-cachyos-signed \
  cachyos-eac-signing-key cachyos-eac-grub-hook
```

> Removing the firmware entry does not uninstall Fortnite, Heroic, the curated
> `[fortnite-eac]` repository or the EAC signing key.

<!-- CONTRIBUTING -->
## Contributing

Contributions are welcome. If you have a suggestion:

1. Fork the project.
2. Create a feature branch:
   ```sh
   git checkout -b feature/AmazingFeature
   ```
3. Commit your changes:
   ```sh
   git commit -m 'Add some AmazingFeature'
   ```
4. Push the branch:
   ```sh
   git push origin feature/AmazingFeature
   ```
5. Open a pull request.

<!-- LICENSE -->
## License

Distributed under the MIT License. See `LICENSE` for more information.

<!-- CONTACT -->
## Contact

Open an issue in this repository:

[Issues](../../issues)

<!-- ACKNOWLEDGMENTS -->
## Acknowledgments

- [Arch Linux Wiki](https://wiki.archlinux.org/)
- [CachyOS Wiki — Easy Anti-Cheat (Linux v2)](https://wiki.cachyos.org/configuration/easy_anti_cheat)
- [Heroic Games Launcher](https://heroicgameslauncher.com/)
- [sbctl](https://github.com/Foxboron/sbctl)
- [systemd-boot](https://www.freedesktop.org/wiki/Software/systemd/systemd-boot/)

<!-- DISCLAIMER -->
---

**Disclaimer:** This project is not affiliated with Epic Games, CachyOS or
Heroic Games Launcher. Easy Anti-Cheat and Secure Boot requirements can change.
Changing Secure Boot keys can affect other operating systems on the same
machine. Use at your own risk.

<!-- MARKDOWN LINKS & IMAGES -->
[arch-shield]: https://img.shields.io/badge/Arch_Linux-1793D1?style=for-the-badge&logo=arch-linux&logoColor=white
[arch-url]: https://archlinux.org/
[cachyos-shield]: https://img.shields.io/badge/CachyOS-00AEEF?style=for-the-badge
[cachyos-url]: https://cachyos.org/
[heroic-shield]: https://img.shields.io/badge/Heroic_Games_Launcher-6A5ACD?style=for-the-badge
[heroic-url]: https://heroicgameslauncher.com/
[eac-shield]: https://img.shields.io/badge/Easy_Anti--Cheat_v2-111111?style=for-the-badge
[eac-url]: https://wiki.cachyos.org/configuration/easy_anti_cheat
[sbctl-shield]: https://img.shields.io/badge/sbctl-2E3440?style=for-the-badge
[sbctl-url]: https://github.com/Foxboron/sbctl
[license-shield]: https://img.shields.io/badge/License-MIT-yellow?style=for-the-badge
[license-url]: LICENSE
