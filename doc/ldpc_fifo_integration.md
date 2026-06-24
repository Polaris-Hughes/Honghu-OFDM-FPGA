# LDPC 与 FIFO 接入记录

## 当前结论

真实 FIFO 可以先接入。`project_2_FIFO` 中已有的 `fifo_generator_0` 配置为：

- Native interface
- Common clock
- Input width: 24
- Output width: 6
- First Word Fall Through

因此它适合替换我们之前写的纯 RTL `axis_width_24_to_6`。

真实 LDPC 需要包一层适配器。现有 `project_2_FIFO` 的 `ldpc_encoder` IP
虽然 AXI 数据端口实际是：

- `s_axis_din_tdata[127:0]`
- `m_axis_dout_tdata[127:0]`

这和文档里“输入输出 8bit/24bit”的直觉不同。因此不能直接把 payload byte 接到
LDPC IP 再把输出接 FIFO，需要先确认：

- LDPC IP 的 `s_axis_ctrl_tdata` 字段配置。
- 输入 payload 如何打包进 128bit。
- 输出 128bit 中哪些 byte 是有效编码结果。
- `m_axis_dout_tlast` 与 code block 边界如何对应。
但是它配置为 `DIN_Words=1`、`DOUT_Words=3`，因此集成时可以按：

```text
8bit input byte -> ldpc_encoder -> low 24bit encoded output
```

来处理。新增 `ldpc_encoder_axis_ip_8to24.v` 就是这个适配层。

## 新增真实 FIFO 版本

新增文件：

- `rtl/axis_fifo_24_to_6_ip.v`
- `rtl/tx_frontend_ldpc_ipfifo_qam.v`
- `sim/tb_tx_frontend_ldpc_ipfifo_qam.v`
- `rtl/ldpc_encoder_axis_ip_8to24.v`
- `rtl/tx_frontend_ldpcip_ipfifo_qam.v`
- `sim/tb_tx_frontend_ldpcip_ipfifo_qam.v`

其中 `tx_frontend_ldpc_ipfifo_qam` 结构为：

```text
payload byte
  -> LDPC stub
  -> fifo_generator_0 wrapper
  -> 64QAM mapper
```

## Vivado 中如何跑真实 FIFO 版本

Design Sources 需要额外加入：

```text
FinalProject/rtl/axis_fifo_24_to_6_ip.v
FinalProject/rtl/tx_frontend_ldpc_ipfifo_qam.v
```

并加入现有 FIFO IP，推荐添加 `.xci`：

```text
project_2_FIFO/project_FIFO.srcs/sources_1/ip/fifo_generator_0/fifo_generator_0.xci
```

Simulation Sources 加入：

```text
FinalProject/sim/tb_tx_frontend_ldpc_ipfifo_qam.v
```

仿真顶层：

```text
tb_tx_frontend_ldpc_ipfifo_qam
```

预期输出：

```text
PASS: TX frontend with real FIFO IP emitted and checked 8 QAM symbols
```

## 真实 LDPC + 真实 FIFO 版本

新增结构：

```text
payload byte
  -> ldpc_encoder_axis_ip_8to24
  -> fifo_generator_0 wrapper
  -> 64QAM mapper
```

Design Sources 需要加入：

```text
FinalProject/rtl/ldpc_encoder_axis_ip_8to24.v
FinalProject/rtl/tx_frontend_ldpcip_ipfifo_qam.v
```

并加入 `project_2_FIFO` 的 LDPC Encoder IP。注意应使用 `project_2_FIFO` 中的
`ldpc_encoder.xci`，因为它配置为 `DOUT_Words=3`：

```text
project_2_FIFO/project_FIFO.srcs/sources_1/ip/ldpc_encoder/ldpc_encoder.xci
```

Simulation Sources 加入：

```text
FinalProject/sim/tb_tx_frontend_ldpcip_ipfifo_qam.v
```

仿真顶层：

```text
tb_tx_frontend_ldpcip_ipfifo_qam
```

预期输出：

```text
Observed QAM tlast at symbol 215
PASS: real LDPC IP + real FIFO IP produced 216 QAM symbols from one 81-byte block
```
