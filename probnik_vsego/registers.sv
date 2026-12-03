`timescale 1ns / 1ps

module registers (
    input  logic        clk, rst,
    input  logic        wr_en,
    input  logic [31:0] wr_addr, wr_data,
    input  logic        rd_en,
    input  logic [31:0] rd_addr,
    output logic [31:0] rd_data,

    input  logic        busy, done,
    input  logic        fifo_empty,
    input  logic [31:0] fifo_rd_data,
    output logic        fifo_rd_en,

    output logic        ctrl_reset, ctrl_start, ctrl_clear,
    output logic [15:0] hw_x_in,
    output logic [11:0] hw_delay_tap,
    output logic signed [15:0] hw_twiddle_real, hw_twiddle_imag,
    output logic        sw_valid_in
);
    logic [31:0] reg_x_in, reg_delay_tap, reg_twiddle, reg_control;
    logic [31:0] reg_addr, reg_rw, reg_data;
    logic indirect_wr_en;

    always_ff @(posedge clk) begin
        if (rst) begin
            reg_control <= 0; reg_x_in <= 0; reg_delay_tap <= 0;
            reg_twiddle <= 0; reg_addr <= 0; reg_rw <= 0; reg_data <= 0;
        end else if (wr_en) begin
            case (wr_addr)
                32'h04: reg_control[0] <= wr_data[0];
                32'h08: reg_x_in      <= wr_data;
                32'h0C: reg_delay_tap <= wr_data;
                32'h10: reg_twiddle   <= wr_data;
                32'h14: reg_data      <= wr_data;
                32'h18: reg_addr      <= wr_data;
                32'h1C: reg_rw        <= wr_data;
                32'h20: reg_control   <= wr_data;
            endcase
        end

        if (indirect_wr_en) begin
            case (reg_addr)
                32'h08: reg_x_in      <= reg_data;
                32'h0C: reg_delay_tap <= reg_data;
                32'h10: reg_twiddle   <= reg_data;
                32'h20: reg_control   <= reg_data;
            endcase
        end
    end

    assign indirect_wr_en = wr_en && (wr_addr == 32'h1C) && wr_data[0];

    assign ctrl_reset   = reg_control[0];
    assign ctrl_start   = reg_control[1];
    assign ctrl_clear   = reg_control[2];
    assign hw_x_in      = reg_x_in[15:0];
    assign hw_delay_tap = reg_delay_tap[11:0];
    assign hw_twiddle_real = reg_twiddle[15:0];
    assign hw_twiddle_imag = reg_twiddle[31:16];

    assign sw_valid_in  = wr_en && (wr_addr == 32'h08);
    assign fifo_rd_en   = rd_en && (rd_addr == 32'h14) && !fifo_empty;

    always_comb begin
        rd_data = 32'h0;
        if (rd_en) begin
            case (rd_addr)
                32'h00: rd_data = 32'h0100_0000;
                32'h08: rd_data = reg_x_in;
                32'h0C: rd_data = reg_delay_tap;
                32'h10: rd_data = reg_twiddle;
                32'h14: rd_data = fifo_rd_data;
                32'h18: rd_data = reg_addr;
                32'h1C: rd_data = reg_rw;
                32'h20: rd_data = reg_control;
                32'h24: rd_data = {29'b0, done, busy, ~busy};
            endcase
        end
    end
endmodule