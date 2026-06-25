`timescale 1ns / 1ps

module tb_ofdm_time_loopback_pattern;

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
    integer err_count;
    integer timeout_cnt;
    integer time_in_idx;
    integer cp_out_idx;
    integer tx_shift_idx;
    integer fft_raw_idx;
    integer dbg_i;
    integer raw_err_count;
    reg [31:0] expected_data;
    reg signed [15:0] expected_real;
    reg signed [15:0] expected_imag;
    reg signed [15:0] got_real;
    reg signed [15:0] got_imag;
    reg signed [31:0] diff_real;
    reg signed [31:0] diff_imag;

    reg [31:0] time_samples [0:271];
    reg [31:0] cp_removed_samples [0:255];
    reg [31:0] tx_shift_samples [0:255];
    reg [31:0] fft_raw_samples [0:255];

    localparam integer TOL = 48;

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
        err_count = 0;
        timeout_cnt = 0;
        time_in_idx = 0;
        cp_out_idx = 0;
        tx_shift_idx = 0;
        fft_raw_idx = 0;
        raw_err_count = 0;

        for (dbg_i = 0; dbg_i < 272; dbg_i = dbg_i + 1) begin
            time_samples[dbg_i] = 32'd0;
        end
        for (dbg_i = 0; dbg_i < 256; dbg_i = dbg_i + 1) begin
            cp_removed_samples[dbg_i] = 32'd0;
            tx_shift_samples[dbg_i] = 32'd0;
            fft_raw_samples[dbg_i] = 32'd0;
        end

        repeat (20) @(posedge clk);
        rst_n = 1'b1;

        fork
            begin
                while (in_idx < 256) begin
                    @(negedge clk);
                    s_axis_tvalid <= 1'b1;
                    s_axis_tdata  <= pattern_bin(in_idx);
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
                    if (timeout_cnt > 40000) begin
                        $display("FAIL: ofdm time pattern loopback timeout");
                        $finish;
                    end
                    if (m_axis_tvalid && m_axis_tready) begin
                        expected_data = pattern_bin(out_idx);
                        expected_real = expected_data[15:0];
                        expected_imag = expected_data[31:16];
                        got_real = m_axis_tdata[15:0];
                        got_imag = m_axis_tdata[31:16];
                        diff_real = got_real - expected_real;
                        diff_imag = got_imag - expected_imag;

                        if ((abs32(diff_real) > TOL) || (abs32(diff_imag) > TOL)) begin
                            $display("ERROR: time loopback bin[%0d] expected=%08h got=%08h",
                                     out_idx, expected_data, m_axis_tdata);
                            err_count = err_count + 1;
                        end

                        if (m_axis_tlast !== (out_idx == 255)) begin
                            $display("ERROR: time loopback tlast mismatch at bin[%0d]", out_idx);
                            err_count = err_count + 1;
                        end

                        out_idx = out_idx + 1;
                    end
                end
            end
        join

        $display("---- Debug: first 8 time-domain samples (with CP) ----");
        for (dbg_i = 0; dbg_i < 8; dbg_i = dbg_i + 1) begin
            $display("time[%0d] = %08h", dbg_i, time_samples[dbg_i]);
        end

        $display("---- Debug: CP prefix vs body tail ----");
        for (dbg_i = 0; dbg_i < 16; dbg_i = dbg_i + 1) begin
            $display("cp[%0d] = %08h, body_tail[%0d] = %08h",
                     dbg_i, time_samples[dbg_i], 256 + dbg_i, time_samples[256 + dbg_i]);
        end

        $display("---- Debug: first 8 samples after CP removal ----");
        for (dbg_i = 0; dbg_i < 8; dbg_i = dbg_i + 1) begin
            $display("cp_removed[%0d] = %08h, time[%0d] = %08h",
                     dbg_i, cp_removed_samples[dbg_i], 16 + dbg_i, time_samples[16 + dbg_i]);
        end

        $display("---- Debug: FFT input first 8 samples ----");
        for (dbg_i = 0; dbg_i < 8; dbg_i = dbg_i + 1) begin
            $display("fft_in[%0d] = %08h",
                     dbg_i, cp_removed_samples[dbg_i]);
        end

        $display("---- Debug: ifftshift output vs raw FFT output (first 8) ----");
        for (dbg_i = 0; dbg_i < 8; dbg_i = dbg_i + 1) begin
            $display("tx_shift[%0d] = %08h, fft_raw[%0d] = %08h",
                     dbg_i, tx_shift_samples[dbg_i], dbg_i, fft_raw_samples[dbg_i]);
        end

        for (dbg_i = 0; dbg_i < 256; dbg_i = dbg_i + 1) begin
            expected_data = tx_shift_samples[dbg_i];
            expected_real = expected_data[15:0];
            expected_imag = expected_data[31:16];
            got_real = fft_raw_samples[dbg_i][15:0];
            got_imag = fft_raw_samples[dbg_i][31:16];
            diff_real = got_real - expected_real;
            diff_imag = got_imag - expected_imag;
            if ((abs32(diff_real) > TOL) || (abs32(diff_imag) > TOL)) begin
                raw_err_count = raw_err_count + 1;
            end
        end

        $display("Debug summary: raw FFT vs ifftshift mismatches = %0d", raw_err_count);

        if (err_count != 0) begin
            $display("FAIL: OFDM time-domain pattern loopback had %0d mismatches", err_count);
            $finish;
        end

        $display("PASS: OFDM time-domain loopback preserved one nonzero 256-bin symbol");
        $finish;
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            time_in_idx <= 0;
        end else if (time_tvalid && time_tready) begin
            if (time_in_idx < 272) begin
                time_samples[time_in_idx] <= time_tdata;
            end
            time_in_idx <= time_in_idx + 1;
        end
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            cp_out_idx <= 0;
        end else if (dut.cp_removed_tvalid && dut.cp_removed_tready) begin
            if (cp_out_idx < 256) begin
                cp_removed_samples[cp_out_idx] <= dut.cp_removed_tdata;
            end
            cp_out_idx <= cp_out_idx + 1;
        end
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            tx_shift_idx <= 0;
        end else if (u_time_tx.ifftshift_tvalid && u_time_tx.ifftshift_tready) begin
            if (tx_shift_idx < 256) begin
                tx_shift_samples[tx_shift_idx] <= u_time_tx.ifftshift_tdata;
            end
            tx_shift_idx <= tx_shift_idx + 1;
        end
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            fft_raw_idx <= 0;
        end else if (dut.fft_tvalid && dut.fft_tready) begin
            if (fft_raw_idx < 256) begin
                fft_raw_samples[fft_raw_idx] <= dut.fft_tdata;
            end
            fft_raw_idx <= fft_raw_idx + 1;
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
            tmp = ((idx * 17) % 4001) - 2000;
            seq_real = tmp[15:0];
        end
    endfunction

    function signed [15:0] seq_imag;
        input integer idx;
        integer tmp;
        begin
            tmp = ((idx * 29 + 700) % 4001) - 2000;
            seq_imag = tmp[15:0];
        end
    endfunction

    function [31:0] pattern_bin;
        input integer idx;
        begin
            pattern_bin = {seq_imag(idx), seq_real(idx)};
        end
    endfunction

endmodule
