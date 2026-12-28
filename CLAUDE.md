# Rally dongle

USB-C dongle that reads servo pulses from an RC receiver and appears to the computer as a game controller. First target: Futaba 4PLS with an R304SB (T-FHSS). It must also work with other receivers, including the faster Futaba and Sanwa pulse formats.

Status (2026-12-28): schematic and a first routed PCB exist. Not ready to order: receiver measurements are missing. No firmware yet, and nothing tested on hardware.

## Next steps

1. The user measures the R304SB with calipers (unpowered). Record the results under Mechanical and replace the photo estimates:
   - CH4 to S.BUS2, same edge of both pins: about 11.5 mm expected; 10.2 mm would mean 2.54 mm spacing.
   - Top of the case to the pin tips, and to the floor of the opening. This decides whether the sockets reach and how much gap is left; the underside parts need at least 2 mm.
   - Size of the opening around the pins, and pins to the case edges (compare with 27.5, 32.6 and 8.4 mm below).
2. The user prints the board 1:1 and lays it on the receiver.
3. Correct positions if needed, then tidy the autorouted tracks: fewer underside tracks below U1 and around the USB lines, so the ground there is less broken up.
   - Also reorder the programming pads (2.0 mm pitch) from 3V, IO, CK, RS, G to **3V, CK, G, IO, RS**: ST's Nucleo/Discovery SWD order without SWO. It should remove the SWCLK detour under U1. Move the pads and their silkscreen labels in the PCB only; the schematic does not change. Not test-routed yet: check the clearance to the USB tracks.
4. The user scopes the receiver outputs (see Open questions).
5. Check the slot and 0.15 mm clearance rules of the chosen PCB maker, then make the manufacturing files.
6. Write the decoder and simulator. This does not depend on the hardware steps.

## Decisions made

- Two layers. Four only if the first board shows reception problems; inner ground layers can be added without moving anything.
- No delay on the receiver's power: the 3.3 V rail comes up well before the receiver should send pulses.
- Rust, not C, for all code, including the simulator (user preference). The toolchain belongs in the container.
- S.BUS is wired but optional. The servo pulses are the main input because they work with every brand.
- If plugging directly onto the receiver fails, use soldered servo leads in the same holes.

## Layout

- `kicad/`: the KiCad 10 project. The user edits it in the GUI: make small edits, never regenerate or overwrite the schematic or PCB. Ask the user to close or reload KiCad around edits.
- `component-data/datasheets/`: check electrical claims here, not from memory.
- `claude-docker/`: container definition. Read-only inside the container, so propose changes for the user to apply.
- Planned Rust crates: `decoder` (`no_std`, no hardware access), `simulator` (PC tests for the decoder), `firmware` (thin hardware layer).

## Hardware rules

- The dongle powers the receiver from USB 5 V. No servo, ESC or battery on J2-J6. The input protection relies on this: with 3.3 V off, an input pin may see at most 4 V. Supporting separately powered receivers needs a different input circuit.
- Total capacitance on the USB 5 V side (VBUS and +5V) stays at or below 10 uF.
- Order STM32C071K8T6, not K8T6**N**: pin 20 is a supply pin on the N version.
- Hand soldered: 0603, SOIC-8, SOT-23 and LQFP with 0.8 mm pitch are fine. Avoid leadless and finer-pitch parts.
- Prefer KiCad's built-in symbols and footprints. Any custom ones go in `kicad/`, referenced through `${KIPRJMOD}`.
- Schematic pages are A4.

## Mechanical

- The board plugs directly onto the top of the R304SB (35.1 x 23.2 x 8.5 mm) and must stay within its outline: at most 35 mm long, about 16 mm wide.
- Five separate 1x3 female sockets on the underside at one end, in receiver order CH4, CH3, CH2, CH1, S.BUS2. USB-C at the other end, flush with the receiver's edge so the plug clears the case.
- **Port spacing is about 2.87 mm, not 2.54 mm** (pins within a port are 2.54 mm). Estimated from a product photo and the R304SB-E manual drawing, which agree. Confirm with calipers before ordering: CH4 to S.BUS2 should be about 11.5 mm centre to centre. The board is then about 16 mm wide.
- Estimated from the photo, about +/-0.3 mm. Distance from the antenna end of the case: signal pins 27.5 mm, GND pins 32.6 mm. Distance from the CH4-side long edge: CH4 pins 8.4 mm, S.BUS2 pins 19.9 mm, link button centre about 5 mm.
- The signal pin is the one nearest the label. The antenna wire leaves the case at the USB-C end; keep it clear of the board and cable.
- J2-J6 use the project footprint `PinSocket_1x03_P2.54mm_Slotted` (1.0 x 1.5 mm plated slots). Place them **2.7 mm** apart: the slots then cover true spacings from 2.54 to 2.87 mm.
- Assembly: solder everything else first and trim the USB connector's pins. Plug the loose sockets into the unpowered receiver, put the board on, tack one pin per socket, unplug, then solder the rest.
- PCB coordinates: x = 100 mm is the antenna end of the receiver, y = 100 mm is the board edge on the CH4 side (6.15 mm in from the case edge). Signal pins are at x = 127.5 mm, CH2 at y = 108 mm.
- The USB4085 overhangs the board edge by 2.5 mm by design, so the PCB is 32.3 x 16 mm and starts at x = 102.5 mm. The notch clears the receiver's link button.
- Underside parts are up to about 1.5 mm tall (SOT-23-6) and need that much gap above the receiver.
- The same holes also accept soldered servo leads, the fallback if the direct fit fails.
- Other receivers connect through servo extension leads (male end into the dongle).
- Keep the receiver's link button and LED reachable.

