# laniakea-fpga-ips

[English](README.md) · [中文](README_CN.md) · [MIT](LICENSE)

纯可综合 Verilog-2001 编写的 FPGA IP 合集，包含同步/异步 FIFO、APB3 串行外设子系统（UART / SPI / I2C）以及双引擎连续流 FFT/IFFT。每个 IP 子目录均独立完备，附带可综合 RTL、时序约束、WaveDrom 接口时序图、零许可开源 Icarus Verilog 回归、ModelSim UVM 1.2 验证平台与 Vivado 2022.2 Artix-7 实测对照。

## IP 目录总览

| IP 模块 | 目录入口 | 顶层与核心特性 | Artix-7 实测参考（`xc7a35t` / `xc7a200t`） | 验证与签核 | 接口时序图 |
|---|---|---|---|---|---|
| **Config FIFO** | [`ip/fifo/`](ip/fifo/README_CN.md) | `config_fifo`、`config_fifo_axis`（同步/异步、标准/FWFT、1:1–1:8 变宽、BRAM/LUTRAM） | 128 LUT / 188 FF / 0.5 BRAM @ 186.1 MHz（`HP=1` 206.2 MHz，`32x512` FWFT）；布局布线 WNS `+2.106 ns` | 34/34 UVM 1.2（`HP=0/1`）、224 组 Icarus 矩阵、8 组 AXIS 复位/RDC 压测、0 BRAM `REQP-1839`、35T 实板工程 | [13 张 WaveDrom](ip/fifo/docs/TIMING_DIAGRAMS_CN.md) |
| **UART / SPI / I2C** | [`ip/serial/`](ip/serial/README_CN.md) | `uart_apb`、`spi_master_apb`、`spi_slave_apb`、`i2c_master_apb`、`i2c_slave_apb`、`serial_subsys_apb`（APB3、`` `SERIAL_SAFE_FSM ``） | 子系统：2403 LUT / 1410 FF @ 124.6 MHz（`SAFE` 141.9 MHz）；0 BRAM / DSP / Latch / Meth | 13/13 UVM 1.2（语句/分支/FEC/FSM/覆盖率/断言全 100%）、306/306 Vivado UNISIM 门级网表 SEU | [1 张 WaveDrom](ip/serial/README_CN.md#接口时序) |
| **Config FFT/IFFT** | [`ip/fft/`](ip/fft/README_CN.md) | `fft_axis_top`（`P=1` R2²SDF 与 `P=2,4,8` SSR MDC，`N=128..2048`，非缩放与 `1/N` 缩放，AXI4-Stream） | `35T` `P=1 N=128`：2452 LUT / 6 DSP @ **205.4 MHz** 布局布线；`200T` `P=8 N=2048` 缩放：16028 LUT / 60 DSP @ **152.6 MHz** 布局布线 | 14/14 开源 Icarus（84 帧）、18/18 UVM 1.2（370 帧，0-LSB 逐比特一致，100% 覆盖）、8 组三方正交对照 | [8 张 WaveDrom](ip/fft/docs/TIMING_DIAGRAMS_CN.md) |

## 目录结构

```text
laniakea-fpga-ips/
├── ip/
│   ├── fifo/     # 可配置同步/异步 FIFO + AXI4-Stream 封装（13 张 WaveDrom SVG + 35T 实板）
│   ├── serial/   # 严格 Verilog-2001 APB3 UART/SPI/I2C 子系统 + SEU 加固（306 组 UNISIM SEU）
│   └── fft/      # 双引擎连续流 FFT/IFFT + 8 组 Vivado XFFT / MATLAB HDL Coder 正交对照
├── .github/workflows/ci.yml
├── README.md
├── README_CN.md
└── LICENSE
```

各 IP 子目录均保持路径自洽：所有 Python、PowerShell 及 Vivado Tcl 脚本均以自身目录为基准定位，可直接在 `ip/fifo/`、`ip/serial/` 或 `ip/fft/` 下独立运行。

## 零许可开源快速验证（Icarus Verilog + Python）

三个 IP 均开箱支持免商业许可的开源检查（同步接入 [`.github/workflows/ci.yml`](.github/workflows/ci.yml) GitHub Actions CI）：

```powershell
# 1. FIFO：224 组最小深度矩阵、FWFT 状态图模型及 8 组独立 AXIS 复位/RDC 校验
python ip/fifo/scripts/run_matrix.py
python ip/fifo/scripts/run_axis_reset.py

# 2. 串行外设（UART / SPI / I2C）：默认与 SERIAL_SAFE_FSM 双模式严格 Verilog-2001 Lint
iverilog -g2001 -Wall -I ip/serial/rtl/common -s serial_subsys_apb -o build_ser.vvp (Get-ChildItem ip/serial/rtl -Recurse -Filter *.v | ForEach-Object FullName)

# 3. FFT/IFFT：静态旋转因子 ROM 0-ULP 校验及 14 组 Icarus + NumPy 回归（84 帧）
python ip/fft/scripts/gen_twiddle_rom.py --check
python ip/fft/scripts/run_oss_sim.py
```

完整的 ModelSim UVM 1.2 回归、Vivado 2022.2 综合/布局布线、UNISIM 门级 SEU 及离线 WaveDrom 渲染步骤，请参阅各 IP 独立手册：[`ip/fifo/`](ip/fifo/README_CN.md) · [`ip/serial/`](ip/serial/README_CN.md) · [`ip/fft/`](ip/fft/README_CN.md)。

本项目采用 [MIT License](LICENSE) 开源协议。
