# Full-Duplex UART Transceiver with Synchronous FIFOs & Metastability Immunity

![Verilog](https://img.shields.io/badge/Verilog-2001-blue)
![FPGA](https://img.shields.io/badge/FPGA-Xilinx%20Artix--7%20xc7a200t--2-orange)
![Performance](https://img.shields.io/badge/Fmax-280%20MHz-purple)
![Utilization](https://img.shields.io/badge/Utilization-247%20LUT%20%7C%20426%20FF%20(%3C0.2%25)-success)
![Synthesis](https://img.shields.io/badge/Synthesis-0%20errors%20%7C%200%20latches-brightgreen)

A configurable, industrial-grade **Full-Duplex Universal Asynchronous Receiver/Transmitter (UART)** serial transceiver designed from scratch in Verilog-2001. Engineered for high-speed, reliable FPGA-to-PC communication, this core features a **16x oversampling receiver**, dual **16-deep synchronous FIFO buffers**, hardware **metastability synchronization**, and comprehensive real-time error flagging.

---

## Technical Superiority & Architectural Highlights

* **Hardware Metastability Immunity (2-Stage Synchronizer):** Unlike basic UART implementations that sample asynchronous external serial pins directly (risking clock domain crossing metastability on silicon), this core incorporates an explicit 2-flip-flop synchronizer (`rx_sync`) on the receive line prior to state machine decoding.
* **16x Oversampling & Glitch Rejection Receiver:** The receiver utilizes a 16x oversampling baud tick generator (`OVERSAMPLE = 16`). Upon detecting a start bit falling edge, it waits 8 ticks to align precisely to the bit center, re-verifying the start bit to reject asynchronous noise spikes and jitter.
* **Hardware Diagnostic & Flow Control Flags:**
  * **Error Detection:** Real-time hardware flags for **`parity_error`** (even/odd mismatch) and **`framing_error`** (missing stop bit).
  * **FIFO Overflow & Thresholds:** Incorporates **`almost_full`** (threshold $\ge 12$) and **`almost_empty`** (threshold $\le 4$) indicators for hardware RTS/CTS flow control readiness, alongside explicit **`rx_overflow`** assertion if incoming bytes arrive when the buffer is full.
* **4-State Transmit Pacing FSM:** A dedicated controller FSM coordinates the transmit datapath, guaranteeing exactly one FIFO pop per serialized 8-bit frame without underflow or byte collision.
* **Ultra-Lightweight Artix-7 Performance:** Achieves post-route timing closure at **280 MHz** on Xilinx Artix-7 (`xc7a200t-2`), consuming only **247 LUTs and 426 Flip-Flops** ($<0.2\%$ device utilization) with **0 BRAM, 0 DSP, 0 errors, and 0 inferred latches**.

---

## Architectural Datapath & FSM Interaction

```
                        +-------------------------------------------------------------+
                        |                      uart_top                               |
                        |                                                             |
   user tx_data ------->| [TX FIFO (16-deep)] ---> [4-State TX FSM] ---> [uart_tx] -->|---> tx_out (Serial)
   user tx_wr_en ------>|      |        |                                             |
                        |   full/empty/almost_full                                    |
                        |                                                             |
   user rx_data <-------|<-- [RX FIFO (16-deep)] <--- [uart_rx] <--- [rx_sync (2-FF)] |<--- rx_in (Async Serial)
   user rx_rd_en ------>|      |        |                 |                           |
                        |   full/empty/overflow     parity/framing                    |
                        |                               errors                        |
                        +-------------------------------------------------------------+
                                       ^                      ^
                                       +--- [uart_baud_gen] --+
                                            (1x & 16x Ticks)
```

---

## Repository Directory Structure

```text
uart-transceiver-fifo-core/
├── README.md               # Architectural documentation and performance summary
├── Makefile                # Automated simulation and waveform build script
├── rtl/                    # Synthesizable Verilog-2001 HDL source files
│   ├── fifo_sync.v         # 16-deep synchronous FIFO with threshold & overflow flags
│   ├── uart_baud_gen.v     # Fractional baud rate tick generator (1x TX & 16x RX ticks)
│   ├── uart_tx.v           # Transmit serializer FSM (Start, Data, Parity, Stop)
│   ├── uart_rx.v           # 16x oversampling receiver with 2-FF metastability sync
│   └── uart_top.v          # Top-level full-duplex transceiver and TX pacing FSM
├── tb/                     # Self-checking automated verification environment
│   └── tb_uart_top.v       # Loopback and high-speed burst stress testbench
├── constraints/
│   └── artix7.xdc          # Xilinx Artix-7 pin mapping and timing constraints
└── vivado/
    ├── run_synth.tcl       # Automated Vivado synthesis and routing script
    └── report_timing.tcl   # Post-route performance reporting script
```

---

## Getting Started & Simulation

### Prerequisites
Ensure you have the following open-source EDA tools installed:
* **Icarus Verilog (`iverilog`):** Verilog compiler and simulator.
* **GTKWave:** Waveform viewer for analyzing digital timing dumps.
* **GNU Make:** For automated testbench execution.

```bash
# Ubuntu / Debian
sudo apt-get update && sudo apt-get install -y iverilog gtkwave make

# macOS (Homebrew)
brew install icarus-verilog gtkwave make
```

### Running Automated Self-Checking Simulation
To compile the RTL and execute the full-duplex loopback and stress testbench:

```bash
make sim
```

**Expected Verification Output:**
```text
=======================================================================
  STARTING FULL-DUPLEX UART TRANSCEIVER WITH FIFOs SIMULATION
=======================================================================

--- Test 1: 4-Byte Standard Loopback Verification ---
time=230000 | [TX FIFO PUSH] Sent Byte: 0x55
time=270000 | [TX FIFO PUSH] Sent Byte: 0xa3
time=310000 | [TX FIFO PUSH] Sent Byte: 0x00
time=350000 | [TX FIFO PUSH] Sent Byte: 0xff
time=100090000 | [RX FIFO POP]  Received: 0x55 | Match: OK
time=195130000 | [RX FIFO POP]  Received: 0xa3 | Match: OK
time=290170000 | [RX FIFO POP]  Received: 0x00 | Match: OK
time=385210000 | [RX FIFO POP]  Received: 0xff | Match: OK

--- Test 2: High-Speed Burst Stress Test ---
time=385250000 | [TX FIFO PUSH] Sent Byte: 0x11
time=385290000 | [TX FIFO PUSH] Sent Byte: 0x22
time=385330000 | [TX FIFO PUSH] Sent Byte: 0x33
time=385370000 | [TX FIFO PUSH] Sent Byte: 0x44
time=385410000 | [TX FIFO PUSH] Sent Byte: 0x55
time=480250000 | [RX FIFO POP]  Received: 0x11 | Match: OK
time=575290000 | [RX FIFO POP]  Received: 0x22 | Match: OK
time=670330000 | [RX FIFO POP]  Received: 0x33 | Match: OK
time=765370000 | [RX FIFO POP]  Received: 0x44 | Match: OK
time=860410000 | [RX FIFO POP]  Received: 0x55 | Match: OK

=======================================================================
  SIMULATION SUMMARY: Passes=9 | Fails=0
  *** UART TRANSCEIVER TEST STATUS: PASS ***
  (100% Error-Free Framing, FIFOs, and 16x Oversampling Verified!)
=======================================================================
```

### Viewing Waveforms in GTKWave
To open the generated VCD waveform dump (`uart_top.vcd`) in GTKWave to observe serial start bit falling edges, $16\times$ oversampling ticks aligning to bit centers, and FIFO threshold flags:

```bash
make wave
```

### Running Vivado FPGA Implementation
To run automated synthesis, place-and-route, and timing closure reports in Vivado batch mode:

```bash
vivado -mode batch -source vivado/run_synth.tcl
```
