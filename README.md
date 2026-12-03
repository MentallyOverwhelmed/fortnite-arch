<!-- Improved compatibility of back to top link -->
<a id="readme-top"></a>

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
    <li><a href="#roadmap">Roadmap</a></li>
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

It is intentionally environment-agnostic:

- It uses the current user and `$HOME`; no machine name, disk layout, or personal
  path is hard-coded.
- It does **not** install Epic Games Launcher or Google Chrome. Fortnite is
  installed through Heroic/Legendary.
- It supports the CachyOS EAC setup for **systemd-boot**, **Limine**, **rEFInd**
  and **GRUB** (GRUB is marked experimental by CachyOS).

The script prepares the system; the final firmware steps and the Heroic/Epic
login remain manual because they require physical access and account credentials.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

### Built With

* [![Arch Linux][arch-shield]][arch-url]
* [![CachyOS][cachyos-shield]][cachyos-url]
* [![Heroic Games Launcher][heroic-shield]][heroic-url]
* [![Easy Anti-Cheat v2][eac-shield]][eac-url]
* [![sbctl][sbctl-shield]][sbctl-url]

<p align="right">(<a href="#readme-top">back to top</a>)</p>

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

<p align="right">(<a href="#readme-top">back to top</a>)</p>

### Firmware Settings

Before running `eac-setup`, reboot into the firmware and verify:

1. UEFI mode is active and CSM is disabled.
2. TPM 2.0 is enabled (AMD fTPM or Intel PTT).
3. IOMMU is enabled (AMD-Vi or Intel VT-d).
4. Secure Boot is in **Setup Mode** (or you already use your own `sbctl` keys).

> **Warning:** changing Secure Boot keys changes what the TPM measures.
> If BitLocker or a TPM-bound LUKS volume is in use, keep the recovery key
> available before continuing.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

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
- adds the CachyOS repositories using the official CachyOS script;
- installs `cachyos-settings`, `sbctl`, `sbsigntools`, `tpm2-tools` and
  `efibootmgr`;
- installs Heroic Games Launcher if it is not already present;
- checks for TPM 2.0, IOMMU and the current Secure Boot state.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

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

<p align="right">(<a href="#readme-top">back to top</a>)</p>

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

<p align="right">(<a href="#readme-top">back to top</a>)</p>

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
sudo pacman -Rns linux-cachyos-eac systemd-boot-cachyos-signed
```

> Removing the firmware entry does not uninstall Fortnite, Heroic, the CachyOS
> repositories or the EAC signing keys.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- ROADMAP -->
## Roadmap

- [x] Add CachyOS repositories
- [x] Install EAC tooling and Heroic
- [x] Add persistent EAC boot option
- [x] Add EAC entry removal option
- [ ] Add automated checks for more firmware/board combinations
- [ ] Document additional bootloader layouts

See the [open issues](../../issues) for a full list of proposed features and
known issues.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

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

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- LICENSE -->
## License

Distributed under the MIT License. See `LICENSE` for more information.

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- CONTACT -->
## Contact

Open an issue in this repository:

[Issues](../../issues)

<p align="right">(<a href="#readme-top">back to top</a>)</p>

<!-- ACKNOWLEDGMENTS -->
## Acknowledgments

- [Arch Linux Wiki](https://wiki.archlinux.org/)
- [CachyOS Wiki — Easy Anti-Cheat (Linux v2)](https://wiki.cachyos.org/configuration/easy_anti_cheat)
- [Heroic Games Launcher](https://heroicgameslauncher.com/)
- [sbctl](https://github.com/Foxboron/sbctl)
- [systemd-boot](https://www.freedesktop.org/wiki/Software/systemd/systemd-boot/)

<p align="right">(<a href="#readme-top">back to top</a>)</p>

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
