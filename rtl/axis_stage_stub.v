`timescale 1ns / 1ps

// Generic AXI4-Stream placeholder.
//
// This module is intentionally simple. It preserves the AXIS handshake and
// propagates tlast while allowing draft data-width changes between stages.
// It is not an algorithm implementation.
module axis_stage_stub #(
    parameter integer S_DATA_WIDTH = 8,
    parameter integer M_DATA_WIDTH = 8
)(
    input  wire                         clk,
    input  wire                         rst_n,

    input  wire [S_DATA_WIDTH-1:0]      s_axis_tdata,
    input  wire                         s_axis_tvalid,
    output wire                         s_axis_tready,
    input  wire                         s_axis_tlast,

    output reg  [M_DATA_WIDTH-1:0]      m_axis_tdata,
    output reg                          m_axis_tvalid,
    input  wire                         m_axis_tready,
    output reg                          m_axis_tlast
);

    localparam integer COPY_WIDTH =
        (S_DATA_WIDTH < M_DATA_WIDTH) ? S_DATA_WIDTH : M_DATA_WIDTH;

    wire can_accept;

    assign can_accept = (~m_axis_tvalid) | m_axis_tready;
    assign s_axis_tready = can_accept;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            m_axis_tdata  <= {M_DATA_WIDTH{1'b0}};
            m_axis_tvalid <= 1'b0;
            m_axis_tlast  <= 1'b0;
        end else if (can_accept) begin
            m_axis_tvalid <= s_axis_tvalid;
            m_axis_tlast  <= s_axis_tvalid ? s_axis_tlast : 1'b0;
            m_axis_tdata  <= {M_DATA_WIDTH{1'b0}};
            m_axis_tdata[COPY_WIDTH-1:0] <= s_axis_tdata[COPY_WIDTH-1:0];
        end
    end

endmodule

