# ODP Platform — Radxa Orion O6

[![Build Bootchain](https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6/actions/workflows/build_bootchain.yml/badge.svg)](https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6/actions/workflows/build_bootchain.yml)
[![Build OS Image](https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6/actions/workflows/build_os_image.yml/badge.svg)](https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6/actions/workflows/build_os_image.yml)
[![Unit Tests](https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6/actions/workflows/unit_tests_all.yml/badge.svg)](https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6/actions/workflows/unit_tests_all.yml)
[![LICENSE](https://img.shields.io/badge/License-MIT-blue)](./LICENSE)

This repository demonstrates ODP firmware and software features on the Radxa Orion O6, including the operating system needed to boot the platform. It builds on the [Orion O6 Documentation](https://radxa.com/products/orion/o6/#documentation) and [CIX P1 BIOS](https://github.com/cixtech/bios) reference code, while organizing ODP additions separately.

## Scope and Intent

This repository is intended to complement, not replace, the original Radxa/CIX firmware. The goal is to keep the distribution submodules as provided and organize ODP changes in separate demonstration projects. This layering makes the reference code and ODP contributions easier to distinguish, so readers can explore ODP features without first learning the entire baseline build system.

The Radxa Orion O6 platform was chosen because it provides a practical platform for demonstrating ODP features across a complete boot stack on real hardware. Its publicly available documentation, including schematics, and the available CIX BIOS source make it a useful reference.

To keep demonstrations focused and reviewable, each project targets a defined feature set and Windows on Arm configuration. Other operating systems, board revisions, peripherals, and configurations are outside the tested scope. For official Orion O6 firmware and OS releases, refer to Radxa's [Orion O6 Documentation](https://radxa.com/products/orion/o6/#documentation).

## Folder Structure and Content

The top-level folders are grouped by their role: repository support, CIX reference sources, or ODP demonstration projects.

### Repository Infrastructure

These folders support the development environment, repository settings, and automation.

| Directory | Purpose |
| --- | --- |
| `.devcontainer/` | Container configuration for the ODP firmware development environment. |
| `.github/` | GitHub repository configuration and workflow definitions. |
| `.vscode/` | Visual Studio Code workspace settings. |

### Reference Code

These CIX-provided Git submodules make the upstream firmware sources available as a distinct reference baseline. ODP demonstration projects build on and reference this code.

| Directory | Purpose |
| --- | --- |
| `cix_edk2/` | CIX's EDK II source tree. |
| `cix_edk2-non-osi/` | CIX's non-OSI EDK II components and related source. |
| `cix_edk2-platforms/` | CIX's EDK II platform packages including Orion-specific code and configuration. |

### Demonstration Projects

These ODP projects organize related features and deliverables separately from the CIX reference sources. Each has its own README with project-specific instructions and notes.

| Directory | Purpose |
| --- | --- |
| `odp-orion-o6/` | Orion O6 firmware demonstration integrating many of the ODP features. |
| `odp-os-image/` | Configuration and instructions for preparing a Windows on Arm image. |
| `odp-secure-services/` | Secure-services implementation, including the Orion O6 EC secure partition. |

## Usage Model

The CIX reference submodules are provided directly by CIX. It is suggested that the platform is first set up and booted using unmodified code directly from CIX, following the [CIX P1 BIOS](https://github.com/cixtech/bios) documentation.

Then explore each ODP demonstration project using its README for project-specific instructions. The suggested place to start exploring ODP features is the general [odp-orion-o6](./odp-orion-o6/README.md) project.

This repository also has automated workflow scripts to compile and publish artifacts for each of the projects to [GitHub Releases](https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6/releases), using tags in the `vYYYY.MM.DD` format.

## Development Environment

Setting up a development environment is often a major hurdle when starting with a new codebase, so most demonstration projects in this repository run on Linux, with the necessary tools provided in a container. Some projects, such as preparing the Windows OS image, require a Windows host, as documented in their respective READMEs.

### Set Up a Linux Terminal Window

If running Windows, it is recommended to install WSL (Windows Subsystem for Linux) and clone your repository directly in WSL due to how the Windows to Linux file system layer adds significant delays in file access.  Windows apps can access WSL environment files using the path `\\wsl.localhost\...`, and WSL apps can access Windows files using the path `/mnt/<drive letter>/...`, but using that access in a build script can add significant delays.

- Install [WSL2](https://learn.microsoft.com/en-us/windows/wsl/install)
- Open a WSL terminal and install [Git](https://github.com/git-guides/install-git)
- Clone this repository inside the WSL terminal within the default home directory scope.

   ```bash
   git clone --recurse-submodules https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6.git
   ```

**Note:** All steps beyond this will refer to a generic 'terminal' window meaning either the WSL terminal on Windows, or the Linux bash terminal.

### Set Up the Terminal Environment

To set up the build/test environment for your terminal, install [Podman](https://podman.io/), then build and enter the container from the repository root. Podman was chosen because it is open source. Docker can also be used, but the commands below use Podman-specific options, such as `--userns=keep-id`, that must be adjusted for Docker.

   ```bash
   podman build --tag odp-orion-o6 --file .devcontainer/Dockerfile --build-arg USERNAME="$(whoami)" .
   podman run --rm -it --userns=keep-id --network=host \
     --workdir /workspace --volume "$(pwd):/workspace" odp-orion-o6 /bin/bash
   ```

   The run command will provide a command prompt `<user>:/workspace$` inside the container that maps directly back to your `odp-platform-radxa-orion-o6` directory.  So any demo project commands indicated in the README.md can be executed at this prompt.

   **Note:** Any changes within the container `workspace` directory will be available when you exit the container.  Any changes outside the `workspace` directory will remain inside the container and will not be available when you exit. This mapping does *not* impose the same delay as the Linux to Windows file system mapping delay.

   **Note:** To setup your native Linux or WSL environment, use the [Dockerfile](./.devcontainer/Dockerfile) as a reference for the required tools and dependencies. Sections marked `[Local Build]` identify the relevant setup; package names may differ on other distributions. Consult each project's README for any additional requirements.

### OPTION: Set Up the VS Code Environment

Instead of a terminal using Podman, [VS Code Dev Containers](https://code.visualstudio.com/docs/devcontainers/containers) provides an editor and terminal connected to the same development environment.

Install VS Code, the Dev Containers extension, and a supported container engine. On Windows, open the repository in WSL using the WSL extension first. Then select **Reopen in Container** from the remote window menu. The configuration is in [`.devcontainer/`](./.devcontainer/), and the repository is mounted at `/workspace`.

## Trademarks

This project may contain trademarks or logos for projects, products, or services. Authorized use of Microsoft trademarks or logos is subject to and must follow [Microsoft's Trademark & Brand Guidelines](https://www.microsoft.com/en-us/legal/intellectualproperty/trademarks/usage/general). Use of Microsoft trademarks or logos in modified versions of this project must not cause confusion or imply Microsoft sponsorship. Any use of third-party trademarks or logos are subject to those third-party's policies.
