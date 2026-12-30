# laniakea-fpga-ips

[English](README.md) · [中文](README_CN.md) · [MIT](LICENSE)

Synthesizable pure Verilog-2001 FPGA IP suite covering synchronous/asynchronous FIFO, APB3 UART/SPI/I2C serial peripherals, and dual-engine streaming FFT/IFFT. Each core ships with self-contained RTL, timing constraints, WaveDrom interface diagrams, open-source Icarus Verilog checks, ModelSim UVM 1.2 suites, and Vivado 2022.2 Artix-7 benchmarks.

## IP Catalog

| IP | Directory | Top Modules & Interfaces | Artix-7 Reference (`xc7a35t` / `xc7a200t`) | Verification & Signoff | Timing Diagrams |
|---|---|---|---|---|---|
| **Config FIFO** | [`ip/fifo/`](ip/fifo/README.md) | `config_fifo`, `config_fifo_axis` (Sync/Async, Std/FWFT, 1:1–1:8 width, BRAM/LUTRAM) | 128 LUT / 188 FF / 0.5 BRAM @ 186.1 MHz (`HP=1`: 206.2 MHz, `32x512` FWFT); routed WNS `+2.106 ns` | 34/34 UVM 1.2 (`HP=0/1`), 224 Icarus matrix, 8 AXIS reset/RDC checks, 0 BRAM `REQP-1839`, 35T board demo | [13 WaveDrom](ip/fifo/docs/TIMING_DIAGRAMS.md) |
| **UART / SPI / I2C** | [`ip/serial/`](ip/serial/README.md) | `uart_apb`, `spi_master_apb`, `spi_slave_apb`, `i2c_master_apb`, `i2c_slave_apb`, `serial_subsys_apb` (APB3, `` `SERIAL_SAFE_FSM ``) | Subsystem: 2403 LUT / 1410 FF @ 124.6 MHz (`SAFE`: 141.9 MHz); 0 BRAM / DSP / Latch / Meth | 13/13 UVM 1.2 (100% Stmt/Branch/FEC/FSM/Cov/SVA), 306/306 Vivado UNISIM gate-level SEU | [1 WaveDrom](ip/serial/README.md#interface-timing) |
| **Config FFT/IFFT** | [`ip/fft/`](ip/fft/README.md) | `fft_axis_top` (`P=1` R2²SDF & `P=2,4,8` SSR MDC, `N=128..2048`, Unscaled & `1/N` Scaled, AXI4-Stream) | `35T` `P=1 N=128`: 2452 LUT / 6 DSP @ **205.4 MHz** routed; `200T` `P=8 N=2048` Scaled: 16028 LUT / 60 DSP @ **152.6 MHz** routed | 14/14 OSS Icarus (84 frames), 18/18 UVM 1.2 (370 frames, 0-LSB bit-exact, 100% cov), 8-case 3-way benchmarks | [8 WaveDrom](ip/fft/docs/TIMING_DIAGRAMS.md) |

## Repository Layout

```text
laniakea-fpga-ips/
├── ip/
│   ├── fifo/     # Configurable sync/async FIFO + AXI4-Stream wrapper (13 WaveDrom SVGs + 35T demo)
│   ├── serial/   # Strict Verilog-2001 APB3 UART, SPI M/S, I2C M/S + SEU hardening (306 UNISIM SEU)
│   └── fft/      # Dual-engine streaming FFT/IFFT + 8-case Vivado XFFT / MATLAB HDL Coder benchmarks
├── .github/workflows/ci.yml
├── README.md
├── README_CN.md
└── LICENSE
```

Every IP subdirectory is self-contained: all Python, PowerShell, and Vivado Tcl scripts resolve paths relative to their own directory and can be executed directly inside `ip/fifo/`, `ip/serial/`, or `ip/fft/`.

## Open-Source Quick Start (Icarus Verilog + Python)

All three IPs run zero-license verification out of the box (mirrored by GitHub Actions CI in [`.github/workflows/ci.yml`](.github/workflows/ci.yml)):

```powershell
# 1. FIFO: 224-config matrix, FWFT state-graph model, and 8 independent AXIS reset/RDC checks
python ip/fifo/scripts/run_matrix.py
python ip/fifo/scripts/run_axis_reset.py

# 2. Serial (UART / SPI / I2C): strict Verilog-2001 lint in default and SERIAL_SAFE_FSM modes
iverilog -g2001 -Wall -I ip/serial/rtl/common -s serial_subsys_apb -o build_ser.vvp (Get-ChildItem ip/serial/rtl -Recurse -Filter *.v | ForEach-Object FullName)

# 3. FFT/IFFT: static twiddle ROM 0-ULP check and 14-config Icarus + NumPy regression (84 frames)
python ip/fft/scripts/gen_twiddle_rom.py --check
python ip/fft/scripts/run_oss_sim.py
```

For full ModelSim UVM 1.2 regressions, Vivado 2022.2 synthesis/P&R, UNISIM gate-level SEU, and offline WaveDrom rendering, see each IP's dedicated README: [`ip/fifo/`](ip/fifo/README.md) · [`ip/serial/`](ip/serial/README.md) · [`ip/fft/`](ip/fft/README.md).

Released under the [MIT License](LICENSE).
