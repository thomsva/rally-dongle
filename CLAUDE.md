# Rally dongle

USB-C dongle that reads servo pulses from an RC receiver and appears to the computer as a game controller. First target: Futaba 4PLS with an R304SB (T-FHSS). It must also work with other receivers, including the faster Futaba and Sanwa pulse formats.

Status (2026-12-28): schematic and PCB rev 0.3 are done and pass ERC and DRC. Not ready to order: the 1:1 print check on the receiver and the scope measurements are missing. No firmware yet, and nothing tested on hardware.

## Next steps

1. The user prints the board 1:1 and lays it on the receiver. Correct positions if needed.
2. The user scopes the receiver outputs (see Open questions).
3. Check the slot and 0.15 mm clearance rules of the chosen PCB maker, then make the manufacturing files.
4. Write the decoder and simulator. This does not depend on the hardware steps.

## Decisions made

- Two layers. Four only if the first board shows reception problems; inner ground layers can be added without moving anything.
- No delay on the receiver's power: the 3.3 V rail comes up well before the receiver should send pulses.
- Rust, not C, for all code, including the simulator (user preference). The toolchain belongs in the container.
- Four servo pulse inputs, no S.BUS. Pulses work with every brand, and four channels cover car games and basic flight simulator controls. Use the keyboard for gear, flaps and similar.
- USB-C receptacle and a cable, not a built-in plug.
- If plugging directly onto the receiver fails, use soldered servo leads in the same holes.

## Layout

- `kicad/`: the KiCad 10 project. The user edits it in the GUI: make small edits, never regenerate or overwrite the schematic or PCB. Ask the user to close or reload KiCad around edits.
- `component-data/datasheets/`: check electrical claims here, not from memory.
- `claude-docker/`: container definition. Read-only inside the container, so propose changes for the user to apply.
- Planned Rust crates: `decoder` (`no_std`, no hardware access), `simulator` (PC tests for the decoder), `firmware` (thin hardware layer).

## Hardware rules

- The dongle powers the receiver from USB 5 V. No servo, ESC or battery on J2-J5. The input protection relies on this: with 3.3 V off, an input pin may see at most 4 V. Supporting separately powered receivers needs a different input circuit.
- Total capacitance on the USB 5 V side (VBUS and +5V) stays at or below 10 uF.
- U3 (USB ESD protection) has its supply pin on +5V, after the fuse, on purpose: it then shares the rail with C1 and C2, and the fuse limits the current if U3 fails short. Do not move it back to VBUS.
- Order STM32C071K8T6, not K8T6**N**: pin 20 is a supply pin on the N version.
- Hand soldered: 0603, SOIC-8, SOT-23 and LQFP with 0.8 mm pitch are fine. Avoid leadless and finer-pitch parts. Exception: F1 needs hot air or a hot plate, because Bourns advises against hand soldering it.
- Prefer KiCad's built-in symbols and footprints. Any custom ones go in `kicad/`, referenced through `${KIPRJMOD}`.
- Schematic pages are A4.

## Mechanical

