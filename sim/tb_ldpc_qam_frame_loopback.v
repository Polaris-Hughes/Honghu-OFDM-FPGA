`timescale 1ns / 1ps

module tb_ldpc_qam_frame_loopback;

    reg        clk;
    reg        rst_n;
    reg [7:0]  s_axis_payload_tdata;
    reg        s_axis_payload_tvalid;
    wire       s_axis_payload_tready;
    reg        s_axis_payload_tlast;
    wire [7:0] m_axis_payload_tdata;
    wire       m_axis_payload_tvalid;
    reg        m_axis_payload_tready;
    wire       m_axis_payload_tlast;

    integer sent_count;
    integer recv_count;
    integer err_count;
    integer last_count;
    integer timeout_count;

    ldpc_qam_frame_loopback dut (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_payload_tdata(s_axis_payload_tdata),
        .s_axis_payload_tvalid(s_axis_payload_tvalid),
        .s_axis_payload_tready(s_axis_payload_tready),
        .s_axis_payload_tlast(s_axis_payload_tlast),
        .m_axis_payload_tdata(m_axis_payload_tdata),
        .m_axis_payload_tvalid(m_axis_payload_tvalid),
        .m_axis_payload_tready(m_axis_payload_tready),
        .m_axis_payload_tlast(m_axis_payload_tlast)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        rst_n = 1'b0;
        s_axis_payload_tdata = 8'd0;
        s_axis_payload_tvalid = 1'b0;
        s_axis_payload_tlast = 1'b0;
        m_axis_payload_tready = 1'b1;
        sent_count = 0;
        recv_count = 0;
        err_count = 0;
        last_count = 0;
        timeout_count = 0;

        repeat (20) @(posedge clk);
        rst_n = 1'b1;

        for (sent_count = 0; sent_count < 81; sent_count = sent_count + 1) begin
            send_byte(sent_count[7:0], sent_count == 80);
        end

        while ((recv_count < 81) && (timeout_count < 80000)) begin
            @(posedge clk);
            timeout_count = timeout_count + 1;
        end

        repeat (20) @(posedge clk);

        if (recv_count != 81) begin
            $display("FAIL: expected 81 decoded bytes, got %0d", recv_count);
            $finish;
        end
        if (last_count != 1) begin
            $display("FAIL: expected one decoded tlast, got %0d", last_count);
            $finish;
        end
        if (err_count != 0) begin
            $display("FAIL: decoded payload had %0d byte mismatches", err_count);
            $finish;
        end

        $display("PASS: LDPC + FIFO + QAM + OFDM frame TX/RX + soft decision + LDPC decode recovered one 81-byte block");
        $finish;
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            recv_count <= 0;
            err_count <= 0;
            last_count <= 0;
        end else if (m_axis_payload_tvalid && m_axis_payload_tready) begin
            if (m_axis_payload_tdata !== recv_count[7:0]) begin
                $display("ERROR: decoded byte[%0d] expected=%02h got=%02h",
                         recv_count, recv_count[7:0], m_axis_payload_tdata);
                err_count <= err_count + 1;
            end
            if (m_axis_payload_tlast) begin
                last_count <= last_count + 1;
                $display("Observed decoded tlast at byte %0d", recv_count);
                if (recv_count != 80) begin
                    err_count <= err_count + 1;
                end
            end
            recv_count <= recv_count + 1;
        end
    end

    task send_byte;
        input [7:0] data;
        input       last;
        begin
            @(negedge clk);
            s_axis_payload_tdata <= data;
            s_axis_payload_tvalid <= 1'b1;
            s_axis_payload_tlast <= last;

            @(posedge clk);
            while (!s_axis_payload_tready) begin
                @(posedge clk);
            end

            @(negedge clk);
            s_axis_payload_tvalid <= 1'b0;
            s_axis_payload_tlast <= 1'b0;
        end
    endtask

endmodule
