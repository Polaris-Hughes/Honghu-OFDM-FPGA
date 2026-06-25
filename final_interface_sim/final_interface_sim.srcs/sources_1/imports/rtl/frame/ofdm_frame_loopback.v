`timescale 1ns / 1ps

module ofdm_frame_loopback (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [31:0] s_axis_qam_tdata,
    input  wire        s_axis_qam_tvalid,
    output wire        s_axis_qam_tready,
    input  wire        s_axis_qam_tlast,

    output wire [31:0] m_axis_qam_tdata,
    output wire        m_axis_qam_tvalid,
    input  wire        m_axis_qam_tready,
    output wire        m_axis_qam_tlast
);

    wire [31:0] frame_tdata;
    wire        frame_tvalid;
    wire        frame_tready;
    wire        frame_tlast;

    ofdm_frame_tx_axis u_frame_tx (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_qam_tdata(s_axis_qam_tdata),
        .s_axis_qam_tvalid(s_axis_qam_tvalid),
        .s_axis_qam_tready(s_axis_qam_tready),
        .s_axis_qam_tlast(s_axis_qam_tlast),
        .m_axis_frame_tdata(frame_tdata),
        .m_axis_frame_tvalid(frame_tvalid),
        .m_axis_frame_tready(frame_tready),
        .m_axis_frame_tlast(frame_tlast)
    );

    ofdm_frame_rx_axis u_frame_rx (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_frame_tdata(frame_tdata),
        .s_axis_frame_tvalid(frame_tvalid),
        .s_axis_frame_tready(frame_tready),
        .s_axis_frame_tlast(frame_tlast),
        .m_axis_qam_tdata(m_axis_qam_tdata),
        .m_axis_qam_tvalid(m_axis_qam_tvalid),
        .m_axis_qam_tready(m_axis_qam_tready),
        .m_axis_qam_tlast(m_axis_qam_tlast)
    );

endmodule

