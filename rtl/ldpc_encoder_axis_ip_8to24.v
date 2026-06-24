`timescale 1ns / 1ps

// Adapter for the Xilinx LDPC encoder IP used by project_2_FIFO.
//
// Required external IP/module:
//   ldpc_encoder
//
// Expected IP configuration:
//   - Operation: Encode
//   - Standard: Wifi 802.11
//   - Packing: true
//   - DIN_Words: 1
//   - DOUT_Words: 3
//
// The LDPC IP exposes 128-bit AXI data buses even when DIN/DOUT words are
// fixed to smaller values. This adapter presents the effective integration
// contract used by the QAM frontend: 8-bit input, 24-bit output.
module ldpc_encoder_axis_ip_8to24 (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [7:0]  s_axis_tdata,
    input  wire        s_axis_tvalid,
    output wire        s_axis_tready,
    input  wire        s_axis_tlast,

    output wire [23:0] m_axis_tdata,
    output wire        m_axis_tvalid,
    input  wire        m_axis_tready,
    output wire        m_axis_tlast
);

    wire [127:0] ldpc_dout_tdata;

    // Match project_2_FIFO's handoff into QAM_mapping:
    //   {reverse_byte(dout[7:0]), reverse_byte(dout[15:8]), reverse_byte(dout[23:16])}
    // This makes the following 24-to-6 FIFO emit the same 6-bit groups as the
    // original experiment.
    assign m_axis_tdata = {
        reverse_byte(ldpc_dout_tdata[7:0]),
        reverse_byte(ldpc_dout_tdata[15:8]),
        reverse_byte(ldpc_dout_tdata[23:16])
    };

    function [7:0] reverse_byte;
        input [7:0] byte_in;
        integer i;
        begin
            for (i = 0; i < 8; i = i + 1) begin
                reverse_byte[i] = byte_in[7-i];
            end
        end
    endfunction

    ldpc_encoder u_ldpc_encoder (
        .reset_n(rst_n),
        .core_clk(clk),

        .s_axis_ctrl_tready(),
        .s_axis_ctrl_tvalid(1'b1),
        .s_axis_ctrl_tdata({8'd0, 17'd0, 7'd1}),

        .s_axis_din_tready(s_axis_tready),
        .s_axis_din_tvalid(s_axis_tvalid),
        .s_axis_din_tlast(s_axis_tlast),
        .s_axis_din_tdata({120'd0, s_axis_tdata}),

        .m_axis_status_tready(1'b1),
        .m_axis_status_tvalid(),
        .m_axis_status_tdata(),

        .m_axis_dout_tready(m_axis_tready),
        .m_axis_dout_tvalid(m_axis_tvalid),
        .m_axis_dout_tlast(m_axis_tlast),
        .m_axis_dout_tdata(ldpc_dout_tdata)
    );

endmodule
