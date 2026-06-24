`timescale 1ns / 1ps

// AXI4-Stream 24-bit to 6-bit width converter.
//
// One 24-bit input transfer becomes four 6-bit output transfers. The default
// order is MSB-first: [23:18], [17:12], [11:6], [5:0].
module axis_width_24_to_6 (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [23:0] s_axis_tdata,
    input  wire        s_axis_tvalid,
    output wire        s_axis_tready,
    input  wire        s_axis_tlast,

    output reg  [5:0]  m_axis_tdata,
    output reg         m_axis_tvalid,
    input  wire        m_axis_tready,
    output reg         m_axis_tlast
);

    reg [23:0] buffer_data;
    reg        buffer_last;
    reg        active;
    reg [1:0]  index;

    wire out_can_advance;
    wire load_input;
    wire output_last_piece;

    assign out_can_advance = (~m_axis_tvalid) | m_axis_tready;
    assign s_axis_tready = (~active) & out_can_advance;
    assign load_input = s_axis_tvalid & s_axis_tready;
    assign output_last_piece = (index == 2'd2);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            buffer_data   <= 24'd0;
            buffer_last   <= 1'b0;
            active        <= 1'b0;
            index         <= 2'd0;
            m_axis_tdata  <= 6'd0;
            m_axis_tvalid <= 1'b0;
            m_axis_tlast  <= 1'b0;
        end else if (out_can_advance) begin
            if (load_input) begin
                buffer_data   <= s_axis_tdata;
                buffer_last   <= s_axis_tlast;
                active        <= 1'b1;
                index         <= 2'd0;
                m_axis_tdata  <= s_axis_tdata[23:18];
                m_axis_tvalid <= 1'b1;
                m_axis_tlast  <= 1'b0;
            end else if (active) begin
                case (index)
                    2'd0: m_axis_tdata <= buffer_data[17:12];
                    2'd1: m_axis_tdata <= buffer_data[11:6];
                    default: m_axis_tdata <= buffer_data[5:0];
                endcase
                m_axis_tvalid <= 1'b1;
                m_axis_tlast  <= (index == 2'd2) & buffer_last;

                if (output_last_piece) begin
                    active <= 1'b0;
                    index  <= 2'd0;
                end else begin
                    index <= index + 1'b1;
                end
            end else begin
                m_axis_tvalid <= 1'b0;
                m_axis_tlast  <= 1'b0;
            end
        end
    end

endmodule
