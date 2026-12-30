# UART_SPI_I2C_IP

[全部 IP](../../README_CN.md) · [English](README.md) · [中文](README_CN.md) · [MIT](../../LICENSE)

严格遵循 IEEE 1364-2001（Verilog-2001）编写的可综合 UART、SPI 主/从与 I2C 主/从串行外设 IP，共享统一零等待 AMBA APB3 寄存器映射。各核既可独立例化，也可通过 5 槽位子系统顶层（`serial_subsys_apb`）统一访问，并支持可选 `` `SERIAL_SAFE_FSM `` 独热码 SEU 加固（已完成 RTL 与 Vivado UNISIM 门级网表双重验证）。

## 核心模块与 Artix-7 综合结果

使用 Vivado 2022.2 针对 `xc7a35tcpg236-1` 在 100 MHz（`10.0 ns`）下完成综合，配合可移植单元级约束（[`constraints/serial_ip_scoped.xdc`](constraints/serial_ip_scoped.xdc)）。7 组构建均实现 `0` BRAM、`0` DSP、`0` 锁存器、`0` `XDCB-5`/Methodology 告警，且保持时间 `WHS = +0.130 ns`（[`results/hardware_metrics.csv`](results/hardware_metrics.csv)）：

| 构建目标 | LUTs | FFs | LUTRAM | OOC WNS / Fmax | 2 ns IO WNS / Fmax |
|---|---:|---:|---:|---:|---:|
| `uart_apb` | 435 | 308 | 16 | +4.369 ns / 177.59 MHz | +2.658 ns / 136.20 MHz |
| `spi_master_apb` | 393 | 266 | 16 | +3.956 ns / 165.45 MHz | +3.051 ns / 143.91 MHz |
| `spi_slave_apb` | 284 | 220 | 16 | +4.573 ns / 184.26 MHz | +1.895 ns / 123.38 MHz |
| `i2c_master_apb` | 887 | 379 | 20 | +2.954 ns / 141.92 MHz | +2.818 ns / 139.24 MHz |
| `i2c_slave_apb` | 377 | 240 | 16 | +4.595 ns / 185.01 MHz | +2.693 ns / 136.86 MHz |
| `serial_subsys_apb` | 2403 | 1410 | 84 | +1.975 ns / 124.61 MHz | +1.556 ns / 118.43 MHz |
| `serial_subsys_apb_safe` (`SERIAL_SAFE_FSM=1`) | 2512 | 1421 | 84 | +2.952 ns / 141.88 MHz | +1.560 ns / 118.48 MHz |

## 架构与协议说明

- 全系复用寄存输出 FWFT FIFO（[`rtl/common/sync_fifo.v`](rtl/common/sync_fifo.v)）、零等待寄存型 APB3 寄存器组（[`rtl/common/apb_reg_if.v`](rtl/common/apb_reg_if.v)，支持原子写 1 清零 `EVT_STAT[8:0]`），子系统顶层（[`rtl/serial_subsys_apb.v`](rtl/serial_subsys_apb.v)）共享单一复位同步桥 `rst_sync`。6 个状态机均采用汉明距离 2 独热码；定义 `` `SERIAL_SAFE_FSM `` 后锁定编码，任意非法状态 1 拍恢复至 `ST_IDLE`、安全释放总线并置位 `EVT_STAT[8]`（`fsm_err`）与 `IRQ_EN[8]`（即使 `en = 0` 同样生效）。
- UART 采用预装载 17 位减法计数器与 8 位 Bresenham 小数分频（`baud_frac[7:0]`，1/256 步进）；16 倍过采样三取二多数判决并提前拒绝假起始毛刺；支持奇偶校验、双停止位、内环回与 `!rx_busy` 门控 32 位接收空闲超时。
- SPI 支持全部 4 种 `(CPOL, CPHA)` 模式、8/32 位字宽、1–8 路片选、空 TX FIFO 跨拍 `cs_hold`、零间隙连续突发、从机仅下降沿触发进入、`CFG2` 全 32 位 `idle_fill` 下溢填充及参数化 `SETUP_MIN = 2*SYNC_STAGES + 1`。
- I2C 采用开漏分离引脚加一致性毛刺滤波，频率无关非对称 16 位 `{high_half, low_half}` 定时已在 50 / 100 / 200 MHz 下通过 NXP UM10204 断言检查（`low_half = round(t_LOW * F_clk / 2)`、`high_half = round(t_HIGH * F_clk / 2)`，下限钳位 `>= FB_LAT + 2`；100 MHz 预设：100 kHz `0x00FA_00FA`、400 kHz `0x0037_0046`、1 MHz `0x0016_001C`）。支持多主机时钟同步、全场景仲裁（发送位、延迟下拉及 `ST_START_A` ReSTART 与对端数据 `0` 冲突，符合 UM10204 §3.1.8）、`CTRL[5]` 9 脉冲 `bus_clear` 及从机可编程 `tsu_dat` 与 32 位看门狗。

## APB3 寄存器映射

在 `serial_subsys_apb` 中，`paddr[11:8]` 译码 `0x000` `uart_apb`（`0x5541_0200`）、`0x100` `spi_master_apb`（`0x5350_0200`）、`0x200` `spi_slave_apb`（`0x5353_0200`）、`0x300` `i2c_master_apb`（`0x4932_0200`）、`0x400` `i2c_slave_apb`（`0x4953_0200`）；未映射槽位（`>= 0x500`）返回 `prdata = 0` 且 `pslverr = 1`。

