`timescale 1ns / 1ps

module sync_fifo #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 7
) (
    input  wire                  clk,
    input  wire                  rst_n,
    input  wire                  wr_en,
    input  wire [DATA_WIDTH-1:0] din,
    input  wire                  rd_en,
    output wire [DATA_WIDTH-1:0] dout,
    output wire                  full,
    output wire                  empty
);

    localparam DEPTH = (1 << ADDR_WIDTH);

    (* ram_style = "distributed" *) reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    reg [ADDR_WIDTH:0] wr_ptr;
    reg [ADDR_WIDTH:0] rd_ptr;

    wire do_write;
    wire do_read;

    assign full  = ((wr_ptr[ADDR_WIDTH] != rd_ptr[ADDR_WIDTH]) &&
                    (wr_ptr[ADDR_WIDTH-1:0] == rd_ptr[ADDR_WIDTH-1:0]));
    assign empty = (wr_ptr == rd_ptr);

    assign do_write = wr_en & ~full;
    assign do_read  = rd_en & ~empty;

    assign dout = mem[rd_ptr[ADDR_WIDTH-1:0]];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr <= {ADDR_WIDTH+1{1'b0}};
            rd_ptr <= {ADDR_WIDTH+1{1'b0}};
        end else begin
            if (do_write) begin
                mem[wr_ptr[ADDR_WIDTH-1:0]] <= din;
                wr_ptr <= wr_ptr + {{ADDR_WIDTH{1'b0}}, 1'b1};
            end

            if (do_read) begin
                rd_ptr <= rd_ptr + {{ADDR_WIDTH{1'b0}}, 1'b1};
            end
        end
    end

endmodule
