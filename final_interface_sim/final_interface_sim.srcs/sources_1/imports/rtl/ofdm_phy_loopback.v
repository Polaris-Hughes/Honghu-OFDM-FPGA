`timescale 1ns / 1ps

module ofdm_phy_loopback (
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

    wire [31:0] time_tdata;
    wire        time_tvalid;
    wire        time_tready;
    wire        time_tlast;

    ofdm_phy_tx_axis u_phy_tx (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_qam_tdata(s_axis_qam_tdata),
        .s_axis_qam_tvalid(s_axis_qam_tvalid),
        .s_axis_qam_tready(s_axis_qam_tready),
        .s_axis_qam_tlast(s_axis_qam_tlast),
        .m_axis_time_tdata(time_tdata),
        .m_axis_time_tvalid(time_tvalid),
        .m_axis_time_tready(time_tready),
        .m_axis_time_tlast(time_tlast)
    );

    ofdm_phy_rx_axis u_phy_rx (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_time_tdata(time_tdata),
        .s_axis_time_tvalid(time_tvalid),
        .s_axis_time_tready(time_tready),
        .s_axis_time_tlast(time_tlast),
        .m_axis_qam_tdata(m_axis_qam_tdata),
        .m_axis_qam_tvalid(m_axis_qam_tvalid),
        .m_axis_qam_tready(m_axis_qam_tready),
        .m_axis_qam_tlast(m_axis_qam_tlast)
    );

endmodule
