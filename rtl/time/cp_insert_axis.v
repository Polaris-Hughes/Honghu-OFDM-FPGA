`timescale 1ns / 1ps

// Buffer one 256-sample OFDM symbol, then prepend the last 16 samples as CP.
module cp_insert_axis #(
    parameter DATA_WIDTH = 32,
    parameter FFT_LEN    = 256,
    parameter CP_LEN     = 16
) (
    input  wire                  clk,
    input  wire                  rst_n,

    input  wire [DATA_WIDTH-1:0] s_axis_tdata,
    input  wire                  s_axis_tvalid,
    output wire                  s_axis_tready,
    input  wire                  s_axis_tlast,

    output reg  [DATA_WIDTH-1:0] m_axis_tdata,
    output reg                   m_axis_tvalid,
    input  wire                  m_axis_tready,
    output reg                   m_axis_tlast
);

    localparam ST_FILL   = 1'b0;
    localparam ST_OUTPUT = 1'b1;

    reg state;
    reg [8:0] wr_idx;
    reg [8:0] rd_idx;
    reg [DATA_WIDTH-1:0] frame_mem [0:FFT_LEN-1];

    wire in_fire;
    wire out_fire;
    wire [8:0] src_idx;

    assign s_axis_tready = (state == ST_FILL);
    assign in_fire = s_axis_tvalid & s_axis_tready;
    assign out_fire = m_axis_tvalid & m_axis_tready;
    assign src_idx = (rd_idx < CP_LEN) ? (FFT_LEN - CP_LEN + rd_idx) :
                                      (rd_idx - CP_LEN);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= ST_FILL;
            wr_idx       <= 9'd0;
            rd_idx       <= 9'd0;
            m_axis_tdata <= {DATA_WIDTH{1'b0}};
            m_axis_tvalid<= 1'b0;
            m_axis_tlast <= 1'b0;
        end else begin
            case (state)
                ST_FILL: begin
                    m_axis_tvalid <= 1'b0;
                    m_axis_tlast  <= 1'b0;
                    if (in_fire) begin
                        frame_mem[wr_idx] <= s_axis_tdata;
                        if (wr_idx == FFT_LEN-1) begin
                            state  <= ST_OUTPUT;
                            wr_idx <= 9'd0;
                            rd_idx <= 9'd0;
                        end else begin
                            wr_idx <= wr_idx + 9'd1;
                        end
                    end
                end

                ST_OUTPUT: begin
                    if (!m_axis_tvalid || m_axis_tready) begin
                        m_axis_tdata  <= frame_mem[src_idx];
                        m_axis_tvalid <= 1'b1;
                        m_axis_tlast  <= (rd_idx == FFT_LEN + CP_LEN - 1);

                        if (rd_idx == FFT_LEN + CP_LEN - 1) begin
                            state <= ST_FILL;
                            rd_idx <= 9'd0;
                        end else begin
                            rd_idx <= rd_idx + 9'd1;
                        end
                    end
                end
            endcase
        end
    end

endmodule
