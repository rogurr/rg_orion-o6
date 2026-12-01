# ODP Platform — Radxa Orion O6

[![Build Bootchain](https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6/actions/workflows/build_bootchain.yml/badge.svg)](https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6/actions/workflows/build_bootchain.yml)
[![Build OS Image](https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6/actions/workflows/build_os_image.yml/badge.svg)](https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6/actions/workflows/build_os_image.yml)
[![Unit Tests](https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6/actions/workflows/unit_tests_all.yml/badge.svg)](https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6/actions/workflows/unit_tests_all.yml)
[![LICENSE](https://img.shields.io/badge/License-MIT-blue)](./LICENSE)

This repository demonstrates ODP firmware and software features on the Radxa Orion O6, including the operating system
needed to boot the platform. It builds on the [Orion O6 Documentation](https://radxa.com/products/orion/o6/#documentation)
and [CIX P1 BIOS](https://github.com/cixtech/bios) reference code, while organizing ODP additions separately.

## Scope and Intent

This repository is intended to complement, not replace the original Radxa/CIX firmware. The goal is to keep the
distribution submodules as provided and organize ODP changes in separate demonstration projects. This layering makes
the reference code and ODP contributions easier to distinguish, so readers can explore ODP features without first
learning the entire baseline build system.

The Radxa Orion O6 platform was chosen due to it providing a practical platform for demonstrating ODP features across
a complete boot stack on real hardware. Its publicly available documentation, including schematics, and the available
CIX BIOS source make it a useful reference.

To keep demonstrations focused and reviewable, each project targets a defined feature set and Windows on Arm
configuration. Other operating systems, board revisions, peripherals, and configurations are outside the tested scope.
For official Orion O6 firmware and OS releases, refer to Radxa's [Orion O6 Documentation](https://radxa.com/products/orion/o6/#documentation).

## Folder Structure and Content

| Directory | Purpose |
| --- | --- |
| .devcontainer | ODP-provided container configuration for the build environment |
| edk2 | Submodule containing the targeted CIX edk2 code |
| edk2-non-osi | Submodule containing the targeted CIX edk2-non-osi code |
| edk2-platforms | Submodule containing the targeted CIX edk2-platforms code |
| odp-orion-o6 | General Orion O6 firmware demonstration showcasing several ODP features |
| odp-os-image | Tools and instructions for preparing a Windows OS image |
| odp-secure-services | ODP secure-services implementation and EC firmware replacement |

Documentation is primarily maintained in source code files to help avoid stale documentation, but each project has
it's own README in the root for build instructions and design notes.

## Usage Model

The edk2 submodules are provided directly by CIX and it is suggested that the platform is first setup and booted using
unmodified code and following the [CIX P1 BIOS](https://github.com/cixtech/bios) documentation.

Then each ODP demonstration project can be built individually by following its README documentation.  This repository
also has automated workflow scripts to compile and publish artifacts to [GitHub Releases](https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6/releases),
using tags in the `vYYYY.MM.DD` format.

Once you have the Radxa Orion O6 set up and booting with Radxa and CIX code, the suggested place to start exploring
ODP features is the general [odp-orion-o6](./odp-orion-o6/README.md) project.

## Trademarks

This project may contain trademarks or logos for projects, products, or services. Authorized use of Microsoft
trademarks or logos is subject to and must follow [Microsoft's Trademark & Brand Guidelines](https://www.microsoft.com/en-us/legal/intellectualproperty/trademarks/usage/general).
Use of Microsoft trademarks or logos in modified versions of this project must not cause confusion or imply
Microsoft sponsorship. Any use of third-party trademarks or logos are subject to those third-party's policies.
