`timescale 1ns / 1ps

// 64QAM soft decision for the noiseless/digital verification loop.
//
// Input complex format: {imag[15:0], real[15:0]}.
// Output format: six signed 8-bit soft values packed into the low 48 bits:
//   {llr5, llr4, llr3, llr2, llr1, llr0}
//
// This mirrors the packing style used in project_2_FIFO's LDPC decoder test.
module qam64_soft_decision_axis (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [31:0] s_axis_tdata,
    input  wire        s_axis_tvalid,
    output wire        s_axis_tready,
    input  wire        s_axis_tlast,

    output reg  [47:0] m_axis_tdata,
    output reg         m_axis_tvalid,
    input  wire        m_axis_tready,
    output reg         m_axis_tlast
);

    localparam signed [15:0] THRESHOLD0 = 16'sd5056;
    localparam signed [15:0] THRESHOLD1 = 16'sd10112;

    wire can_accept;
    wire signed [15:0] data_real;
    wire signed [15:0] data_imag;
    wire signed [15:0] demap_imag;

    wire signed [15:0] llr0;
    wire signed [15:0] llr1;
    wire signed [15:0] llr2;
    wire signed [15:0] llr3;
    wire signed [15:0] llr4;
    wire signed [15:0] llr5;

    assign can_accept = (~m_axis_tvalid) | m_axis_tready;
    assign s_axis_tready = can_accept;

    assign data_real = s_axis_tdata[15:0];
    assign data_imag = s_axis_tdata[31:16];
    // qam64_mapper_axis follows the project_2 convention and outputs
    // imag = -mapped_q. Undo that sign here before computing LLRs so the
    // soft bits preserve the original 6-bit symbol order.
    assign demap_imag = -data_imag;

    assign llr0 = data_real;
    assign llr1 = THRESHOLD1 - abs_val(data_real);
    assign llr2 = THRESHOLD0 - abs_val(THRESHOLD1 - abs_val(data_real));
    assign llr3 = demap_imag;
    assign llr4 = THRESHOLD1 - abs_val(demap_imag);
    assign llr5 = THRESHOLD0 - abs_val(THRESHOLD1 - abs_val(demap_imag));

    function signed [15:0] abs_val;
        input signed [15:0] x;
        begin
            abs_val = (x == -16'sd32768) ? 16'sd32767 : (x[15] ? -x : x);
        end
    endfunction

    function [7:0] soft8;
        input signed [15:0] x;
        begin
            soft8 = {{2{x[15]}}, x[15:10]};
        end
    endfunction

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            m_axis_tdata  <= 48'd0;
            m_axis_tvalid <= 1'b0;
            m_axis_tlast  <= 1'b0;
        end else if (can_accept) begin
            m_axis_tvalid <= s_axis_tvalid;
            m_axis_tlast  <= s_axis_tvalid ? s_axis_tlast : 1'b0;
            m_axis_tdata  <= {soft8(llr5), soft8(llr4), soft8(llr3),
                              soft8(llr2), soft8(llr1), soft8(llr0)};
        end
    end

endmodule
