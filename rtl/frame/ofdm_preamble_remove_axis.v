`timescale 1ns / 1ps

// Drop the fixed-length preamble from each frame.
module ofdm_preamble_remove_axis #(
    parameter integer PREAMBLE_LEN = 544
)(
    input  wire        clk,
    input  wire        rst_n,

    input  wire [31:0] s_axis_tdata,
    input  wire        s_axis_tvalid,
    output wire        s_axis_tready,
    input  wire        s_axis_tlast,

    output reg  [31:0] m_axis_tdata,
    output reg         m_axis_tvalid,
    input  wire        m_axis_tready,
    output reg         m_axis_tlast
);

    reg [15:0] drop_count;
    reg        dropping_preamble;

    wire can_accept;
    wire in_fire;

    assign can_accept = dropping_preamble || !m_axis_tvalid || m_axis_tready;
    assign s_axis_tready = can_accept;
    assign in_fire = s_axis_tvalid && s_axis_tready;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            drop_count <= 16'd0;
            dropping_preamble <= 1'b1;
            m_axis_tdata <= 32'd0;
            m_axis_tvalid <= 1'b0;
            m_axis_tlast <= 1'b0;
        end else begin
            if (m_axis_tvalid && m_axis_tready) begin
                m_axis_tvalid <= 1'b0;
                m_axis_tlast <= 1'b0;
            end

            if (in_fire) begin
                if (dropping_preamble) begin
                    if (drop_count == PREAMBLE_LEN - 1) begin
                        drop_count <= 16'd0;
                        dropping_preamble <= 1'b0;
                    end else begin
                        drop_count <= drop_count + 1'b1;
                    end
                end else begin
                    m_axis_tdata <= s_axis_tdata;
                    m_axis_tvalid <= 1'b1;
                    m_axis_tlast <= s_axis_tlast;
                    if (s_axis_tlast) begin
                        dropping_preamble <= 1'b1;
                    end
                end
            end
        end
    end

endmodule

