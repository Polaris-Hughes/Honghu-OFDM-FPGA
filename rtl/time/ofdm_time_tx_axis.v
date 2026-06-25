`timescale 1ns / 1ps

// Frequency-domain 256-bin OFDM symbol -> time-domain OFDM symbol with CP.
module ofdm_time_tx_axis (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [31:0] s_axis_freq_tdata,
    input  wire        s_axis_freq_tvalid,
    output wire        s_axis_freq_tready,
    input  wire        s_axis_freq_tlast,

    output wire [31:0] m_axis_time_tdata,
    output wire        m_axis_time_tvalid,
    input  wire        m_axis_time_tready,
    output wire        m_axis_time_tlast
);

    wire [31:0] ifftshift_tdata;
    wire        ifftshift_tvalid;
    wire        ifftshift_tready;
    wire        ifftshift_tlast;

    wire [31:0] ifft_tdata;
    wire        ifft_tvalid;
    wire        ifft_tready;
    wire        ifft_tlast;

    fftshift_256 u_ifftshift (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(s_axis_freq_tdata),
        .s_axis_tvalid(s_axis_freq_tvalid),
        .s_axis_tready(s_axis_freq_tready),
        .s_axis_tlast(s_axis_freq_tlast),
        .m_axis_tdata(ifftshift_tdata),
        .m_axis_tvalid(ifftshift_tvalid),
        .m_axis_tready(ifftshift_tready),
        .m_axis_tlast(ifftshift_tlast)
    );

    ifft_cp_wrapper_axis u_ifft_cp (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(ifftshift_tdata),
        .s_axis_tvalid(ifftshift_tvalid),
        .s_axis_tready(ifftshift_tready),
        .s_axis_tlast(ifftshift_tlast),
        .m_axis_tdata(ifft_tdata),
        .m_axis_tvalid(ifft_tvalid),
        .m_axis_tready(ifft_tready),
        .m_axis_tlast(ifft_tlast)
    );

    cp_insert_axis #(
        .DATA_WIDTH(32),
        .FFT_LEN(256),
        .CP_LEN(16)
    ) u_cp_insert (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(ifft_tdata),
        .s_axis_tvalid(ifft_tvalid),
        .s_axis_tready(ifft_tready),
        .s_axis_tlast(ifft_tlast),
        .m_axis_tdata(m_axis_time_tdata),
        .m_axis_tvalid(m_axis_time_tvalid),
        .m_axis_tready(m_axis_time_tready),
        .m_axis_tlast(m_axis_time_tlast)
    );

endmodule
