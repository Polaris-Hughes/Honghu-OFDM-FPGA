`timescale 1ns / 1ps

// Temporary LDPC encoder stand-in.
//
// The real Xilinx LDPC encoder IP will replace this module later. For now it
// packs three accepted input bytes into one 24-bit output word so the next
// stage can exercise the documented 24-bit-to-6-bit conversion path.
module ldpc_encoder_axis_stub (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [7:0]  s_axis_tdata,
    input  wire        s_axis_tvalid,
    output wire        s_axis_tready,
    input  wire        s_axis_tlast,

    output reg  [23:0] m_axis_tdata,
    output reg         m_axis_tvalid,
    input  wire        m_axis_tready,
    output reg         m_axis_tlast
);

    reg [23:0] pack_data;
    reg [1:0]  byte_count;
    reg        pending_last;

    wire out_busy;
    wire in_fire;
    wire completes_word;

    assign out_busy = m_axis_tvalid & ~m_axis_tready;
    assign s_axis_tready = ~out_busy;
    assign in_fire = s_axis_tvalid & s_axis_tready;
    assign completes_word = in_fire & ((byte_count == 2'd2) | s_axis_tlast);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pack_data    <= 24'd0;
            byte_count   <= 2'd0;
            pending_last <= 1'b0;
            m_axis_tdata  <= 24'd0;
            m_axis_tvalid <= 1'b0;
            m_axis_tlast  <= 1'b0;
        end else begin
            if (m_axis_tvalid & m_axis_tready) begin
                m_axis_tvalid <= 1'b0;
                m_axis_tlast  <= 1'b0;
            end

            if (in_fire) begin
                case (byte_count)
                    2'd0: pack_data[23:16] <= s_axis_tdata;
                    2'd1: pack_data[15:8]  <= s_axis_tdata;
                    default: pack_data[7:0] <= s_axis_tdata;
                endcase

                pending_last <= pending_last | s_axis_tlast;

                if (completes_word) begin
                    case (byte_count)
                        2'd0: m_axis_tdata <= {s_axis_tdata, 16'd0};
                        2'd1: m_axis_tdata <= {pack_data[23:16], s_axis_tdata, 8'd0};
                        default: m_axis_tdata <= {pack_data[23:16], pack_data[15:8], s_axis_tdata};
                    endcase
                    m_axis_tvalid <= 1'b1;
                    m_axis_tlast  <= pending_last | s_axis_tlast;
                    byte_count    <= 2'd0;
                    pending_last  <= 1'b0;
                end else begin
                    byte_count <= byte_count + 1'b1;
                end
            end
        end
    end

endmodule

