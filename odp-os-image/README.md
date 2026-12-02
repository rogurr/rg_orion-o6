# ODP Platform — OS Image

This demonstration project provides the configuration and instructions for preparing a Windows on Arm image for the Radxa Orion O6. The image is independent of the firmware build and can be used with the original CIX firmware or an ODP demonstration build, but it uses only built-in Windows drivers, so some devices may appear without associated drivers in Device Manager.

## Prerequisites

- **A Windows 11 host PC** with administrator access, either x64 or Arm64. The instructions use PowerShell and the built-in `diskpart`, `dism`, and `bcdboot` tools.
- **An NVMe drive supported by the Orion O6.** The board supports PCIe Gen4 x4 M.2 NVMe SSDs in 2230, 2242, 2260, and 2280 form factors.
- **A USB-to-NVMe adapter** to prepare the drive on the Windows host.
- **An Orion O6 with compatible firmware installed.** Follow the documentation for your chosen CIX or ODP firmware.

The following drives and adapters have been validated with this guide. They are examples, not recommendations or guarantees of compatibility.

| Validated NVMe drives | Validated USB-to-NVMe adapters |
| --- | --- |
| Crucial P3 Plus 500GB (CT500P3PSSD8) | ACASIS M.2 NVMe & SATA to USB-C |
| SK Hynix HFB1A8M0431A | MAIWO M.2 NVMe to USB |
| SK Hynix HFM256GDGTNG | |

## Choose an Image

For a Windows desktop, download a [Windows 11 for Arm64](https://www.microsoft.com/en-us/software-download/windows11arm64) ISO, mount it in File Explorer (double click .iso), and use the `sources\install.wim` file as the WIM file. This is an unregistered copy of the OS, but at the time of this documentation will still allow you to boot to desktop and perform testing without activation.

Alternatively, the project publishes an ODP-configured [Microsoft Validation OS](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/validation-os-overview?view=windows-11) (WinVOS) image in [GitHub Releases](https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6/releases). This image can also be used with the steps below, but it boots to a command-line environment without a full desktop and is intended primarily for testing.

Once you have a WIM file, identify the image index within the file to install. In PowerShell, run:

```powershell
PS> dism.exe /Get-ImageInfo /ImageFile:"<wim file path>"
```
- **Windows 11 desktop image:** The ISO may contain several editions, select the index of the edition you intend to install.  If you want to register the installation, select the name that matches your registration key.
- **ODP WinVOS image:** Use index `1` for installation to an internal drive.

## Partition and Format the NVMe Drive

This example is following the Microsoft's default [UEFI/GPT partition layout](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/configure-uefigpt-based-hard-drive-partitions?view=windows-11) guidance:

| # | Partition | Size | Format | Purpose |
| --- | --- | --- | --- | --- | --- |
| 1 | EFI system partition (ESP) | 300 MB | FAT32 | UEFI boot files.  300 MB is Microsoft's minimum for 4K native drives and also satisfies the 200 MB minimum for 512/512e drives. |
| 2 | Microsoft reserved (MSR) | 16 MB | None | Reserved by Windows for partition management.  It cannot store data. |
| 3 | Windows | Remaining space | NTFS | The operating system. |
| 4 | Recovery | 0 MB | N/A | Optional partition not used in this example |

Install the NVMe drive in the USB-to-NVMe adapter and connect it to the Windows host. Open PowerShell as Administrator and start DiskPart:

```powershell
PS> diskpart
```

List the available disks and identify the NVMe drive. If the provided data is insufficient to identify it, compare the list with the adapter connected and disconnected. Replace `<disk number>` in the commands below with the NVMe disk number shown.

```diskpart
DISKPART> list disk
```

Run the following commands to partition and format the NVMe drive.

**Warning:** The `clean` command permanently removes all partitions from the selected disk, including your host PC's boot disk if selected by mistake. Verify the disk number before proceeding.

**Warning:** Drive letters `W` and `S` were selected for the Windows partition and System Partition on the NVMe drive.  If your system already maps those drives, you will need to select different letters and update the commands to match.


```diskpart
DISKPART> select disk <disk number>
DISKPART> clean
DISKPART> convert gpt

DISKPART> create partition efi size=300
DISKPART> format quick fs=fat32 label="System"
DISKPART> assign letter="S"

DISKPART> create partition msr size=16

DISKPART> create partition primary
DISKPART> format quick fs=ntfs label="Windows"
DISKPART> assign letter="W"

DISKPART> list volume
DISKPART> exit
```

The `exit` command returns to PowerShell with the `S` and `W` drive letters assigned.

## Write OS Image to NVMe

In the same PowerShell window, apply the image to the Windows partition using the wim image index found earlier:

```powershell
PS> dism.exe /Apply-Image /ImageFile:"<wim file path>" /Index:<image index> /ApplyDir:W:\
```

## Install the UEFI boot files

In the same PowerShell window, install the boot files on the EFI system partition:

**Warning:** `bcdboot` can also modify the host PC's boot configuration. Confirm the drive letters used in the command refer to the NVMe drive.

```powershell
PS> bcdboot "W:\Windows" /s "S:\" /f UEFI
```

## OS Boot

After the image and boot files have been written, remove the assigned drive letters before exiting the PowerShell terminal:

```powershell
PS> mountvol W: /D
PS> mountvol S: /D
```

Use **Safely Remove Hardware and Eject Media** to eject the USB-to-NVMe adapter.  The NVMe drive is now ready to boot the Orion O6.

ODP firmware does not currently support Secure Boot. This work is tracked in [#94](https://github.com/OpenDevicePartnership/odp-platform-radxa-orion-o6/issues/94).