| 偏移 | 寄存器 | 访问 | 说明 |
|---|---|---|---|
| `0x00` | `IP_ID` | RO | 外设标识 |
| `0x04` | `CTRL` | RW / WO | `[0]` `en`、`[1]` `tx_flush`（WO）、`[2]` `rx_flush`（WO）、`[3]` `loopback`（UART/SPIM）、`[4]` `cs_hold` / `stop_on_nack` / `stretch_en`、`[5]` `bus_clear`（I2CM WO） |
| `0x08` | `CFG` | RW | UART `{baud_frac[7:0], 3'd0, stop2, parity_odd, parity_en, data_bits[1:0], baud_div[15:0]}`；SPIM `{10'd0, cs_sel[2:0], lsb, cpha, cpol, sclk_div[15:0]}`；SPIS `{29'd0, lsb, cpha, cpol}`；I2CM `{high_half[15:0], low_half[15:0]}`；I2CS `{16'd0, tsu_dat[7:0], 1'b0, own_addr[6:0]}` |
| `0x0C` | `STATUS` | RO | `[0]` `busy`（UART 为 `tx_busy`）、`[1]` `bus_busy`（I2CM）/ `rx_busy`（UART）、`[5:2]` FIFO 空满、`[9:6]` FIFO 将空/将满 |
| `0x10` | `EVT_STAT` | RW1C | `[0]` `xfer_done` / `rx_idle_to`、`[3:1]` `rx_udf`/`rx_ovf`/`tx_ovf`、`[7:4]` 协议粘滞事件、`[8]` `fsm_err` |
| `0x14` | `IRQ_EN` | RW | `[0]` `tx_empty`、`[1]` `tx_aempty`、`[2]` `rx_nempty`、`[3]` `rx_afull`、`[4]` `rx_full`、`[5]` `xfer_done`/`rx_to`、`[6]` `fifo_err`、`[7]` `proto_err`、`[8]` `fsm_err` |
| `0x18` | `IRQ_STAT` | RO | `{7'd0, irq_raw[8:0], 7'd0, irq_masked[8:0]}`（`irq = |irq_masked`） |
| `0x1C` | `FIFO_LVL` | RO | `{tx_count[15:0], rx_count[15:0]}` |
| `0x20` | `TX_DATA` | WO | 写入发送 FIFO（I2CM：`[12] nack_rd, [11] stop, [10] wr, [9] rd, [8] start, [7:0] data`） |
| `0x24` | `RX_DATA` | RO | 弹出接收 FIFO（空读返回 `0` 并锁存 `rx_udf`） |
| `0x28` | `TIMEOUT` | RW | 32 位周期看门狗（`0` 关闭） |
| `0x2C` | `CFG2` | RW | SPIS 下溢时发送的 32 位 `idle_fill` 字 |

## 接口时序

多主机 I2C 接线前可先查看下列仲裁时序。 [WaveJSON](docs/timing/src/i2c-restart-arb.json)

### I2C 多主机 ReSTART 仲裁

![I2C 主机 ReSTART 与对端数据 0 仲裁](docs/timing/svg/i2c-restart-arb.svg)

主机在 `ST_START_A` 释放 `scl_oe_n` 准备发送重复起始位（`in_txn = 1`）时，若检测到 `scl_f = 1` 且 `sda_f = 0`（`start_det = 0`，竞争主机正在发送数据位 `0`），第 5 拍立即置位 `restart_arb_lost`。第 6 拍主机发出 1 拍 `arb_lost_p`、置 `purge_txn` 清理同事务尾命令、清 `in_txn` 并退回 `ST_IDLE`，确保对端后续数据位 `1` 与 `STOP` 不受干扰。

## 仿真验证与快速运行

- Verilog-2001 静态检查：`iverilog -g2001 -Wall` 与 ModelSim `vlog -vlog01compat -lint` 在默认及 `SERIAL_SAFE_FSM` 双模式下均 0 错误 0 告警。
- ModelSim SE-64 10.5 UVM 1.2：50 / 100 / 200 MHz 与 8/32 位 SPI 共 13 组配置全部通过（`0 UVM_ERROR`、`0 UVM_FATAL`、`0` APB3/UM10204 SVA 违例）；零排除合并覆盖率达 100.0%（[`results/uvm_coverage_totals.txt`](results/uvm_coverage_totals.txt)、[`results/uvm_func_coverage.txt`](results/uvm_func_coverage.txt)）：语句 `922/922`、分支 `515/515`、FEC `112/112`、FSM 状态 `42/42`、功能覆盖仓 `113/113`、断言 `5/5`。
- Vivado UNISIM 门级网表 SEU：306/306 注入测试全部通过（[`results/seu_netlist_report.txt`](results/seu_netlist_report.txt)），涵盖全部 6 个状态机 294 组单比特穷举翻转（`en = 0/1`）及 12 组活跃传输 0-hot/2-hot 注入。

```powershell
powershell -ExecutionPolicy Bypass -File scripts/run_uvm.ps1
powershell -ExecutionPolicy Bypass -File scripts/run_synth.ps1
python scripts/render_timing.py
```

## 参考资料与开源许可

1. ARM, *AMBA 3 APB Protocol Specification v1.0 (IHI 0024B)*.
2. NXP Semiconductors, *I2C-bus Specification and User Manual (UM10204, Rev. 7.0)*.
3. Motorola, *M68HC11 Reference Manual — Serial Peripheral Interface (SPI)*.
4. C. E. Cummings, *"Clock Domain Crossing (CDC) Design & Verification Techniques Using SystemVerilog"*, SNUG Boston, 2008.

本项目采用 [MIT License](../../LICENSE) 开源协议。
