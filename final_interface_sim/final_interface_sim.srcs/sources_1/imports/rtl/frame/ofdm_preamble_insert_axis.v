`timescale 1ns / 1ps

// Prepend a deterministic preamble fixture before each frame.
//
// This is a placeholder for the real experiment-3 preamble ROM. It is useful
// for validating TX/RX framing without introducing another IP dependency yet.
module ofdm_preamble_insert_axis #(
    parameter integer PREAMBLE_LEN = 544
)(
    input  wire        clk,
    input  wire        rst_n,

    input  wire [31:0] s_axis_tdata,
    input  wire        s_axis_tvalid,
    output wire        s_axis_tready,
    input  wire        s_axis_tlast,

    output wire [31:0] m_axis_tdata,
    output wire        m_axis_tvalid,
    input  wire        m_axis_tready,
    output wire        m_axis_tlast
);

    reg [15:0] preamble_count;
    reg        sending_preamble;

    wire preamble_fire;
    wire payload_fire;

    assign m_axis_tvalid = sending_preamble ? 1'b1 : s_axis_tvalid;
    assign m_axis_tdata = sending_preamble ? preamble_sample(preamble_count) : s_axis_tdata;
    assign m_axis_tlast = !sending_preamble && s_axis_tlast && s_axis_tvalid;
    assign s_axis_tready = !sending_preamble && m_axis_tready;

    assign preamble_fire = sending_preamble && m_axis_tvalid && m_axis_tready;
    assign payload_fire = !sending_preamble && s_axis_tvalid && s_axis_tready;

    function [31:0] preamble_sample;
        input [15:0] index;
        begin
            preamble_sample = {16'h5a00 ^ index[15:0], 16'ha500 ^ index[15:0]};
        end
    endfunction

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            preamble_count <= 16'd0;
            sending_preamble <= 1'b1;
        end else begin
            if (preamble_fire) begin
                if (preamble_count == PREAMBLE_LEN - 1) begin
                    preamble_count <= 16'd0;
                    sending_preamble <= 1'b0;
                end else begin
                    preamble_count <= preamble_count + 1'b1;
                end
            end else if (payload_fire && s_axis_tlast) begin
                sending_preamble <= 1'b1;
            end
        end
    end

endmodule

