# Config_ip_fifo · 接口时序

[首页](../README_CN.md) · [English](TIMING_DIAGRAMS.md) · [架构](ARCHITECTURE_CN.md) · [回归记录](../results/axis_reset_summary.txt)

除注明外，`config_fifo` 两侧共用 `wclk`，状态流水关闭。`wr_ack` 确认写入。标准模式的 `valid` 表示读响应；FWFT 的 `valid` 表示队首当前可用。复位会清空队列。

**读图方法。** 逐拍图 Cn 表示第 n 个上升沿采样、寄存器更新前的值，最左刻度为第一格。Cn 引起的寄存器变化在 Cn+1 可见。示意图压缩时间，不表示电气限值。X 表示忽略或未指定，Z 为高阻。载荷与地址用十六进制，计数用十进制。

## 图表索引

- [FIFO-01 · 复位释放](#fifo-01)
- [FIFO-02 · 写请求与应答](#fifo-02)
- [FIFO-03 · 标准读出](#fifo-03)
- [FIFO-04 · 首字预取与保持](#fifo-04)
- [FIFO-05 · 标准读与 FWFT 对比](#fifo-05)
- [FIFO-06 · 同步读写并发](#fifo-06)
- [FIFO-07 · 跨域写入与读出](#fifo-07)
- [FIFO-08 · 写满、溢出与恢复](#fifo-08)
- [FIFO-09 · 空读与下溢](#fifo-09)
- [FIFO-10 · 阈值与状态流水](#fifo-10)
- [FIFO-11 · 拼宽与拆窄](#fifo-11)
- [FIFO-12 · AXIS 反压与侧带保持](#fifo-12)
- [FIFO-13 · AXIS S 端同步复位与 M 端保持](#fifo-13)

## FIFO-01

**复位释放（无 RDC 同步复位桥）** · 逐拍仿真 · [WaveJSON](timing/src/fifo-01.json) · [SVG](timing/svg/fifo-01.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4 · FWFT_MODE=0 · SYNC_STAGES=2`

![FIFO-01 · 复位释放](timing/svg/fifo-01.svg)

C2 前释放复位，脉冲捕获器（`CATCH_STAGES=2`）与同步器（`SYNC_STAGES=2`）在 C2–C5 保持 `wr_rst_busy=1`、`full=1`，使复位的断言与释放均严格同步于 `posedge wclk`（零 RDC、零 Vivado BRAM `REQP-1839`）。C6 为首个可写上升沿，C7 返回 `wr_ack=1` 且 `empty=0`。同步模式读写侧共用 `wclk` 和 `wrst_n`。

## FIFO-02

**写请求与应答** · 逐拍仿真 · [WaveJSON](timing/src/fifo-02.json) · [SVG](timing/svg/fifo-02.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4 · FWFT_MODE=0`

![FIFO-02 · 写请求与应答](timing/svg/fifo-02.svg)

C5–C8 依次写入 11、22、33、44。C9 虽然 full 已经为高，wr_ack 仍确认上一拍成功写入 44。

## FIFO-03

**标准读出** · 逐拍仿真 · [WaveJSON](timing/src/fifo-03.json) · [SVG](timing/svg/fifo-03.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4 · FWFT_MODE=0`

![FIFO-03 · 标准读出](timing/svg/fifo-03.svg)

C10–C13 的读请求在下一拍依次返回 11 至 44。C14 的 empty 和 valid 同时为高，应接收最后一个响应，不能再申请新数据。

## FIFO-04

**首字预取与保持** · 逐拍仿真 · [WaveJSON](timing/src/fifo-04.json) · [SVG](timing/svg/fifo-04.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4 · FWFT_MODE=1`

![FIFO-04 · 首字预取与保持](timing/svg/fifo-04.svg)

C5 写首字，C8 预取后的 11 已可见，无需先给读请求。C10 消费前一直保持。不能仅凭非零计数判断可读。

## FIFO-05

**标准读与 FWFT 对比** · 逐拍仿真 · [WaveJSON](timing/src/fifo-05.json) · [SVG](timing/svg/fifo-05.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4`

![FIFO-05 · 标准读与 FWFT 对比](timing/svg/fifo-05.svg)

同一组请求从 C10 开始。标准模式在 C11 返回 11；FWFT 在 C10 已消费 11。C14 故意多读一次，两种模式都拒绝并在 C15 报下溢。

## FIFO-06

**同步读写并发** · 逐拍仿真 · [WaveJSON](timing/src/fifo-06.json) · [SVG](timing/svg/fifo-06.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4 · FWFT_MODE=0`

![FIFO-06 · 同步读写并发](timing/svg/fifo-06.svg)

C11 同时写入 77、请求读取 22。C12 占用仍为 3。原有数据先出队，最后才是 77。

## FIFO-07

**跨域写入与读出** · 双时钟仿真 · [WaveJSON](timing/src/fifo-07.json) · [SVG](timing/svg/fifo-07.svg)

`FIFO_ASYNC=1 · FWFT_MODE=0 · SYNC_STAGES=2 · 8→8`

![FIFO-07 · 跨域写入与读出](timing/svg/fifo-07.svg)

每格 5 ns，从 40 ns 开始，显示各沿后稳定电平。55 ns 写入，110 ns 读时钟沿后可见；150 ns 读取，175 ns 写时钟沿后写侧计数归零。仅画计数最低位，跨域可见延迟随时钟相位变化。

## FIFO-08

**写满、溢出与恢复** · 逐拍仿真 · [WaveJSON](timing/src/fifo-08.json) · [SVG](timing/svg/fifo-08.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4 · FWFT_MODE=0`

![FIFO-08 · 写满、溢出与恢复](timing/svg/fifo-08.svg)

C9 的 55 被拒，C10 报溢出。读操作释放空间后 C11 可写入 77。被拒绝的字不会由 FIFO 自动重试。

## FIFO-09

**空读与下溢** · 逐拍仿真 · [WaveJSON](timing/src/fifo-09.json) · [SVG](timing/svg/fifo-09.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4 · FWFT_MODE=0`

![FIFO-09 · 空读与下溢](timing/svg/fifo-09.svg)

C14 最后一个有效响应返回时又尝试空读，C15 报下溢而不会产生新字。valid 为低时不要使用 dout。

## FIFO-10

**阈值与状态流水** · 逐拍仿真 · [WaveJSON](timing/src/fifo-10.json) · [SVG](timing/svg/fifo-10.svg)

`FIFO_ASYNC=0 · 8→8 · WRITE_DEPTH=4 · FWFT_MODE=0 · PROG_FULL_THRESH=3 · PROG_EMPTY_THRESH=1`

![FIFO-10 · 阈值与状态流水](timing/svg/fifo-10.svg)

HIGH_PERFORMANCE 将计数和阈值推迟一拍，prog_full 分别在 C8、C9 拉高。两种配置的 full 一致，读写准入看 empty/full 而非延迟计数。

## FIFO-11

**拼宽与拆窄** · 逐拍仿真 · [WaveJSON](timing/src/fifo-11.json) · [SVG](timing/svg/fifo-11.svg)

`FIFO_ASYNC=0 · FWFT_MODE=0 · FIRST_WORD_MSB=1`

![FIFO-11 · 拼宽与拆窄](timing/svg/fifo-11.svg)

上图四字节组成 11223344，不足整组不可读。下图宽字先返回 11。FIRST_WORD_MSB=0 时两种顺序均反转。读空后多余请求被拒。

## FIFO-12

**AXIS 反压与侧带保持** · 逐拍仿真 · [WaveJSON](timing/src/fifo-12.json) · [SVG](timing/svg/fifo-12.svg)

`FIFO_ASYNC=0 · DATA_WIDTH=16 · DEPTH=4`

![FIFO-12 · AXIS 反压与侧带保持](timing/svg/fifo-12.svg)

C5 接收尾拍，TKEEP=01、TUSER=1，只有低字节有效。C8 起四项输出共同保持，C11 完成握手。

## FIFO-13

**AXIS S 端同步复位与 M 端保持** · 逐拍仿真 · [WaveJSON](timing/src/fifo-13.json) · [SVG](timing/svg/fifo-13.svg)

`FIFO_ASYNC=0 · DATA_WIDTH=16 · DEPTH=4 · SYNC_STAGES=2`

![FIFO-13 · AXIS S 端同步复位与 M 端保持](timing/svg/fifo-13.svg)

队列中存有 3 拍数据（`00A1`、`00B2`、`00C3`），`00A1` 已呈现在 M 端且 `m_axis_tready=0`。C2 前单独拉低 `s_axis_aresetn`，经同步复位桥传播：C4 拍 `rd_busy` 同步置高且 `s_axis_tready` 同步拉低（对 `m_axis_tvalid`/`m_axis_tdata` 零异步 RDC）；C5 拍 `ram_pending` 与内核计数同步清零（`rd_data_count=1`）。已呈现的 `00A1` 保持稳定，并在 C9 拍 `m_axis_tready=1` 时顺利完成握手，即使此时 `s_axis_aresetn` 仍保持低电平。

## 编辑与重新渲染

可用 WaveDrom Editor 打开任一[源文件](timing/src/)，保存为不含注释的标准 JSON。在仓库根目录执行以下命令生成白底独立 SVG。需要 Python 3.9+、可信的 Windows WaveDrom Editor 3.5.0（内含 JS）和 Chrome 或 Edge。自定义浏览器路径用 `WAVEDROM_BROWSER` 指定，不需要 npm 安装。

```powershell
.\scripts\render_timing.ps1 -Editor 'C:\Tools\WaveDrom\wavedrom-editor.exe'
```

将示例路径换成本机程序路径。修改后同时保存 JSON 与 SVG。脚本仅重绘图形，不会自动运行 RTL 仿真或改写图注。
