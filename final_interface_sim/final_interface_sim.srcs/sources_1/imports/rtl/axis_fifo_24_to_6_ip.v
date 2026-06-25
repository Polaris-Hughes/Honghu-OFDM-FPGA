`timescale 1ns / 1ps

// Wrapper around the Vivado FIFO Generator IP used in project_2_FIFO.
//
// Required external IP/module:
//   fifo_generator_0
//
// Expected IP configuration:
//   - Native interface
//   - Common clock
//   - Input width 24
//   - Output width 6
//   - First Word Fall Through
//
// tlast is tracked with a small counter because the native FIFO only stores
// payload bits. One input word always produces four output groups.
module axis_fifo_24_to_6_ip (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [23:0] s_axis_tdata,
    input  wire        s_axis_tvalid,
    output wire        s_axis_tready,
    input  wire        s_axis_tlast,

    output wire [5:0]  m_axis_tdata,
    output wire        m_axis_tvalid,
    input  wire        m_axis_tready,
    output wire        m_axis_tlast
);

    wire fifo_full;
    wire fifo_empty;
    wire wr_en;
    wire rd_en;

    reg [1:0] out_phase;
    reg [7:0] pending_words;
    reg [7:0] last_word_delay;

    assign s_axis_tready = ~fifo_full;
    assign wr_en = s_axis_tvalid & s_axis_tready;

    assign m_axis_tvalid = ~fifo_empty;
    assign rd_en = m_axis_tvalid & m_axis_tready;
    assign m_axis_tlast = rd_en & (last_word_delay == 8'd1) & (out_phase == 2'd3);

    fifo_generator_0 u_fifo_generator_0 (
        .clk(clk),
        .srst(~rst_n),
        .din(s_axis_tdata),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .dout(m_axis_tdata),
        .full(fifo_full),
        .empty(fifo_empty),
        .wr_rst_busy(),
        .rd_rst_busy()
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            out_phase <= 2'd0;
            pending_words <= 8'd0;
            last_word_delay <= 8'd0;
        end else begin
            if (wr_en) begin
                pending_words <= pending_words + 1'b1;
                if (s_axis_tlast) begin
                    last_word_delay <= pending_words + 1'b1;
                end
            end

            if (rd_en) begin
                if (out_phase == 2'd3) begin
                    out_phase <= 2'd0;
                    if (pending_words != 8'd0) begin
                        pending_words <= pending_words - 1'b1;
                    end
                    if (last_word_delay != 8'd0) begin
                        last_word_delay <= last_word_delay - 1'b1;
                    end
                end else begin
                    out_phase <= out_phase + 1'b1;
                end
            end
        end
    end

endmodule
