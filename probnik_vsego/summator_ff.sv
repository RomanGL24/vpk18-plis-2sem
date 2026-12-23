`timescale 1ns / 1ps

module summator_ff #(
    parameter int PROD_W = 33,
    parameter int ACC_W  = 36
)(
    input  logic                     clk,
    input  logic                     valid,
    input  logic                     rst,
    input  logic                     clear,
    input  logic signed [PROD_W-1:0] prod_real_in,
    input  logic signed [PROD_W-1:0] prod_imag_in,
    output logic signed [ACC_W-1:0]  accum_real,
    output logic signed [ACC_W-1:0]  accum_imag,
    output logic                     valid_out
);
    logic signed [ACC_W-1:0] prod_real_extended;
    logic signed [ACC_W-1:0] prod_imag_extended;

    assign prod_real_extended = {{(ACC_W-PROD_W){prod_real_in[PROD_W-1]}}, prod_real_in};
    assign prod_imag_extended = {{(ACC_W-PROD_W){prod_imag_in[PROD_W-1]}}, prod_imag_in};

    always_ff @(posedge clk) begin
        if (rst) begin
            accum_real <= '0;
        end else if (valid) begin
            if (clear) begin
                accum_real <= '0;
            end else begin
                accum_real <= accum_real + prod_real_extended;
            end
        end
    end

    always_ff @(posedge clk) begin
        if (rst) begin
            accum_imag <= '0;
        end else if (valid) begin
            if (clear) begin
                accum_imag <= '0;
            end else begin
                accum_imag <= accum_imag + prod_imag_extended;
            end
        end
    end

    always_ff @(posedge clk) begin
        valid_out <= valid;
    end
endmodule