`timescale 1ns / 1ps

// QAM data -> pilot/null insertion in frequency domain -> IFFT/CP in time
// domain -> preamble insertion in time domain.
module ofdm_phy_tx_axis (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [31:0] s_axis_qam_tdata,
    input  wire        s_axis_qam_tvalid,
    output wire        s_axis_qam_tready,
    input  wire        s_axis_qam_tlast,

    output wire [31:0] m_axis_time_tdata,
    output wire        m_axis_time_tvalid,
    input  wire        m_axis_time_tready,
    output wire        m_axis_time_tlast
);

    wire [31:0] bins_tdata;
    wire        bins_tvalid;
    wire        bins_tready;
    wire        bins_tlast;

    wire [31:0] scaled_bins_tdata;
    wire        scaled_bins_tvalid;
    wire        scaled_bins_tready;
    wire        scaled_bins_tlast;

    wire [31:0] time_sym_tdata;
    wire        time_sym_tvalid;
    wire        time_sym_tready;
    wire        time_sym_tlast;

    ofdm_pilot_insert_axis u_pilot_insert (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(s_axis_qam_tdata),
        .s_axis_tvalid(s_axis_qam_tvalid),
        .s_axis_tready(s_axis_qam_tready),
        .s_axis_tlast(s_axis_qam_tlast),
        .m_axis_tdata(bins_tdata),
        .m_axis_tvalid(bins_tvalid),
        .m_axis_tready(bins_tready),
        .m_axis_tlast(bins_tlast)
    );

    complex_gain_shift_axis #(
        .SHIFT(-3)
    ) u_tx_ifft_prescale (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(bins_tdata),
        .s_axis_tvalid(bins_tvalid),
        .s_axis_tready(bins_tready),
        .s_axis_tlast(bins_tlast),
        .m_axis_tdata(scaled_bins_tdata),
        .m_axis_tvalid(scaled_bins_tvalid),
        .m_axis_tready(scaled_bins_tready),
        .m_axis_tlast(scaled_bins_tlast)
    );

    ofdm_time_tx_axis u_time_tx (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_freq_tdata(scaled_bins_tdata),
        .s_axis_freq_tvalid(scaled_bins_tvalid),
        .s_axis_freq_tready(scaled_bins_tready),
        .s_axis_freq_tlast(scaled_bins_tlast),
        .m_axis_time_tdata(time_sym_tdata),
        .m_axis_time_tvalid(time_sym_tvalid),
        .m_axis_time_tready(time_sym_tready),
        .m_axis_time_tlast(time_sym_tlast)
    );

    ofdm_preamble_insert_axis u_preamble_insert (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(time_sym_tdata),
        .s_axis_tvalid(time_sym_tvalid),
        .s_axis_tready(time_sym_tready),
        .s_axis_tlast(time_sym_tlast),
        .m_axis_tdata(m_axis_time_tdata),
        .m_axis_tvalid(m_axis_time_tvalid),
        .m_axis_tready(m_axis_time_tready),
        .m_axis_tlast(m_axis_time_tlast)
    );

endmodule
