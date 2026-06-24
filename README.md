# FinalProject

这里是最终通信链路的集成工作区。当前策略是：先把发送端和接收端都按模块化方式写出来，每加一层都做 TX/RX 成对闭环验证。这样既方便现在直接确认“发送的信息能不能被接收端恢复”，也方便后续把发送端和接收端拆到两块板子上分别实现。

## 当前主线

现在已经完成并验证了三条逐层递进的仿真链路：

```text
1. TX 前端：
payload -> LDPC Encoder IP -> FIFO Generator IP -> 64QAM

2. LDPC/QAM 数字闭环：
payload -> LDPC Encoder IP -> FIFO Generator IP -> 64QAM
        -> soft decision -> LDPC Decoder IP -> payload

3. OFDM 帧结构闭环：
QAM -> pilot/null/preamble insertion
    -> preamble removal/pilot extraction -> QAM
```

完整数字闭环已经接通并通过仿真：

```text
payload
  -> LDPC Encoder IP
  -> FIFO Generator IP, 24bit to 6bit
  -> 64QAM mapper
  -> OFDM frame TX, insert pilots/nulls/preamble
  -> OFDM frame RX, remove preamble/extract data carriers
  -> 64QAM soft decision
  -> LDPC Decoder IP
  -> recovered payload
```

它还没有接入 IFFT、CP、同步、FFT、均衡和真实信道，所以它验证的是“帧结构层不会破坏当前可解码的数据流”。

## 文件说明

- `rtl/tx_frontend_ldpcip_ipfifo_qam.v`：真实 LDPC Encoder IP + FIFO Generator IP + 64QAM 映射的发送前端。
- `rtl/qam64_mapper_axis.v`：64QAM 映射，复数格式为 `{imag[15:0], real[15:0]}`。
- `rtl/qam64_soft_decision_axis.v`：64QAM 软判决，输出 6 个打包的 8bit 软信息。
- `rtl/ldpc_encoder_axis_ip_8to24.v`：LDPC Encoder IP 的 AXIS 适配器。
- `rtl/ldpc_decoder_axis_ip_48to8.v`：LDPC Decoder IP 的 AXIS 适配器。
- `rtl/axis_fifo_24_to_6_ip.v`：使用 Vivado `fifo_generator_0` 的 24bit 写入、6bit 读出 FIFO 适配器。
- `rtl/ldpc_qam_loopback.v`：不含 OFDM 帧结构的 LDPC/QAM 编解码闭环。
- `rtl/frame/*.v`：OFDM 帧结构 TX/RX 成对模块，包含导频、空子载波、前导码插入与移除。
- `rtl/ldpc_qam_frame_loopback.v`：本次新增的完整数字闭环，串起 LDPC、FIFO、QAM、OFDM frame TX/RX、软判决和 LDPC 解码。
- `sim/tb_tx_frontend_ldpcip_ipfifo_qam.v`：TX 前端自检。
- `sim/tb_ldpc_qam_loopback.v`：LDPC/QAM 编解码闭环自检。
- `sim/tb_ofdm_frame_loopback.v`：OFDM 帧结构 TX/RX 闭环自检。
- `sim/tb_ldpc_qam_frame_loopback.v`：本次新增的完整数字闭环自检。

## Vivado 仿真入口

### 已通过：TX 前端

Simulation Top:

```text
tb_tx_frontend_ldpcip_ipfifo_qam
```

预期关键输出：

```text
Observed QAM tlast at symbol 215
PASS: real LDPC IP + real FIFO IP produced 216 QAM symbols from one 81-byte block
```

### 已通过：LDPC/QAM 闭环

Simulation Top:

```text
tb_ldpc_qam_loopback
```

预期关键输出：

```text
Observed decoded tlast at byte 80
PASS: LDPC + FIFO + QAM + soft decision + LDPC decode recovered one 81-byte block
```

### 已通过：OFDM 帧结构闭环

Simulation Top:

```text
tb_ofdm_frame_loopback
```

预期关键输出：

```text
Observed extracted tlast at QAM symbol 215
PASS: OFDM frame TX/RX loopback preserved 216 QAM symbols
```

### 已通过：完整数字闭环

Simulation Top:

```text
tb_ldpc_qam_frame_loopback
```

已确认关键输出：

```text
Observed decoded tlast at byte 80
PASS: LDPC + FIFO + QAM + OFDM frame TX/RX + soft decision + LDPC decode recovered one 81-byte block
```

这说明导频、空子载波、前导码这一层加入完整链路后，接收端仍能恢复原始 81 字节 payload。

## Vivado 文件分类

加入 Vivado 时：

- `FinalProject/rtl/**/*.v` 加到 Design Sources。
- `FinalProject/sim/*.v` 加到 Simulation Sources。
- `ldpc_encoder`、`ldpc_decoder`、`fifo_generator_0` 是 Vivado IP，需要保留在当前工程里。

本次新增文件里：

- `FinalProject/rtl/ldpc_qam_frame_loopback.v` 是 Design Source。
- `FinalProject/sim/tb_ldpc_qam_frame_loopback.v` 是 Simulation Source。

## IP 名称要求

当前 RTL wrapper 直接实例化这些 IP 名称：

```text
ldpc_encoder
ldpc_decoder
fifo_generator_0
```

如果 Vivado 里 IP 组件名不同，需要改 wrapper 里的实例名，或者重新生成同名 IP。

## 后续顺序

接下来建议继续按 TX/RX 成对推进：

```text
1. 加 IFFT/CP TX 与 CP remove/FFT RX
2. 加简化信道或固定延迟通道
3. 加时间同步
4. 加频偏估计/补偿
5. 加信道估计与均衡
6. 拆分 TX-only 与 RX-only 顶层
7. 最后接 AD9361 硬件边界并准备上板
```

每一步都尽量保留两个验证层级：

```text
单层 TX/RX loopback
完整 payload-to-payload loopback
```

## 拆分与上板提醒

由于 LDPC Decoder 的 BRAM 占用很高，Encoder 和 Decoder 同时放在一套 bitstream 里可能会超过板子资源。后续应逐步准备两类顶层：

```text
TX-only top:
payload -> LDPC Encoder -> FIFO -> QAM -> OFDM TX -> IFFT/CP -> AD9361 TX

RX-only top:
AD9361 RX -> CP remove/FFT -> OFDM RX -> equalizer -> soft decision -> LDPC Decoder -> payload
```

拆分之前要把跨板/跨顶层接口固定下来：

- 复数数据格式：当前统一为 `{imag[15:0], real[15:0]}`。
- AXI4-Stream 的 `tlast` 含义：当前 81 字节 payload 块对应 216 个 QAM 符号。
- OFDM 帧结构：空子载波、导频、前导码位置。
- IFFT/FFT 的缩放、位宽增长和输出顺序。
- AD9361 时钟域、采样位宽、I/Q 顺序和异步 FIFO 策略。
