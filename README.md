# FinalProject

这里是最终通信链路的集成工作区。当前策略是：先把发送端和接收端都按模块化方式写出来，每加一层都做 TX/RX 成对闭环验证。这样既方便现在直接确认“发送的信息能不能被接收端恢复”，也方便后续把发送端和接收端拆到两块板子上分别实现。

## 当前主线

### 已完成部分

- 分层接口已经建立完成  
	- `payload -> LDPC -> FIFO -> QAM`  
	- `QAM -> OFDM frame TX/RX -> QAM`  
	- `QAM -> OFDM PHY TX/RX -> QAM`

- 发送端前端已经打通  
	- `payload -> LDPC Encoder IP -> FIFO Generator IP -> 64QAM`

- LDPC/QAM 数字闭环已经打通  
	- `payload -> LDPC Encoder IP -> FIFO Generator IP -> 64QAM`
	- `64QAM -> soft decision -> LDPC Decoder IP -> payload`

- OFDM 帧结构闭环已经打通  
	- `QAM -> pilot/null/preamble insertion`
	- `preamble removal/pilot extraction -> QAM`

- OFDM 时域链已经打通  
	- `256 频域 bins -> fftshift -> IFFT + CP -> CP remove + FFT -> fftshift -> 256 频域 bins`
	- 零输入与非零 pattern 输入都已通过

- 完整 OFDM PHY 数字闭环已经打通  
	- `payload`
	- `    -> LDPC Encoder IP`
	- `    -> FIFO Generator IP, 24bit to 6bit`
	- `    -> 64QAM mapper`
	- `    -> pilot/null insertion`
	- `    -> IFFT + CP`
	- `    -> time-domain preamble insertion`
	- `    -> time-domain preamble removal`
	- `    -> CP remove + FFT`
	- `    -> pilot/null extraction`
	- `    -> 64QAM soft decision`
	- `    -> LDPC Decoder IP`
	- `    -> recovered payload`

- 当前最重要的阶段性结论  
	- 从 payload 发出，到经过 LDPC、位宽变换、QAM、OFDM PHY，再回到软判决和 LDPC 解码，整条数字基带链已经能闭环恢复原始 81 字节数据
	- 当前 `preamble` 模块是按时域前导来放置的，不能和频域 256-bin 数据混在同一层做 IFFT

### 未完成部分

- 简化信道层  
	- 固定延迟
	- 固定增益/衰减
	- 可控噪声
	- 固定相位旋转或频偏

- 接收端同步链路  
	- 帧起始检测
	- 时间同步
	- 频偏估计与补偿

- 真实接收处理增强  
	- 信道估计
	- 均衡
	- 更贴近实际链路的软判决标定

- 工程拆分与上板准备  
	- TX-only 顶层
	- RX-only 顶层
	- AD9361 硬件边界接口
	- 跨时钟域与板间接口固定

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
- `rtl/time/*.v`：OFDM 时域 TX/RX 成对模块，包含 `fftshift`、IFFT+CP、CP 去除、FFT。
- `rtl/ofdm_phy_tx_axis.v`：频域导频插入后进入 IFFT/CP，再插入时域前导码。
- `rtl/ofdm_phy_rx_axis.v`：先去除时域前导码，再做 CP 去除/FFT，最后提取数据子载波。
- `rtl/ofdm_phy_loopback.v`：OFDM PHY 成对 loopback。
- `rtl/ldpc_qam_phy_loopback.v`：串起 LDPC、QAM、OFDM PHY TX/RX、软判决和 LDPC 解码的完整闭环。
- `sim/tb_tx_frontend_ldpcip_ipfifo_qam.v`：TX 前端自检。
- `sim/tb_ldpc_qam_loopback.v`：LDPC/QAM 编解码闭环自检。
- `sim/tb_ofdm_frame_loopback.v`：OFDM 帧结构 TX/RX 闭环自检。
- `sim/tb_ldpc_qam_frame_loopback.v`：本次新增的完整数字闭环自检。
- `sim/tb_ofdm_time_loopback_zero.v`：OFDM 时域链自检，先验证零向量经过 IFFT/CP/FFT 后仍为零。
- `sim/tb_ofdm_time_loopback_pattern.v`：OFDM 时域链 pattern 自检，验证非零频域输入经过 IFFT/CP/FFT 后仍能恢复。
- `sim/tb_ofdm_phy_loopback.v`：OFDM PHY 闭环自检，验证导频、前导、IFFT/FFT、CP 全部接入后 QAM 符号仍可恢复。
- `sim/tb_ldpc_qam_phy_loopback.v`：加入 IFFT/CP 与 FFT/CP-remove 后的完整闭环自检。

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

