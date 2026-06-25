`timescale 1ns / 1ps

module fftshift_256 (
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

    localparam HALF_LEN = 128;

    reg        wr_sel;
    reg        rd_sel;
    reg [6:0]  wr_cnt;
    reg [6:0]  rd_cnt;
    reg [7:0]  out_cnt;

    wire [31:0] fifo0_dout;
    wire [31:0] fifo1_dout;
    wire        fifo0_full;
    wire        fifo1_full;
    wire        fifo0_empty;
    wire        fifo1_empty;

    wire selected_wr_full;
    wire selected_rd_empty;
    wire input_fire;
    wire output_fire;

    wire fifo0_wr_en;
    wire fifo1_wr_en;
    wire fifo0_rd_en;
    wire fifo1_rd_en;

    assign selected_wr_full  = wr_sel ? fifo1_full  : fifo0_full;
    assign selected_rd_empty = rd_sel ? fifo1_empty : fifo0_empty;

    assign s_axis_tready = ~selected_wr_full;
    assign m_axis_tvalid = ~selected_rd_empty;
    assign m_axis_tdata  = rd_sel ? fifo1_dout : fifo0_dout;
    assign m_axis_tlast  = m_axis_tvalid & (out_cnt == 8'd255);

    assign input_fire  = s_axis_tvalid & s_axis_tready;
    assign output_fire = m_axis_tvalid & m_axis_tready;

    assign fifo0_wr_en = input_fire  & ~wr_sel;
    assign fifo1_wr_en = input_fire  &  wr_sel;
    assign fifo0_rd_en = output_fire & ~rd_sel;
    assign fifo1_rd_en = output_fire &  rd_sel;

    sync_fifo #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(7)
    ) u_fifo0 (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(fifo0_wr_en),
        .din(s_axis_tdata),
        .rd_en(fifo0_rd_en),
        .dout(fifo0_dout),
        .full(fifo0_full),
        .empty(fifo0_empty)
    );

    sync_fifo #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(7)
    ) u_fifo1 (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(fifo1_wr_en),
        .din(s_axis_tdata),
        .rd_en(fifo1_rd_en),
        .dout(fifo1_dout),
        .full(fifo1_full),
        .empty(fifo1_empty)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_sel  <= 1'b0;
            rd_sel  <= 1'b1;
            wr_cnt  <= 7'd0;
            rd_cnt  <= 7'd0;
            out_cnt <= 8'd0;
        end else begin
            if (input_fire) begin
                if (wr_cnt == HALF_LEN-1) begin
                    wr_cnt <= 7'd0;
                    wr_sel <= ~wr_sel;
                end else begin
                    wr_cnt <= wr_cnt + 7'd1;
                end
            end

            if (output_fire) begin
                if (rd_cnt == HALF_LEN-1) begin
                    rd_cnt <= 7'd0;
                    rd_sel <= ~rd_sel;
                end else begin
                    rd_cnt <= rd_cnt + 7'd1;
                end

                out_cnt <= out_cnt + 8'd1;
            end
        end
    end

endmodule
