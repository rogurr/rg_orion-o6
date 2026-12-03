# ODP Platform — Orion O6 Firmware

## Overview

This demonstration project brings many of the ODP firmware enhancements together for the Radxa Orion O6. It demonstrates these features working together in a complete boot sequence, from the board's SPI-NOR firmware through Windows startup. The project builds on the CIX reference rather than replacing it.

## Source Layout

| Path | Purpose |
| --- | --- |
| `O6.dsc` | ODP-specific platform configuration replacing `/cix_edk2-platforms/Platform/Radxa/Orion/O6/O6.dsc` |
| `O6.fdf` | ODP-specific platform firmware layout replacing `/cix_edk2-platforms/Platform/Radxa/Orion/O6/O6.fdf` |
| `Drivers/` | ODP-created drivers, including the Rust-based Patina DXE Core |
| `Library/` | ODP-created libraries |
| `OVERRIDE/` | ODP changes to reference code |
| `bins/` | ODP-created binaries |
| `Makefile` | ODP build infrastructure |
| `../cix_edk2-*` | CIX-provided reference code |
| `../odp-os-image` | Windows image used to boot this demonstration project |
| `../odp-secure-services` | Embedded controller (EC) secure partition used to boot this demonstration project |

## Building the Firmware

Once the development environment is set up based on the instructions in the [repository README](../README.md#development-environment), the firmware can be built using `make`.

| Command | Description |
| --- | --- |
| `make` | The default builds a debug UEFI that provides UART debug messages. |
| `make DEBUG` | Builds a debug UEFI that provides UART debug messages. |
| `make RELEASE` | Builds a release UEFI that does not provide UART debug messages. |
| `make PatinaDxeCore_ru` | Compiles just the Patina DXE Core |
| `make clean` | Removes all build remnants |
| `make test` | Runs all project tests |

Running a DEBUG or RELEASE build provides a `TBD` file that can be written to the SPI-NOR flash.

## Platform Hardware

This project targets the [Radxa Orion O6](https://docs.radxa.com/en/orion/o6) with the CIX P1 SoC and is intended to be compatible with their default configuration.  Refer to their documentation for platform setup and hardware details.

### ODP SPI-NOR Flash Method

Experimental firmware can put the system in a non-bootable state, preventing updates through the UEFI shell. The ODP team therefore generally uses the [offline programmer method](https://docs.radxa.com/en/orion/o6/low-level-dev/bios#flash-bios-firmware-using-a-programmer-only-when-system-cannot-boot) with a [DediProg SF100 programmer](https://www.dediprog.com/product/SF100) attached to a [Backup Boot Flash Module (SO8W)](https://dediprog.com/product/BBF-8W) socket adapter.

### ODP Serial Debug Log Capture

The debug firmware build provides serial debug output through the Orion O6's motherboard UART headers. By default, the [40-pin GPIO header](https://docs.radxa.com/en/orion/o6/hardware-use/hardware-info#40-pin-gpio-header) exposes SoC UART3 TX/RX on pins 8 and 10. Separate [UART headers](https://docs.radxa.com/en/orion/o6/hardware-use/hardware-info#uart-interfaces) provide SoC UART2, UART4, UART5, and EC UART connections.

The ODP team uses an FT232 USB-to-UART adapter connected to these headers, configured for 3.3 V signaling and 115200 baud.
