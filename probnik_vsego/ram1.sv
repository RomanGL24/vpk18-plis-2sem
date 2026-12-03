`timescale 1ns / 1ps

module ram1 #(
    parameter DATA_WIDTH = 48,
    parameter ADDR_WIDTH = 8,
    parameter DEPTH = 256
)(
    input  logic                       i_clk,
    input  logic                       i_wr_en_0,
    input  logic [ADDR_WIDTH-1:0]      i_wr_addr_0,
    input  logic [DATA_WIDTH-1:0]      i_wr_data_0,
    
    input  logic                       i_wr_en_1,
    input  logic [ADDR_WIDTH-1:0]      i_wr_addr_1,
    input  logic [DATA_WIDTH-1:0]      i_wr_data_1,
    
    input  logic [ADDR_WIDTH-1:0]      i_rd_addr,
    output logic [DATA_WIDTH-1:0]      o_rd_data
);
    (* ramstyle = "M9K" *)
    logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];
    
    initial begin
        // $readmemh("memfile.dat", mem); 
    end
    
    always_ff @(posedge i_clk) begin
        o_rd_data <= mem[i_rd_addr];
    end

    always_ff @(posedge i_clk) begin   
        if (i_wr_en_0) mem[i_wr_addr_0] <= i_wr_data_0;
        if (i_wr_en_1) mem[i_wr_addr_1] <= i_wr_data_1;
    end
endmodule