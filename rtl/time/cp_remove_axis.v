`timescale 1ns / 1ps

module cp_remove_axis #(
    parameter DATA_WIDTH = 32,
    parameter FFT_LEN    = 256,
    parameter CP_LEN     = 16
) (
    input  wire                  clk,
    input  wire                  rst_n,

    input  wire [DATA_WIDTH-1:0] s_axis_tdata,
    input  wire                  s_axis_tvalid,
    output wire                  s_axis_tready,

    output wire [DATA_WIDTH-1:0] m_axis_tdata,
    output wire                  m_axis_tvalid,
    input  wire                  m_axis_tready,
    output wire                  m_axis_tlast
);

    localparam ST_IDLE = 3'b001;
    localparam ST_CP   = 3'b010;
    localparam ST_DATA = 3'b100;

    reg [2:0] current_state;
    reg [2:0] next_state;
    reg [8:0] sample_cnt;

    wire cp_done;
    wire data_done;
    wire input_fire;
    wire output_fire;

    assign cp_done     = s_axis_tvalid & (sample_cnt == CP_LEN-1);
    assign input_fire  = s_axis_tvalid & s_axis_tready;
    assign output_fire = m_axis_tvalid & m_axis_tready;
    assign data_done   = output_fire & (sample_cnt == FFT_LEN-1);

    assign s_axis_tready = (current_state == ST_CP) ? 1'b1 :
                           (current_state == ST_DATA) ? m_axis_tready : 1'b0;

    assign m_axis_tdata  = s_axis_tdata;
    assign m_axis_tvalid = (current_state == ST_DATA) & s_axis_tvalid;
    assign m_axis_tlast  = m_axis_tvalid & (sample_cnt == FFT_LEN-1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            current_state <= ST_IDLE;
        end else begin
            current_state <= next_state;
        end
    end

    always @(*) begin
        case (current_state)
            ST_IDLE: next_state = ST_CP;
            ST_CP:   next_state = cp_done ? ST_DATA : ST_CP;
            ST_DATA: next_state = data_done ? ST_CP : ST_DATA;
            default: next_state = ST_IDLE;
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sample_cnt <= 9'd0;
        end else begin
            case (current_state)
                ST_CP: begin
                    if (input_fire) begin
                        if (sample_cnt == CP_LEN-1) begin
                            sample_cnt <= 9'd0;
                        end else begin
                            sample_cnt <= sample_cnt + 9'd1;
                        end
                    end
                end
                ST_DATA: begin
                    if (output_fire) begin
                        if (sample_cnt == FFT_LEN-1) begin
                            sample_cnt <= 9'd0;
                        end else begin
                            sample_cnt <= sample_cnt + 9'd1;
                        end
                    end
                end
                default: begin
                    sample_cnt <= 9'd0;
                end
            endcase
        end
    end

endmodule
