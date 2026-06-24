`timescale 1ns / 1ps

// TX frontend using real LDPC encoder IP and real FIFO Generator IP.
//
// Required external IP/modules:
//   - ldpc_encoder, from project_2_FIFO
//   - fifo_generator_0, from project_2_FIFO
module tx_frontend_ldpcip_ipfifo_qam (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [7:0]  s_axis_payload_tdata,
    input  wire        s_axis_payload_tvalid,
    output wire        s_axis_payload_tready,
    input  wire        s_axis_payload_tlast,

    output wire [31:0] m_axis_qam_tdata,
    output wire        m_axis_qam_tvalid,
    input  wire        m_axis_qam_tready,
    output wire        m_axis_qam_tlast
);

    wire [23:0] ldpc_tdata;
    wire        ldpc_tvalid;
    wire        ldpc_tready;
    wire        ldpc_tlast;

    wire [5:0]  bits6_tdata;
    wire        bits6_tvalid;
    wire        bits6_tready;
    wire        bits6_tlast;
    wire        bits6_counted_tlast;
    wire        bits6_fire;
    reg  [7:0]  qam_symbol_count;

    assign bits6_fire = bits6_tvalid & bits6_tready;
    assign bits6_counted_tlast = (qam_symbol_count == 8'd215);

    ldpc_encoder_axis_ip_8to24 u_ldpc_encoder_axis_ip_8to24 (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(s_axis_payload_tdata),
        .s_axis_tvalid(s_axis_payload_tvalid),
        .s_axis_tready(s_axis_payload_tready),
        .s_axis_tlast(s_axis_payload_tlast),
        .m_axis_tdata(ldpc_tdata),
        .m_axis_tvalid(ldpc_tvalid),
        .m_axis_tready(ldpc_tready),
        .m_axis_tlast(ldpc_tlast)
    );

    axis_fifo_24_to_6_ip u_fifo_24_to_6_ip (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(ldpc_tdata),
        .s_axis_tvalid(ldpc_tvalid),
        .s_axis_tready(ldpc_tready),
        .s_axis_tlast(ldpc_tlast),
        .m_axis_tdata(bits6_tdata),
        .m_axis_tvalid(bits6_tvalid),
        .m_axis_tready(bits6_tready),
        .m_axis_tlast(bits6_tlast)
    );

    qam64_mapper_axis u_qam64_mapper (
        .clk(clk),
        .rst_n(rst_n),
        .s_axis_tdata(bits6_tdata),
        .s_axis_tvalid(bits6_tvalid),
        .s_axis_tready(bits6_tready),
        .s_axis_tlast(bits6_counted_tlast),
        .m_axis_tdata(m_axis_qam_tdata),
        .m_axis_tvalid(m_axis_qam_tvalid),
        .m_axis_tready(m_axis_qam_tready),
        .m_axis_tlast(m_axis_qam_tlast)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            qam_symbol_count <= 8'd0;
        end else if (bits6_fire) begin
            if (qam_symbol_count == 8'd215) begin
                qam_symbol_count <= 8'd0;
            end else begin
                qam_symbol_count <= qam_symbol_count + 1'b1;
            end
        end
    end

endmodule
