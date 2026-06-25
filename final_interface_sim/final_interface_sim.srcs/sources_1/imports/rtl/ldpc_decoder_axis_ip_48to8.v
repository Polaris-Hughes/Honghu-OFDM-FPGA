`timescale 1ns / 1ps

// Adapter for the Xilinx LDPC decoder IP used by project_2_FIFO.
//
// Required external IP/module:
//   ldpc_decoder
//
// Expected IP configuration:
//   - Operation: Decode
//   - Standard: Wifi 802.11
//   - Packing: true
//   - DIN_Words: 6
//   - DOUT_Words: 1
module ldpc_decoder_axis_ip_48to8 (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [47:0] s_axis_tdata,
    input  wire        s_axis_tvalid,
    output wire        s_axis_tready,
    input  wire        s_axis_tlast,

    output wire [7:0]  m_axis_tdata,
    output wire        m_axis_tvalid,
    input  wire        m_axis_tready,
    output wire        m_axis_tlast
);

    wire [127:0] ldpc_dout_tdata;

    assign m_axis_tdata = ldpc_dout_tdata[7:0];

    ldpc_decoder u_ldpc_decoder (
        .reset_n(rst_n),
        .core_clk(clk),

        .s_axis_ctrl_tready(),
        .s_axis_ctrl_tvalid(1'b1),
        .s_axis_ctrl_tdata({8'd0, 6'd8, 1'b1, 1'b1, 1'b0, 1'b1, 7'd0, 7'd1}),

        .s_axis_din_tready(s_axis_tready),
        .s_axis_din_tvalid(s_axis_tvalid),
        .s_axis_din_tlast(s_axis_tlast),
        .s_axis_din_tdata({80'd0, s_axis_tdata}),

        .m_axis_status_tready(1'b1),
        .m_axis_status_tvalid(),
        .m_axis_status_tdata(),

        .m_axis_dout_tready(m_axis_tready),
        .m_axis_dout_tvalid(m_axis_tvalid),
        .m_axis_dout_tlast(m_axis_tlast),
        .m_axis_dout_tdata(ldpc_dout_tdata)
    );

endmodule

