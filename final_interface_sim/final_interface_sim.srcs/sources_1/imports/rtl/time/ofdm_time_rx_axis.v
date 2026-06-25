`timescale 1ns / 1ps

// Time-domain OFDM symbol with CP -> frequency-domain 256-bin OFDM symbol.
module ofdm_time_rx_axis (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [31:0] s_axis_time_tdata,
    input  wire        s_axis_time_tvalid,
    output wire        s_axis_time_tready,
    input  wire        s_axis_time_tlast,

    output wire [31:0] m_axis_freq_tdata,
    output wire        m_axis_freq_tvalid,
    input  wire        m_axis_freq_tready,
    output wire        m_axis_freq_tlast
);

    wire [31:0] cp_removed_tdata;
    wire        cp_removed_tvalid;
    wire        cp_removed_tready;
    wire        cp_removed_tlast;

    wire [31:0] fft_tdata;
    wire        fft_tvalid;
    wire        fft_tready;
    wire        fft_tlast;

    cp_remove_axis #(
        .DATA_WIDTH(32),
        .FFT_LEN(256),
        .CP_LEN(16)
    ) u_cp_remove (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(s_axis_time_tdata),
        .s_axis_tvalid(s_axis_time_tvalid),
        .s_axis_tready(s_axis_time_tready),
        .m_axis_tdata(cp_removed_tdata),
        .m_axis_tvalid(cp_removed_tvalid),
        .m_axis_tready(cp_removed_tready),
        .m_axis_tlast(cp_removed_tlast)
    );

    fft_wrapper_axis u_fft (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(cp_removed_tdata),
        .s_axis_tvalid(cp_removed_tvalid),
        .s_axis_tready(cp_removed_tready),
        .s_axis_tlast(cp_removed_tlast),
        .m_axis_tdata(fft_tdata),
        .m_axis_tvalid(fft_tvalid),
        .m_axis_tready(fft_tready),
        .m_axis_tlast(fft_tlast)
    );

    fftshift_256 u_fftshift (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(fft_tdata),
        .s_axis_tvalid(fft_tvalid),
        .s_axis_tready(fft_tready),
        .s_axis_tlast(fft_tlast),
        .m_axis_tdata(m_axis_freq_tdata),
        .m_axis_tvalid(m_axis_freq_tvalid),
        .m_axis_tready(m_axis_freq_tready),
        .m_axis_tlast(m_axis_freq_tlast)
    );

endmodule
