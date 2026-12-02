

# FPGA-Based Morse Code Decoder

## Overview

This project implements a Morse code decoder on an FPGA using Verilog HDL. Morse code is entered through a push button by varying the press duration. The corresponding alphabet is decoded and displayed on the onboard four-digit seven-segment display.

The project helped me understand digital logic design, timing counters, switch debouncing and display multiplexing through practical FPGA implementation.

## Features

- Supports Morse code decoding for all 26 English alphabets (A–Z).
- Differentiates dots and dashes based on button press duration.
- Uses a two-flip-flop synchronizer and a debounce circuit for reliable button input.
- Automatically detects the end of a character.
- Displays the last four decoded characters using a shift register.
- Uses onboard LEDs for input status and debugging.
- Provides a reset switch to clear the display.

## Tools and Hardware

- FPGA Board: Digilent Basys 3
- FPGA Device: Xilinx Artix-7 (XC7A35T)
- Hardware Description Language: Verilog
- Design Tool: Xilinx Vivado
- Clock Frequency: 100 MHz
- Input: Onboard center push button (BTNC)
- Reset: Switch SW0
- Output: Four-digit seven-segment display and status LEDs
- 
## Working Principle

The duration of the push-button input is measured using a counter driven by a 100 MHz clock. A short press is considered a dot, while a long press is considered a dash.

The received symbols are stored in a shift register. After a predefined idle period, the stored pattern is decoded using a lookup table and the corresponding character is displayed.

Each new character shifts the previously displayed characters towards the left.

## Timing Parameters

| Parameter | Duration |
|---|---|
| Clock frequency | 100 MHz |
| Debounce time | 20 ms |
| Dot duration | Less than 250 ms |
| Dash duration | 250 ms or more |
| End-of-character gap | 600 ms |
| Display scanning time | 1 ms per digit |

## Example

To display ARM:

| Character | Morse Code |
|---|---|
| A | .- |
| R | .-. |
| M | -- |

A pause of at least 600 ms is required after entering each character.

## Limitations

- Currently supports alphabetic characters only.
- Some characters are approximated due to the limitations of a seven-segment display.

## Implementation on FPGA

1. Create a new RTL project in Vivado.
2. Select the Basys 3 board or the xc7a35tcpg236-1 FPGA device.
3. Add `rtl/FPGA_Project.v` as the design source.
4. Add `constraints/xdcfile.xdc` as the constraint file.
5. Set `Morsecode_letter` as the top-level module.
6. Run synthesis and implementation.
7. Generate the bitstream and program the FPGA board using Hardware Manager.
8. Use BTNC to enter Morse code and SW0 to reset the system.

## Repository Structure

```
FPGA-Morse-Code-Decoder/
├── rtl/
│   └── FPGA_Project.v
├── constraints/
│   └── xdcfile.xdc
└── README.md
```

- `rtl/` - Verilog source code.
- `constraints/` - Basys 3 pin assignments.
- `README.md` - Project documentation and demonstration link.

### Project Demonstration

To test the design on the Basys 3 FPGA board, I entered my name in Morse code using the onboard push button.

Each character was decoded and displayed on the four-digit seven-segment display. As new characters were entered, the previous characters shifted towards the left, displaying my name sequentially.

[Watch the FPGA Demonstration Video](https://drive.google.com/drive/folders/1yp1tWGxMnrv86c4-G1mwe50Vpagta7zX)
