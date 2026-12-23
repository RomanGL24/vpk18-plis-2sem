`timescale 1ns / 1ps

module fifo1 #(
    parameter DATA_WIDTH = 32,
    parameter DEPTH = 256,
    parameter ADDR_WIDTH = 8
) (
    input  logic                    i_clk,
    input  logic                    rst,
    input  logic                    i_wr_en,
    input  logic [DATA_WIDTH-1:0]   i_wr_data,
    output logic                    o_full,
    input  logic                    i_rd_en,
    output logic [DATA_WIDTH-1:0]   o_rd_data,
    output logic                    o_empty
);
    logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];
    logic [ADDR_WIDTH:0] wr_ptr, rd_ptr;

    always_ff @(posedge i_clk) begin
        if (i_wr_en && !o_full)
            mem[wr_ptr[ADDR_WIDTH-1:0]] <= i_wr_data;
    end

    always_ff @(posedge i_clk) begin
        o_rd_data <= mem[rd_ptr[ADDR_WIDTH-1:0]];
    end

    always_ff @(posedge i_clk) begin
        if (rst) begin
            wr_ptr <= '0;
        end else if (i_wr_en && !o_full) begin
            wr_ptr <= wr_ptr + 1'b1;
        end
    end

    always_ff @(posedge i_clk) begin
        if (rst) begin
            rd_ptr <= '0;
        end else if (i_rd_en && !o_empty) begin
            rd_ptr <= rd_ptr + 1'b1;
        end
    end

    assign o_empty = (wr_ptr == rd_ptr);
    assign o_full  = (wr_ptr[ADDR_WIDTH-1:0] == rd_ptr[ADDR_WIDTH-1:0]) &&
                     (wr_ptr[ADDR_WIDTH] != rd_ptr[ADDR_WIDTH]);
endmodule