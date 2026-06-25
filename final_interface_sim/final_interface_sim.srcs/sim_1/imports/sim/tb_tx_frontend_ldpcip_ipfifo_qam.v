`timescale 1ns / 1ps

module tb_tx_frontend_ldpcip_ipfifo_qam;

    reg         clk;
    reg         rst_n;
    reg  [7:0]  s_axis_payload_tdata;
    reg         s_axis_payload_tvalid;
    wire        s_axis_payload_tready;
    reg         s_axis_payload_tlast;
    wire [31:0] m_axis_qam_tdata;
    wire        m_axis_qam_tvalid;
    reg         m_axis_qam_tready;
    wire        m_axis_qam_tlast;

    integer sent_count;
    integer qam_count;
    integer last_count;
    integer timeout_count;
    integer qam_fd;

    tx_frontend_ldpcip_ipfifo_qam dut (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_payload_tdata(s_axis_payload_tdata),
        .s_axis_payload_tvalid(s_axis_payload_tvalid),
        .s_axis_payload_tready(s_axis_payload_tready),
        .s_axis_payload_tlast(s_axis_payload_tlast),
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
        s_axis_payload_tdata = 8'd0;
        s_axis_payload_tvalid = 1'b0;
        s_axis_payload_tlast = 1'b0;
        m_axis_qam_tready = 1'b1;
        sent_count = 0;
        qam_count = 0;
        last_count = 0;
        timeout_count = 0;
        qam_fd = $fopen("qam_symbols_ldpc_ip.txt", "w");

        repeat (20) @(posedge clk);
        rst_n = 1'b1;

        // For WiFi 802.11 rate-1/2 length-1296 LDPC, K=648 bits = 81 bytes.
        // The encoded block is N=1296 bits = 162 bytes = 54 24-bit words
        // = 216 64QAM symbols.
        for (sent_count = 0; sent_count < 81; sent_count = sent_count + 1) begin
            send_byte(sent_count[7:0], sent_count == 80);
        end

        while ((qam_count < 216) && (timeout_count < 20000)) begin
            @(posedge clk);
            timeout_count = timeout_count + 1;
        end

        repeat (20) @(posedge clk);

        if (qam_count != 216) begin
            $display("FAIL: expected 216 QAM symbols from one LDPC block, got %0d", qam_count);
            $fclose(qam_fd);
            $finish;
        end
        if (last_count != 1) begin
            $display("FAIL: expected one QAM tlast, got %0d", last_count);
            $fclose(qam_fd);
            $finish;
        end

        $display("PASS: real LDPC IP + real FIFO IP produced 216 QAM symbols from one 81-byte block");
        $fclose(qam_fd);
        $finish;
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            qam_count <= 0;
            last_count <= 0;
        end else if (m_axis_qam_tvalid & m_axis_qam_tready) begin
            $fwrite(qam_fd, "%0d %0d %0d %0b\n",
                    qam_count,
                    $signed(m_axis_qam_tdata[15:0]),
                    $signed(m_axis_qam_tdata[31:16]),
                    m_axis_qam_tlast);
            if (m_axis_qam_tlast) begin
                last_count <= last_count + 1;
                $display("Observed QAM tlast at symbol %0d", qam_count);
                if (qam_count != 215) begin
                    $display("ERROR: expected QAM tlast at symbol 215");
                    last_count <= last_count + 8'd2;
                end
            end
            qam_count <= qam_count + 1;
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
