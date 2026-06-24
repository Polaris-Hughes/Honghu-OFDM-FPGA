`timescale 1ns / 1ps

// Transmit frontend integration block:
// payload bytes -> LDPC encoder placeholder -> 24-to-6 converter -> 64QAM.
//
// The LDPC block is intentionally a stub in this first version. Replace
// u_ldpc_encoder_stub with the Xilinx LDPC encoder wrapper after the IP
// parameters and control channel are finalized.
module tx_frontend_ldpc_fifo_qam (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [7:0]  s_axis_payload_tdata,
    input  wire        s_axis_payload_tvalid,
    output wire        s_axis_payload_tready,
    input  wire        s_axis_payload_tlast,

    output wire [31:0] m_axis_qam_tdata,
    output wire        m_axis_qam_tvalid,
    input  wire        m_axis_qam_tready,
    output wire        m_axis_qam_tlast
);

    wire [23:0] ldpc_tdata;
    wire        ldpc_tvalid;
    wire        ldpc_tready;
    wire        ldpc_tlast;

    wire [5:0]  bits6_tdata;
    wire        bits6_tvalid;
    wire        bits6_tready;
    wire        bits6_tlast;

    ldpc_encoder_axis_stub u_ldpc_encoder_stub (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(s_axis_payload_tdata),
        .s_axis_tvalid(s_axis_payload_tvalid),
        .s_axis_tready(s_axis_payload_tready),
        .s_axis_tlast(s_axis_payload_tlast),
        .m_axis_tdata(ldpc_tdata),
        .m_axis_tvalid(ldpc_tvalid),
        .m_axis_tready(ldpc_tready),
        .m_axis_tlast(ldpc_tlast)
    );

    axis_width_24_to_6 u_width_24_to_6 (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(ldpc_tdata),
        .s_axis_tvalid(ldpc_tvalid),
        .s_axis_tready(ldpc_tready),
        .s_axis_tlast(ldpc_tlast),
        .m_axis_tdata(bits6_tdata),
        .m_axis_tvalid(bits6_tvalid),
        .m_axis_tready(bits6_tready),
        .m_axis_tlast(bits6_tlast)
    );

    qam64_mapper_axis u_qam64_mapper (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(bits6_tdata),
        .s_axis_tvalid(bits6_tvalid),
        .s_axis_tready(bits6_tready),
        .s_axis_tlast(bits6_tlast),
        .m_axis_tdata(m_axis_qam_tdata),
        .m_axis_tvalid(m_axis_qam_tvalid),
        .m_axis_tready(m_axis_qam_tready),
        .m_axis_tlast(m_axis_qam_tlast)
    );

endmodule

