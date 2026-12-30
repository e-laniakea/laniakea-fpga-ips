# UART_SPI_I2C_IP

[All IPs](../../README.md) · [English](README.md) · [中文](README_CN.md) · [MIT](../../LICENSE)

Synthesizable strict Verilog-2001 (IEEE 1364-2001) UART, SPI master/slave, and I2C master/slave peripherals sharing a uniform 0-wait AMBA APB3 register map. Each core can be instantiated standalone or integrated through the five-slot subsystem top (`serial_subsys_apb`), with optional `` `SERIAL_SAFE_FSM `` one-hot SEU hardening verified at RTL and Vivado UNISIM gate level.

## IP Cores & Artix-7 Synthesis

Synthesized in Vivado 2022.2 targeting `xc7a35tcpg236-1` at 100 MHz (`10.0 ns`) with portable scoped constraints ([`constraints/serial_ip_scoped.xdc`](constraints/serial_ip_scoped.xdc)). All seven builds report `0` BRAMs, `0` DSPs, `0` latches, `0` `XDCB-5`/methodology warnings, and `WHS = +0.130 ns` ([`results/hardware_metrics.csv`](results/hardware_metrics.csv)):

| Build Target | LUTs | FFs | LUTRAM | OOC WNS / Fmax | 2 ns IO WNS / Fmax |
|---|---:|---:|---:|---:|---:|
| `uart_apb` | 435 | 308 | 16 | +4.369 ns / 177.59 MHz | +2.658 ns / 136.20 MHz |
| `spi_master_apb` | 393 | 266 | 16 | +3.956 ns / 165.45 MHz | +3.051 ns / 143.91 MHz |
| `spi_slave_apb` | 284 | 220 | 16 | +4.573 ns / 184.26 MHz | +1.895 ns / 123.38 MHz |
| `i2c_master_apb` | 887 | 379 | 20 | +2.954 ns / 141.92 MHz | +2.818 ns / 139.24 MHz |
| `i2c_slave_apb` | 377 | 240 | 16 | +4.595 ns / 185.01 MHz | +2.693 ns / 136.86 MHz |
| `serial_subsys_apb` | 2403 | 1410 | 84 | +1.975 ns / 124.61 MHz | +1.556 ns / 118.43 MHz |
| `serial_subsys_apb_safe` (`SERIAL_SAFE_FSM=1`) | 2512 | 1421 | 84 | +2.952 ns / 141.88 MHz | +1.560 ns / 118.48 MHz |

## Architecture & Protocol Notes

- All cores share registered-output FWFT FIFOs ([`rtl/common/sync_fifo.v`](rtl/common/sync_fifo.v)), a 0-wait registered APB3 register bank ([`rtl/common/apb_reg_if.v`](rtl/common/apb_reg_if.v)) with atomic W1C `EVT_STAT[8:0]`, and a single shared `rst_sync` in [`rtl/serial_subsys_apb.v`](rtl/serial_subsys_apb.v). All six FSMs use distance-2 one-hot encoding; defining `` `SERIAL_SAFE_FSM `` locks manual encoding so any illegal state recovers to `ST_IDLE` in one cycle, releases bus outputs, and latches `EVT_STAT[8]` (`fsm_err`) / `IRQ_EN[8]` even when `en = 0`.
- UART uses a preloaded 17-bit down-counter with an 8-bit Bresenham fractional divider (`baud_frac[7:0]`, 1/256 step), 16x 3-sample RX majority voting with early false-start rejection, optional parity/2-stop/loopback, and a `!rx_busy`-gated 32-bit RX idle timeout.
- SPI supports all four `(CPOL, CPHA)` modes, 8-bit and 32-bit word widths, 1–8 chip selects, `cs_hold` bursts across empty TX FIFO, zero-gap transfers, falling-edge-only slave entry, full 32-bit `idle_fill` in `CFG2`, and parameterized `SETUP_MIN = 2*SYNC_STAGES + 1`.
- I2C uses split open-drain pins with consensus glitch filtering and frequency-independent asymmetric `{high_half, low_half}` 16-bit timing verified against NXP UM10204 at 50 / 100 / 200 MHz (`low_half = round(t_LOW * F_clk / 2)`, `high_half = round(t_HIGH * F_clk / 2)`, clamped `>= FB_LAT + 2`; at 100 MHz: 100 kHz `0x00FA_00FA`, 400 kHz `0x0037_0046`, 1 MHz `0x0016_001C`). Supports multi-master clock sync, full arbitration (TX bit, late pull-down, and ReSTART vs. peer data bit `0` per UM10204 §3.1.8), `CTRL[5]` 9-pulse `bus_clear`, and slave programmable `tsu_dat` + 32-bit watchdog.

## APB3 Register Map

In `serial_subsys_apb`, `paddr[11:8]` decodes `0x000` `uart_apb` (`0x5541_0200`), `0x100` `spi_master_apb` (`0x5350_0200`), `0x200` `spi_slave_apb` (`0x5353_0200`), `0x300` `i2c_master_apb` (`0x4932_0200`), and `0x400` `i2c_slave_apb` (`0x4953_0200`); unmapped slots (`>= 0x500`) return `prdata = 0` and `pslverr = 1`.

