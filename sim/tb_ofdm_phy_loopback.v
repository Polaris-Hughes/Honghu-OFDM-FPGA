`timescale 1ns / 1ps

module tb_ofdm_phy_loopback;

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

    reg [31:0] exp_qam;
    reg signed [15:0] expected_real;
    reg signed [15:0] expected_imag;
    reg signed [15:0] got_real;
    reg signed [15:0] got_imag;
    reg signed [31:0] diff_real;
    reg signed [31:0] diff_imag;

    // The PHY loopback includes pilot insertion plus FFT/IFFT fixed-point
    // scaling, so allow a slightly wider tolerance than the pure time-domain
    // loopback.
    localparam integer TOL = 64;

    ofdm_phy_loopback dut (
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

        repeat (20) @(posedge clk);
        rst_n = 1'b1;

        for (sent_count = 0; sent_count < 216; sent_count = sent_count + 1) begin
            send_qam(pattern_qam(sent_count), sent_count == 215);
        end

        while ((recv_count < 216) && (timeout_count < 80000)) begin
            @(posedge clk);
            timeout_count = timeout_count + 1;
        end

        repeat (20) @(posedge clk);

        if (recv_count != 216) begin
            $display("FAIL: expected 216 recovered PHY QAM symbols, got %0d", recv_count);
            $finish;
        end
        if (last_count != 1) begin
            $display("FAIL: expected one recovered PHY tlast, got %0d", last_count);
            $finish;
        end
        if (err_count != 0) begin
            $display("FAIL: OFDM PHY loopback had %0d mismatches", err_count);
            $finish;
        end

        $display("PASS: OFDM PHY TX/RX loopback preserved 216 nonzero QAM symbols");
        $finish;
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            recv_count <= 0;
            err_count <= 0;
            last_count <= 0;
        end else if (m_axis_qam_tvalid && m_axis_qam_tready) begin
            exp_qam = pattern_qam(recv_count);
            expected_real = exp_qam[15:0];
            expected_imag = exp_qam[31:16];
            got_real = m_axis_qam_tdata[15:0];
            got_imag = m_axis_qam_tdata[31:16];
            diff_real = got_real - expected_real;
            diff_imag = got_imag - expected_imag;

            if ((abs32(diff_real) > TOL) || (abs32(diff_imag) > TOL)) begin
                $display("ERROR: PHY QAM[%0d] expected=%08h got=%08h",
                         recv_count, exp_qam, m_axis_qam_tdata);
                err_count <= err_count + 1;
            end
            if (m_axis_qam_tlast) begin
                last_count <= last_count + 1;
                $display("Observed recovered PHY tlast at QAM symbol %0d", recv_count);
                if (recv_count != 215) begin
                    err_count <= err_count + 1;
                end
            end
            recv_count <= recv_count + 1;
        end
    end

    function signed [31:0] abs32;
        input signed [31:0] x;
        begin
            abs32 = x[31] ? -x : x;
        end
    endfunction

    function signed [15:0] seq_real;
        input integer idx;
        integer tmp;
        begin
            tmp = ((idx * 73) % 28001) - 14000;
            seq_real = tmp[15:0];
        end
    endfunction

    function signed [15:0] seq_imag;
        input integer idx;
        integer tmp;
        begin
            tmp = ((idx * 151 + 5000) % 28001) - 14000;
            seq_imag = tmp[15:0];
        end
    endfunction

    function [31:0] pattern_qam;
        input integer idx;
        begin
            pattern_qam = {seq_imag(idx), seq_real(idx)};
        end
    endfunction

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
