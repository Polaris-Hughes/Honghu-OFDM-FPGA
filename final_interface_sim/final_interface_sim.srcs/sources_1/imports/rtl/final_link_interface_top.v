`timescale 1ns / 1ps

module final_link_interface_top (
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

    wire [31:0] qam_tdata;
    wire        qam_tvalid;
    wire        qam_tready;
    wire        qam_tlast;

    wire [31:0] frame_tdata;
    wire        frame_tvalid;
    wire        frame_tready;
    wire        frame_tlast;

    wire [31:0] tx_time_tdata;
    wire        tx_time_tvalid;
    wire        tx_time_tready;
    wire        tx_time_tlast;

    wire [31:0] rf_boundary_tdata;
    wire        rf_boundary_tvalid;
    wire        rf_boundary_tready;
    wire        rf_boundary_tlast;

    wire [31:0] time_sync_tdata;
    wire        time_sync_tvalid;
    wire        time_sync_tready;
    wire        time_sync_tlast;

    wire [31:0] freq_sync_tdata;
    wire        freq_sync_tvalid;
    wire        freq_sync_tready;
    wire        freq_sync_tlast;

    wire [31:0] rx_freq_tdata;
    wire        rx_freq_tvalid;
    wire        rx_freq_tready;
    wire        rx_freq_tlast;

    wire [31:0] equ_tdata;
    wire        equ_tvalid;
    wire        equ_tready;
    wire        equ_tlast;

    wire [47:0] soft_tdata;
    wire        soft_tvalid;
    wire        soft_tready;
    wire        soft_tlast;

    tx_frontend_ldpc_fifo_qam u_tx_frontend (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_payload_tdata(s_axis_payload_tdata),
        .s_axis_payload_tvalid(s_axis_payload_tvalid),
        .s_axis_payload_tready(s_axis_payload_tready),
        .s_axis_payload_tlast(s_axis_payload_tlast),
        .m_axis_qam_tdata(qam_tdata),
        .m_axis_qam_tvalid(qam_tvalid),
        .m_axis_qam_tready(qam_tready),
        .m_axis_qam_tlast(qam_tlast)
    );

    axis_stage_stub #(
        .S_DATA_WIDTH(32),
        .M_DATA_WIDTH(32)
    ) u_pilot_preamble_stub (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(qam_tdata),
        .s_axis_tvalid(qam_tvalid),
        .s_axis_tready(qam_tready),
        .s_axis_tlast(qam_tlast),
        .m_axis_tdata(frame_tdata),
        .m_axis_tvalid(frame_tvalid),
        .m_axis_tready(frame_tready),
        .m_axis_tlast(frame_tlast)
    );

    axis_stage_stub #(
        .S_DATA_WIDTH(32),
        .M_DATA_WIDTH(32)
    ) u_ifft_cp_stub (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(frame_tdata),
        .s_axis_tvalid(frame_tvalid),
        .s_axis_tready(frame_tready),
        .s_axis_tlast(frame_tlast),
        .m_axis_tdata(tx_time_tdata),
        .m_axis_tvalid(tx_time_tvalid),
        .m_axis_tready(tx_time_tready),
        .m_axis_tlast(tx_time_tlast)
    );

    axis_stage_stub #(
        .S_DATA_WIDTH(32),
        .M_DATA_WIDTH(32)
    ) u_ad9361_boundary_stub (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(tx_time_tdata),
        .s_axis_tvalid(tx_time_tvalid),
        .s_axis_tready(tx_time_tready),
        .s_axis_tlast(tx_time_tlast),
        .m_axis_tdata(rf_boundary_tdata),
        .m_axis_tvalid(rf_boundary_tvalid),
        .m_axis_tready(rf_boundary_tready),
        .m_axis_tlast(rf_boundary_tlast)
    );

    axis_stage_stub #(
        .S_DATA_WIDTH(32),
        .M_DATA_WIDTH(32)
    ) u_time_sync_stub (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(rf_boundary_tdata),
        .s_axis_tvalid(rf_boundary_tvalid),
        .s_axis_tready(rf_boundary_tready),
        .s_axis_tlast(rf_boundary_tlast),
        .m_axis_tdata(time_sync_tdata),
        .m_axis_tvalid(time_sync_tvalid),
        .m_axis_tready(time_sync_tready),
        .m_axis_tlast(time_sync_tlast)
    );

    axis_stage_stub #(
        .S_DATA_WIDTH(32),
        .M_DATA_WIDTH(32)
    ) u_freq_sync_stub (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(time_sync_tdata),
        .s_axis_tvalid(time_sync_tvalid),
        .s_axis_tready(time_sync_tready),
        .s_axis_tlast(time_sync_tlast),
        .m_axis_tdata(freq_sync_tdata),
        .m_axis_tvalid(freq_sync_tvalid),
        .m_axis_tready(freq_sync_tready),
        .m_axis_tlast(freq_sync_tlast)
    );

    axis_stage_stub #(
        .S_DATA_WIDTH(32),
        .M_DATA_WIDTH(32)
    ) u_fft_cp_remove_stub (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(freq_sync_tdata),
        .s_axis_tvalid(freq_sync_tvalid),
        .s_axis_tready(freq_sync_tready),
        .s_axis_tlast(freq_sync_tlast),
        .m_axis_tdata(rx_freq_tdata),
        .m_axis_tvalid(rx_freq_tvalid),
        .m_axis_tready(rx_freq_tready),
        .m_axis_tlast(rx_freq_tlast)
    );

    axis_stage_stub #(
        .S_DATA_WIDTH(32),
        .M_DATA_WIDTH(32)
    ) u_equalizer_stub (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(rx_freq_tdata),
        .s_axis_tvalid(rx_freq_tvalid),
        .s_axis_tready(rx_freq_tready),
        .s_axis_tlast(rx_freq_tlast),
        .m_axis_tdata(equ_tdata),
        .m_axis_tvalid(equ_tvalid),
        .m_axis_tready(equ_tready),
        .m_axis_tlast(equ_tlast)
    );

    axis_stage_stub #(
        .S_DATA_WIDTH(32),
        .M_DATA_WIDTH(48)
    ) u_soft_decision_stub (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(equ_tdata),
        .s_axis_tvalid(equ_tvalid),
        .s_axis_tready(equ_tready),
        .s_axis_tlast(equ_tlast),
        .m_axis_tdata(soft_tdata),
        .m_axis_tvalid(soft_tvalid),
        .m_axis_tready(soft_tready),
        .m_axis_tlast(soft_tlast)
    );

    axis_stage_stub #(
        .S_DATA_WIDTH(48),
        .M_DATA_WIDTH(8)
    ) u_ldpc_decoder_stub (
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
