# Vivado 中如何核验通信处理是否正确

Vivado 更擅长看数字时序和握手，MATLAB 更擅长看星座图、频谱、EVM、BER。
因此建议采用“Vivado 产出数据，MATLAB/Python 画图核验”的流程。

## Vivado 里直接适合看的内容

- `tvalid/tready/tlast` 是否符合 AXI4-Stream 规则。
- FIFO 是否过载或欠载。
- 每一级模块是否丢数、重复数。
- 定点数是否溢出、饱和或截断。
- FFT IP 的配置通道、输入输出握手是否正确。
- 关键计数器是否和包长、符号长一致。

## 星座图怎么核验

在 testbench 中把 QAM 输出写成文本：

```verilog
integer fd;

initial begin
    fd = $fopen("qam_symbols.txt", "w");
end

always @(posedge clk) begin
    if (m_axis_qam_tvalid && m_axis_qam_tready) begin
        $fwrite(fd, "%0d %0d\n",
                $signed(m_axis_qam_tdata[15:0]),
                $signed(m_axis_qam_tdata[31:16]));
    end
end
```

然后用 MATLAB 画：

```matlab
x = load("qam_symbols.txt");
scatter(x(:,1), x(:,2), ".");
axis equal;
grid on;
xlabel("Real");
ylabel("Imag");
title("64QAM Constellation");
```

本项目也提供了一个脚本：

```text
FinalProject/matlab/plot_qam_symbols.m
```

把 Vivado 仿真生成的 `qam_symbols.txt` 放在 MATLAB 当前目录，或在脚本中把
`qam_file` 改成绝对路径，然后运行即可。

## 频域图怎么核验

如果要看 FFT 后的频域子载波，也用同样方法把 `{real, imag}` 输出到文本。

```matlab
x = load("fft_bins.txt");
z = x(:,1) + 1j*x(:,2);
plot(abs(z));
grid on;
xlabel("Subcarrier Index");
ylabel("Magnitude");
title("FFT Output Magnitude");
```

## 推荐核验层次

1. 单模块波形核验：先看握手、计数器、边界。
2. 单模块数据核验：把输出写成 txt，MATLAB/Python 对照理论值。
3. 子系统核验：例如 LDPC + FIFO + QAM 输出星座点。
4. 完整链路核验：统计 BER/EVM/SNR。
5. 上板核验：用 ILA 抓关键 AXIS 和复数样本，再导出 CSV 分析。

## 注意事项

- Vivado 波形中看到的是定点整数，不是自动带小数点的真实物理量。
- 所有画图前都要确认 Q 格式和复数顺序。
- 如果是 Xilinx 复数 IP，通常采用 `{imag, real}`。
- `tlast` 对画图很重要，它决定哪些点属于同一个 OFDM 符号或同一帧。