### 已通过：OFDM 时域链（零输入）

Simulation Top:

```text
tb_ofdm_time_loopback_zero
```

预期关键输出：

```text
PASS: OFDM time-domain loopback preserved one zero 256-bin symbol
```

这一步先验证：

```text
256 频域 bins
  -> fftshift -> IFFT + CP -> CP remove + FFT -> fftshift
  -> 256 频域 bins
```

至少在零向量输入下，时域链本身不会引入错误数据或丢失 `tlast`。

### 已通过：OFDM 时域链（pattern 输入）

Simulation Top:

```text
tb_ofdm_time_loopback_pattern
```

预期关键输出：

```text
PASS: OFDM time-domain loopback preserved one patterned 256-bin symbol within quantization tolerance
```

这一步比零输入更严格，用实际非零频域 pattern 去验证 `fftshift -> IFFT/CP -> CP remove/FFT -> fftshift` 的数据路径和缩放是否一致。

### 已通过：完整 OFDM PHY 数字闭环

Simulation Top:

```text
tb_ldpc_qam_phy_loopback
```

预期关键输出：

```text
Observed decoded tlast at byte 80
PASS: LDPC + FIFO + QAM + OFDM PHY TX/RX + soft decision + LDPC decode recovered one 81-byte block
```

本地 batch 仿真也已经可直接运行，脚本位置为：

```text
FinalProject/scripts/run_xsim.ps1
```

例如：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\run_xsim.ps1 tb_ldpc_qam_phy_loopback
```

如果 batch 和 Vivado GUI 的工程内容一致，看到上面两行输出，就表示当前完整 PHY 数字闭环通过。

## Vivado 文件分类

加入 Vivado 时：

- `FinalProject/rtl/**/*.v` 加到 Design Sources。
- `FinalProject/sim/*.v` 加到 Simulation Sources。
- `ldpc_encoder`、`ldpc_decoder`、`fifo_generator_0` 是 Vivado IP，需要保留在当前工程里。

本次新增文件里：

- `FinalProject/rtl/ldpc_qam_frame_loopback.v` 是 Design Source。
- `FinalProject/sim/tb_ldpc_qam_frame_loopback.v` 是 Simulation Source。
- `FinalProject/rtl/ofdm_phy_*.v`、`FinalProject/rtl/time/*.v` 是 Design Sources。
- `FinalProject/sim/tb_ofdm_time_loopback_*.v`、`FinalProject/sim/tb_ofdm_phy_loopback.v`、`FinalProject/sim/tb_ldpc_qam_phy_loopback.v` 是 Simulation Sources。

## IP 名称要求

当前 RTL wrapper 直接实例化这些 IP 名称：

```text
ldpc_encoder
ldpc_decoder
fifo_generator_0
xfft_0
xfft_1
```

如果 Vivado 里 IP 组件名不同，需要改 wrapper 里的实例名，或者重新生成同名 IP。

其中新的 FFT 相关 IP 约定是：

```text
xfft_0 : IFFT + cyclic prefix
xfft_1 : FFT
```

推荐直接按 `project_4_FFT` 里的设置重新创建，组件名保持一致。

## 后续顺序

接下来建议继续按 TX/RX 成对推进：

```text
1. 加简化信道或固定延迟通道
2. 加时间同步
3. 加频偏估计/补偿
4. 加信道估计与均衡
5. 拆分 TX-only 与 RX-only 顶层
6. 最后接 AD9361 硬件边界并准备上板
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
