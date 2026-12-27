# Rally dongle

USB-C dongle that reads servo pulses from an RC receiver and appears to the computer as a game controller. First target: Futaba 4PLS with an R304SB (T-FHSS). It must also work with other receivers, including the faster Futaba and Sanwa pulse formats.

Status (2026-12-28): schematic drafted. No PCB layout or firmware yet, and nothing tested on hardware.

## Layout

- `kicad/`: the KiCad 10 project. The user edits it in the GUI: make small edits, never regenerate or overwrite the schematic. Ask the user to close or reload KiCad around edits.
- `component-data/datasheets/`: check electrical claims here, not from memory.
- `claude-docker/`: container definition. Read-only inside the container, so propose changes for the user to apply.
- Planned Rust crates: `decoder` (`no_std`, no hardware access), `simulator` (PC tests for the decoder), `firmware` (thin hardware layer).

## Hardware rules

- The dongle powers the receiver from USB 5 V. No servo, ESC or battery on J2-J5. The input protection relies on this: with 3.3 V off, an input pin may see at most 4 V. Supporting separately powered receivers needs a different input circuit.
- Total capacitance on the USB 5 V side (VBUS and +5V) stays at or below 10 uF.
- Order STM32C071K8T6, not K8T6**N**: pin 20 is a supply pin on the N version.
- Hand soldered: 0603, SOIC-8, SOT-23 and LQFP with 0.8 mm pitch are fine. Avoid leadless and finer-pitch parts.
- Prefer KiCad's built-in symbols and footprints. Any custom ones go in `kicad/`, referenced through `${KIPRJMOD}`.
- Schematic pages are A4.

## Pins

The schematic is the authority; update this table if it changes.

| Net | Pin | Notes |
|---|---|---|
| IN_STEERING | PA5 | TIM2_CH1. Also USART2_RX, so S.BUS stays possible |
| IN_THROTTLE | PA6 | TIM3_CH1 |
| IN_CH3 | PA2 | TIM2_CH3, optional |
| IN_CH4 | PB0 | TIM3_CH3, optional |
| USB_D- / USB_D+ | PA11 / PA12 | |
| SWDIO / SWCLK | PA13 / PA14 | PA14 is also BOOT0 |
| NRST | PF2 | |
| BUTTON | PB3 | Active low, needs the internal pull-up |
| LED | PB5 | Active high |

Each input can use a timer channel pair (CH1+CH2 or CH3+CH4) to capture both edges in hardware.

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

The container has no USB access, so flashing (`probe-rs`, or USB DFU on an empty chip) and controller tests happen on the host.

## Open questions

- R304SB: signal level, pulse widths, behaviour on signal loss, and whether outputs stay low during the first millisecond after power-up.
- PCB: soldered leads or header, board size and mounting holes, button type.
