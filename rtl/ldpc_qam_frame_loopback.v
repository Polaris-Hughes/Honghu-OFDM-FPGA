`timescale 1ns / 1ps

// Digital loopback with OFDM frame structure:
// payload -> LDPC encoder -> 24-to-6 FIFO -> 64QAM
//         -> OFDM frame TX -> OFDM frame RX
//         -> soft decision -> LDPC decoder -> recovered payload.
//
// This is still a no-channel loopback. IFFT/CP, synchronization, FFT and
// equalization are intentionally left for the next integration layer.
module ldpc_qam_frame_loopback (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [7:0]  s_axis_payload_tdata,
    input  wire        s_axis_payload_tvalid,
    output wire        s_axis_payload_tready,
    input  wire        s_axis_payload_tlast,

    output wire [7:0]  m_axis_payload_tdata,
    output wire        m_axis_payload_tvalid,
    input  wire        m_axis_payload_tready,
    output wire        m_axis_payload_tlast
);

    wire [31:0] qam_tx_tdata;
    wire        qam_tx_tvalid;
    wire        qam_tx_tready;
    wire        qam_tx_tlast;

    wire [31:0] qam_rx_tdata;
    wire        qam_rx_tvalid;
    wire        qam_rx_tready;
    wire        qam_rx_tlast;

    wire [47:0] soft_tdata;
    wire        soft_tvalid;
    wire        soft_tready;
    wire        soft_tlast;

    tx_frontend_ldpcip_ipfifo_qam u_tx_frontend (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_payload_tdata(s_axis_payload_tdata),
        .s_axis_payload_tvalid(s_axis_payload_tvalid),
        .s_axis_payload_tready(s_axis_payload_tready),
        .s_axis_payload_tlast(s_axis_payload_tlast),
        .m_axis_qam_tdata(qam_tx_tdata),
        .m_axis_qam_tvalid(qam_tx_tvalid),
        .m_axis_qam_tready(qam_tx_tready),
        .m_axis_qam_tlast(qam_tx_tlast)
    );

    ofdm_frame_loopback u_frame_loopback (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_qam_tdata(qam_tx_tdata),
        .s_axis_qam_tvalid(qam_tx_tvalid),
        .s_axis_qam_tready(qam_tx_tready),
        .s_axis_qam_tlast(qam_tx_tlast),
        .m_axis_qam_tdata(qam_rx_tdata),
        .m_axis_qam_tvalid(qam_rx_tvalid),
        .m_axis_qam_tready(qam_rx_tready),
        .m_axis_qam_tlast(qam_rx_tlast)
    );

    qam64_soft_decision_axis u_soft_decision (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(qam_rx_tdata),
        .s_axis_tvalid(qam_rx_tvalid),
        .s_axis_tready(qam_rx_tready),
        .s_axis_tlast(qam_rx_tlast),
        .m_axis_tdata(soft_tdata),
        .m_axis_tvalid(soft_tvalid),
        .m_axis_tready(soft_tready),
        .m_axis_tlast(soft_tlast)
    );

    ldpc_decoder_axis_ip_48to8 u_ldpc_decoder (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(soft_tdata),
        .s_axis_tvalid(soft_tvalid),
        .s_axis_tready(soft_tready),
        .s_axis_tlast(soft_tlast),
        .m_axis_tdata(m_axis_payload_tdata),
        .m_axis_tvalid(m_axis_payload_tvalid),
        .m_axis_tready(m_axis_payload_tready),
        .m_axis_tlast(m_axis_payload_tlast)
    );

endmodule
