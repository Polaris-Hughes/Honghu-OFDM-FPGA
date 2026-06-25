`timescale 1ns / 1ps

// Restore fixed-point amplitude after FFT/IFFT scaling.
// Complex sample format: {imag[15:0], real[15:0]}.
module complex_gain_shift_axis #(
    parameter integer SHIFT = 8
) (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [31:0] s_axis_tdata,
    input  wire        s_axis_tvalid,
    output wire        s_axis_tready,
    input  wire        s_axis_tlast,

    output reg  [31:0] m_axis_tdata,
    output reg         m_axis_tvalid,
    input  wire        m_axis_tready,
    output reg         m_axis_tlast
);

    wire can_accept;
    wire signed [15:0] in_real;
    wire signed [15:0] in_imag;
    wire signed [15:0] out_real;
    wire signed [15:0] out_imag;

    assign can_accept = (~m_axis_tvalid) | m_axis_tready;
    assign s_axis_tready = can_accept;

    assign in_real = s_axis_tdata[15:0];
    assign in_imag = s_axis_tdata[31:16];
    assign out_real = sat_shift_left16(in_real, SHIFT);
    assign out_imag = sat_shift_left16(in_imag, SHIFT);

    function signed [15:0] sat_shift_left16;
        input signed [15:0] x;
        input integer shift;
        reg signed [31:0] wide;
        begin
            wide = x;
            wide = wide <<< shift;
            if (wide > 32'sd32767) begin
                sat_shift_left16 = 16'sd32767;
            end else if (wide < -32'sd32768) begin
                sat_shift_left16 = -16'sd32768;
            end else begin
                sat_shift_left16 = wide[15:0];
            end
        end
    endfunction

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            m_axis_tdata  <= 32'd0;
            m_axis_tvalid <= 1'b0;
            m_axis_tlast  <= 1'b0;
        end else if (can_accept) begin
            m_axis_tdata  <= {out_imag, out_real};
            m_axis_tvalid <= s_axis_tvalid;
            m_axis_tlast  <= s_axis_tvalid ? s_axis_tlast : 1'b0;
        end
    end

endmodule
