`timescale 1ns / 1ps

module ifft_cp_wrapper_axis #(
    parameter [7:0] CP_LEN    = 8'd16,
    parameter [7:0] SCALE_SCH = 8'b0101_0101
) (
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

    reg cfg_valid;
    reg cfg_done;
    reg [3:0] cfg_wait_cnt;

    wire        cfg_ready;
    wire [23:0] cfg_tdata;
    wire        fft_s_axis_tready;

    assign cfg_tdata = {7'd0, SCALE_SCH, 1'b0, CP_LEN};
    assign s_axis_tready = cfg_done & fft_s_axis_tready;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cfg_valid    <= 1'b0;
            cfg_done     <= 1'b0;
            cfg_wait_cnt <= 4'd0;
        end else if (cfg_valid & cfg_ready) begin
            cfg_valid    <= 1'b0;
            cfg_done     <= 1'b1;
        end else if (!cfg_done && !cfg_valid) begin
            if (cfg_wait_cnt == 4'd15) begin
                cfg_valid <= 1'b1;
            end else begin
                cfg_wait_cnt <= cfg_wait_cnt + 4'd1;
            end
        end
    end

    xfft_0 u_xfft_ifft_cp (
        .aclk(clk),
        .s_axis_config_tdata(cfg_tdata),
        .s_axis_config_tvalid(cfg_valid),
        .s_axis_config_tready(cfg_ready),
        .s_axis_data_tdata(s_axis_tdata),
        .s_axis_data_tvalid(cfg_done & s_axis_tvalid),
        .s_axis_data_tready(fft_s_axis_tready),
        .s_axis_data_tlast(s_axis_tlast),
        .m_axis_data_tdata(m_axis_tdata),
        .m_axis_data_tvalid(m_axis_tvalid),
        .m_axis_data_tready(m_axis_tready),
        .m_axis_data_tlast(m_axis_tlast),
        .event_frame_started(),
        .event_tlast_unexpected(),
        .event_tlast_missing(),
        .event_status_channel_halt(),
        .event_data_in_channel_halt(),
        .event_data_out_channel_halt()
    );

endmodule
