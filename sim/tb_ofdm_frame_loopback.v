`timescale 1ns / 1ps

module tb_ofdm_frame_loopback;

    reg         clk;
    reg         rst_n;
    reg  [31:0] s_axis_qam_tdata;
    reg         s_axis_qam_tvalid;
    wire        s_axis_qam_tready;
    reg         s_axis_qam_tlast;
    wire [31:0] m_axis_qam_tdata;
    wire        m_axis_qam_tvalid;
    reg         m_axis_qam_tready;
    wire        m_axis_qam_tlast;

    integer sent_count;
    integer recv_count;
    integer err_count;
    integer last_count;
    integer timeout_count;

    ofdm_frame_loopback dut (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_qam_tdata(s_axis_qam_tdata),
        .s_axis_qam_tvalid(s_axis_qam_tvalid),
        .s_axis_qam_tready(s_axis_qam_tready),
        .s_axis_qam_tlast(s_axis_qam_tlast),
        .m_axis_qam_tdata(m_axis_qam_tdata),
        .m_axis_qam_tvalid(m_axis_qam_tvalid),
        .m_axis_qam_tready(m_axis_qam_tready),
        .m_axis_qam_tlast(m_axis_qam_tlast)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        rst_n = 1'b0;
        s_axis_qam_tdata = 32'd0;
        s_axis_qam_tvalid = 1'b0;
        s_axis_qam_tlast = 1'b0;
        m_axis_qam_tready = 1'b1;
        sent_count = 0;
        recv_count = 0;
        err_count = 0;
        last_count = 0;
        timeout_count = 0;

        repeat (10) @(posedge clk);
        rst_n = 1'b1;

        for (sent_count = 0; sent_count < 216; sent_count = sent_count + 1) begin
            send_qam({16'h1000 + sent_count[15:0], 16'h2000 + sent_count[15:0]}, sent_count == 215);
        end

        while ((recv_count < 216) && (timeout_count < 5000)) begin
            @(posedge clk);
            timeout_count = timeout_count + 1;
        end

        repeat (20) @(posedge clk);

        if (recv_count != 216) begin
            $display("FAIL: expected 216 extracted QAM symbols, got %0d", recv_count);
            $finish;
        end
        if (last_count != 1) begin
            $display("FAIL: expected one extracted tlast, got %0d", last_count);
            $finish;
        end
        if (err_count != 0) begin
            $display("FAIL: OFDM frame loopback had %0d mismatches", err_count);
            $finish;
        end

        $display("PASS: OFDM frame TX/RX loopback preserved 216 QAM symbols");
        $finish;
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            recv_count <= 0;
            err_count <= 0;
            last_count <= 0;
        end else if (m_axis_qam_tvalid && m_axis_qam_tready) begin
            if (m_axis_qam_tdata !== {16'h1000 + recv_count[15:0], 16'h2000 + recv_count[15:0]}) begin
                $display("ERROR: QAM[%0d] expected=%08h got=%08h",
                         recv_count,
                         {16'h1000 + recv_count[15:0], 16'h2000 + recv_count[15:0]},
                         m_axis_qam_tdata);
                err_count <= err_count + 1;
            end
            if (m_axis_qam_tlast) begin
                last_count <= last_count + 1;
                $display("Observed extracted tlast at QAM symbol %0d", recv_count);
                if (recv_count != 215) begin
                    err_count <= err_count + 1;
                end
            end
            recv_count <= recv_count + 1;
        end
    end

    task send_qam;
        input [31:0] data;
        input        last;
        begin
            @(negedge clk);
            s_axis_qam_tdata <= data;
            s_axis_qam_tvalid <= 1'b1;
            s_axis_qam_tlast <= last;

            @(posedge clk);
            while (!s_axis_qam_tready) begin
                @(posedge clk);
            end

            @(negedge clk);
            s_axis_qam_tvalid <= 1'b0;
            s_axis_qam_tlast <= 1'b0;
        end
    endtask

endmodule

