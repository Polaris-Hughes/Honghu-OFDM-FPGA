`timescale 1ns / 1ps

// 64QAM Gray mapper.
//
// Input is one 6-bit QAM symbol. Output is a signed 16-bit complex sample in
// Xilinx-style order: {imag[15:0], real[15:0]}.
module qam64_mapper_axis (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [5:0]  s_axis_tdata,
    input  wire        s_axis_tvalid,
    output wire        s_axis_tready,
    input  wire        s_axis_tlast,

    output reg  [31:0] m_axis_tdata,
    output reg         m_axis_tvalid,
    input  wire        m_axis_tready,
    output reg         m_axis_tlast
);

    wire can_accept;
    wire signed [15:0] real_part;
    wire signed [15:0] imag_part;

    assign can_accept = (~m_axis_tvalid) | m_axis_tready;
    assign s_axis_tready = can_accept;

    assign real_part = gray3_to_level(s_axis_tdata[5:3]);
    // Match project_2_FIFO's mapper convention:
    //   m_out_tdata <= {-magnitude_map(bits[2:0]), magnitude_map(bits[5:3])}
    // The negated imaginary component keeps the mapper and soft-decision
    // sign convention aligned for the LDPC decoder.
    assign imag_part = -gray3_to_level(s_axis_tdata[2:0]);

    function signed [15:0] gray3_to_level;
        input [2:0] gray;
        begin
            case (gray)
                3'b000: gray3_to_level = -16'sd17697;
                3'b001: gray3_to_level = -16'sd12641;
                3'b011: gray3_to_level = -16'sd7584;
                3'b010: gray3_to_level = -16'sd2528;
                3'b110: gray3_to_level =  16'sd2528;
                3'b111: gray3_to_level =  16'sd7584;
                3'b101: gray3_to_level =  16'sd12641;
                3'b100: gray3_to_level =  16'sd17697;
                default: gray3_to_level = 16'sd0;
            endcase
        end
    endfunction

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            m_axis_tdata  <= 32'd0;
            m_axis_tvalid <= 1'b0;
            m_axis_tlast  <= 1'b0;
        end else if (can_accept) begin
            m_axis_tvalid <= s_axis_tvalid;
            m_axis_tlast  <= s_axis_tvalid ? s_axis_tlast : 1'b0;
            m_axis_tdata  <= {imag_part, real_part};
        end
    end

endmodule
