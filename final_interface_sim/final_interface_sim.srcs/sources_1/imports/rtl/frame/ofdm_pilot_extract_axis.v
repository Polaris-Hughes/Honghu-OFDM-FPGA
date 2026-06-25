`timescale 1ns / 1ps

// Remove null and pilot subcarriers, keeping only the 216 data subcarriers.
// This is the receive-side inverse of ofdm_pilot_insert_axis.
module ofdm_pilot_extract_axis (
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

    reg [7:0] bin_count;
    reg [7:0] data_count;

    wire is_null;
    wire is_pilot;
    wire is_data;
    wire can_accept;
    wire in_fire;

    assign is_null = (bin_count < 8'd8) ||
                     ((bin_count > 8'd123) && (bin_count < 8'd133)) ||
                     (bin_count > 8'd248);
    assign is_pilot = (bin_count[3:0] == 4'h8) && !is_null;
    assign is_data = !(is_null || is_pilot);

    assign can_accept = !m_axis_tvalid || m_axis_tready || !is_data;
    assign s_axis_tready = can_accept;
    assign in_fire = s_axis_tvalid && s_axis_tready;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            bin_count <= 8'd0;
            data_count <= 8'd0;
            m_axis_tdata <= 32'd0;
            m_axis_tvalid <= 1'b0;
            m_axis_tlast <= 1'b0;
        end else begin
            if (m_axis_tvalid && m_axis_tready) begin
                m_axis_tvalid <= 1'b0;
                m_axis_tlast <= 1'b0;
            end

            if (in_fire) begin
                if (is_data) begin
                    m_axis_tdata <= s_axis_tdata;
                    m_axis_tvalid <= 1'b1;
                    m_axis_tlast <= (data_count == 8'd215);
                    if (data_count == 8'd215) begin
                        data_count <= 8'd0;
                    end else begin
                        data_count <= data_count + 1'b1;
                    end
                end

                if (bin_count == 8'd255) begin
                    bin_count <= 8'd0;
                end else begin
                    bin_count <= bin_count + 1'b1;
                end
            end
        end
    end

endmodule

