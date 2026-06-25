`timescale 1ns / 1ps

// Buffer one 256-bin frame, then output it with the two halves swapped.
// This conservative implementation is easier to verify than the earlier
// streaming half-FIFO version and is sufficient for current integration.
module fftshift_256 (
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

    localparam ST_FILL   = 1'b0;
    localparam ST_OUTPUT = 1'b1;

    reg        state;
    reg [7:0]  wr_idx;
    reg [7:0]  rd_idx;

    reg [31:0] frame_mem [0:255];

    wire in_fire;
    wire out_fire;
    wire [7:0] shift_idx;

    assign s_axis_tready = (state == ST_FILL);
    assign in_fire = s_axis_tvalid & s_axis_tready;
    assign out_fire = m_axis_tvalid & m_axis_tready;
    assign shift_idx = rd_idx + 8'd128;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= ST_FILL;
            wr_idx       <= 8'd0;
            rd_idx       <= 8'd0;
            m_axis_tdata <= 32'd0;
            m_axis_tvalid<= 1'b0;
            m_axis_tlast <= 1'b0;
        end else begin
            case (state)
                ST_FILL: begin
                    m_axis_tvalid <= 1'b0;
                    m_axis_tlast  <= 1'b0;

                    if (in_fire) begin
                        frame_mem[wr_idx] <= s_axis_tdata;
                        if (wr_idx == 8'd255) begin
                            state        <= ST_OUTPUT;
                            wr_idx       <= 8'd0;
                            rd_idx       <= 8'd0;
                            m_axis_tdata <= s_axis_tdata; // overwritten next cycle if needed
                        end else begin
                            wr_idx <= wr_idx + 8'd1;
                        end
                    end
                end

                ST_OUTPUT: begin
                    if (!m_axis_tvalid || m_axis_tready) begin
                        m_axis_tdata  <= frame_mem[shift_idx];
                        m_axis_tvalid <= 1'b1;
                        m_axis_tlast  <= (rd_idx == 8'd255);

                        if (rd_idx == 8'd255) begin
                            state  <= ST_FILL;
                            rd_idx <= 8'd0;
                        end else begin
                            rd_idx <= rd_idx + 8'd1;
                        end
                    end
                end
            endcase
        end
    end

endmodule
