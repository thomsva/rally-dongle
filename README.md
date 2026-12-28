# rally-dongle

[![ERC](https://github.com/thomsva/rally-dongle/actions/workflows/erc.yml/badge.svg?branch=main)](https://github.com/thomsva/rally-dongle/actions/workflows/erc.yml)
[![DRC](https://github.com/thomsva/rally-dongle/actions/workflows/drc.yml/badge.svg?branch=main)](https://github.com/thomsva/rally-dongle/actions/workflows/drc.yml)

- Connects RC receiver to usb-c port on computer to use RC transmitter as game controller for car or flight games or simulators. 
- Not yet built
- Firmware in Rust. Not yet done.

The schematic (PDF) and Gerber files for each version are on the [releases page](https://github.com/thomsva/rally-dongle/releases). For the latest release there is also a BOM (bill of materials) in .csv and in .html format. The .csv version can be uploaded to electronics store like mouser to add all parts to a saved BOM and then shopping cart. 

## Board

| | USB-C end | Receiver end |
|---|---|---|
| **Top** | ![3D view of the top from the USB-C end](assets/pcb_iso_3d.png) | ![3D view of the top from the receiver end](assets/pcb_iso_receiver_3d.png) |
| **Underside** | ![3D view of the underside from the USB-C end](assets/pcb_iso_bottom_usb_3d.png) | ![3D view of the underside from the receiver end](assets/pcb_iso_bottom_3d.png) |

| Top | Bottom |
|---|---|
| ![Top of the board](assets/pcb_top.png) | ![Bottom of the board](assets/pcb_bottom.png) |

## Copper

Both layers seen through the board from the top: front copper in red, back copper in blue.

![See-through view of both copper layers, pads and silkscreen](assets/pcb_overlay.png)

| Front copper | Back copper (seen from the top) |
|---|---|
| ![Front copper layer](assets/pcb_copper_F.png) | ![Back copper layer](assets/pcb_copper_B.png) |

The images are generated with `./generate_assets.sh`.
