`timescale 1ns / 1ps

module tb_ofdm_time_loopback_zero;

    reg         clk;
    reg         rst_n;
    reg  [31:0] s_axis_tdata;
    reg         s_axis_tvalid;
    wire        s_axis_tready;
    reg         s_axis_tlast;
    wire [31:0] time_tdata;
    wire        time_tvalid;
    wire        time_tready;
    wire        time_tlast;
    wire [31:0] m_axis_tdata;
    wire        m_axis_tvalid;
    reg         m_axis_tready;
    wire        m_axis_tlast;

    integer in_idx;
    integer out_idx;
    integer timeout_cnt;

    ofdm_time_tx_axis u_time_tx (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_freq_tdata(s_axis_tdata),
        .s_axis_freq_tvalid(s_axis_tvalid),
        .s_axis_freq_tready(s_axis_tready),
        .s_axis_freq_tlast(s_axis_tlast),
        .m_axis_time_tdata(time_tdata),
        .m_axis_time_tvalid(time_tvalid),
        .m_axis_time_tready(time_tready),
        .m_axis_time_tlast(time_tlast)
    );

    ofdm_time_rx_axis dut (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_time_tdata(time_tdata),
        .s_axis_time_tvalid(time_tvalid),
        .s_axis_time_tready(time_tready),
        .s_axis_time_tlast(time_tlast),
        .m_axis_freq_tdata(m_axis_tdata),
        .m_axis_freq_tvalid(m_axis_tvalid),
        .m_axis_freq_tready(m_axis_tready),
        .m_axis_freq_tlast(m_axis_tlast)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        rst_n = 1'b0;
        s_axis_tdata  = 32'd0;
        s_axis_tvalid = 1'b0;
        s_axis_tlast  = 1'b0;
        m_axis_tready = 1'b1;
        in_idx = 0;
        out_idx = 0;
        timeout_cnt = 0;

        repeat (20) @(posedge clk);
        rst_n = 1'b1;

        fork
            begin
                while (in_idx < 256) begin
                    @(negedge clk);
                    s_axis_tvalid <= 1'b1;
                    s_axis_tdata  <= 32'd0;
                    s_axis_tlast  <= (in_idx == 255);
                    @(posedge clk);
                    if (s_axis_tready) begin
                        in_idx = in_idx + 1;
                    end
                end
                @(negedge clk);
                s_axis_tvalid <= 1'b0;
                s_axis_tlast  <= 1'b0;
            end

            begin
                while (out_idx < 256) begin
                    @(posedge clk);
                    timeout_cnt = timeout_cnt + 1;
                    if (timeout_cnt > 20000) begin
                        $display("FAIL: ofdm time loopback timeout");
                        $finish;
                    end
                    if (m_axis_tvalid && m_axis_tready) begin
                        if (m_axis_tdata !== 32'd0) begin
                            $display("FAIL: zero loopback output[%0d]=0x%08h",
                                     out_idx, m_axis_tdata);
                            $finish;
                        end
                        if (m_axis_tlast !== (out_idx == 255)) begin
                            $display("FAIL: zero loopback tlast mismatch at output[%0d]",
                                     out_idx);
                            $finish;
                        end
                        out_idx = out_idx + 1;
                    end
                end
            end
        join

        $display("PASS: OFDM time-domain loopback preserved one zero 256-bin symbol");
        $finish;
    end

endmodule