| Offset | Register | Access | Description |
|---|---|---|---|
| `0x00` | `IP_ID` | RO | Peripheral signature |
| `0x04` | `CTRL` | RW / WO | `[0]` `en`, `[1]` `tx_flush` (WO), `[2]` `rx_flush` (WO), `[3]` `loopback` (UART/SPIM), `[4]` `cs_hold` / `stop_on_nack` / `stretch_en`, `[5]` `bus_clear` (I2CM WO) |
| `0x08` | `CFG` | RW | UART `{baud_frac[7:0], 3'd0, stop2, parity_odd, parity_en, data_bits[1:0], baud_div[15:0]}`; SPIM `{10'd0, cs_sel[2:0], lsb, cpha, cpol, sclk_div[15:0]}`; SPIS `{29'd0, lsb, cpha, cpol}`; I2CM `{high_half[15:0], low_half[15:0]}`; I2CS `{16'd0, tsu_dat[7:0], 1'b0, own_addr[6:0]}` |
| `0x0C` | `STATUS` | RO | `[0]` `busy` (`tx_busy` on UART), `[1]` `bus_busy` (I2CM) / `rx_busy` (UART), `[5:2]` FIFO full/empty, `[9:6]` FIFO almost full/empty |
| `0x10` | `EVT_STAT` | RW1C | `[0]` `xfer_done` / `rx_idle_to`, `[3:1]` `rx_udf`/`rx_ovf`/`tx_ovf`, `[7:4]` protocol events, `[8]` `fsm_err` |
| `0x14` | `IRQ_EN` | RW | `[0]` `tx_empty`, `[1]` `tx_aempty`, `[2]` `rx_nempty`, `[3]` `rx_afull`, `[4]` `rx_full`, `[5]` `xfer_done`/`rx_to`, `[6]` `fifo_err`, `[7]` `proto_err`, `[8]` `fsm_err` |
| `0x18` | `IRQ_STAT` | RO | `{7'd0, irq_raw[8:0], 7'd0, irq_masked[8:0]}` (`irq = |irq_masked`) |
| `0x1C` | `FIFO_LVL` | RO | `{tx_count[15:0], rx_count[15:0]}` |
| `0x20` | `TX_DATA` | WO | Push TX word (I2CM: `[12] nack_rd, [11] stop, [10] wr, [9] rd, [8] start, [7:0] data`) |
| `0x24` | `RX_DATA` | RO | Pop RX word (empty read returns `0` and latches `rx_udf`) |
| `0x28` | `TIMEOUT` | RW | 32-bit cycle watchdog (`0` disables) |
| `0x2C` | `CFG2` | RW | SPIS 32-bit `idle_fill` word on TX underrun |

## Interface timing

Read the timing diagram before connecting multi-master I2C buses. [WaveJSON](docs/timing/src/i2c-restart-arb.json)

### I2C multi-master ReSTART arbitration

![I2C Master ReSTART vs. Peer Data Bit 0 Arbitration](docs/timing/svg/i2c-restart-arb.svg)

After releasing `scl_oe_n` in `ST_START_A` to emit a Repeated START (`in_txn = 1`), observing `scl_f = 1` with `sda_f = 0` (`start_det = 0`, peer driving data bit `0`) asserts `restart_arb_lost` at tick 5. On tick 6 the master pulses `arb_lost_p`, sets `purge_txn` for trailing commands, clears `in_txn`, and returns to `ST_IDLE` so the peer's bit `1` and `STOP` complete untouched.

## Verification & Quick Start

- Verilog-2001 lint: `iverilog -g2001 -Wall` and ModelSim `vlog -vlog01compat -lint` pass with 0 errors and 0 warnings in both default and `SERIAL_SAFE_FSM` modes.
- ModelSim SE-64 10.5 UVM 1.2: 13/13 configurations pass across 50 / 100 / 200 MHz and 8/32-bit SPI (`0 UVM_ERROR`, `0 UVM_FATAL`, `0` APB3/UM10204 SVA failures). Merged coverage with zero exclusions reaches 100.0% ([`results/uvm_coverage_totals.txt`](results/uvm_coverage_totals.txt), [`results/uvm_func_coverage.txt`](results/uvm_func_coverage.txt)): Statements `922/922`, Branches `515/515`, FEC `112/112`, FSM States `42/42`, Covergroup Bins `113/113`, Assertions `5/5`.
- Vivado UNISIM gate-level SEU: 306/306 netlist injections pass ([`results/seu_netlist_report.txt`](results/seu_netlist_report.txt)) — 294 exhaustive single-bit flips (`en = 0/1`) plus 12 active-transfer 0-hot/2-hot injections across all six FSMs.

```powershell
powershell -ExecutionPolicy Bypass -File scripts/run_uvm.ps1
powershell -ExecutionPolicy Bypass -File scripts/run_synth.ps1
python scripts/render_timing.py
```

## References & License

1. ARM, *AMBA 3 APB Protocol Specification v1.0 (IHI 0024B)*.
2. NXP Semiconductors, *I2C-bus Specification and User Manual (UM10204, Rev. 7.0)*.
3. Motorola, *M68HC11 Reference Manual — Serial Peripheral Interface (SPI)*.
4. C. E. Cummings, *"Clock Domain Crossing (CDC) Design & Verification Techniques Using SystemVerilog"*, SNUG Boston, 2008.

Released under the [MIT License](../../LICENSE).
