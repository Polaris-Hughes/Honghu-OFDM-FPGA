`timescale 1ns / 1ps

module tb_final_link_interface_top;

    reg        clk;
    reg        rst_n;
    reg  [7:0] s_axis_payload_tdata;
    reg        s_axis_payload_tvalid;
    wire       s_axis_payload_tready;
    reg        s_axis_payload_tlast;
    wire [7:0] m_axis_payload_tdata;
    wire       m_axis_payload_tvalid;
    reg        m_axis_payload_tready;
    wire       m_axis_payload_tlast;

    integer sent_count;
    integer recv_count;
    integer cycle_count;

    final_link_interface_top dut (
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
        cycle_count = 0;

        repeat (5) @(posedge clk);
        rst_n = 1'b1;

        send_packet(8);
        repeat (60) @(posedge clk);

        if (recv_count != 12) begin
            $display("FAIL: expected 12 output transfers, got %0d", recv_count);
            $finish;
        end

        $display("PASS: final link skeleton moved one TX-frontend-expanded packet through the chain");
        $finish;
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            recv_count <= 0;
        end else if (m_axis_payload_tvalid && m_axis_payload_tready) begin
            recv_count <= recv_count + 1;
            if (m_axis_payload_tlast) begin
                $display("Observed tlast at output transfer %0d", recv_count + 1);
            end
        end
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            m_axis_payload_tready <= 1'b1;
            cycle_count <= 0;
        end else begin
            cycle_count <= cycle_count + 1;
            // Apply a little backpressure to exercise ready propagation.
            m_axis_payload_tready <= (cycle_count[2:0] != 3'b011);
        end
    end

    task send_packet;
        input integer length;
        integer i;
        begin
            i = 0;
            while (i < length) begin
                @(negedge clk);
                s_axis_payload_tvalid <= 1'b1;
                s_axis_payload_tdata <= i[7:0];
                s_axis_payload_tlast <= (i == length - 1);

                @(posedge clk);
                while (!s_axis_payload_tready) begin
                    @(posedge clk);
                end
                if (s_axis_payload_tready) begin
                    i = i + 1;
                    sent_count = sent_count + 1;
                end
            end

            @(negedge clk);
            s_axis_payload_tvalid <= 1'b0;
            s_axis_payload_tlast <= 1'b0;
            s_axis_payload_tdata <= 8'd0;
        end
    endtask

endmodule
