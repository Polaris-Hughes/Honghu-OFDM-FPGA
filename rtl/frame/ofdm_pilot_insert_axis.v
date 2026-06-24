`timescale 1ns / 1ps

// Insert pilots and null subcarriers.
//
// Input:  216 data subcarriers.
// Output: 256 frequency bins.
//
// Mapping follows project_3_pilotcode/pilot_insert.v:
// - null bins: 0..7, 124..132, 249..255
// - pilot bins: every index whose low nibble is 8, excluding null bins
// - data bins: all remaining bins
module ofdm_pilot_insert_axis (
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

    reg [7:0] bin_count;

    wire is_null;
    wire is_pilot;
    wire is_data;
    wire out_fire;

    assign is_null = (bin_count < 8'd8) ||
                     ((bin_count > 8'd123) && (bin_count < 8'd133)) ||
                     (bin_count > 8'd248);
    assign is_pilot = (bin_count[3:0] == 4'h8) && !is_null;
    assign is_data = !(is_null || is_pilot);

    assign s_axis_tready = m_axis_tready && is_data;
    assign m_axis_tvalid = is_data ? s_axis_tvalid : 1'b1;
    assign m_axis_tlast = (bin_count == 8'd255) && m_axis_tvalid;
    assign m_axis_tdata = is_data  ? s_axis_tdata :
                          is_null  ? 32'd0 :
                          bin_count[4] ? {16'd0, 16'sd16384} :
                                         {16'd0, -16'sd16384};

    assign out_fire = m_axis_tvalid && m_axis_tready;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            bin_count <= 8'd0;
        end else if (out_fire) begin
            bin_count <= bin_count + 1'b1;
        end
    end

endmodule