## Pins

The schematic is the authority; update this table if it changes.

| Net | Pin | Notes |
|---|---|---|
| IN_STEERING | PA5 | TIM2_CH1 |
| IN_THROTTLE | PA6 | TIM3_CH1 |
| IN_CH3 | PA2 | TIM2_CH3 |
| IN_CH4 | PB0 | TIM3_CH3 |
| IN_SBUS | PA3 | USART2_RX with inverted input. Receive only: never drive it. Use is optional |
| USB_D- / USB_D+ | PA11 / PA12 | |
| SWDIO / SWCLK | PA13 / PA14 | PA14 is also BOOT0 |
| NRST | PF2 | |
| BUTTON | PB3 | Active low, needs the internal pull-up |
| LED | PB5 | Active high |

Each servo input can use a timer channel pair (CH1+CH2 or CH3+CH4) to capture both edges in hardware.

## Firmware rules

- **Never enable internal pull-ups or pull-downs, or analog mode, on PA5, PA6, PA2, PB0 and PA3.** They receive 5 V signals, and the datasheet allows more than 4 V only with the internal pulls off (DS14693, Table 21). Use `Pull::None`; external 100k pull-downs are fitted.
- Write it in Rust with Embassy for target `thumbv6m-none-eabi`.
- Versions that compiled together for `stm32c071k8`: Rust 1.101.0, `embassy-stm32` 0.6.0, `embassy-usb` 0.6.0, `embassy-executor` 0.10.0, `embassy-time` 0.5.1. `embassy-usb` 0.7 does not match `embassy-stm32` 0.6.
- Add `portable-atomic` with the `critical-section` feature; Cortex-M0+ has no compare-and-swap.
- USB runs without a crystal: HSI48 with `sync_from_usb: true`, and `Usbsel::HSI48`.
- On loss of signal, all axes go to neutral.

## Intended behaviour

- Standard HID gamepad by default, at a 1 ms polling interval. An Xbox 360-compatible mode is planned for games that need it. Main system is Debian, but keep it cross-platform. First test game: Art of Rally.
- Throttle and brake are split into two axes by default, with one combined axis as an option. Never send both forms at once, because it breaks key binding in games.
- The button selects the mode and starts calibration. Settings are kept in flash.
- Detect the pulse format from the neutral pulse at power-up, then calibrate the end points.

Neutral pulse and update rate, **from forum posts and not yet measured**, so do not rely on tight limits:

| Format | Neutral | Rate |
|---|---|---|
| Normal | 1500 us | about 60-90 Hz |
| Sanwa SHR | 1500 us | about 385 Hz |
| Futaba SR | 760 us | about 800 Hz (sources disagree) |
| Sanwa SSR / SUR / SXR | 300 us | about 385 / 770 / 1540 Hz |
| Futaba UR | unknown | unknown |

## Checks

After every schematic edit:

```
kicad-cli sch erc --severity-all --exit-code-violations -o /tmp/erc.rpt kicad/rally-dongle.kicad_sch
```

After every PCB edit (two silkscreen warnings at the USB connector are expected):

```
kicad-cli pcb drc --severity-error --schematic-parity --exit-code-violations -o /tmp/drc.rpt kicad/rally-dongle.kicad_pcb
```

The board was routed with freerouting-cli 2.6.0 (Linux build from its GitHub releases, no Java needed) through `pcbnew.ExportSpecctraDSN` and `ImportSpecctraSES`; it is not in the container. To repeat it: work on a copy, give the export an outline 0.2 mm smaller so copper stays off the edge, run `freerouting-cli -de in.dsn -do out.ses -mp 60`, import, refill the zones and run DRC. The container also lacks KiCad's 3D models, so renders made there show a bare board.

The container has no USB access, so flashing (`probe-rs`, or USB DFU on an empty chip) and controller tests happen on the host.

## Equipment

The user has an oscilloscope and a small logic analyser (no experience with it yet), and may buy an ST-Link. A NUCLEO-C071RB would allow firmware tests before the PCB exists; it is not confirmed that it can program an external board.

## Open questions

- R304SB: signal level, pulse widths, behaviour on signal loss, and whether outputs stay low during the first millisecond after power-up.
- Receiver geometry: caliper check of the port spacing, pin length and depth below the case top, and size of the opening around the pins.
