`timescale 1ns / 1ps

module ofdm_frame_rx_axis (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [31:0] s_axis_frame_tdata,
    input  wire        s_axis_frame_tvalid,
    output wire        s_axis_frame_tready,
    input  wire        s_axis_frame_tlast,

    output wire [31:0] m_axis_qam_tdata,
    output wire        m_axis_qam_tvalid,
    input  wire        m_axis_qam_tready,
    output wire        m_axis_qam_tlast
);

    wire [31:0] bins_tdata;
    wire        bins_tvalid;
    wire        bins_tready;
    wire        bins_tlast;

    ofdm_preamble_remove_axis u_preamble_remove (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(s_axis_frame_tdata),
        .s_axis_tvalid(s_axis_frame_tvalid),
        .s_axis_tready(s_axis_frame_tready),
        .s_axis_tlast(s_axis_frame_tlast),
        .m_axis_tdata(bins_tdata),
        .m_axis_tvalid(bins_tvalid),
        .m_axis_tready(bins_tready),
        .m_axis_tlast(bins_tlast)
    );

    ofdm_pilot_extract_axis u_pilot_extract (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(bins_tdata),
        .s_axis_tvalid(bins_tvalid),
        .s_axis_tready(bins_tready),
        .s_axis_tlast(bins_tlast),
        .m_axis_tdata(m_axis_qam_tdata),
        .m_axis_tvalid(m_axis_qam_tvalid),
        .m_axis_tready(m_axis_qam_tready),
        .m_axis_tlast(m_axis_qam_tlast)
    );

endmodule

