# Config_ip_fifo · Interface timing

[Home](../README.md) · [中文](TIMING_DIAGRAMS_CN.md) · [Architecture](ARCHITECTURE.md) · [Regression](../results/axis_reset_summary.txt)

Except where noted, `config_fifo` uses `wclk` for both sides and status pipelining is off. `wr_ack` reports an accepted write. Standard `valid` describes a response; FWFT `valid` means the head is available now. Reset discards queued data.

**Reading the figures.** In cycle traces, Cn is the value sampled at rising edge n, before register updates. The first cell starts at the leftmost tick. A change caused by Cn appears at Cn+1. Illustrations compress time; do not infer electrical limits. X means ignored or unspecified, Z means high impedance. Payloads and addresses are hexadecimal; counters are decimal.

## Index

- [FIFO-01 · Reset release](#fifo-01)
- [FIFO-02 · Write acceptance](#fifo-02)
- [FIFO-03 · Standard read](#fifo-03)
- [FIFO-04 · First word fall through](#fifo-04)
- [FIFO-05 · Standard vs. FWFT](#fifo-05)
- [FIFO-06 · Concurrent read and write](#fifo-06)
- [FIFO-07 · Crossing clock domains](#fifo-07)
- [FIFO-08 · Overflow and recovery](#fifo-08)
- [FIFO-09 · Underflow](#fifo-09)
- [FIFO-10 · Status pipeline](#fifo-10)
- [FIFO-11 · Packing and splitting](#fifo-11)
- [FIFO-12 · AXI payload under stall](#fifo-12)
- [FIFO-13 · AXIS S-only synchronous reset under M stall](#fifo-13)

## FIFO-01

**Reset release (RDC-free sync bridge)** · Cycle trace · [WaveJSON](timing/src/fifo-01.json) · [SVG](timing/svg/fifo-01.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4 · FWFT_MODE=0 · SYNC_STAGES=2`

![FIFO-01 · Reset release](timing/svg/fifo-01.svg)

Reset is released before C2. The pulse catcher (`CATCH_STAGES=2`) and synchronous synchronizer (`SYNC_STAGES=2`) hold `wr_rst_busy=1` and `full=1` through C2–C5 so both reset assertion and deassertion are strictly synchronous to `posedge wclk` (zero RDC and zero Vivado `REQP-1839` on BRAM). C6 is the first available write edge, confirmed by `wr_ack=1` and `empty=0` at C7. In single-clock mode `wclk` and `wrst_n` serve both sides.

## FIFO-02

**Write acceptance** · Cycle trace · [WaveJSON](timing/src/fifo-02.json) · [SVG](timing/svg/fifo-02.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4 · FWFT_MODE=0`

![FIFO-02 · Write acceptance](timing/svg/fifo-02.svg)

Words 11 through 44 enter at C5–C8. The registered wr_ack at C9 confirms 44 even though full is now high.

## FIFO-03

**Standard read** · Cycle trace · [WaveJSON](timing/src/fifo-03.json) · [SVG](timing/svg/fifo-03.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4 · FWFT_MODE=0`

![FIFO-03 · Standard read](timing/svg/fifo-03.svg)

Read requests C10–C13 return 11–44 one edge later. C14 has both empty and valid high: capture the final response, but do not request another word.

## FIFO-04

**First word fall through** · Cycle trace · [WaveJSON](timing/src/fifo-04.json) · [SVG](timing/svg/fifo-04.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4 · FWFT_MODE=1`

![FIFO-04 · First word fall through](timing/svg/fifo-04.svg)

The first write is at C5. Prefetch presents 11 at C8, with no read request. It stays until consumed at C10. A nonzero count alone is not permission to pop.

## FIFO-05

**Standard vs. FWFT** · Cycle trace · [WaveJSON](timing/src/fifo-05.json) · [SVG](timing/svg/fifo-05.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4`

![FIFO-05 · Standard vs. FWFT](timing/svg/fifo-05.svg)

Same stimulus: rd_en starts at C10. Standard returns 11 at C11; FWFT consumes 11 at C10. The intentional fifth read at C14 is rejected by both, with underflow at C15.

## FIFO-06

**Concurrent read and write** · Cycle trace · [WaveJSON](timing/src/fifo-06.json) · [SVG](timing/svg/fifo-06.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4 · FWFT_MODE=0`

![FIFO-06 · Concurrent read and write](timing/svg/fifo-06.svg)

At C11, 77 enters while 22 is requested. Occupancy stays at three at C12. The original words leave before 77.

## FIFO-07

**Crossing clock domains** · Two-clock trace · [WaveJSON](timing/src/fifo-07.json) · [SVG](timing/svg/fifo-07.svg)

`FIFO_ASYNC=1 · FWFT_MODE=0 · SYNC_STAGES=2 · 8→8`

![FIFO-07 · Crossing clock domains](timing/svg/fifo-07.svg)

5 ns per division, starting at 40 ns, showing settled levels after each edge. A write at 55 ns reaches the read status after the 110 ns edge. The 150 ns read is reflected on the write side after 175 ns. Only count bit 0 is shown. Latency depends on clock phase.

## FIFO-08

**Overflow and recovery** · Cycle trace · [WaveJSON](timing/src/fifo-08.json) · [SVG](timing/svg/fifo-08.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4 · FWFT_MODE=0`

![FIFO-08 · Overflow and recovery](timing/svg/fifo-08.svg)

55 is rejected at C9. Overflow at C10 reports that attempt. A read frees space; 77 is accepted at C11. Rejected data is not retried internally.

## FIFO-09

**Underflow** · Cycle trace · [WaveJSON](timing/src/fifo-09.json) · [SVG](timing/svg/fifo-09.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4 · FWFT_MODE=0`

![FIFO-09 · Underflow](timing/svg/fifo-09.svg)

C14 attempts an empty read while returning the last valid response. The C15 underflow is not a new data word. Ignore dout whenever valid is low.

## FIFO-10

**Status pipeline** · Cycle trace · [WaveJSON](timing/src/fifo-10.json) · [SVG](timing/svg/fifo-10.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4 · FWFT_MODE=0 · PROG_FULL_THRESH=3 · PROG_EMPTY_THRESH=1`

![FIFO-10 · Status pipeline](timing/svg/fifo-10.svg)

HIGH_PERFORMANCE delays counts and threshold flags by one edge: prog_full rises at C8 vs C9. Full is identical in both paths. Use full and empty, not delayed counts, to qualify requests.

## FIFO-11

**Packing and splitting** · Cycle trace · [WaveJSON](timing/src/fifo-11.json) · [SVG](timing/svg/fifo-11.svg)

`FIFO_ASYNC=0 · FWFT_MODE=0 · FIRST_WORD_MSB=1`

![FIFO-11 · Packing and splitting](timing/svg/fifo-11.svg)

Top: four accepted bytes form 11223344; no partial word is readable. Bottom: a wide write returns 11 first. With FIRST_WORD_MSB=0 both orders reverse. Extra reads beyond empty are rejected.

## FIFO-12

**AXI payload under stall** · Cycle trace · [WaveJSON](timing/src/fifo-12.json) · [SVG](timing/svg/fifo-12.svg)

`FIFO_ASYNC=0 · DATA_WIDTH=16 · DEPTH=4`

![FIFO-12 · AXI payload under stall](timing/svg/fifo-12.svg)

C5 accepts the final beat, TKEEP=01 and TUSER=1. All four output fields stay together until the C11 handshake. Only lane 0 is meaningful.

## FIFO-13

**AXIS S-only synchronous reset under M stall** · Cycle trace · [WaveJSON](timing/src/fifo-13.json) · [SVG](timing/svg/fifo-13.svg)

`FIFO_ASYNC=0 · DATA_WIDTH=16 · DEPTH=4 · SYNC_STAGES=2`

![FIFO-13 · AXIS S-only synchronous reset under M stall](timing/svg/fifo-13.svg)

Three beats (`00A1`, `00B2`, `00C3`) are queued with `00A1` presented on M while `m_axis_tready=0`. Asserting `s_axis_aresetn=0` before C2 propagates synchronously through the reset bridge: at C4 `rd_busy` rises and `s_axis_tready` drops on `posedge clk` (zero async RDC into `m_axis_tvalid`/`m_axis_tdata`); by C5 both `ram_pending` and core occupancy clear to zero (`rd_data_count=1`). The already-presented beat `00A1` stays rock-solid and completes cleanly at C9 when `m_axis_tready=1`, even while `s_axis_aresetn` remains low.

## Editing and rendering

Open any [source](timing/src/) in WaveDrom Editor. Save strict JSON (no comments). For consistent white backgrounds and standalone SVG files, run the following from the repository root. Requires Python 3.9+, a trusted Windows WaveDrom Editor 3.5.0 executable with bundled JavaScript, and Chrome or Edge. Set `WAVEDROM_BROWSER` for a custom browser path. No npm install required.

```powershell
.\scripts\render_timing.ps1 -Editor 'C:\Tools\WaveDrom\wavedrom-editor.exe'
```

Replace the example path with your local executable. Commit both JSON and SVG. Rendering updates the drawings only; it does not run RTL simulations or update the prose.