- The board plugs directly onto the top of the R304SB (35.1 x 23.2 x 8.5 mm) and must stay within its outline: at most 35 mm long, about 16 mm wide.
- Four separate 1x3 female sockets on the underside at one end, in receiver order CH4, CH3, CH2, CH1. USB-C at the other end, flush with the receiver's edge so the plug clears the case.
- **Port spacing on the R304SB is 2.9 mm, not 2.54 mm** (measured; pins within a port are 2.54 mm).
- Signal pins are 27.5 mm from the antenna end of the case (measured). The underside of the board sits 3.5 mm above the receiver top (measured).
- Estimated from a photo, about +/-0.3 mm: CH4 pins 8.4 mm and link button centre about 5 mm from the CH4-side long edge.
- The receiver's S.BUS2 pins end up under the empty corner next to J2. Keep parts, tracks and exposed copper off the underside there.
- The signal pin is the one nearest the label. The antenna wire leaves the case at the USB-C end; keep it clear of the board and cable.
- J2-J5 use the project footprint `PinSocket_1x03_P2.54mm_Slotted` (1.0 x 1.5 mm plated slots). They are **2.9 mm** apart; the slots allow about 2.7 to 3.1 mm. Receivers with 2.54 mm spacing need servo leads.
- Assembly: solder everything else first. The USB connector's signal pins (1.60 mm) end level with the underside of the 1.6 mm board, so there is nothing to trim: let the solder flow into the holes and check for shorts. Plug the loose sockets into the unpowered receiver, put the board on, tack one pin per socket, unplug, then solder the rest.
- PCB coordinates: x = 100 mm is the antenna end of the receiver, y = 100 mm is the board edge on the CH4 side (6.15 mm in from the case edge). Signal pins are at x = 127.5 mm, CH4, CH3, CH2 and CH1 at y = 102.2, 105.1, 108 and 110.9 mm.
- The USB4085 overhangs the board edge by 2.5 mm by design, so the PCB is 32.3 x 16 mm and starts at x = 102.5 mm. Corners are rounded to 1 mm. No notch: the 3.5 mm gap clears the link button.
- Underside parts are up to about 1.5 mm tall (SOT-23-6) and need that much gap above the receiver.
- The same holes also accept soldered servo leads, the fallback if the direct fit fails.
- Other receivers connect through servo extension leads (male end into the dongle).
- Keep the R304SB's link button and LED reachable.
- Futaba R2006GS (air, 43.1 x 25 x 8.8 mm): from the manual drawing, the board should also fit directly, but in reversed order (J5 to J2 = CH1 to CH4), and it covers the link button and LED. Link it through a servo lead first. Port spacing not measured. Its manual asks for 4.8-7.4 V, so check it on USB power after the fuse.
- Programming pads J6, 2.0 mm pitch, pin 1 square: 3V, CK, G, IO, RS (ST's Nucleo order without SWO). One part, meant for reuse in other projects: symbol `SWD_Pads_1x05` in `kicad/rally-dongle.kicad_sym`, footprint `SWD_Pads_1x05_P2.00mm` in `kicad/rally-dongle.pretty`. Keep both free of project-specific details. On the STLINK-V3MINIE's 14-pin 1.27 mm connector these are pins 3, 6, 5, 4 and 12. Its 3V pin only senses, so power the dongle from USB.

## Pins

The schematic is the authority; update this table if it changes.

| Net | Pin | Notes |
|---|---|---|
| IN_STEERING | PA5 | TIM2_CH1 |
| IN_THROTTLE | PA6 | TIM3_CH1 |
| IN_CH3 | PA2 | TIM2_CH3 |
| IN_CH4 | PB0 | TIM3_CH3 |
| USB_D- / USB_D+ | PA11 / PA12 | |
| SWDIO / SWCLK | PA13 / PA14 | PA14 is also BOOT0 |
| NRST | PF2 | |
| BUTTON | PB3 | Active low, needs the internal pull-up |
| LED | PB5 | Active high |

Each servo input can use a timer channel pair (CH1+CH2 or CH3+CH4) to capture both edges in hardware.

## Firmware rules

- **Never enable internal pull-ups or pull-downs, or analog mode, on PA5, PA6, PA2 and PB0.** They receive 5 V signals, and the datasheet allows more than 4 V only with the internal pulls off (DS14693, Table 21). Use `Pull::None`; external 100k pull-downs are fitted.
- Write it in Rust with Embassy for target `thumbv6m-none-eabi`.
- Versions that compiled together for `stm32c071k8`: Rust 1.101.0, `embassy-stm32` 0.6.0, `embassy-usb` 0.6.0, `embassy-executor` 0.10.0, `embassy-time` 0.5.1. `embassy-usb` 0.7 does not match `embassy-stm32` 0.6.
- Add `portable-atomic` with the `critical-section` feature; Cortex-M0+ has no compare-and-swap.
- USB runs without a crystal: HSI48 with `sync_from_usb: true`, and `Usbsel::HSI48`.
- On loss of signal, all axes go to neutral.

## Intended behaviour

- Standard HID gamepad by default, at a 1 ms polling interval. An Xbox 360-compatible mode is planned for games that need it. Main system is Debian, but keep it cross-platform. First test game: Art of Rally.
- Throttle and brake are split into two axes by default, with one combined axis as an option. Never send both forms at once, because it breaks key binding in games.
- The button selects the mode and starts calibration. Settings are kept in flash.
- Flight mode: four plain axes with no throttle/brake split. The simulator assigns the axes, so channel order does not matter.
- Detect the pulse format from the neutral pulse at power-up, then calibrate the end points. Use all connected channels together: an aircraft throttle stick rests at one end, so its power-up position is not neutral.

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

PCB rev 0.3 was routed by a throwaway script, with signals mostly on top so the ground on the underside stays unbroken. Keep it that way when moving tracks. GND has no tracks of its own except at U1 and U3: it uses the fills and vias, so refill the zones after edits. The USB pair must pass through U3.

The container also lacks KiCad's 3D models, so renders made there show a bare board.

The container has no USB access, so flashing (`probe-rs`, or USB DFU on an empty chip) and controller tests happen on the host.

## Container to do

`claude-docker/` is read-only in the container, so the user applies these.

- [ ] Add `probe-rs` to the Dockerfile. Version 0.32.0 runs in the container without extra packages and lists the STM32C071K8. Archive: `https://github.com/probe-rs/probe-rs/releases/download/v0.32.0/probe-rs-tools-x86_64-unknown-linux-gnu.tar.xz`, SHA-256 `c2ccc46049e52a5d403ef212078cd637ecda55b662708327960558f83e851ff5`. Put the `probe-rs` binary in `/usr/local/bin`.
- [ ] Start the container with `--device-cgroup-rule='c 189:* rw'` (in the shared claude-docker scripts).
- [ ] When the ordered STLINK-V3MINIE arrives: check its ID with `lsusb`, then test `claude-docker/usb-allow.sh` and `probe-rs list`. The script is untested on hardware.

## Equipment

The user has an oscilloscope and a small logic analyser (no experience with it yet), and may buy an ST-Link. A NUCLEO-C071RB would allow firmware tests before the PCB exists; it is not confirmed that it can program an external board.

## Open questions

- R304SB: signal level, pulse widths, behaviour on signal loss, and whether outputs stay low during the first millisecond after power-up.
- Receiver geometry: lateral position of the pins in the case (still from a photo), and size of the opening around them. The 1:1 print shows both.
